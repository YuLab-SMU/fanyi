# `fanyi`: Translate Text and Documents with Online Services and LLMs


<!-- README.md is generated from README.qmd. Please edit that file -->

[![](https://www.r-pkg.org/badges/version/fanyi?color=green)](https://cran.r-project.org/package=fanyi)
[![](https://cranlogs.r-pkg.org/badges/grand-total/fanyi?color=green)](https://cran.r-project.org/package=fanyi)
[![](https://cranlogs.r-pkg.org/badges/last-month/fanyi?color=green)](https://cran.r-project.org/package=fanyi)
[![](https://cranlogs.r-pkg.org/badges/last-week/fanyi?color=green)](https://cran.r-project.org/package=fanyi)

Translate words, sentences and documents through online translation
services and large language models (LLMs). Includes a general LLM chat
interface, a dictionary helper, format-preserving translation for Word,
PowerPoint and Markdown-family documents, ggplot axis-label translation,
and helpers for querying gene information. The package is not affiliated
with any online translator; users are responsible for API costs,
especially beyond free quotas.

## :sparkles: Features

- Translate words and sentences with online services or LLMs (DeepSeek
  by default; also Qwen, ChatGLM, and any aisdk provider).
- Chat with any LLM through `chat_request()` using a model ID, a
  `provider:model` ID, or a configured model object.
- Generate dictionary entries with `ydict()` using any LLM, or query
  Youdao.
- Translate Word, PowerPoint and Markdown-family documents while
  preserving structure: `translate_docx()`, `translate_pptx()`,
  `translate_md()`.
- Keep terminology consistent with a glossary via
  `set_translate_glossary()` or the `glossary` argument of LLM and
  document translators.
- Translate ggplot axis labels with `translate_ggplot()`; translate
  in-plot labels with `translate()` before mapping them to a layer.
- Query gene information with `gene_summary()`, `search_gene()`,
  `symbol2entrez()` and `name2sci()`.

**Glossary caveat:** the glossary is a strong prompt constraint for
LLM-backed translation, not a hard guarantee. Long documents or large
glossaries can still produce inconsistent terms; keep the glossary
focused and review the translated output. Classic (non-LLM) translation
engines do not use the glossary.

To cite fanyi in publications use:

- D Wang, G Chen, L Li, S Wen, Z Xie, X Luo, L Zhan, S Xu, J Li, R Wang,
  Q Wang<sup>\*</sup>, **G Yu**<sup>\*</sup>. [Reducing language
  barriers, promoting information absorption, and communication using
  *fanyi*](https://journals.lww.com/cmj/fulltext/2024/08200/reducing_language_barriers,_promoting_information.7.aspx).
  ***Chinese Medical Journal***. 2024, 137(16):1950-1956. [doi:
  10.1097/CM9.0000000000003242](https://doi.org/10.1097/CM9.0000000000003242).

## :writing_hand: Authors

Guangchuang YU

School of Basic Medical Sciences, Southern Medical University

<https://yulab-smu.top>

## :arrow_double_down: Installation

Get the released version from CRAN:

``` r
install.packages("fanyi")
```

Or the development version from github:

``` r
## install.packages("yulab.utils")
yulab.utils::install_zip_gh("YuLab-SMU/fanyi")
```

## :beginner: Usage

### Choosing a source

The default source is `dsk` (DeepSeek). Use `set_translate_source()` to
change the default translator used by `translate()`, or call a specific
function such as `baidu_translate()` or `dsk_translate()`. Source
aliases are accepted: `deepseek` → `dsk`, and `volc` / `huoshan` /
`bytedance` → `volcengine`.

| `source` | Type | Credentials | Where to get them |
|----|----|----|----|
| `baidu` | translation API | `appid` + `key` | <https://fanyi-api.baidu.com/manage/developer> |
| `bing` | Azure Translator | `key` + `region` | <https://portal.azure.com/> |
| `youdao` | 有道智云 | `appid` + `key` | <https://ai.youdao.com/> |
| `volcengine` | 火山机器翻译 | `appid` + `key` | <https://www.volcengine.com/> |
| `caiyun` | 彩云小译 | `key` (token) | <https://platform.caiyunapp.com/login> |
| `tencent` | 腾讯机器翻译 | `appid` (SecretId) + `key` (SecretKey) | <https://console.cloud.tencent.com/tmt> |
| `chatglm` | LLM | `key` | <https://open.bigmodel.cn/usercenter/apikeys> |
| `dsk` | LLM | `key` | <https://platform.deepseek.com/api_keys> |
| `qwen` | LLM | `key` | <https://dashscope.console.aliyun.com/> |

### Configuring credentials

Set the credentials once per session:

``` r
set_translate_option(source = "<source>", appid = "<appid>", key = "<key>")
```

Provider-specific notes:

- **baidu**: enable `通用文本翻译API` on the developer console.
- **bing**: `region` comes from your Azure resource; the free tier
  requires a visa/master card at signup (no charge below 2M
  characters/month).
- **youdao**: use the `应用ID` as `appid` and `应用秘钥` as `key`;
  optionally pass a `user_dict` ID from a `术语表` for domain terms.
- **volcengine**: use a sub-account with `TranslateFullAccess` and
  `I18nTranslateFullAccess` granted; its AK/SK go to `appid`/`key`.
- **caiyun**: `from` accepts `zh`/`en`/`ja`/`auto` (default `auto`),
  `to` accepts `en`/`ja`/`zh`.
- **tencent**: use a sub-account with `QcloudTMTFullAccess`; SecretId →
  `appid`, SecretKey → `key`.
- **chatglm / dsk / qwen**: only `key` is needed; see model aliases
  below.

### Model aliases for LLM sources

`user_model` in `set_translate_option()` accepts these short aliases;
raw model IDs are also passed through unchanged.

| source    | alias                                      | model ID          |
|-----------|--------------------------------------------|-------------------|
| `dsk`     | `default`, `flash`, `dsk_chat`, `dsk_code` | `deepseek-flash`  |
| `dsk`     | `pro`                                      | `deepseek-v4-pro` |
| `qwen`    | `default`, `flash`, `turbo`                | `qwen3.8-flash`   |
| `qwen`    | `plus`                                     | `qwen3.7-plus`    |
| `qwen`    | `max`                                      | `qwen3.8-max`     |
| `chatglm` | `default`, `flash`                         | `glm-4.7-flash`   |
| `chatglm` | `v53`                                      | `glm-5.3-flash`   |
| `chatglm` | `pro`                                      | `glm-5.4`         |

The retired `deepseek-chat` / `deepseek-coder` and GLM-4 series are no
longer current; update old configurations.

### LLM chat with aisdk

`chat_request()` is the general LLM entry point. It accepts an aisdk
language model object, a `provider:model` ID (e.g.,
`openai:gpt-4o-mini`), or a model ID from the table above;
`dsk_translate()`, `qwen_translate()` and `chatglm_translate()` are thin
wrappers around it.

Key resolution order for the built-in sources: explicit `api_key`
argument → `set_translate_option()` → environment variable
(`DEEPSEEK_API_KEY`, `DASHSCOPE_API_KEY`, `ZHIPU_API_KEY`; ChatGLM
expects the `id.secret` form and signs the JWT locally). For a raw
`provider:model` ID, set the provider’s environment variable or pass a
configured model object.

### Helper functions

- `gene_summary()` retrieves gene information from NCBI.
- `search_gene()` / `symbol2entrez()` map gene symbols to Entrez IDs.
- `name2sci()` maps common species names to scientific names.
- `fanyi_has_appkey()` checks whether a source has been configured.
- `translate_ggplot()` translates axis labels of a ggplot graph (example
  below).
- `translate_docx()` / `translate_pptx()` translate Word / PowerPoint
  text while preserving the document structure.
- `translate_md()` translates `.md` / `.qmd` / `.rmd` prose while
  keeping code, front matter, tables and inline markup intact.
- `ydict()` asks any LLM supported by `chat_request()` to generate a
  dictionary entry (default `engine = "dsk"`; also `"qwen3.8-flash"`
  etc.), or uses Youdao with `engine = "youdao"`.

## :ideograph_advantage: Examples

Language codes for the LLM sources are listed in `.lang_map()`
(e.g. `en`, `zh`, `ja`/`jp`, `fr`/`fra`, `ko`/`kr`/`kor`, `th`,
`ar`/`ara`, and many more); unknown codes are passed through as written.
The text examples below use `th`, `fra`, `kor` and `ara` with the
default LLM source; non-LLM engines use each provider’s own language
codes.

These examples additionally require `DOSE`, `enrichplot`,
`clusterProfiler`, `org.Hs.eg.db` and `aplot`; they are not hard
dependencies of fanyi.

### Text translation

``` r
library(fanyi)

##
## run `set_translate_option()` to setup
##

text <- '我都不知道做人该怎么办，总之报纸写啥就信啥，电视演啥我就看啥。'
```

``` r
translate(text, from='zh', to='en')
```

> I honestly don’t know how one is supposed to live life—put simply, I
> believe whatever the newspapers print and watch whatever the
> television puts on.

``` r
translate(text, from='zh', to='th')
```

> ฉันไม่รู้เลยว่าควรใช้ชีวิตแบบไหนดี เอาเป็นว่า หนังสือพิมพ์เขียนอะไรก็เชื่อไปหมด
> โทรทัศน์ฉายอะไรก็ดูไปหมด

``` r
translate(text, from='zh', to='jp')
```

> 私はもう、人としてどう振る舞えばいいのか分からない。とにかく、新聞に書いてあることなら何でも信じるし、テレビでやっていることなら何でも見る。

``` r
translate(text, from='zh', to='fra')
```

> Je ne sais même plus comment me conduire dans la vie ; en somme, je
> crois tout ce que les journaux racontent et je regarde tout ce que la
> télévision diffuse.

### ggplot2 graphics

`translate_ggplot(plot, axis = "xy")` translates **axis labels only**
(`axis` can be `"x"`, `"y"` or `"xy"`); duplicate translations get the
original label appended in parentheses, and factor levels are preserved.
Text drawn inside the plot (e.g. a `geom_text()` label) is not an axis
label — translate those strings with `translate()` first and map the
translated vector to the layer:

``` r
library(ggplot2)
df <- data.frame(x = c(1, 2), y = c(3, 5),
                 label = c("apple", "banana"))
df$label_zh <- translate(df$label, from = "en", to = "zh")

p <- ggplot(df, aes(x, y)) +
  geom_point() +
  geom_text(aes(label = label_zh))
p
```

``` r
library(DOSE)
library(enrichplot)
data(geneList)
de <- names(geneList)[1:200]
x <- enrichDO(de)
```

    HDO.sqlite is outdated. Call `set_auto_update(TRUE)` to update.

``` r
p <- dotplot(x)
p2 <- translate_ggplot(p, axis='y')
p3 <- translate_ggplot(p, axis='y', to='kor')
p4 <- translate_ggplot(p, axis='y', to='ara')
aplot::plot_list(English = p, Chinese = p2, 
                Korean = p3, Arabic = p4, ncol=2)
```

![](README_files/figure-commonmark/ggplot-fanyi-1.png)

### Gene information helpers

> **Output of `ydict("cell", engine = "dsk")`**
>
> **Word** cell
>
> **Pronunciation**: UK /sel/; US /sel/
>
> **Part of speech** 名词（noun）
>
> **Meanings**
>
> 1.  生物细胞；The human body contains billions of cells.
>     人体包含数十亿个细胞。
>
> 2.  牢房；The prisoner was locked in a cell. 囚犯被锁在牢房里。
>
> 3.  小房间（尤指修道院或监狱中的单人房）；The monk returned to his
>     cell. 修士回到他的小房间。
>
> 4.  电池；This cell provides power for the device.
>     这个电池为设备供电。
>
> 5.  秘密组织的小组；The police arrested a terrorist cell.
>     警方逮捕了一个恐怖组织小组。
>
> 6.  表格中的单元格；Enter the total in the last cell.
>     在最后一个单元格中输入总数。
>
> **Word forms** 复数：cells
>
> **Synonyms / Antonyms** 近义词：room, chamber,
> cubicle（小房间）；unit（生物或组织单位）；battery（电池，视语境）；反义词：未提供

``` r
symbol <- c("CCR7", "CD3E")
gene <- clusterProfiler::bitr(symbol, 
            fromType = 'SYMBOL', 
            toType = 'ENTREZID', 
            OrgDb = 'org.Hs.eg.db')

gene
```

      SYMBOL ENTREZID
    1   CCR7     1236
    2   CD3E      916

``` r
res <- gene_summary(gene$ENTREZID)
names(res)
```

    [1] "uid"         "name"        "description" "summary"    

``` r
d <- data.frame(desc=res$description,
              desc2=translate(res$description))
d
```

                                                desc                     desc2
    1                 C-C motif chemokine receptor 7      C-C基序趋化因子受体7
    2 CD3 epsilon subunit of T-cell receptor complex T细胞受体复合物的CD3ε亚基

``` r
res$summary
```

> \[1\] The protein encoded by this gene is a member of the G
> protein-coupled receptor family. This receptor was identified as a
> gene induced by the Epstein-Barr virus (EBV), and is thought to be a
> mediator of EBV effects on B lymphocytes. This receptor is expressed
> in various lymphoid tissues and activates B and T lymphocytes. It has
> been shown to control the migration of memory T cells to inflamed
> tissues, as well as stimulate dendritic cell maturation. The chemokine
> (C-C motif) ligand 19 (CCL19/ECL) has been reported to be a specific
> ligand of this receptor. Signals mediated by this receptor regulate T
> cell homeostasis in lymph nodes, and may also function in the
> activation and polarization of T cells, and in chronic inflammation
> pathogenesis. Alternative splicing of this gene results in multiple
> transcript variants. \[provided by RefSeq, Sep 2014\]

> \[2\] The protein encoded by this gene is the CD3-epsilon polypeptide,
> which together with CD3-gamma, -delta and -zeta, and the T-cell
> receptor alpha/beta and gamma/delta heterodimers, forms the T-cell
> receptor-CD3 complex. This complex plays an important role in coupling
> antigen recognition to several intracellular signal-transduction
> pathways. The genes encoding the epsilon, gamma and delta polypeptides
> are located in the same cluster on chromosome 11. The epsilon
> polypeptide plays an essential role in T-cell development. Defects in
> this gene cause immunodeficiency. This gene has also been linked to a
> susceptibility to type I diabetes in women. \[provided by RefSeq, Jul
> 2008\]

``` r
translate(res$summary)
```

> \[1\]
> 该基因编码的蛋白质属于G蛋白偶联受体家族。该受体最初被鉴定为受EB病毒（EBV）诱导的基因，并被认为是EBV作用于B淋巴细胞的介导因子。该受体在多种淋巴组织中表达，并可激活B淋巴细胞和T淋巴细胞。已有研究表明，它可控制记忆T细胞向炎症组织的迁移，并刺激树突状细胞成熟。据报道，趋化因子（C-C基序）配体19（CCL19/ECL）是该受体的特异性配体。该受体介导的信号可调节淋巴结中的T细胞稳态，还可能在T细胞的活化和极化以及慢性炎症发病机制中发挥作用。该基因的选择性剪接可产生多种转录变体。\[由RefSeq于2014年9月提供\]

> \[2\]
> 该基因编码的蛋白是CD3-ε多肽，它与CD3-γ、CD3-δ、CD3-ζ以及T细胞受体α/β和γ/δ异二聚体共同组成T细胞受体-CD3复合物。该复合物在将抗原识别与多条细胞内信号转导通路偶联起来的过程中发挥着重要作用。编码ε、γ和δ多肽的基因位于11号染色体上的同一基因簇中。ε多肽在T细胞发育中起着关键作用。该基因缺陷会导致免疫缺陷。该基因还与女性对1型糖尿病的易感性有关。\[由RefSeq提供，2008年7月\]

## :mag: Troubleshooting

- “API key … is missing”: configure it with `set_translate_option()` or
  set the provider’s environment variable; the old setting takes
  precedence.
- Empty or odd output after upgrading: switch away from retired model
  IDs (`deepseek-chat`, `qwen-turbo`, `glm-4`) using the alias table
  above.
- Translation fails only for a language code: check `.lang_map()` for
  LLM sources, or the provider’s language list for classic translation
  engines.

## :book: Documents

- [文章发表：你需要的【翻译】包](https://mp.weixin.qq.com/s/TbiNx4BanQzmodFeJjL80A)
- [把R当成你的翻译器](https://mp.weixin.qq.com/s/caHpUOyTqToJn6tqNspIyg)
- [fanyi支持有道智云，每年立省30万！](https://mp.weixin.qq.com/s/x829_4P7bui_zEbn3GrIyw)
- [不仅仅是翻译的fanyi包](https://mp.weixin.qq.com/s/E2jBPKs083bKJFX3gitjNg)
