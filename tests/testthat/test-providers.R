test_that("Youdao accepts the package's zh language code", {
    local_mocked_bindings(
        get_translate_appkey = function(source) list(appid = "id", key = "key"),
        .package = "fanyi"
    )
    query <- youdao_translate_query("hi", from = "zh", to = "zh")
    expect_equal(query$from, "zh-CHS")
    expect_equal(query$to, "zh-CHS")
})

test_that("Caiyun extraction returns a character scalar", {
    response <- structure(list(target = list("你好")), class = "caiyun")
    expect_type(get_translate_text(response), "character")
    expect_equal(get_translate_text(response), "你好")
})

test_that("Baidu translates each element with its own request", {
    calls <- 0L
    local_mocked_bindings(
        .baidu_translate = function(x, from = "en", to = "zh") {
            calls <<- calls + 1L
            structure(list(trans_result = list(list(dst = paste0("t-", x)))), class = "baidu")
        },
        .package = "fanyi"
    )
    expect_equal(baidu_translate(c("a", "b")), c("t-a", "t-b"))
    expect_equal(calls, 2L)
})

test_that("empty input does not print a failure message", {
    expect_silent(vectorize_translator(character(0), .fun = function(x, ...) x))
})

test_that("translation errors are retried and warned about", {
    expect_warning(
        expect_equal(.translate("x", .fun = function(x, ...) stop("boom")), ""),
        "boom"
    )
})
