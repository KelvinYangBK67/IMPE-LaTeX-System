# 架構與驗證入口

## 追蹤一次載入

1. `package/impe*.cls` 讀 `package/impe-class-options.tex` 後載入基類及 `package/impe.sty`。經 `package/impe-system.tex` 進入 `core/system/impe-system-core.tex`。語言標籤、字體預設與中文 UI 分別查類別選項和 `core/system/impe-ui-zh-internal.tex`。
2. `core/layout/` 載入組件及參數層。`modules/layout/impe-layout-components.tex` 按基類和語言初始化一次。Article A4，英文 11/15.5 pt，中文 11/19 pt。Book ISO B5，英文 10.5/14.5 pt，中文 10.5/18 pt，預設雙面右開。兩類英文縮進 1.3 em，中文 2 em。Beamer 的主題延後選擇見 `package/impebeamer.cls`。Clean 的普通正文英文 12/16.5 pt、中文 12/18.5 pt。
3. `core/fonts/` 管理字體登記、按需啓用及文字選擇。查 `catalog/impe-fonts-catalog.tex`、`core/lua/impe-router.lua` 和 `core/fonts/impe-fonts-bidi.tex`，分辨字體路由、unibidi-lua 雙向處理和塑形。古文字解析及渲染見 `core/lua/impe-parser.lua`、`impe-render.lua`。功能入口與實作分在 `core/features/`、`modules/features/`。`\UseTemplateSet` 接受 fonts、features。
4. 預設字體的決策見 [ADR 001](../migration/ADR-001-default-fonts.md)，其中類別範圍以後續精簡決策爲準。技術記錄與現行實作有出入時，核對源碼、測試及後續決策。

## PowerShell 工作樹驗證

從倉庫根目錄執行。CI 用 TeX Live 2026、Windows 與 Ubuntu，詳見 `.github/workflows/ci.yml` 及 `.github/texlive.packages`。Python 用於建製、測試和資料處理。PDF 檢查需 PyMuPDF、pypdf、fonttools。文獻與索引案例另需 Biber、texindy 等工具。

以下在獨立 PowerShell 視窗中執行，假設本地 `assets/fonts` 齊備。先記下平時的查找結果，僅改當前程序的環境。測完關閉該視窗，避免干擾隔離安裝驗證。

```powershell
kpsewhich impe.sty
$r = (Get-Location).Path.Replace('\','/')
$out = "tmp/probe-$([guid]::NewGuid())"
New-Item -ItemType Directory -Path $out | Out-Null
Set-Content "$out/impe.local.tex" "\SetCatalogFontRoot{$r/assets/fonts}" -Encoding UTF8
$env:TEXINPUTS = "$r/$out/;$r/package//;$r/;"
kpsewhich impe.sty
lualatex -no-shell-escape -halt-on-error -interaction=nonstopmode -recorder "-output-directory=$out" tests/layout-publication-book-zh.tex
Select-String -Path "$out/layout-publication-book-zh.fls" -Pattern 'INPUT .*impe(book.cls|.sty|.local.tex|-system-core.tex|-layout-components.tex)'
```

Windows 用分號分隔，末尾空項保留 TeX Live 預設搜尋。確認 .fls 中實際讀入的類別、套件、內部檔和本地字體設定都在本次工作樹，避免誤用個人 texmf 或舊打包目錄。檢查退出碼、log 的 PASS、缺字及警告。替換測例可檢查 `tests/layout-config.tex`、`tests/layout-clean-zh.tex` 等。負例應比對指定錯誤，見回歸腳本。

同一視窗可測單一 starter。Book 共三遍，Beamer 兩遍。Article 首遍後將同目錄 references.bib 複製至輸出目錄，以 `biber "--input-directory=$out" "--output-directory=$out" article_zh` 處理對應 job，再跑兩遍。

```powershell
$name = 'book_zh'
1..3 | ForEach-Object {
  lualatex -no-shell-escape -halt-on-error -interaction=nonstopmode -recorder "-jobname=$name" "-output-directory=$out" "templates/$name/main.tex"
  if ($LASTEXITCODE) { throw 'Starter failed' }
}
python tests/check_starter_templates.py $name "$out/$name.pdf"
```

## 依改動選擇驗證

`impe-fonts-bidi.tex` 以 `tbl/cell/begin` 標記 `array` 的水平文字，未載入 `array` 時在核心 `\@tabclassz` 的三個文字模板內標記。屬性值取分組層級，以區分嵌套表格。`pre_shaping_filter` 只在 `align_set` 中分離有標記且未顯式宣告方向的內容，讓 `unibidi-lua` 按 P2/P3 判定基礎方向。外盒、對齊膠及 `@{}` 內容沿用原方向。更新 LaTeX 或 `array` 後，編譯 `tests/bidi-table-native.tex`、`tests/bidi-table.tex`、`tests/bidi-table-beamer.tex`，執行 `python tests/check_bidi_table.py <輸出目錄>` 核對字形、座標、欄寬及對齊。排查時同時檢查 `baselevel`、`startlevel` 及成盒後方向節點的邊界。

`impe.route` 在塑形前遇到 U+0964、U+0965、U+0F0D 至 U+0F11 或 U+0F14 時，由 `keep_with_previous` 回查詞間空格，在 glue 左側禁止斷行。以上述工作樹環境編譯 `tests/danda-linebreaking.tex` 和 `tests/tibetan-linebreaking.tex`，由同名 Lua 測例核對斷行後的字形、空格伸縮、penalty、標點後斷點及顯式換行。藏文另驗垂符組合、U+0F0B 與 U+0F0C，需本地 Noto Serif Tibetan，未列入使用替代字體的 `-PublicFonts` 組。成功時分別輸出 `IMPE-TEST-DANDA-LINEBREAK-PASS` 和 `IMPE-TEST-TIBETAN-LINEBREAK-PASS`。

下列爲獨立入口，在乾淨環境按需選用。回歸腳本會重建 `tests/build-lua`。公開字體測試先依 CI 的下載步驟準備 Noto CJK、蒙古文、天城文、聖書文、契丹小字等指定檔案，使用乾淨工作副本避免覆寫私人字庫。完整本地回歸需本地字庫，包含六份模板，發行檢查另受正式日期及 Showcase 版本等條件控制。

```powershell
python tests/check_documentation.py
python tests/check_writing_registry.py
texlua tests/font_contracts.lua
./tests/run_regressions.ps1 -PublicFonts
./tests/run_regressions.ps1 -SkipRelease -SkipManualBuilds
./tests/run_regressions.ps1
./scripts/build_manual.ps1 -ListLanguages
./scripts/build_manual.ps1 -Language zh -NoUpdateTracked -OutputRoot tmp/manual-check
./scripts/build_showcase.ps1 -OutputRoot tmp/showcase-check
```

手冊預設可更新受追蹤 PDF，驗證時保留 `-NoUpdateTracked`。Showcase 加 `-VerifyTracked` 可核對受追蹤版本。人工比較相同輸入的封面、跨頁、目錄、標題、註腳、混排、缺字、投影片及超連結，記錄具體頁碼與未驗項。

隔離安裝使用新目錄。源碼安裝會複製本地資產，先確認空間。從倉庫外用新的 TEXINPUTS 驗證，勿把個人安裝當成測試目標。

```powershell
$tree = Join-Path (Get-Location) "tmp/texmf-$([guid]::NewGuid())"
./scripts/install.ps1 -TexmfRoot $tree -NoRefresh -SkipVSCodePrompt
$env:TEXINPUTS = ($tree.Replace('\','/') + '/tex/latex/impe/;')
kpsewhich impe.sty
kpsewhich beamerthemeClean.sty
python tests/check_installed_flow.py
```

完整安裝流程測試需要 CI 對應字體與資料。POSIX 另跑 `sh tests/check_posix_install.sh`。打包前核對 VERSION、類別及套件日期、雙語變更記錄、Showcase 版本、手冊、字體授權清單和再分發範圍。使用全新輸出目錄，預設 dist 會被清理。

```powershell
./scripts/build_release.ps1 -OutputRoot "tmp/release-$([guid]::NewGuid())"
```

預設建 Full 和 Core，僅建 Core 加 `-SkipFull`，僅建 Full 加 `-SkipCore`。Full 依授權清單納入字體，Core 不附字庫。兩者仍需建製手冊和 Showcase 的環境。檢查可重現性、ZIP 內容、隔離安裝和 PDF，發佈動作另依當次授權。
