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
