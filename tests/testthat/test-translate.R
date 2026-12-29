test_that("a failed gene search returns an empty string", {
    local_mocked_bindings(
        entrez_search = function(...) NULL,
        .package = "fanyi"
    )
    expect_equal(.search_gene("not-a-gene"), "")
})

test_that("the default translation source is DeepSeek", {
    withr::local_options(list(yulab_translate_source = NULL))
    expect_equal(get_translate_source(), "dsk")
})

test_that("NA translation results are retried", {
    calls <- 0L
    local_mocked_bindings(
        get_translate_text = function(response) {
            calls <<- calls + 1L
            if (calls == 1L) NA_character_ else "ok"
        },
        .package = "fanyi"
    )
    expect_equal(.translate("hello", .fun = function(x, ...) x), "ok")
    expect_equal(calls, 2L)
})

test_that("persistent NA becomes an empty string, not a missing ggplot level", {
    local_mocked_bindings(
        get_translate_text = function(response) response$text,
        translate = function(x, ...) {
            vapply(as.character(x), function(one) {
                .translate(one, .fun = function(x, ...) {
                    list(text = if (identical(x, "b")) NA_character_ else paste0("译-", x))
                })
            }, character(1))
        },
        .package = "fanyi"
    )

    df <- data.frame(gene = factor(c("a", "b", "c")))
    p <- ggplot2::ggplot(df, ggplot2::aes(x = gene)) + ggplot2::geom_bar()
    p2 <- translate_ggplot(p, axis = "x")

    expect_false(anyNA(levels(p2$data$gene)))
    expect_equal(length(levels(p2$data$gene)), 3L)
})

test_that("successful translations are reused only within one call", {
    requests <- character()
    mock <- function(x, from, to) {
        requests <<- c(requests, unname(x))
        structure(paste(from, to, x), class = "qwen")
    }
    x <- c(first = "a", second = "b", third = "a")
    expect_identical(vectorize_translator(x, mock), c("en zh a", "en zh b", "en zh a"))
    expect_identical(requests, c("a", "b"))
    expect_identical(vectorize_translator("a", mock, to = "fr"), "en fr a")
    expect_identical(requests, c("a", "b", "a"))
})

test_that("an empty result allows a later occurrence to succeed", {
    calls <- 0L
    mock <- function(x, ...) {
        calls <<- calls + 1L
        structure(if (calls == 1L) "" else "ok", class = "qwen")
    }
    expect_identical(vectorize_translator(rep("a", 3), mock), c("", "ok", "ok"))
    expect_identical(calls, 2L)
})

test_that("missing and empty inputs still reach the provider", {
    calls <- 0L
    mock <- function(x, ...) {
        calls <<- calls + 1L
        structure(as.character(calls), class = "qwen")
    }
    x <- rep(c(NA_character_, "", "text"), 2)
    expect_identical(vectorize_translator(x, mock), c("1", "2", "3", "4", "5", "3"))
})
