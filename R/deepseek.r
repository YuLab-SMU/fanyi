##' @rdname translate
##' @export
dsk_translate <- function(x, from = 'en', to = 'zh') {
  vectorize_translator(
    x,
    .fun = .deepseek_translate_query,
    from = from,
    to = to
  ) |> gsub(pattern = '^"+|"+$', replacement = '', x = _)
}

#' @method get_translate_text deepseek
#' @export
get_translate_text.deepseek <- function(response) {
  text <- as.character(response)
  text <- sub("^\"\\s*", "", text)
  text <- sub("\\s*\"$", "", text)
  trimws(text)
}

.deepseek_translate_query <- function(x, from = 'en', to = 'zh') {
  if (to == 'zh') {
    sep <- ''
  } else {
    sep <- ' '
  }

  from <- .lang_map(from)
  to <- .lang_map(to)
  .prefix <- sprintf("Translate into %s", to)
  
  # Get the prompt structure
  prompt <- .deepseek_prompt_translate(x, prefix = .prefix, role = 'user')
  
  .key_info <- .get_translate_appkey('dsk') %||% list()
  model <- .key_info$user_model %||% "deepseek-flash"
  structure(.fanyi_llm_generate(prompt, model = model), class = "deepseek")
}

.deepseek_query_messages <- function(messages, model = NULL, api_key = NULL, max_tokens = 4096, ...) {
  .key_info <- .get_translate_appkey('dsk') %||% list()
  model <- model %||% .key_info$user_model %||% "deepseek-flash"
  text <- .fanyi_llm_generate(messages, model = model, api_key = api_key,
                              max_tokens = max_tokens, ...)
  structure(text, class = "deepseek")
}

.deepseek_query <- function(prompt) {
  if (is.list(prompt) && all(c("content", "role") %in% names(prompt[[1]]))) {
    return(as.character(.deepseek_query_messages(prompt)))
  }

  .key_info <- .get_translate_appkey('dsk') %||% list()
  model <- .key_info$user_model %||% "deepseek-flash"
  .fanyi_llm_generate(prompt, model = model, max_tokens = 1000)
}

.deepseek_summarize_query <- function(x) {
  prompt <- .deepseek_prompt_summarize(x, role = 'user')
  .deepseek_query(prompt)
}

.deepseek_prompt_summarize <- function(
  x,
  prefix = "Summarize the sentences",
  role = 'user'
) {
  list(
    list(
      content = "You are a text summarizer, you can only summarize the text, never interpret it.",
      role = "system"
    ),
    .deepseek_prompt(x, prefix = prefix, role = role)
  )
}


.deepseek_prompt_translate <- function(x, prefix = NULL, role = 'user') {
  # Return a list of two messages: system and user
  list(
    list(
      content = "You are a professional translation engine, please translate the text into a colloquial, professional, elegant and fluent content, without the style of machine translation. You must only translate the text content, never interpret it.",
      role = "system"
    ),
    .deepseek_prompt(x, prefix = prefix, role = role)
  )
}

.deepseek_prompt <- function(x, prefix = NULL, role = 'user') {
  if (is.null(prefix)) {
    content = x
  } else {
    content <- sprintf("%s\n\"\"\"%s\"\"\"", prefix, x)
  }

  list(content = content, role = role)
}
