#' @rdname translate
#' @export
en2cn <- function (x) {
    translate(x, from = 'en', to = 'zh')
}

#' @rdname translate
#' @export
cn2en <- function (x) {
    translate(x, from = 'zh', to = 'en')
}


#' set appid and key of translation engine
#' 
#' This function allows users to use their own appid and key
#' @title set_translate_option
#' @rdname set-translate-option
#' @param appid appid, "bing translate" will not use this input. 
#' @param key app key
#' @param source translation engine; defaults to `dsk` (DeepSeek)
#' @param region this is for bing use only, translation engine location, depends on your Azure service setting
#' @param user_dict user defined dictionary ID, only used for 'source = "youdao"'
#' @param user_model model for the LLM sources (`chatglm`, `qwen`, `dsk`); short
#'     aliases (`default`, `flash`, `turbo`, `plus`, `pro`, `max`, `v53`, `dsk_chat`,
#'     `dsk_code`) map to current model IDs; raw model IDs are passed through.
#' @return No return value, called for side effects
#' @author Guangchuang Yu 
#' @export
# For the possible option of user_model, visit: https://open.bigmodel.cn/dev/api#language
set_translate_option <- function(appid = NULL, key, 
                                 source = "dsk", 
                                 region="southeastasia", 
                                 user_dict=NULL, 
                                 user_model = 'default') {
    source <- standardize_source(source)

    set_translate_source(source)
    set_translate_appkey(appid, key, source, region, user_dict, user_model)
}

#' set source of online translator service
#' 
#' This function allows users to set the default source for `translate()` function
#' @rdname set-translate-source
#' @param source translation engine
#' @return No return value, called for side effects
#' @author Guangchuang Yu 
#' @examples 
#' set_translate_source("dsk")
#' @export
set_translate_source <- function(source) {
    source <- standardize_source(source)
    options(yulab_translate_source = source)
}

##' @importFrom utils modifyList
set_translate_appkey <- function(appid=NULL , key=NULL, source, 
                                 region=NULL, user_dict, user_model = 'default') {

    newkey <- list(appid = appid, key = key)
    if (source == "bing") {
        newkey$region <- region
    }

    if (source == 'youdao') {
        newkey$out_id <- user_dict
    }

    if (source == "chatglm") {
        user_model <- switch(user_model,
            "default" = "glm-4.7-flash",
            "flash"   = "glm-4.7-flash",
            "pro"     = "glm-5.4",
            "v53"     = "glm-5.3-flash",
            user_model
            )
        newkey$user_model <- user_model
    }

    if (source == "qwen") {
       user_model <- switch(user_model,
            "default" = "qwen3.8-flash",
            "turbo" = "qwen3.8-flash",
            "flash" = "qwen3.8-flash",
            "plus"  = "qwen3.7-plus",
            "max"   = "qwen3.8-max",
            user_model
          )
        newkey$user_model <- user_model
    }

    if (source == "dsk") {
       user_model <- switch(user_model,
            "default" = "deepseek-flash",
            "dsk_chat" = "deepseek-flash",
            "dsk_code" = "deepseek-flash",
            "flash"    = "deepseek-flash",
            "pro"      = "deepseek-v4-pro",
            user_model
          )
        newkey$user_model <- user_model
    }

    x <- list()
    x[[source]] <- newkey

    opts <- getOption('yulab_translate', list())
    opts <- modifyList(opts, x)
    
    options(yulab_translate = opts)
}

get_translate_source <- function() {
    getOption('yulab_translate_source', "dsk")
}

get_translate_appkey <- function(source) {
    res <- .get_translate_appkey(source)
    if (is.null(res)) stop("Please set your appid and key via set_translate_option()")
    return(res)
}

.get_translate_appkey <- function(source) {
    if (missing(source)) {
        source <- get_translate_source()
    }
    appkeys <- getOption('yulab_translate', list())
    res <- appkeys[[source]]
    return(res)
}

#' @title fanyi_has_appkey
#' @description test whether there has an appkey setting for the specific source
#' @param source one of the supported translate services
#' @return logical value
#' @export
fanyi_has_appkey <- function(source) {
    appkey <- .get_translate_appkey(source)
    if (is.null(appkey)) return(FALSE)
    return(TRUE)
}

#' Translate query sentences
#' 
#' This function use online translator API (one of Baidu, bing, youdao, volcengine, caiyun, tencent and LLM) to translate query sentences
#'
#' Within one call, repeated non-empty strings in a plain character vector
#' share the first non-empty translation. This also applies to LLMs, which
#' may otherwise produce different translations for the same text.
#' @title translate
#' @rdname translate
#' @param x query sentences
#' @param from source language, i.e., the language to be translated
#' @param to target language, i.e., the language to be translated into
#' @return the translated sentences
#' @examples 
#' library(fanyi)
#' ## set your appid and key once in your R session
#' #
#' # set_translate_option(appid = 'your_appid', key = 'your_key', source = 'which_translation_service')
#' #
#' # translate('hello world', from = 'en', to = 'zh')
#' @author Guangchuang Yu 
#' @importFrom yulab.utils use_perl
#' @export
translate <- function(x, from = 'en', to = 'zh') {
    src <- get_translate_source()
    switch(src,
           baidu      = baidu_translate(x,      from = from, to = to),
           bing       = bing_translate(x,       from = from, to = to),
           youdao     = youdao_translate(x,     from = from, to = to),
           volcengine = volcengine_translate(x, from = from, to = to),
           caiyun     = caiyun_translate(x,     from = from, to = to),  
           tencent    = tencent_translate(x,    from = from, to = to),
           chatglm    = chatglm_translate(x,    from = from, to = to),
           qwen       = qwen_translate(x,       from = from, to = to),
           dsk        = dsk_translate(x,        from = from, to = to),
           stop("Unknown translation source: ", src, call. = FALSE)
        )
}

#' Translate axis label of a ggplot
#' 
#' This function use the `translate()` function to translate axis labels of a ggplot
#' @title translate_ggplot
#' @rdname translate_ggplot
#' @param plot a ggplot object to be translated
#' @param axis one of 'x', 'y' or 'xy' to select axis labels to be translated
#' @param from source language, i.e., the language to be translated
#' @param to target language, i.e., the language to be translated into
#' @return a translated ggplot object
#' @author Guangchuang Yu 
#' @importFrom ggfun get_aes_var
#' @importFrom ggfun get_plot_data
#' @export
translate_ggplot <- function(plot, axis = "xy", from="en", to="zh") {
    axis <- match.arg(axis, c("x", "y", "xy"))
    if (axis != 'xy') {
        var <- get_aes_var(plot$mapping, axis)
        lab <- get_plot_data(plot, var)[[1]]
        tlab <- translate(lab, from=from, to = to)
        if (any(duplicated(tlab))) {
            i <- which(tlab %in% tlab[duplicated(tlab)])
            tlab[i] <- sprintf("%s (%s)", tlab[i], lab[i])
        }
        if (is.factor(lab)) {
            names(tlab) <- lab
            tlab <- factor(tlab, levels = tlab[levels(lab)])
        }
        plot$data[[var]] <- tlab
    } else {
        plot <- translate_ggplot(plot, axis='x', from=from, to=to)
        plot <- translate_ggplot(plot, axis='y', from=from, to=to)
    }

    return(plot)
}


vectorize_translator <- function(x, .fun, from = 'en', to = 'zh') {

    res <- character(length(x))
    reuse <- is.character(x) && !is.object(x) && anyDuplicated(x) > 0L
    if (reuse) {
        key <- match(x, x)
        cache <- character(length(x))
    }

    for (i in seq_along(x)) {
        if (reuse && nzchar(cache[key[i]])) {
            res[i] <- cache[key[i]]
        } else {
            res[i] <- .translate(x[i], .fun = .fun, from = from, to = to)
            # Leave missing inputs and empty results eligible for another attempt.
            if (reuse && !is.na(x[i]) && nzchar(x[i]) && nzchar(res[i])) {
                cache[key[i]] <- res[i]
            }
        }
    }

    if (length(res) > 0L && all(res == "")) {
        message("No valid result found.\nPlease check your network and credentials (appid and key).\n")
    }

    return(res)
}

standardize_source <- function(source) {
    if (source %in% c("volc", "huoshan", "bytedance")) {
        source <- "volcengine"
    }

    if (source == "deepseek") {
        source <- "dsk"
    }

    if (source %in% c("glm", "zhipu")) {
        source <- "chatglm"
    }
    
    source <- match.arg(source, c("baidu", 
                                  "bing", 
                                  "youdao", 
                                  "volcengine", 
                                  "caiyun",
                                  "tencent",
                                  "chatglm", 
                                  "qwen", 
                                  "dsk"))

    return(source)
}


.translate <- function(x, .fun, from = 'en', to = 'zh') {
    last_error <- NULL
    call_fun <- function() {
        last_error <<- NULL
        tryCatch({
            resp <- .fun(x, from = from, to = to)
            get_translate_text(resp)
        }, error = function(e) {
            last_error <<- conditionMessage(e)
            NULL
        })
    }

    res <- call_fun()
    invalid <- is.null(res) || length(res) == 0L || anyNA(res)

    cnt <- 1
    while (invalid && cnt < 5) {
        Sys.sleep(1)
        res <- call_fun()
        invalid <- is.null(res) || length(res) == 0L || anyNA(res)
        cnt <- cnt + 1
    }

    if (!is.null(last_error)) warning(last_error, call. = FALSE)

    if (is.null(res) || length(res) == 0L) {
        res <- ""
    } else if (anyNA(res)) {
        res[is.na(res)] <- ""
    }

    return(res)
}

