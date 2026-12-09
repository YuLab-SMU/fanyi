##' Chat with LLM
##'
##' This function allows users to chat with Large Language Models (LLM) such as DeepSeek, GLM, Qwen.
##' @title chat_request
##' @param x query sentences or prompt
##' @param model an aisdk language model object, a `provider:model` ID, or a
##'     built-in model ID (e.g., 'deepseek-flash', 'glm-4.7-flash', 'qwen3.8-flash');
##'     `NULL` uses the stored `user_model` of the current source, falling back
##'     to 'deepseek-flash'
##' @param api_key API key (optional if set via set_translate_option or an
##'     environment variable understood by aisdk)
##' @param glossary named character vector of terms that must be translated
##'     exactly as given; falls back to `getOption("fanyi.glossary")`
##' @param ... additional parameters passed to aisdk
##' @return response text
##' @author Guangchuang Yu
##' @export
chat_request <- function(x, model = NULL, api_key = NULL, glossary = NULL, ...) {
    if (is.null(model)) {
        info <- .get_translate_appkey(get_translate_source())
        if (!is.null(info) && !is.null(info$user_model)) {
            model <- info$user_model
        } else {
            model <- "deepseek-flash"
        }
    }
    .fanyi_llm_generate(x, model = model, api_key = api_key,
                        glossary = glossary, ...)
}
