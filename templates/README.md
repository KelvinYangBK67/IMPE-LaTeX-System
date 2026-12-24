# 起稿模板

[English](README-en.md)

八份起稿模板使用 IMPE 2.0.0 的標準類別及預設字號、版面：

| 目錄 | 類別 | 預設版面 |
| --- | --- | --- |
| `article_en/`、`article_zh/` | `impeart` | A4 論文 |
| `book_en/`、`book_zh/` | `impebook` | ISO B5 書籍 |
| `report_en/`、`report_zh/` | `impereport` | A4 報告 |
| `beamer_en/`、`beamer_zh/` | `impebeamer` | Ying（郢） 16:9 簡報 |

論文範例使用虛構的三寫本異文研究，完整示範摘要、腳註、引文、表格與
書目；書稿範例含前後置內容及三章連續正文；Beamer 範例則有十一個影格（含疊頁共十二頁）的 Ying（郢）
投影片。各篇中的寫本與示例書目均為虛構材料。

複製整個目錄即可起稿。模板採用已安裝至 TEXMF 的 IMPE，
無須引用原始碼倉庫路徑。中文模板透過標準類別的 `lang=zh`
選項選擇中文設定。預設字號經 IMPE 按語言校準；如需其他字號，
可自行指定 `12pt` 等 Class 選項。詳細版面、字體調整可參閱
[版面說明](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/docs/LAYOUTS.md)及[字體與 Writing](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/docs/FONTS.md)。

論文模板請在各自目錄中依次執行 LuaLaTeX、Biber 和兩次 LuaLaTeX，
以生成引文與參考書目：

`lualatex main.tex` → `biber main` → `lualatex main.tex` → `lualatex main.tex`

書稿、報告或 Beamer 模板可直接執行 `lualatex main.tex`；包含目錄或交叉引用時，
重複編譯至相關警告消失，通常共需兩至三次。`tests/run_regressions.ps1` 會使用 CI 公開字體測試
八份模板，並驗證論文模板的書目處理。起稿時替換示例正文與書目資料即可。

也可在模板目錄執行 `latexmk -lualatex main.tex`。使用 VS Code 時，請選擇 LaTeX Workshop 的 **IMPE LuaLaTeX** 建製設定。
