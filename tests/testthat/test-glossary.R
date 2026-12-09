test_that("glossary entries are injected into the LLM system prompt", {
    calls <- new.env(parent = emptyenv())
    local_mocked_bindings(
        create_openai = function(...) {
            list(language_model = function(id) structure(list(), class = "LanguageModelV1"))
        },
        generate_text = function(model, prompt, ...) {
            calls$system <- list(...)$system
            structure(list(text = "ok"), class = "GenerateResult")
        },
        .package = "fanyi"
    )
    withr::local_options(list(
        yulab_translate = list(dsk = list(key = "dummy")),
        fanyi.glossary = NULL
    ))

    chat_request("gene", glossary = c(gene = "基因"))
    expect_match(calls$system, 'Translate "gene" as "基因"')

    set_translate_glossary(c(pathway = "通路"))
    chat_request("hi")
    expect_match(calls$system, 'Translate "pathway" as "通路"')

    set_translate_glossary(data.frame(term = "cell", translation = "细胞"))
    chat_request("hi")
    expect_match(calls$system, 'Translate "cell" as "细胞"')
})
