#' Translate Markdown-family documents
#'
#' Supports `.md`, `.qmd` and `.rmd`. Front matter, fenced code blocks,
#' table rows, horizontal rules and indented code are left untouched. Inline
#' code, math, HTML tags, links and URLs are masked before translation and
#' restored afterwards; if a mask does not survive, the original line is kept.
#'
#' @param input Path to the source document.
#' @param output Path to the translated document. Defaults to `<input>-<to><ext>`.
#' @param from Source language code passed to the LLM.
#' @param to Target language code passed to the LLM.
#' @param engine LLM engine passed to [chat_request()].
#' @param glossary named character vector of terms that must be translated
#'   exactly as given.
#' @param ... Further arguments passed to [chat_request()].
#' @return Invisibly, the path to the output file.
#' @export
translate_md <- function(input, output = NULL, from = "en", to = "zh",
                         engine = "dsk", glossary = NULL, ...) {
    input <- path.expand(input)
    if (!file.exists(input)) stop("Input file does not exist: ", input, call. = FALSE)

    ext <- tolower(sub(".*\\.", "", basename(input)))
    if (!ext %in% c("md", "qmd", "rmd")) {
        stop("Supported extensions are .md, .qmd and .rmd", call. = FALSE)
    }
    if (is.null(output)) {
        output <- sub(paste0("\\.", ext, "$"), paste0("-", to, ".", ext), input,
                      ignore.case = TRUE)
    }
    output <- path.expand(output)

    lines <- readLines(input, warn = FALSE)
    protected <- .md_protected_lines(lines)
    translated <- lines

    token_prefix <- paste0("FANYI",
                     paste(sample(c(letters, 0:9), 10, replace = TRUE), collapse = ""),
                     "TOKEN")
    system <- sprintf(paste0(
        "Translate the user's text from %s to %s. ",
        "Return only the translation, with no explanation. ",
        "Keep every %s<number>END placeholder exactly as written; ",
        "do not translate, reorder, or remove placeholders."
    ), from, to, token_prefix)

    for (i in seq_along(lines)) {
        if (protected[[i]]) next
        line_prefix <- .md_line_prefix(lines[[i]])
        body <- substring(lines[[i]], nchar(line_prefix) + 1L)
        if (!nzchar(trimws(body))) next

        masked <- .md_mask_inline(body, token_prefix)
        if (!nzchar(trimws(masked$text))) next

        result <- chat_request(masked$text, model = engine, system = system,
                               glossary = glossary, ...)
        if (length(result) != 1L || is.na(result)) next
        result <- as.character(result)[[1]]
        if (!nzchar(trimws(result))) next

        restored <- .md_unmask_inline(result, masked$tokens, token_prefix)
        if (is.null(restored)) next

        translated[[i]] <- paste0(line_prefix, restored)
    }

    if (length(lines) != length(translated)) {
        stop("Line count changed during translation", call. = FALSE)
    }
    if (any(lines[protected] != translated[protected])) {
        stop("Protected lines changed during translation", call. = FALSE)
    }

    writeLines(translated, output)
    invisible(output)
}

.md_protected_lines <- function(lines) {
    n <- length(lines)
    out <- rep(FALSE, n)
    if (n == 0L) return(out)

    # YAML front matter at the very start
    if (grepl("^---\\s*$", lines[[1]])) {
        search <- 2L:n
        blank <- which(trimws(lines) == "")
        if (length(blank) > 0L) search <- search[search < blank[[1]]]
        end <- search[grepl("^---\\s*$", lines[search])]
        end <- if (length(end) > 0L) end[[1]] else n
        out[seq_len(end)] <- TRUE
    }

    in_fence <- FALSE
    for (i in seq_along(lines)) {
        line <- lines[[i]]
        if (grepl("^\\s*(```|~~~)", line)) {
            out[[i]] <- TRUE
            in_fence <- !in_fence
            next
        }
        if (in_fence) {
            out[[i]] <- TRUE
            next
        }
        if (grepl("^\\s*\\|", line)) out[[i]] <- TRUE
        if (grepl("^    ", line)) out[[i]] <- TRUE
        if (grepl("^\\s*(---+|-{3,}|\\*{3,}|_{3,})\\s*$", line)) out[[i]] <- TRUE
    }
    out
}

.md_line_prefix <- function(line) {
    m <- regmatches(line, regexpr("^\\s*(#{1,6}\\s+|>\\s+|[-+*]\\s+|[0-9]+\\.\\s+)", line))
    if (length(m) == 0L) "" else m
}

.md_mask_inline <- function(text, prefix) {
    tokens <- character()

    mask <- function(pattern) {
        matches <- regmatches(text, gregexpr(pattern, text, perl = TRUE))[[1]]
        for (hit in matches) {
            if (!nzchar(hit)) next
            tokens <<- c(tokens, hit)
            text <<- sub(hit, sprintf("%s%dEND", prefix, length(tokens)),
                         text, fixed = TRUE)
        }
    }

    mask("!\\[[^]]*\\]\\([^)]*\\)")
    mask("\\]\\([^)]*\\)")
    mask("`[^`]*`")
    mask("\\$[^$]*\\$")
    mask("<[^>]+>")

    urls <- regmatches(text, gregexpr("https?://[^\\s)]+", text, perl = TRUE))[[1]]
    for (hit in urls) {
        core <- sub("[.,;:!?]+$", "", hit)
        if (!nzchar(core)) next
        tokens <- c(tokens, core)
        text <- sub(core, sprintf("%s%dEND", prefix, length(tokens)),
                    text, fixed = TRUE)
    }

    list(text = text, tokens = tokens)
}

.md_unmask_inline <- function(text, tokens, prefix) {
    if (length(tokens) == 0L) return(text)
    for (i in seq_along(tokens)) {
        token <- sprintf("%s%dEND", prefix, i)
        if (!grepl(token, text, fixed = TRUE)) return(NULL)
        text <- gsub(token, tokens[[i]], text, fixed = TRUE)
    }
    if (grepl(paste0(prefix, "[0-9]+END"), text)) return(NULL)
    text
}
