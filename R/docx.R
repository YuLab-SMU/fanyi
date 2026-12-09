#' Translate the body paragraphs of a Word document
#'
#' The `.docx` file is unzipped, only the text inside `<w:t>` nodes of
#' `word/document.xml` is changed, and the document is re-zipped. Paragraphs
#' are translated as a whole, but the text is split back into the original
#' runs so inline formatting is preserved.
#'
#' @param input Path to the source `.docx` file.
#' @param output Path to the translated `.docx` file. Defaults to `<input>-<to>.docx`.
#' @param from Source language code passed to the LLM.
#' @param to Target language code passed to the LLM.
#' @param engine LLM engine passed to [chat_request()].
#' @param glossary named character vector of terms that must be translated
#'   exactly as given.
#' @param ... Further arguments passed to [chat_request()].
#' @return Invisibly, the path to the output file.
#' @export
translate_docx <- function(input, output = NULL, from = "en", to = "zh",
                           engine = "dsk", glossary = NULL, ...) {
    input <- path.expand(input)
    if (!file.exists(input)) stop("Input file does not exist: ", input, call. = FALSE)

    if (!grepl("\\.docx$", input, ignore.case = TRUE)) {
        stop("Input file must have a .docx extension", call. = FALSE)
    }
    if (is.null(output)) {
        output <- sub("\\.docx$", paste0("-", to, ".docx"), input,
                      ignore.case = TRUE)
    }
    output <- path.expand(output)

    tmp <- tempfile("fanyi-docx-")
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    .ooxml_unzip(input, tmp)

    doc_path <- file.path(tmp, "word", "document.xml")
    if (!file.exists(doc_path)) stop("Not a valid .docx: missing word/document.xml", call. = FALSE)

    doc <- xml2::read_xml(doc_path)
    orig_doc <- xml2::read_xml(doc_path)
    ns <- xml2::xml_ns(doc)

    paragraphs <- xml2::xml_find_all(doc, ".//w:body//w:p[not(ancestor::w:p)]", ns = ns)
    for (para in paragraphs) {
        nodes <- xml2::xml_find_all(para, ".//w:t", ns = ns)
        nodes <- nodes[vapply(nodes, function(n) {
            length(xml2::xml_find_all(n, "ancestor::w:p", ns = ns)) == 1L
        }, logical(1))]
        if (length(nodes) == 0L) next

        text <- xml2::xml_text(nodes)
        if (!any(nzchar(trimws(text)))) next

        segments <- sprintf("%d|%s", seq_along(text), text)
        translated <- .ooxml_translate_segments(segments, length(text),
                                               from = from, to = to,
                                               engine = engine, glossary = glossary, ...)
        if (length(translated) != length(text)) {
            warning(paste0("Segment count mismatch for a paragraph; ",
                           "falling back to a single run."), call. = FALSE)
            joined <- paste(sub("^\\d+\\|", "", translated), collapse = " ")
            xml2::xml_set_text(nodes[[1]], joined)
            for (i in seq_along(nodes)[-1]) xml2::xml_set_text(nodes[[i]], "")
        } else {
            for (i in seq_along(nodes)) xml2::xml_set_text(nodes[[i]], translated[[i]])
        }
    }

    xml2::write_xml(doc, doc_path)

    new_doc <- xml2::read_xml(doc_path)
    .ooxml_assert_structure(orig_doc, new_doc, ns, "w:t")

    .ooxml_zip(tmp, output)
    invisible(output)
}
