#' @importFrom aisdk create_openai generate_text
NULL

`%||%` <- function(x, y) if (is.null(x)) y else x

.fanyi_glm_token <- function(key) {
    token <- unlist(strsplit(key, "[.]", fixed = FALSE))
    if (length(token) < 2L) {
        stop("Invalid ChatGLM API key: expected '<id>.<secret>'.", call. = FALSE)
    }

    time_stamp <- trunc(as.numeric(Sys.time()) * 1e3)
    header <- list(alg = "HS256", sign_type = "SIGN")
    payload <- list(api_key = token[1],
                    exp = time_stamp + 6e4,
                    timestamp = time_stamp)
    base64url <- function(x) {
        sub("=+$", "", chartr("+/", "-_", openssl::base64_encode(x)))
    }
    encoded_header <- base64url(jsonlite::toJSON(header, auto_unbox = TRUE))
    encoded_payload <- base64url(jsonlite::toJSON(payload, auto_unbox = TRUE))
    signature <- base64url(openssl::sha2(
        charToRaw(paste(encoded_header, encoded_payload, sep = ".")),
        key = token[2], size = 256
    ))
    paste(encoded_header, encoded_payload, signature, sep = ".")
}

.fanyi_llm_specs <- list(
    dsk = list(pattern = "^deepseek",
               base_url = "https://api.deepseek.com/v1",
               env_var = "DEEPSEEK_API_KEY",
               default_model = "deepseek-flash",
               max_tokens = 4096,
               aliases = c("dsk", "deepseek")),
    qwen = list(pattern = "^(qwen|qwq)",
                base_url = "https://dashscope.aliyuncs.com/compatible-mode/v1",
                env_var = "DASHSCOPE_API_KEY",
                default_model = "qwen3.8-flash",
                max_tokens = 4096,
                aliases = c("qwen")),
    chatglm = list(pattern = "^(glm-|chatglm)",
                   base_url = "https://open.bigmodel.cn/api/paas/v4",
                   env_var = "ZHIPU_API_KEY",
                   default_model = "glm-4.7-flash",
                   max_tokens = NULL,
                   auth = .fanyi_glm_token,
                   aliases = c("chatglm", "glm", "zhipu"))
)

.fanyi_llm_spec <- function(model) {
    if (!is.character(model) || length(model) != 1L || is.na(model)) return(NULL)
    if (grepl(":", model, fixed = TRUE)) return(NULL)
    name <- tolower(model)
    for (source in names(.fanyi_llm_specs)) {
        spec <- .fanyi_llm_specs[[source]]
        if (identical(name, source) || name %in% spec$aliases ||
            grepl(spec$pattern, model, ignore.case = TRUE)) {
            return(list(source = source, spec = spec))
        }
    }
    NULL
}

.fanyi_valid_key <- function(x) {
    length(x) == 1L && !is.na(x) && nzchar(x)
}

.fanyi_llm_key <- function(source, api_key = NULL) {
    if (.fanyi_valid_key(api_key)) return(api_key)

    old <- .get_translate_appkey(source)
    if (!is.null(old) && .fanyi_valid_key(old$key)) return(old$key)

    env_var <- .fanyi_llm_specs[[source]]$env_var
    env_key <- Sys.getenv(env_var, unset = "")
    if (.fanyi_valid_key(env_key)) return(env_key)

    stop(sprintf(paste0("API key for %s is missing. Set it with ",
                        "set_translate_option(source = '%s', key = ...) ",
                        "or the %s environment variable."),
                 source, source, env_var), call. = FALSE)
}

.fanyi_as_messages <- function(x) {
    if (is.list(x) && !is.null(x$role) && !is.null(x$content)) {
        return(list(x))
    }
    if (is.list(x) && length(x) > 0L &&
        all(vapply(x, function(m) {
            is.list(m) && !is.null(m$role) && !is.null(m$content)
        }, logical(1)))) {
        return(x)
    }
    list(list(role = "user", content = as.character(x)))
}

.fanyi_get_glossary <- function(glossary = NULL) {
    if (is.null(glossary)) glossary <- getOption("fanyi.glossary", NULL)
    if (is.null(glossary) || length(glossary) == 0L) return(NULL)

    if (is.data.frame(glossary)) {
        if (all(c("term", "translation") %in% names(glossary))) {
            glossary <- stats::setNames(glossary$translation, glossary$term)
        } else if (ncol(glossary) >= 2L) {
            glossary <- stats::setNames(glossary[[2]], glossary[[1]])
        }
    }
    if (!is.character(glossary) || is.null(names(glossary))) {
        stop("Glossary must be a named character vector or a two-column data frame.",
             call. = FALSE)
    }
    glossary <- glossary[nzchar(names(glossary)) & nzchar(glossary)]
    if (length(glossary) == 0L) return(NULL)
    glossary
}

#' Set or clear the LLM translation glossary
#'
#' @param glossary A named character vector such as `c(gene = "基因")`, or a
#'     two-column data frame. `NULL` clears the glossary.
#' @return Invisibly, the stored glossary.
#' @export
set_translate_glossary <- function(glossary = NULL) {
    if (!is.null(glossary)) glossary <- .fanyi_get_glossary(glossary)
    options(fanyi.glossary = glossary)
    invisible(glossary)
}

.fanyi_glossary_prompt <- function(glossary) {
    lines <- sprintf('- Translate "%s" as "%s".', names(glossary), glossary)
    paste(c("Use this glossary exactly; do not translate these terms otherwise:",
            lines), collapse = "\n")
}

#' General LLM call powered by aisdk
#'
#' `model` may be an aisdk language model object, a `provider:model` ID
#' understood by aisdk, or one of the built-in short names (DeepSeek, Qwen,
#' ChatGLM). The three `*_translate()` functions are thin wrappers around it.
#'
#' @param messages Prompt text or a list of role/content messages.
#' @param model Model object, `provider:model` ID, or built-in short name.
#' @param api_key Explicit key for the built-in sources; takes precedence over
#'   `set_translate_option()` and then the provider's environment variable.
#'   For raw `provider:model` IDs, set the provider's environment variable
#'   instead; passing `api_key` there is an error.
#' @param max_tokens Maximum output tokens.
#' @param glossary Named character vector (or two-column data frame) of terms
#'   that must be translated exactly as given. Falls back to
#'   `getOption("fanyi.glossary")`.
#' @param ... Further arguments passed to [aisdk::generate_text()].
#' @return Generated text.
#' @keywords internal
.fanyi_llm_generate <- function(messages, model, api_key = NULL,
                                max_tokens = NULL, glossary = NULL, ...) {
    messages <- .fanyi_as_messages(messages)
    dots <- list(...)
    system <- dots$system
    dots$system <- NULL

    glossary <- .fanyi_get_glossary(glossary)
    if (!is.null(glossary)) {
        glossary_text <- .fanyi_glossary_prompt(glossary)
        system <- if (is.null(system)) glossary_text else paste(system, glossary_text, sep = "\n\n")
    }
    if (!is.null(system)) dots$system <- system

    info <- .fanyi_llm_spec(model)
    if (is.null(info)) {
        if (.fanyi_valid_key(api_key)) {
            stop(paste0("`api_key` is not supported for raw provider:model IDs; ",
                        "set the provider's environment variable or pass a model object."),
                 call. = FALSE)
        }
        args <- c(list(model = model, prompt = messages, max_tokens = max_tokens), dots)
        return(do.call(generate_text, args)$text)
    }

    spec <- info$spec
    key <- .fanyi_llm_key(info$source, api_key)
    auth <- spec$auth %||% identity
    provider <- create_openai(base_url = spec$base_url, api_key = auth(key))
    model_id <- if (tolower(model) %in% c(info$source, spec$aliases)) {
        spec$default_model
    } else {
        model
    }

    args <- c(list(model = provider$language_model(model_id),
                   prompt = messages,
                   max_tokens = max_tokens %||% spec$max_tokens), dots)
    do.call(generate_text, args)$text
}
