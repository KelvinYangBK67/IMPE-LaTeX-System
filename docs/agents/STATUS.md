# IMPE 交接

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
