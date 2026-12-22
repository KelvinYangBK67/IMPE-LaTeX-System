# 從 IMPE 1.x 遷移到 2.0.0

[English](MIGRATING.md)

如果原稿使用 `impeart`、`impebook`、`impereport` 或 `impebeamer`，並採用公開的 Writing 命令和 LaTeX 原生環境，可先保留原稿，在新的輸出目錄以 `latexmk -lualatex main.tex` 試編。使用標準類別的文件可保留 `\usepackage{impe}`。

## 搜尋舊用法

| 在原稿或編輯器中找到的項目 | 轉換方式 |
|---|---|
| XeLaTeX、Python 編譯啟動器、外部 XSR 排版步驟 | 選用 LuaLaTeX 或 LaTeX Workshop 的 **IMPE LuaLaTeX**。按需要保留 Biber 和索引處理。 |
| `nextart`、`nextbook`、`nextreport`、`nextbeamer`、`nextsystem` | 改用對應的 `impe` 類別或 `impe` 套件。 |
| `impebook_zh` 等中文類別 | 改用 `\documentclass[lang=zh]{impebook}`，保留其餘選項。`beamer_zh` 等版面識別碼仍有效。 |
| `nextsystem.local.tex` | 將個人設定移至 `impe.local.tex`。啟用字體前以 `\SetCatalogFontRoot{...}` 設定字體庫。 |
| `\UseLegacyLayout`、舊版面快照 | 選取[類別版面](LAYOUTS-zh.md)，用 `\geometry` 設定邊距，用 `\LayoutSetup` 設定行距。 |
| `\KHSstack`、`\KHSstackblock` | 啟用 `\UseFont{khitan_small}`，在段落內用 `\KHS{...}` 組排。 |
| `\Term`、`\IndexTitle` | 用 `\index` 登記索引項，以 `\printindex[title={...}]` 指定標題。術語首次出現的展開可交給 `glossaries-extra`。 |
| `\TableInlineFit`、`\TableLong`、`TableBook*`、`NiceBooktable*` | 啟用 `tables`，按指定寬度、跨頁、表註等需要選用 `tabularx`、`longtable` 或 `threeparttable`。 |
| `OneImage*`、`Panel*`、`ExampleBlock` | 插圖採用 `figure` 配合 `\includegraphics` 或 `subfigure`，引文可用 `quote`。 |
| XeTeX 原語、xeCJK 鉤子或自訂 XSR 後端 | 逐項核對實作，優先選用[書寫系統設定檔](FONTS-zh.md)與[行內字形](FEATURES-zh.md#glyphs)。 |

## 試排一頁

```tex
\documentclass[lang=zh]{impeart}
\UseFont{egyptian,khitan_small}
\begin{document}
漢字與\textit{中文強調}。 \IMPEEgyptianText{𓀀𓐰𓁐} \KHS{𘬁𘬂𘬃}
\end{document}
```

西文預設改為 Libertinus。若原稿需要 CMU，請在其他全域選擇之前加入 `\UseFont{cmu}`。
核對行長、分頁、頁眉、數學公式、雙向文字中的數字，以及從 PDF 複製出的字符順序。中日韓共用碼位時，請明確選擇地區字形。

共用導言區會延後查找許多字體。驗證環境時請實際排出各種文字及局部樣式。
缺少檔案時先核對字體根目錄、檔名和系統字體。若日誌提示字形備援，表示已找到字體，但需要其他字體面補字。
交付前可按[字體指南](FONTS-zh.md)及[安裝說明](RELEASE.md)核對 Core 所需的字體。

## 2.0 字體啟用
全域選擇請刪除 [global]，直接使用 \UseFont{sanskrit}。局部使用請刪除整行
\UseFont{hindi}[local]，直接寫 \HI{...} 或 \Font{hindi}{...}。文件開始時
只註冊尚未占用的快捷命令。若有同名命令，請用完整形式。沒有適用範圍或主字體綁定的資源仍供局部使用。
