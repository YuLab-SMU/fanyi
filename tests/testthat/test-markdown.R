.md_fixture <- c(
    "---",
    "title: Test",
    "---",
    "",
    "# Hello world",
    "",
    "This is a **bold** paragraph with `code` and https://example.com.",
    "",
    "- gene",
    "- pathway",
    "",
    "```r",
    "x <- 1",
    "```",
    "",
    "| Term | Meaning |",
    "|---|---|",
    "| cell | unit |"
)

test_that("translate_md preserves markdown structure for md, qmd and rmd", {
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            if (identical(x, "Hello world")) return("你好世界")
            if (grepl("^This is", x)) {
                toks <- regmatches(x, gregexpr("FANYI[A-Za-z0-9]+TOKEN[0-9]+END", x))[[1]]
                return(sprintf("这是一个 **粗体** 段落，包含 %s 和 %s。", toks[[1]], toks[[2]]))
            }
            if (identical(x, "gene")) return("基因")
            if (identical(x, "pathway")) return("通路")
            stop("unexpected prompt: ", x)
        },
        .package = "fanyi"
    )

    for (ext in c("md", "qmd", "rmd")) {
        input <- tempfile(fileext = paste0(".", ext))
        output <- tempfile(fileext = paste0(".", ext))
        writeLines(.md_fixture, input)

        translate_md(input, output, from = "en", to = "zh", engine = "dsk")
        result <- readLines(output, warn = FALSE)

        expect_equal(result[1:3], .md_fixture[1:3])
        expect_equal(result[[5]], "# 你好世界")
        expect_match(result[[7]], "`code`")
        expect_match(result[[7]], "https://example.com")
        expect_equal(result[[9]], "- 基因")
        expect_equal(result[[10]], "- 通路")
        expect_equal(result[12:14], .md_fixture[12:14])
        expect_equal(result[16:18], .md_fixture[16:18])
    }
})

test_that("a lost placeholder keeps the original line", {
    local_mocked_bindings(
        chat_request = function(x, model, ...) "translated without token",
        .package = "fanyi"
    )
    input <- tempfile(fileext = ".md")
    output <- tempfile(fileext = ".md")
    writeLines(c("Use `code` here", "plain"), input)

    translate_md(input, output, from = "en", to = "zh", engine = "dsk")
    result <- readLines(output, warn = FALSE)
    expect_equal(result[[1]], "Use `code` here")
    expect_equal(result[[2]], "translated without token")
})

test_that("an empty translation keeps the original line", {
    local_mocked_bindings(
        chat_request = function(x, model, ...) "",
        .package = "fanyi"
    )
    input <- tempfile(fileext = ".md")
    output <- tempfile(fileext = ".md")
    lines <- c("Hello world", "Another line")
    writeLines(lines, input)

    translate_md(input, output, from = "en", to = "zh", engine = "dsk")
    expect_equal(readLines(output, warn = FALSE), lines)
})
