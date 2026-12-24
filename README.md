# IMPE LaTeX System

[English](README-en.md)

## 專案介紹

IMPE 是一套 LaTeX「模板」，或者叫「一套便於處理複雜文種的排版系統」，內嵌複雜字形處理與相關模板設定，主要面向學術書籍或文章排版。IMPE 的初衷，是希望盡可能將對於使用者來說相當繁複的設定，全部交給模板，從而使得用戶端的使用相對簡潔。也就是說，我們希望能夠將複雜度留給 IMPE，而給用戶以極簡的體驗。

一般的 LaTeX 模板雖然也能夠滿足日常需求，但對於部分複雜需求的兼容仍然不夠到位。舉個很簡單的例子，假設我們研究世界古代數學比較，原材料可能涉及天城文、阿拉伯文、中文、埃及聖書文等等，而同時又需要一些現代的數學支持。在複雜度足夠的情況下，再讓使用者自己針對每個文種和功能寫複雜的 preamble，就相當不現實了。而且，能夠用到這些東西的使用者，往往需要反覆用到這些東西，就需要反覆將這些已經寫好的模板搬來搬去。爲了解決這些複雜性，我們決定盡可能包辦這些複雜需求，這就是 IMPE 的緣起了。

## 快速開始

想要使用 IMPE 排版，建議首先閱讀我們的[手冊](manual/zh/impe-manual.pdf)。如果不想看這些設定，也可以直接使用我們提供的[既有模板](templates/)，或參照下面的示例：

```tex
\documentclass[lang=zh]{impeart}

\title{範例文件}
\author{作者}

\UseTemplateSet{
  fonts = {libertinus},
  features = {math,hyperlinks,headers}
}

\begin{document}
\maketitle
\section{導論}
Hello, IMPE.
\end{document}
```

IMPE 提供了 `impeart`、`impebook`、`impereport` 和 `impebeamer` 四個文件類別，分別對應 LaTeX 原有的 `article`、`book`、`report` 和 `beamer`。如果需要使用中文預設的版面及字體，則如上例加入 `lang=zh` 選項即可。

我們可以通過 `\UseTemplateSet` 集中進行設定，其中 `fonts` 指所需要使用的字體或文種，`layout` 用於選擇版面，`features` 則用於載入其他功能模組。三者均可省略，若預設的設定已經符合需要，也可以直接省略整個 `\UseTemplateSet`。

請在編輯器中選擇 LuaLaTeX，或使用 `latexmk -lualatex` 進行編譯。

## 2.0.0 版本說明

自 **IMPE 2.0.0** 起，我們正式將編譯引擎由 XeLaTeX 遷移到了 LuaLaTeX，從而使我們在處理複雜排版時能夠有更大的自由度。我們也將原本需要外部 Python 引擎的排版模組全部 Lua 化，盡可能實現了內部自足。從 1.x 升級時，請先查看[遷移指南](docs/MIGRATING.md)與[版本說明](CHANGELOG.md)。截至 2.0.0，我們滿足了多種文字的排版需要，還嵌入了一些其他實用套件。

## 多文種排版說明

對於不同的文種，我們已經設定了一套相關的 preset，直接使用即可。不過需要注意的是，爲了方便調用，我們經常會把不同字體風格塞進比如 italic、bold 等設定中。例如，中文的 italic 實際上使用的是楷體。如果介意，可以自行配置覆寫。

### 西文

對於普通西文來說，我們默認使用 [Libertinus](https://github.com/alerque/libertinus)。這可能不符合一般科技文獻排版使用 Computer Modern 的習慣，但一方面，這種習慣也可能只是來源於 LaTeX 最初的默認字體設定而已；另一方面，我們的排版系統並不是完全面向科技文獻——那些工具已經相當足夠了——所以，可能用一個更普適的字體會更合適。數學公式字體不變。如希望使用 Computer Modern Unicode，請使用 `\UseFont{cmu}`。

### 漢字及漢字文化圈文字

中文我們默認採用[尙古系列](https://github.com/GuiWonder/Shanggu)作爲我們的主字體。理由在於，這首先是 Adobe 思源系列的衍生字體，字體授權明確。另外，這套字體採用傳承字形，對於所有使用漢字的地區來說都屬於比較中立的選項。如中國大陸用戶要使用中易宋體，請使用 `sim`，同時我們也提供 Noto 系列的 `chinese_simplified`；如欲使用臺灣地區字形，請使用 `chinese_traditional`；日本字形請使用 `japanese`；大韓民國地區（以及可能的朝鮮地區）字形，請使用 `korean`；越南漢喃文，請使用 `vietnamese_hannom`。

中文的斜體我們採用[霞鶩文楷 TC](https://github.com/lxgw/LxgwWenkaiTC)，但其收字較少，若遇到缺字，則將同一段落中該斜體範圍內的中文一併改用原字號 95% 的正體。中文的默認備援鏈是尙古系列（或其他主字體）→ [文津宋體](https://github.com/takushun-wu/WenJinMincho/releases/tag/v2.010)。文津系列也是 Noto 的衍生，但其字形是大陸標準，發生自動 fallback 時需要注意。一般來說，這兩套字體搭配就能覆蓋目前 Unicode 所收錄的絕大多數漢字，但如果確實無法覆蓋，則會提示缺字。

### 複雜文字與書寫方向

對於 RTL 的文字，我們通過接入 [unibidi-lua](https://ctan.org/pkg/unibidi-lua)，依照 [UAX #9](https://www.unicode.org/reports/tr9/) 所規定的 Unicode 雙向演算法處理不同書寫方向的文字混排。包括阿拉伯文、天城文、藏文、蒙古文等在內的複雜文字，其 shaping 均交由 [HarfBuzz](https://harfbuzz.github.io/) 處理。蒙古文、滿文、回鶻文等豎排文字則同時支援一般的橫排及通過旋轉文字 box 實現的行內豎排。目前尚未實現全文豎排及全文 RTL 排版。

### 契丹小字與埃及聖書文

契丹小字、埃及聖書文的 stack，我們原本通過外部接入的 Python 引擎處理。到 2.0.0，我們已經全部 Lua 化，無須再引入外部排版引擎。埃及聖書文支援 EHFC，同時也保留了（不符合 Unicode 規範但我更喜歡的）Polish notation 式 EHFC，文內自動辨識所使用的記法，不需要手動調整，但兩種記法不能在同一串連續輸入的聖書文中混用。

### 自訂字形

對於尚未收入 Unicode 的字形，我們支援通過 `glyphs` 模組以圖片方式嵌入，圖片大小和高度都能自動適應周圍文字，也可以單獨手動調整。

在 preamble 中寫 `\UseFeature{glyphs}`。例如，正文中第一次用到這兩個字形時，可以直接寫

```tex
\IMPEGlyph[images/a.svg]{a}\IMPEGlyph[file=images/b.png,scale=1.1]{b}
```

也可使用 JPEG 和 PDF。相鄰的圖片字形預設可以分行，單個字形不會拆開。若希望這兩個字形一定排在同一行，隨後再用時可寫 `{\IMPEGlyphSetup{breakable=false}\IMPEGlyph{a}\IMPEGlyph{b}}`。

### 字體的選用與設定

既有字體 preset 仍推薦使用 `\UseFont{preset}`。我們也提供一些簡便的使用者 API，但一般只是用於切換字體，複雜 shaping 仍然由 IMPE 中相應的模組處理：

```tex
\UseWriting{[shanggu]chinese}
\DeclareWriting{han-note}{[shanggu]chinese}
\begin{document}
\Font{han-note}{漢字}
\Writing{[tiro]devanagari}{संस्कृतम्}
\end{document}
```

其中 `\DeclareWriting` 僅保存設定，不立即改變全域字體；`\Font` 與 `\Writing` 都只在所包圍的文字內強制選擇字體。

Preamble 中可以同時啓用多種字體。由於 IMPE 採用了按需載入的機制，使用者可以將自己常用的字體一併寫入共用的 preamble 中，而不需要爲每一份文件單獨進行設定。

`\UseTemplateSet` 中的 `fonts`、`\UseFont` 和 `\UseWriting` 都按宣告次序處理。譬如先寫 `\UseFont{shanggu,japanese}`，漢字就用尙古，假名用日文字體。兩者對調，漢字也用日文字體。類別隱式提供的預設在明確指定的字體之後，局部指定則只管括號內的文字。

詳見[字體說明](docs/FONTS.md)。

## 版面設定

我們爲不同的文件類別分別提供了中英文兩套預設版面，對正文的字號、行距、頁邊距、頁眉頁腳及章節標題等進行了相應的調整。

其中，`impebook` 預設使用 ISO B5 紙張，`impeart` 和 `impereport` 則均使用 A4 紙張，但在具體的版面設定上有所不同。

`impebeamer` 預設使用 Madrid 主題及 4:3 的畫面比例，也可以通過 Beamer 原有的 `aspectratio=169` 選項切換至 16:9。目前我們尚未對 Beamer 的樣式進行細緻的調整，建議謹慎使用。

如果預設的版面不符合需要，可以通過 `\LayoutSetup{...}` 進行全域調整，也可以使用 `LayoutScope` 環境進行局部調整。

此外，除 Beamer 外，其餘三個文件類別均已自動載入 `geometry` 和 `fancyhdr`，因此也可以直接使用 `\geometry{...}`、`\fancyhead{...}` 等原生命令自行調整版面。

詳見[版面設定](docs/LAYOUTS.md)。

## 安裝

請首先安裝包含 LuaLaTeX 的 [TeX Live](https://www.tug.org/texlive/)。如果沒有特殊需要，我們建議完整安裝最新版的 TeX Live。

如果使用的是精簡安裝的 TeX Live，請確保已安裝 `unibidi-lua` 和 `luakeyval`。如需使用泰文斷詞功能，則還需安裝 `hyphen-thai`。

隨後，請在 [Releases](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/releases) 中下載所需版本的 IMPE。我們提供兩種安裝包：

- **Full**：包含 IMPE 及我們所使用的、允許再分發的字體。
- **Core**：僅包含 IMPE，使用者需要自行準備所需的字體。

兩者在功能上沒有區別。如果沒有特殊需要，建議直接下載 Full 版本。

下載並解壓後，Windows 使用者直接執行 `install.bat`，Linux 及 macOS 使用者則在解壓後的目錄中執行 `sh ./install.sh` 即可。

如果使用 VS Code 及 LaTeX Workshop，Windows 使用者還可以在安裝時選擇自動配置編譯環境。此項功能由 PowerShell 處理，日常編譯無須安裝 Python。

安裝完成後，請使用 LuaLaTeX 或 `latexmk -lualatex` 編譯文件。

目前我們在 Windows 和 Linux 上進行回歸測試，macOS 尚未納入常規測試範圍。

如需從原始碼安裝、自訂安裝位置或卸載 IMPE，請參閱[安裝與建製](docs/RELEASE.md)。

### 字體資源

受字體授權限制，部分字體無法隨 IMPE 一同發佈。如需使用這些字體，或完整重現手冊及 Showcase 中的排版效果，請自行下載並安裝相應的字體。

Full 版本所附的字體可參見[字體清單](font_licenses/approved-public-fonts.txt)，各字體的授權資訊見 [font_licenses](font_licenses/)。

Core 用戶可安裝 TeX Live 的 `libertinus-fonts`，另將尙古和霞鶩文楷 TC Regular、Medium 放在字體庫的 `shanggu/`，文津 P0、P2、P3 放在 `wenjin/`。如另設字體庫，可在 `impe.local.tex` 中用 `\SetCatalogFontRoot{...}` 指定。

## 索引及本機測試

用 `\UseFeature{index}` 載入索引功能後，可直接使用 `imakeidx` 的 `\makeindex`、`\index` 和 `\printindex`。倉庫中的 `tests\run_regressions.ps1` 使用本機字體庫，另有 `-PublicFonts` 選項供 CI 使用。建製與核對手冊、展示冊和兩種安裝包的步驟見[建製說明](docs/RELEASE.md)。

## 文件

### 手冊與範例

- [繁體中文手冊](manual/zh/impe-manual.pdf)
- [英文手冊](manual/en/impe-manual-en.pdf)
- [德文手冊](manual/de/impe-manual-de.pdf)
- [Showcase](manual/showcase/impe-showcase.pdf) 與[原始碼](manual/showcase/impe-showcase.tex)
- [既有模板](templates/)

### 技術參考

- [系統](docs/SYSTEM.md)
- [字體](docs/FONTS.md)
- [版面](docs/LAYOUTS.md)
- [功能](docs/FEATURES.md)
- [安裝與建製](docs/RELEASE.md)
- [API 與相容性政策](docs/STABILITY.md)
- [擴充指南](docs/EXTENDING.md)
- [從 1.x 遷移至 2.0.0](docs/MIGRATING.md)
- [變更日誌](CHANGELOG.md)

## 維護者

YANG Sikai。公開聯絡與支援請使用 [GitHub Issues](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues)。

## AI 輔助開發聲明

IMPE 的開發使用了 AI 程式輔助工具，包括 OpenAI Codex 與 ChatGPT。專案決策、整合、維護與發佈責任均由人類維護者承擔。

## 授權

MIT License。詳見 [LICENSE](LICENSE)。

我們對 Anthropic 限制人類知識自由傳播與獲取的行爲表示強烈譴責，並在此聲援 [MIT + NO CLAUDE License（MITNC）](https://github.com/the-shop/mitnc)，儘管本專案並未採用該協議。
