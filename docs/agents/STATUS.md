# IMPE 交接

## 2026-12-28 · 印度文字句讀符斷行

- `impe-router.lua` 在既有塑形前遍歷處理 U+0964、U+0965。保留詞間空格的寬度及伸縮，在其前加禁止斷行的 penalty。無空格時不插入跨文字間距。顯式水平間距、斷行及已有 penalty 沿用原設定。
- 工作樹 LuaLaTeX、impebook 實測。舊版在 `danda-linebreaking` 的普通空格案例失敗，修復後 Tiro Sanskrit 和 Noto Serif Devanagari 的行盒、字形及空格檢查通過。另驗中文文章與 Beamer 標點、泰文斷行、雙向段落和多文字塑形。已渲染比對同版心樣張，五處標點孤行均消除，待維護者人工驗收。未重跑完整 CI。
- 同一引擎與快取暖機後交替各測三次。普通西文前後耗時中位數爲 6.489／6.403 秒，峰值工作集中位數爲 195.11／195.05 MiB。英梵阿混排爲 6.616／6.813 秒、196.29／196.46 MiB。兩組前後頁面像素一致。

## 2026-12-28 · 中文目錄與星號標題

- 中文紙本目錄在 `impe-ui-zh-internal.tex` 局部處理 `\numberline`，按級記錄本遍最大自然寬度加 0.8 em。舊值只參與排印，無編號條目不留欄。書籍的章、節、小節依次縮進 0、1、2 em，文章的節、小節爲 0、1 em。下一級對齊小節標題，無小節編號時多縮進 1 em，再下兩級各加 1 em。超連結只在紙本普通章節路徑處理返回連結。中文書稿模板前後置部分改用普通章。
- 中文文章與書籍分別啓用及停用 hyperlinks，四組測例均通過三遍 LuaLaTeX 編譯。核對 PDF 座標、目錄、書籤、雙向連結及索引，另測編號增減、整級移除、英文與原生類別、Ying、Clean、圖表目錄和列表。普通正文與混排各三次，前後頁面像素相同，耗時中位數分別爲 12.76／12.73、13.14／13.00 秒，峰值工作集中位數爲 269.2／271.5、346.6／346.9 MiB。
- 已渲染比對中文目錄頁，待維護者人工驗收。未重跑完整回歸。舊稿如在 `\printindex` 前使用 `\NoTocNext`，須移除該行，另查索引套件本身的入目錄設定。

## 2026-12-24 · 2.0.0 正式發佈前

VERSION 爲 2.0.0，CHANGELOG 的發佈日期待定。Showcase 源碼標示 v2.0.0。以下記錄源碼進度，不代表發行驗收。按需更新本頁，操作命令見 [維護流程](WORKFLOW.md)。

### 已完成與驗證範圍

- `f0d4fbb` 更新雙向段落判定，`476c5c0` 處理中文破折號與省略號，`2182e5b` 引入 Ying 預設，`fdffede` 加入 `\pnm`、`\bkt`、`\edot`，`a3ff65a` 將行內公式預設獨立於 math 功能，`9977d0f` 修正公開測試的古文字字體準備。此處只記實作，未據此推定 CI 通過。
- `268ad8d` 移除 impereport、兩份報告模板、公開版面 ID、`\UseLayout`、預設註冊／宣告與 `\UseTemplateSet` 的 layout 鍵。類別與語言直接初始化，保留個別參數和原生主題，Clean 獨立。原生 report 可載入 impe。
- 本地 LuaLaTeX 抽測通過中英文 Article、Book 尺寸與行距、顯式選項、geometry、局部作用域、Ying、Clean 普通正文及 Madrid、原生 article／book／report 載入、Libertinus 數學和連結案例首遍。舊 layout 鍵按預期報錯。隔離精簡樹驗證 Windows 安裝移除舊類別並帶入 Clean。搬遷前文檔機器檢查通過。未重跑完整回歸、跨平台安裝、完整索引和發行建製。原有紙本版面及 Ying 已經維護者視覺驗收，本次沒有重新進行人工比對。

### 待辦

1. 中文 README、中文手冊正由維護者重構。Showcase 與專題說明待人工整合，保持示例及依賴完整。提醒維護者更新類別表、舊版面鍵與命令、報告頁眉、模板數量、Clean 示例。中文定稿後再授權同步英、德文及其他譯本。
2. 文檔移位後另行修正相對鏈接與機器引用，重跑文檔檢查。發佈前同步雙語未發佈記錄中仍提及 Report 和舊選擇器的條目，核對正式日期及元資料。完成全套回歸、人工比對、授權檢查、Full/Core 可重現建製和隔離安裝，再依維護者決定發行。
3. 當日查得的開放議題包括 [#11 文檔方向與混合書寫](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues/11) 和 [#57 KAGE 及尙古擴展](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues/57)。類別 direction 目前僅接受 horizontal-ltr，段落雙向處理另行運作。兩項均未指定爲本版發行條件。後續查 [Issues](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues) 及 [CI](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/actions/workflows/ci.yml)。
