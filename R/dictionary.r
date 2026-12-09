##' check English word in Youdao dictionary
##'
##' @title ydict
##' @param word word to check
##' @param web whether open youdao dict in web browser
##' @param engine dictionary source; defaults to `"dsk"`. `"youdao"` uses the
##'     Youdao translation API; anything else is passed to [chat_request()] as
##'     `model`, so it can be a built-in short name (`dsk`, `qwen`, `chatglm`),
##'     an aisdk `provider:model` ID, or a configured model object
##' @param format output format. `"auto"` uses ANSI-formatted output in an
##'     interactive session and Markdown otherwise; `"terminal"` and
##'     `"markdown"` force one of the two.
##' @return interpretation from the chosen dictionary engine
##' @importFrom rlang as_name
##' @importFrom rlang enquo
##' @export
##' @examples
##' \dontrun{
##' ydict('panda')
##' ydict(tiger) # unquoted word is supported
##' ydict('panda', engine = 'dsk')
##' ydict('panda', engine = 'qwen3.8-flash')
##'
##' # if using a word stored in a variable
##' #
##' x <- 'panda'
##' ydict(!!rlang::sym(x))
##'
##' }
ydict <- function(word, web = FALSE, engine = "dsk",
                  format = c("auto", "terminal", "markdown")) {
    format <- match.arg(format)
    if (identical(format, "auto")) {
        format <- if (interactive()) "terminal" else "markdown"
    }
    word <- rlang::as_name(rlang::enquo(word))

    if (identical(engine, "youdao")) {
        x <- .youdao_translate(word)

        url <- x$mTerminalDict$url
        explain <- yd_format_item("\tExplains: %s", get_translate_text.youdao(x))
        www <- yd_format_item("\tWeb: %s", url)

        y <- sprintf("\n%s\n\n%s\n\n", explain, www)
        .ydict_render(y, format, markup = FALSE)
        if (web && !is.null(url)) {
            utils::browseURL(url)
        }
        invisible(x)
    } else {
        text <- .ydict_llm(word, engine = engine)
        .ydict_render(text, format, markup = TRUE)

        if (web) {
            url <- sprintf("https://dict.youdao.com/result?word=%s&lang=en",
                           utils::URLencode(word, reserved = TRUE))
            utils::browseURL(url)
        }
        invisible(text)
    }
}

.ydict_llm <- function(word, engine) {
    system <- paste0(
        "You are a careful bilingual lexicographer. Return only Markdown in ",
        "Chinese with the exact sections below, no preamble and no extra sections. ",
        "Follow the line breaks exactly; never join numbered items onto one line."
    )
    prompt <- sprintf(paste0(
        "Dictionary entry for the English word '%s'.\n",
        "Use these headings exactly, one blank line between them:\n",
        "**Word**\n",
        "**Pronunciation**: UK /.../; US /.../\n",
        "**Part of speech**\n",
        "**Meanings**: numbered list; put each item on its own line, starting with `1. `, `2. `, etc. Never put two items on one line.\n",
        "Each item: Chinese gloss, then one short English example with Chinese translation.\n",
        "**Word forms**\n",
        "**Synonyms / Antonyms**\n",
        "If a field is uncertain, write \u672a\u63d0\u4f9b. Do not add other sections.\n"
    ), word)

    chat_request(prompt, model = engine, system = system, max_tokens = 1500)
}

.ydict_listify <- function(text) {
    gsub("(?<=[[:space:][:punct:]])([0-9]+\\. )", "\n  \\1", text, perl = TRUE)
}

.ydict_render <- function(text, format, markup = TRUE) {
    if (identical(format, "markdown") || !isTRUE(markup)) {
        cat(.ydict_listify(text), "\n", sep = "")
        return(invisible(text))
    }

    out <- .ydict_listify(text)
    out <- gsub("\\*\\*([^*]+)\\*\\*", "\033[1m\\1\033[0m", out)
    out <- gsub("^([0-9]+\\. )", "  \\1", out)
    cat(out, "\n", sep = "")
    invisible(text)
}

yd_format_item <- function(format, item) {
    if (is.null(item)) {
        res <- ""
    } else {
        res <- sprintf(format, item)
    }
    return(res)
}
