# IMPE LaTeX System


[English](README.md)

IMPE 是一套模組化 LuaLaTeX 框架，提供可重用的版面、字體路由、多語排版與選用
文件功能。

**IMPE 2.0.0** 使用 LuaLaTeX。字體路由、聖書文和契丹小字堆疊、行內圖像均在引擎內處理。從 1.x 升級時，請先查看[遷移指南](docs/MIGRATING-zh.md)與[版本說明](CHANGELOG-zh.md)。

兩種版本均依賴 [unibidi-lua](https://ctan.org/pkg/unibidi-lua) 和 luakeyval。精簡安裝可執行 <code>tlmgr install unibidi-lua luakeyval</code>。詳見[雙向排版接入說明](docs/RELEASE.md#unicode-bidi)。

四個類別的西文文字預設使用 Libertinus，中文模式另用尙古，斜體使用霞鶩文楷 TC。
數學字體配置不變。要恢復 1.1.5 的西文字體，請先宣告 `\UseFont{cmu}`。
Full 已附預設字體。Core 請安裝 TeX Live 的 libertinus-fonts，中文文件另需
在字體根目錄的 shanggu/ 安裝尙古與[文楷 TC Regular 和 Medium](https://github.com/lxgw/LxgwWenkaiTC/releases/tag/v1.530)，
在 wenjin/ 安裝[文津 TTF P0、P2、P3](https://github.com/takushun-wu/WenJinMincho/releases/tag/v2.010)，或選用其他中文字體。
尙古和文津都無法覆蓋時會提示缺字。文楷缺字時，同段同一斜體範圍的中文改用 95% 正體，保留尙古粗體。
請在編輯器選擇 LuaLaTeX 或 latexmk -lualatex。

[ADR 001](docs/migration/ADR-001-default-fonts.md)

## 快速開始

若 wrapper class 的預設值符合文件需求，可直接使用：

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

標準入口是 `impe.sty` 及 `impeart`、`impebook`、`impereport`、
`impebeamer` 四個類別。中文文件使用 `lang=zh` 選項，例如
\documentclass[lang=zh]{impeart}。全域版面參數可用
`\LayoutSetup{...}`，段落局部參數可用 `LayoutScope`，參見
[Layouts](docs/LAYOUTS-zh.md)。

## 版面設定

Book 預設 ISO B5；Article 與 Report 有各自的 A4 版式；
Beamer 預設傳統 Madrid 主題及 4:3 畫布；可使用原生 `aspectratio=169` 切換寬螢幕。中英文正文、頁眉、
頁腳頁碼與章節首頁分別調整。既有公開 API 保持相容，
但新默認可能改變舊文件的 PDF 外觀及分頁。

紙本文件已自動載入 `geometry` 及 `fancyhdr`，可於預設之後
直接透過 `\geometry{...}`、`\fancyhead` 等原生命令覆寫。
詳見 [Layouts](docs/LAYOUTS-zh.md) 及 [相容性政策](docs/STABILITY-zh.md)。

## Writing 與字體選擇

既有字體 preset 仍推薦使用 \UseFont{preset}；需要把字體資源與 Unicode 書寫系統設定檔分開指定時，則使用：

```tex
\UseWriting{[shanggu]chinese}
\DeclareWriting{han-note}{[shanggu]chinese}
\begin{document}
\Font{han-note}{漢字}
\Writing{[tiro]devanagari}{संस्कृतम्}
\end{document}
```

其中 \DeclareWriting 僅保存設定，不立即改變全域字體；
\Font 與 \Writing 都只在所包圍的文字內強制選擇字體。
CJK 缺字備援採用 IMPE 的 2×2×2 字體面矩陣；非 CJK 不作通用逐字缺字替換。
詳見 [Writing API](docs/USEWRITING-1.0.5.md)。

共用導言區可同時啟用多種字體。全域路由在遇到相應文字時解析字體面，局部字族則在第一次選用時建立。驗證安裝時，請實際試排各種文字。

## 索引

使用 `\UseFeature{index}` 後，推薦直接使用 `imakeidx` 的
`\index`、`\makeindex`、`\printindex`。IMPE 預設索引
的普通詞項可精確跳轉對應位置；格式封裝、交叉參照及具名索引
繼續保留原生行為。
詳見 [Feature 參考](docs/FEATURES-zh.md#index原生優先)。

## 支援矩陣

| 項目 | 支援狀態 |
| --- | --- |
| 文件引擎 | LuaLaTeX |
| Unicode-range 全域路由 | LuaLaTeX |
| 特殊排版 | Lua 與原生 PDF 資源 |
| TeX Live | 本機 2025，CI 目標 2026 |
| Windows、Linux | 公開字體回歸測試平台 |
| macOS | best effort；可透過本地建置驗證 |

[API 與相容性政策](docs/STABILITY-zh.md)定義 2.x 的公開契約；
[擴充指南](docs/EXTENDING-zh.md)說明新增字體、文字、版面與功能時應採用的
catalog-first 原則。

## 安裝

請使用附有 LuaLaTeX 的 TeX Live。在 POSIX 系統解壓後執行 `sh ./install.sh`。
從原始碼安裝時執行 `sh scripts/install.sh` 或 `.\scripts\install.ps1`。
LaTeX Workshop 的選用建製設定名稱為 **IMPE LuaLaTeX**。詳見[安裝與建製](docs/RELEASE.md)。


泰文斷詞需要 TeX Live 的 **hyphen-thai**。Windows 使用 CP1252 時，latexmk 4.90 可能在啟動 TeX 前把中文參數轉成問號。此時可直接執行 LuaLaTeX。請先建立輸出目錄及其章節子目錄。

```powershell
lualatex -no-shell-escape -output-directory="輸出 files" "main 書.tex"
```

使用 full 或 core 封裝時，解壓後執行：

```bat
install.bat
```

執行 lualatex main.tex 或 latexmk -lualatex main.tex。Windows 可選用 -ConfigureVSCode 設定 LaTeX Workshop，設定工具使用 Python。

安裝器會寫入使用者 TEXMF 樹的 `tex/latex/impe/`。full 封裝僅包含明確核准且允許再分發的
本地字體；core 封裝提供執行環境。隨附檔案查找後會查找 TeX Live／系統字體，
已可解析的字體可直接使用。若要使用其他字體庫，請設定
`impe.local.tex` 或 `\SetCatalogFontRoot{...}`。

checkout 內的文件可直接載入 `package/impe-system.tex`：

```tex
\usepackage{import}
\subimport{../../package/}{impe-system.tex}
\UseTemplateSet{...}
```

卸載前請備份個人設定及字體。移除所選 TEXMF 樹下由 IMPE 安裝的 tex/latex/impe 目錄，再以 mktexlsr 更新該樹。從舊版遷移時，另檢查 scripts/impe 下的專用建製工具及虛擬環境，確認歸屬後再移除。保留其他 TEXMF 文件。

## 字體資源

部分多語手冊與 Showcase 原始碼若要完整重現，可能需要本機設定字體；
GitHub Releases 提供預先建置的文件 PDF。`font_licenses/approved-public-fonts.txt`
列出 Full 包核准的字體；最終收錄清單須於本地完成授權稽覈。
`font_licenses/` 下的第三方記錄屬於原始碼倉庫及適用時的 Full 封裝。

## 埃及文、契丹小字與行內圖片字形

以 \UseFont{egyptian,khitan_small} 啟用 Lua 堆疊排版。
以 \UseFeature{glyphs} 啟用 SVG、PNG、JPEG 與 PDF 字形。請先設定字體資源路徑。

```tex
\documentclass{impeart}
\UseFeature{glyphs}
\UseFont{egyptian}
\IMPEGlyphSetup{breakable=true}
\begin{document}
\IMPEGlyph[images/a.svg]{a}\IMPEGlyph[file=images/b.png,scale=1.1]{b}%
\IMPEGlyph[trim={1pt 0pt 1pt 0pt},raise=1pt]{a}%
\IMPEGlyph[breakable=false]{b}
{\IMPEGlyphSetup{breakable=false}\IMPEGlyph{a}\IMPEGlyph{b}}
\par
𓀀𓐱𓁐𓐰𓅓 / 𓐰𓐱𓀀𓁐𓅓
\end{document}
```

斷行預設關閉。設定在目前 TeX 群組有效，單次選項控制本字形與緊鄰前一字形的邊界。
字形本身不可拆分。SVG 根元素可帶 `role` 與 `aria-label`，`svg`、`g`、`path` 的
純文字 `title`／`desc` 不會進入 PDF。以上兩段聖書文的布局相同，分別用 EHFC 和波蘭記法。
每段連續輸入只選一次文法，詳見[字體說明](docs/FONTS-zh.md)。

## 文件

- [英文手冊](manual/en/impe-manual-en.pdf)——技術參考版
- [繁體中文手冊](manual/zh/impe-manual-zh.pdf)
- [德文手冊](manual/de/impe-manual-de.pdf)
- [標準展示 PDF](manual/showcase/impe-showcase.pdf) 與
  [原始碼](manual/showcase/impe-showcase.tex)
- [系統](docs/SYSTEM-zh.md)、[字體](docs/FONTS-zh.md)、
  [版面](docs/LAYOUTS-zh.md)與[功能](docs/FEATURES-zh.md)參考文件
- [API 穩定性](docs/STABILITY-zh.md)與[擴充指南](docs/EXTENDING-zh.md)

建置全部手冊：

```powershell
scripts\build_manual.ps1
```

可用 `-Language en`、`-Language de` 或 `-Language zh` 選擇單一語言建置。
`manual/en/` 與 `manual/zh/` 中的 `.latexmkrc` 可供 LuaLaTeX 直接建置。

## 倉庫結構

```text
package/          公開 package 與 class 入口
core/             穩定子系統邏輯
catalog/          公開字體、版面與功能註冊
modules/          具體版面、字體與功能模組
assets/           本地執行資源；字體二進位檔存於本地
manual/           手冊原始碼、受追蹤 PDF 與 showcase
docs/             子系統參考文件
scripts/          建置與安裝工具
tests/            回歸測試
```

## 發佈封裝

`scripts\build_release.bat` 會生成：

- `IMPE-LaTeX-System-vX.Y.Z-full.zip`：執行環境、Lua 模組 與允許收錄的
  本地字體庫
- `IMPE-LaTeX-System-vX.Y.Z-core.zip`：執行環境與Lua 模組；已安裝字體可由
  TeX Live 或系統解析

獨立發佈的手冊與 Showcase PDF 繼續使用 `impe-` 專案前綴。
package、class 與 TEXMF namespace 仍沿用 IMPE 名稱。

## 開發與測試

使用本地字體設定執行回歸測試：

```powershell
tests\run_regressions.ps1
```

使用 CI 可用的公開字體 fixture：

```powershell
tests\run_regressions.ps1 -PublicFonts
```

測試涵蓋標準入口、字體路由、入門範本、手冊建置及安裝。
發行腳本從源碼重新編譯 Showcase 與三語手冊，並核對手冊 PDF 的可重現性。
驗證方法見[發行驗證指南](docs/RELEASE.md)；字體封裝政策見
[字體庫說明](assets/FONT-LIBRARY-zh.md)。

## 維護者

YANG Sikai。公開聯絡與支援請使用
[GitHub Issues](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues)。

## AI 輔助開發聲明

IMPE 的開發使用了 AI 程式輔助工具，包括 OpenAI Codex 與 ChatGPT。
專案決策、整合、維護與發佈責任均由人類維護者承擔；AI 工具列為開發輔助，
不列為作者。

## 授權

MIT License。詳見 [LICENSE](LICENSE)。
