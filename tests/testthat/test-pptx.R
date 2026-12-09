.make_pptx <- function(path) {
    tmp <- tempfile("fanyi-pptx-fixture-")
    dir.create(file.path(tmp, "ppt", "slides"), recursive = TRUE)
    dir.create(file.path(tmp, "_rels"))
    writeLines(
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:sp><p:txBody><a:p><a:r><a:t>Hello </a:t></a:r><a:r><a:t>world</a:t></a:r></a:p><a:p><a:r><a:t>Bye</a:t></a:r></a:p></p:txBody></p:sp></p:spTree></p:cSld></p:sld>',
        file.path(tmp, "ppt", "slides", "slide1.xml")
    )
    writeLines('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>',
               file.path(tmp, "[Content_Types].xml"))
    writeLines('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>',
               file.path(tmp, "_rels", ".rels"))
    files <- list.files(tmp, recursive = TRUE, all.files = TRUE, full.names = FALSE)
    withr::with_dir(tmp, utils::zip(path.expand(path), files))
    path
}

.unzip_slide <- function(path) {
    out <- tempfile("fanyi-pptx-out-")
    dir.create(out)
    utils::unzip(path, exdir = out)
    xml2::read_xml(file.path(out, "ppt", "slides", "slide1.xml"))
}

test_that("translate_pptx translates slide text and keeps the XML shape", {
    input <- tempfile(fileext = ".pptx")
    output <- tempfile(fileext = ".pptx")
    .make_pptx(input)

    calls <- 0L
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            calls <<- calls + 1L
            if (calls == 1L) "1|你好\n2|世界" else "1|再见"
        },
        .package = "fanyi"
    )

    translate_pptx(input, output, from = "en", to = "zh", engine = "dsk")
    new_doc <- .unzip_slide(output)
    orig_doc <- .unzip_slide(input)

    expect_equal(xml2::xml_text(xml2::xml_find_all(new_doc, ".//a:t")),
                 c("你好", "世界", "再见"))
    expect_true(.ooxml_assert_structure(orig_doc, new_doc, xml2::xml_ns(orig_doc), "a:t"))
})

test_that("a segment count mismatch warns and falls back to one run", {
    input <- tempfile(fileext = ".pptx")
    output <- tempfile(fileext = ".pptx")
    .make_pptx(input)

    local_mocked_bindings(
        chat_request = function(x, model, ...) "1|你好",
        .package = "fanyi"
    )

    expect_warning(
        translate_pptx(input, output, from = "en", to = "zh", engine = "dsk"),
        "Could not parse translated segments"
    )
    new_doc <- .unzip_slide(output)
    expect_equal(xml2::xml_text(xml2::xml_find_all(new_doc, ".//a:t")),
                 c("Hello ", "world", "你好"))
})
