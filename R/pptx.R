#' Translate the slide text of a PowerPoint document
#'
#' The `.pptx` file is unzipped, only the text inside `<a:t>` nodes of
#' `ppt/slides/slideN.xml` is changed, and the document is re-zipped. Notes,
#' charts, SmartArt and master/layout parts are left untouched.
#'
#' @param input Path to the source `.pptx` file.
#' @param output Path to the translated `.pptx` file. Defaults to `<input>-<to>.pptx`.
#' @param from Source language code passed to the LLM.
#' @param to Target language code passed to the LLM.
#' @param engine LLM engine passed to [chat_request()].
#' @param glossary named character vector of terms that must be translated
#'   exactly as given.
#' @param ... Further arguments passed to [chat_request()].
#' @return Invisibly, the path to the output file.
#' @export
translate_pptx <- function(input, output = NULL, from = "en", to = "zh",
                           engine = "dsk", glossary = NULL, ...) {
    input <- path.expand(input)
    if (!file.exists(input)) stop("Input file does not exist: ", input, call. = FALSE)

    if (!grepl("\\.pptx$", input, ignore.case = TRUE)) {
        stop("Input file must have a .pptx extension", call. = FALSE)
    }
    if (is.null(output)) {
        output <- sub("\\.pptx$", paste0("-", to, ".pptx"), input,
                      ignore.case = TRUE)
    }
    output <- path.expand(output)

    tmp <- tempfile("fanyi-pptx-")
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    .ooxml_unzip(input, tmp)

    slide_dir <- file.path(tmp, "ppt", "slides")
    slide_files <- list.files(slide_dir, pattern = "^slide[0-9]+\\.xml$",
                              full.names = TRUE)
    if (length(slide_files) == 0L) {
        stop("Not a valid .pptx: no ppt/slides/slideN.xml found", call. = FALSE)
    }
    slide_files <- slide_files[order(as.integer(sub(".*slide([0-9]+)\\.xml$", "\\1", slide_files)))]

    for (slide in slide_files) {
        doc <- xml2::read_xml(slide)
        orig_doc <- xml2::read_xml(slide)
        ns <- xml2::xml_ns(doc)

        paragraphs <- xml2::xml_find_all(doc, ".//a:p", ns = ns)
        for (para in paragraphs) {
            nodes <- xml2::xml_find_all(para, ".//a:t", ns = ns)
            if (length(nodes) == 0L) next

            text <- xml2::xml_text(nodes)
            if (!any(nzchar(trimws(text)))) next

            segments <- sprintf("%d|%s", seq_along(text), text)
            translated <- .ooxml_translate_segments(segments, length(text),
                                                    from = from, to = to,
                                                    engine = engine, glossary = glossary, ...)
            if (length(translated) != length(text)) {
                warning(paste0("Segment count mismatch in a slide paragraph; ",
                               "falling back to a single run."), call. = FALSE)
                joined <- paste(sub("^\\d+\\|", "", translated), collapse = " ")
                xml2::xml_set_text(nodes[[1]], joined)
                for (i in seq_along(nodes)[-1]) xml2::xml_set_text(nodes[[i]], "")
            } else {
                for (i in seq_along(nodes)) xml2::xml_set_text(nodes[[i]], translated[[i]])
            }
        }

        xml2::write_xml(doc, slide)
        .ooxml_assert_structure(orig_doc, xml2::read_xml(slide), ns, "a:t")
    }

    .ooxml_zip(tmp, output)
    invisible(output)
}
