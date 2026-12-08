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
