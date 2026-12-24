# 2.0.0 候選稿之後的修改

[English](CHANGELOG.unreleased-en.md) · [變更日誌](CHANGELOG.md)

發行日期待定。

- 保留 Beamer 原生定理及明確關閉定理的設定（#72）。
- 新增 `\UseSubtitleStyle`、報告封面和中英文報告模板。
- 字體載入失敗記錄隨註冊狀態更新，改善備援提示。
- 統一使用 `\UseFont`、`\UseFeature`、`\UseLayout`，可按順序列出多個 ID。局部字體用 `\Font` 或 `\Writing`。`\UseTemplateSet` 接受 layout、fonts、features，文獻與頁眉使用 citations、headers。
- 舊稿中的 `\UseFonts`、`\UseFeatures`、`\UseLayouts` 改用上述單數命令。`\UseNextSystem` 改爲 `\UseTemplateSet`，舊識別碼 `bib` 和 `header` 已移除。
- 重疊區段按顯式宣告次序選字，圖片字形預設可換行。繁體中文爲文檔原稿。
