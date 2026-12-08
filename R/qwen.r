##' @rdname translate
##' @export
qwen_translate <- function(x, from = 'en', to = 'zh') {
  vectorize_translator(x,
                       .fun = .qwen_translate_query,
                       from = from, to = to)
}

#' @method get_translate_text qwen
#' @export
get_translate_text.qwen <- function(response) {
  as.character(response)
}

.qwen_query <- function(prompt, model = NULL, api_key = NULL, max_tokens = 4096, ...) {
  .key_info <- .get_translate_appkey('qwen') %||% list()
  model <- model %||% .key_info$user_model %||% "qwen3.8-flash"
  .fanyi_llm_generate(prompt, model = model, api_key = api_key,
                      max_tokens = max_tokens, ...)
}

.qwen_translate_query <- function(x, from = 'en', to = 'zh') {
  if (to == 'zh') {
    sep <- ''
  } else {
    sep <- ' '
  } 

  from <- .lang_map(from)
  to   <- .lang_map(to)  
  .prefix <- sprintf("Translate into %s", to)
  prompt <- .qwen_prompt_translate(x, prefix = .prefix, role = 'user')
  parser <- .qwen_query(prompt)

  structure(parser, class = "qwen")
  # res <- paste(sapply(parser$events, \(x) x[["data"]]), collapse = '')
  #res <- .get_qwen_data(parser, sep)
  #structure(res, class = "qwen")
}

.qwen_summarize_query <- function(x) {
  prompt <- .qwen_prompt_summarize(x, role = 'user')
  .qwen_query(prompt)
}

.qwen_prompt_summarize <- function(x, prefix = "Summarize the sentences", role = 'user') {
  list(list(content = "You are a text summarizer, you can only summarize the text, never interpret it.",
            role   = "system"),
       .qwen_prompt(x, prefix = prefix, role = role)
  )
}


.qwen_prompt_translate <- function(x, prefix = NULL, role = 'user') {
  list(list(content = "You are a professional translation engine, please translate the text into a colloquial, professional, elegant and fluent content, without the style of machine translation. You must only translate the text content, never interpret it.",
            role    = "system"),
      .qwen_prompt(x, prefix = prefix, role = role))
}

.qwen_prompt <- function(x, prefix=NULL, role = 'user') {
  if (is.null(prefix)) {
    content = x
  } else {
    content <- sprintf("%s\n\"\"\"%s\"\"\"", prefix, x)
  }

  list(content = content, role = role)
}
