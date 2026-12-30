# 2.0.0 候選稿之後的修改

[English](CHANGELOG.unreleased-en.md) · [變更日誌](CHANGELOG.md)

發行日期待定。

- 修正部分舊字體把滿文屬格後綴 ᡳ（U+180E 後接 U+1873）排成獨立形的問題。橫躺、豎排均按實際字體檢查，保留字體原生的後綴形。
- 橫排正文啓用蒙古文、蒙古文 Baiti、滿文或古回鶻文後，直接輸入 Unicode 預設逐詞豎排。修正滿文及 Baiti 未綁定蒙古文區段的問題。普通局部簡寫仍橫躺，帶 `v` 的簡寫仍豎排。共享區段按原有宣告優先級選字體。
- 西夏文及女書橫排可逐字換行，契丹小字可在完整字塊之間伸展及換行。三者沿用漢文混排間距及標點禁則。西夏文字體路由補入部件補充區及重文號。
- 梵語天城體綁定按需讀取 `hyph-sa.pat.txt`，在長詞和連寫複合詞中提供無連字符的斷點。印地語、拉丁轉寫及其他文字沿用各自的斷行方式。缺少規則時每次編譯提示安裝 `hyphen-sanskrit` 一次。
- 普通表格的 `l`、`c`、`r` 欄現在逐格判定文字方向。純阿拉伯文、希伯來文等從右至左書寫的句子，句末句點和感歎號排在左端。欄位對齊及欄序不變。
- 藏文 །、༎、༏、༐、༑、༔ 前的普通空格不再成爲斷點。兩個垂符間的空格保留原寬及伸縮量，整組隨前一音節換行。
- 修正 ।（U+0964）和 ॥（U+0965）可能單獨換到行首的問題。標點前的普通空格保留原寬及伸縮量，隨前詞和標點一起換行。原文無空格時不補空格。
- 中文書籍和文章目錄按同級最寬編號加 0.8 em 排列，無編號條目對齊同級編號起點。星號標題不再自動入目錄，移除 `\NoTocNext` 和 `\NextNoTocNext`。需要入目錄時可用 `\addcontentsline`。
- 三個類別的中英文預設改用 Latin Modern Mono，保留 Libertinus Serif、Libertinus Sans 和原有數學設定。後續啓用西文字族時保留使用者的 `\setmonofont` 選擇。
- 修正未啓用的字族佔用簡寫命令的問題。使用 `\SA`、`\HI`、`\MOv` 等簡寫前，先以 `\UseFont` 或 `\UseTemplateSet` 的 `fonts` 啓用相應預設。直接使用 `\Font` 或 `\Writing` 仍可局部排印，不會註冊簡寫。
- 保留 Beamer 原生定理及明確關閉定理的設定（#72）。
- 新增 `\UseSubtitleStyle`、報告封面和中英文報告模板。
- 字體載入失敗記錄隨註冊狀態更新，改善備援提示。
- 統一使用 `\UseFont`、`\UseFeature`、`\UseLayout`，可按順序列出多個 ID。局部字體用 `\Font` 或 `\Writing`。`\UseTemplateSet` 接受 layout、fonts、features，文獻與頁眉使用 citations、headers。
- 舊稿中的 `\UseFonts`、`\UseFeatures`、`\UseLayouts` 改用上述單數命令。`\UseNextSystem` 改爲 `\UseTemplateSet`，舊識別碼 `bib` 和 `header` 已移除。
- 重疊區段按顯式宣告次序選字，圖片字形預設可換行。繁體中文爲文檔原稿。
