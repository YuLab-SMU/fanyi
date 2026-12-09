.hmac <- (\(x, y, z) digest::hmac(object    = x,
                                  key       = y,
                                  algo      = "sha256",
                                  serialize = FALSE,
                                  raw       = z))

.lang_map <- function(lang_name){
  lang_list <- list(
    "en"  = "English", "eng" = "English",
    "zh"  = "Chinese", "cn"  = "Chinese", "chi" = "Chinese", "zh-cn" = "Chinese",
    "zh-tw" = "Traditional Chinese", "zh-cht" = "Traditional Chinese", "zh-hant" = "Traditional Chinese",
    "jp"  = "Japanese", "ja" = "Japanese", "jpn" = "Japanese",
    "kr"  = "Korean", "ko" = "Korean", "kor" = "Korean",
    "ru"  = "Russian", "rus" = "Russian",
    "fr"  = "French", "fra" = "French", "fre" = "French",
    "pt"  = "Portuguese", "por" = "Portuguese",
    "es"  = "Spanish", "spa" = "Spanish",
    "de"  = "German", "ger" = "German", "deu" = "German",
    "it"  = "Italian", "ita" = "Italian",
    "th"  = "Thai", "tha" = "Thai",
    "ar"  = "Arabic", "ara" = "Arabic",
    "nl"  = "Dutch", "dut" = "Dutch", "nld" = "Dutch",
    "pl"  = "Polish", "pol" = "Polish",
    "tr"  = "Turkish", "tur" = "Turkish",
    "vi"  = "Vietnamese", "vie" = "Vietnamese",
    "id"  = "Indonesian", "ind" = "Indonesian",
    "ms"  = "Malay", "mal" = "Malay",
    "hi"  = "Hindi", "hin" = "Hindi",
    "he"  = "Hebrew", "heb" = "Hebrew",
    "el"  = "Greek", "gre" = "Greek", "ell" = "Greek",
    "sv"  = "Swedish", "swe" = "Swedish",
    "da"  = "Danish", "dan" = "Danish",
    "fi"  = "Finnish", "fin" = "Finnish",
    "no"  = "Norwegian", "nor" = "Norwegian",
    "cs"  = "Czech", "ces" = "Czech",
    "ro"  = "Romanian", "ron" = "Romanian",
    "uk"  = "Ukrainian", "ukr" = "Ukrainian",
    "fil" = "Filipino"
  )
  lang_list[[lang_name]] %||% lang_name
}                                 
