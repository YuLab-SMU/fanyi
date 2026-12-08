test_that("key precedence is explicit, then set_translate_option, then env", {
    withr::local_options(list(yulab_translate = list(dsk = list(key = "old-key"))))
    withr::local_envvar(c(DEEPSEEK_API_KEY = "env-key"))

    expect_equal(.fanyi_llm_key("dsk"), "old-key")
    expect_equal(.fanyi_llm_key("dsk", "arg-key"), "arg-key")

    withr::local_options(list(yulab_translate = list()))
    expect_equal(.fanyi_llm_key("dsk"), "env-key")
})

test_that("built-in models map to aisdk OpenAI-compatible providers", {
    calls <- new.env(parent = emptyenv())
    local_mocked_bindings(
        create_openai = function(base_url, api_key) {
            calls$base_url <- base_url
            calls$api_key <- api_key
            list(language_model = function(id) {
                calls$model_id <- id
                structure(list(), class = "LanguageModelV1")
            })
        },
        generate_text = function(model, prompt, ...) {
            force(model)
            calls$prompt <- prompt
            structure(list(text = "translated"), class = "GenerateResult")
        },
        .package = "fanyi"
    )

    withr::local_options(list(yulab_translate = list(dsk = list(key = "old-key"))))
    expect_equal(chat_request("hello", model = "deepseek-chat"), "translated")
    expect_equal(calls$base_url, "https://api.deepseek.com/v1")
    expect_equal(calls$api_key, "old-key")
    expect_equal(calls$model_id, "deepseek-chat")
    expect_equal(calls$prompt, list(list(role = "user", content = "hello")))

    withr::local_options(list(yulab_translate = list(chatglm = list(key = "id.secret"))))
    chat_request("hi", model = "glm-4")
    expect_equal(calls$base_url, "https://open.bigmodel.cn/api/paas/v4")
    expect_equal(calls$model_id, "glm-4")
    expect_length(strsplit(calls$api_key, "[.]")[[1]], 3L)
})

test_that("arbitrary aisdk model IDs pass through untouched", {
    seen <- new.env(parent = emptyenv())
    local_mocked_bindings(
        generate_text = function(model, prompt, ...) {
            seen$model <- model
            structure(list(text = "ok"), class = "GenerateResult")
        },
        .package = "fanyi"
    )
    expect_equal(chat_request("hi", model = "openai:gpt-4o-mini"), "ok")
    expect_equal(seen$model, "openai:gpt-4o-mini")
})

test_that("language codes cover common aliases and fall back to the input", {
    expect_equal(.lang_map("th"), "Thai")
    expect_equal(.lang_map("fra"), "French")
    expect_equal(.lang_map("kor"), "Korean")
    expect_equal(.lang_map("ja"), "Japanese")
    expect_equal(.lang_map("zz"), "zz")
})

test_that("model aliases map to current model IDs and are actually stored", {
    withr::local_options(list(yulab_translate = list()))
    set_translate_option(key = "dummy", source = "dsk", user_model = "pro")
    expect_equal(getOption("yulab_translate")$dsk$user_model, "deepseek-v4-pro")

    set_translate_option(key = "id.secret", source = "chatglm", user_model = "glm-5.4")
    expect_equal(getOption("yulab_translate")$chatglm$user_model, "glm-5.4")

    set_translate_option(key = "dummy", source = "qwen", user_model = "plus")
    expect_equal(getOption("yulab_translate")$qwen$user_model, "qwen3.7-plus")
})

test_that("translate wrappers still return plain text", {
    local_mocked_bindings(
        generate_text = function(model, prompt, ...) {
            structure(list(text = "你好"), class = "GenerateResult")
        },
        .package = "fanyi"
    )
    withr::local_options(list(yulab_translate = list()))
    withr::local_envvar(c(DASHSCOPE_API_KEY = "env-key"))
    expect_equal(qwen_translate("hello"), "你好")
})
