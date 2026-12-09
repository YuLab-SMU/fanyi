.make_docx <- function(path, body = NULL) {
    if (is.null(body)) {
        body <- paste0(
            '<w:p><w:r><w:t>Hello </w:t></w:r><w:r><w:t>world</w:t></w:r></w:p>',
            '<w:p><w:r><w:t>Bye</w:t></w:r></w:p>'
        )
    }
    tmp <- tempfile("fanyi-docx-fixture-")
    dir.create(file.path(tmp, "word"), recursive = TRUE)
    dir.create(file.path(tmp, "_rels"))
    writeLines(
        sprintf('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>%s</w:body></w:document>', body),
        file.path(tmp, "word", "document.xml")
    )
    writeLines('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>',
               file.path(tmp, "[Content_Types].xml"))
    writeLines('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>',
               file.path(tmp, "_rels", ".rels"))
    files <- list.files(tmp, recursive = TRUE, all.files = TRUE, full.names = FALSE)
    withr::with_dir(tmp, utils::zip(path.expand(path), files))
    path
}

.unzip_doc <- function(path) {
    out <- tempfile("fanyi-docx-out-")
    dir.create(out)
    utils::unzip(path, exdir = out)
    xml2::read_xml(file.path(out, "word", "document.xml"))
}

test_that("translate_docx translates body paragraphs and keeps the XML shape", {
    input <- tempfile(fileext = ".docx")
    output <- tempfile(fileext = ".docx")
    .make_docx(input)

    calls <- 0L
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            calls <<- calls + 1L
            if (calls == 1L) "1|你好\n2|世界" else "1|再见"
        },
        .package = "fanyi"
    )

    translate_docx(input, output, from = "en", to = "zh", engine = "dsk")
    new_doc <- .unzip_doc(output)
    orig_doc <- .unzip_doc(input)

    expect_equal(xml2::xml_text(xml2::xml_find_all(new_doc, ".//w:t")),
                 c("你好", "世界", "再见"))
    expect_true(.ooxml_assert_structure(orig_doc, new_doc, xml2::xml_ns(orig_doc), "w:t"))
})

test_that("a segment count mismatch warns and falls back to one run", {
    input <- tempfile(fileext = ".docx")
    output <- tempfile(fileext = ".docx")
    .make_docx(input, body = '<w:p><w:r><w:t>Hello</w:t></w:r><w:r><w:t>world</w:t></w:r></w:p>')

    local_mocked_bindings(
        chat_request = function(x, model, ...) "1|你好",
        .package = "fanyi"
    )

    expect_warning(
        translate_docx(input, output, from = "en", to = "zh", engine = "dsk"),
        "Could not parse translated segments"
    )
    new_doc <- .unzip_doc(output)
    expect_equal(xml2::xml_text(xml2::xml_find_all(new_doc, ".//w:t")),
                 c("Hello", "world"))
})

test_that("relative output paths are written in the caller's directory", {
    work <- tempfile("fanyi-docx-cwd-")
    dir.create(work)
    old <- setwd(work)
    on.exit(setwd(old), add = TRUE)

    .make_docx(file.path(work, "in.docx"))
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            calls <- regmatches(x, gregexpr("[0-9]+\\|", x))[[1]]
            n <- length(calls)
            paste(sprintf("%d|%s", seq_len(n), rep("好", n)), collapse = "\n")
        },
        .package = "fanyi"
    )

    translate_docx("in.docx", "out.docx", from = "en", to = "zh", engine = "dsk")
    expect_true(file.exists(file.path(work, "out.docx")))
})
