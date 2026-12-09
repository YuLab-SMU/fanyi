.ooxml_translate_segments <- function(segments, n, from, to, engine, ...) {
    system <- paste0(
        "You are a translator. Return only numbered translation segments, ",
        "one per line, in the exact form `N|translated text`. ",
        "Keep the same number of lines and the same order. ",
        "Preserve leading and trailing spaces inside each segment exactly. ",
        "Do not merge, split, reorder, renumber, or add commentary."
    )
    prompt <- sprintf(paste0(
        "Translate the following paragraph from %s to %s.\n",
        "It is split into %d numbered segments by inline formatting.\n",
        "Return exactly %d lines, each as `N|translated text`.\n\n",
        "%s"
    ), from, to, n, n, paste(segments, collapse = "\n"))

    result <- NULL
    for (attempt in 1:2) {
        result <- chat_request(prompt, model = engine, system = system, ...)
        parsed <- .ooxml_parse_segments(result, n)
        if (!is.null(parsed)) return(parsed)
    }
    strsplit(result, "\n", fixed = TRUE)[[1]]
}

.ooxml_parse_segments <- function(text, n) {
    text <- gsub("^```[A-Za-z]*\r?\n?", "", text)
    text <- gsub("\r?\n?```$", "", text)
    lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
    lines <- gsub("\r$", "", lines)
    lines <- lines[nzchar(trimws(lines))]
    if (length(lines) != n) return(NULL)

    idx <- sub("^([0-9]+)\\|.*$", "\\1", lines)
    values <- sub("^[0-9]+\\|", "", lines)
    if (!identical(as.integer(idx), seq_len(n))) return(NULL)
    values
}

.ooxml_assert_structure <- function(orig, new, ns, tag) {
    xpath <- sprintf(".//%s", tag)
    orig_nodes <- xml2::xml_find_all(orig, xpath, ns = ns)
    new_nodes <- xml2::xml_find_all(new, xpath, ns = ns)
    if (length(orig_nodes) != length(new_nodes)) {
        stop("OOXML structure changed: number of text nodes differs", call. = FALSE)
    }

    for (node in orig_nodes) xml2::xml_set_text(node, "fanyi")
    for (node in new_nodes) xml2::xml_set_text(node, "fanyi")

    normalize <- function(x) {
        x <- gsub("^<\\?xml[^>]*\\?>\\s*", "", as.character(x))
        trimws(x)
    }
    if (!identical(normalize(orig), normalize(new))) {
        stop("OOXML structure changed outside of text nodes", call. = FALSE)
    }
    invisible(TRUE)
}

.ooxml_zip <- function(tmp, output) {
    files <- list.files(tmp, recursive = TRUE, all.files = TRUE, full.names = FALSE)
    rel_files <- files[!grepl("/$", files)]
    old_wd <- setwd(tmp)
    on.exit(setwd(old_wd), add = TRUE, after = FALSE)
    unlink(output)
    utils::zip(output, rel_files)
    invisible(output)
}

.ooxml_unzip <- function(input, tmp) {
    names <- utils::unzip(input, list = TRUE)$Name
    unsafe <- grepl("(^|/)\\.\\.(/|$)|^/|^[A-Za-z]:", names)
    if (any(unsafe)) {
        stop("OOXML archive contains unsafe file paths", call. = FALSE)
    }
    utils::unzip(input, exdir = tmp)
    invisible(TRUE)
}
