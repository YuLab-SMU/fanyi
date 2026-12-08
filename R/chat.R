##' Chat with LLM
##'
##' This function allows users to chat with Large Language Models (LLM) such as DeepSeek, GLM, Qwen.
##' @title chat_request
##' @param x query sentences or prompt
##' @param model an aisdk language model object, a `provider:model` ID, or a
##'     built-in short name (e.g., 'deepseek-chat', 'glm-4', 'qwen-turbo')
##' @param api_key API key (optional if set via set_translate_option or an
##'     environment variable understood by aisdk)
##' @param ... additional parameters passed to aisdk
##' @return response text
##' @author Guangchuang Yu
##' @export
chat_request <- function(x, model = 'deepseek-chat', api_key = NULL, ...) {
    .fanyi_llm_generate(x, model = model, api_key = api_key, ...)
}
