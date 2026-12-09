test_that("ydict passes any LLM engine to chat_request", {
    calls <- new.env(parent = emptyenv())
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            calls$prompt <- x
            calls$model <- model
            "**Word**: panda"
        },
        .package = "fanyi"
    )

    out <- capture.output(ydict("panda"))
    expect_match(paste(out, collapse = "\n"), "Word")
    expect_match(calls$prompt, "panda")
    expect_equal(calls$model, "dsk")

    capture.output(ydict("panda", engine = "qwen3.8-flash"))
    expect_equal(calls$model, "qwen3.8-flash")
})

test_that("ydict renders markdown or ANSI output on request", {
    local_mocked_bindings(
        chat_request = function(x, model, ...) {
            "**Word**\npanda\n\n**Pronunciation**: UK /.../\n\n1. 大熊猫"
        },
        .package = "fanyi"
    )

    md <- capture.output(ydict("panda", format = "markdown"))
    expect_match(paste(md, collapse = "\n"), "\\*\\*Word\\*\\*")

    term <- capture.output(ydict("panda", format = "terminal"))
    expect_match(paste(term, collapse = "\n"), "\033\\[1mWord\033\\[0m")
    expect_false(grepl("\\*\\*Word\\*\\*", paste(term, collapse = "\n"), fixed = TRUE))

    auto <- capture.output(ydict("panda"))
    expect_match(paste(auto, collapse = "\n"), "\\*\\*Word\\*\\*")
})

test_that("inline numbered meanings are split into a list", {
    local_mocked_bindings(
        chat_request = function(x, model, ...) "**Meanings**: 1. 大熊猫 2. 小熊猫",
        .package = "fanyi"
    )
    out <- paste(capture.output(ydict("panda", format = "markdown")), collapse = "\n")
    expect_true(grepl("  1\\. 大熊猫", out))
    expect_true(grepl("  2\\. 小熊猫", out))
})
