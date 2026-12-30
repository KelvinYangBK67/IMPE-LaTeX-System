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

### 滿文屬格後綴

正文在詞幹後輸入 U+180E（MVS）和 U+1873（ᡳ）。全域豎排詞盒、局部命令及橫排均在 `impe.route` 選定實際字體後檢查這個序列。只在遇到序列時載入 `core/lua/impe-manchu.lua`。不跨字體或強制綁定，不處理帶局部字形特性、後接字母、變體選擇符或連接控制符的情形。蒙古文分寫元音、原有 U+202F 及正文中的 ZWJ 保持原樣。

按 LuaTeX 字體實例快取。用當前 HarfBuzz 字體、文字、語言及特性試排 bithe-i 和 manju-i。保留原生後綴形。只有兩例均退化爲獨立形、舊式 U+202F 均能得到尾形、詞幹字形與簇不變且分隔符獨佔字形時，才把送入塑形的 MVS 暫按 U+202F 處理。ZWJ 僅在探測緩衝區中取得尾形參照。無法驗證時保留原文，同一字體實例只警告一次。

更新 luaotfload 時，核對 HarfBuzz 緩衝區設定及 `luaotfload_startactualtext`、`luaotfload_endactualtext`。以完整字庫執行 `python tests/check_vertical_global.py $out`，核對兩個詞的尾形、窄行斷點、粗體、Noto 自有後綴形和 PDF 提取的 U+180E／U+202F。另跑 `texlua tests/font_contracts.lua`，驗證不完整的字體資料與不適用的上下文。

### 橫排正文中的豎排詞

字體表的 `rangeprofile` 決定自動路由覆蓋，`layout=vertical` 決定詞盒。蒙古文、Baiti 和滿文共用 `mongolian`，古回鶻文用 `old-uyghur`。同一區段按顯式優先、同級先到的順序選擇，後續字體仍可提供缺字備援。Writing 沿用文字設定檔的方向及校正，資源和樣式另選。四種綁定分別爲 `\UseWriting{mongolian}`、`\UseWriting{[monbaiti]mongolian}`、`\UseWriting{[abxy]mongolian}`、`\UseWriting{old-uyghur}`。顯式 `writing=horizontal` 關閉旋轉，`offset` 僅供局部豎排。

全域豎排綁定才載入 `core/lua/impe-vertical.lua`。在 `impe.route` 開頭、段落雙向判定前，依已登記的區段和樣式選字體，保留原節點，在獨立詞盒內完成雙向處理及塑形。排除數學、原生 verbatim 和已有 `IMPEForced` 的局部文字。普通詞間空格換成與局部命令相同的間距及斷點，詞內 U+00A0、U+202F 和連接控制符隨詞入盒。旋轉、基準點、校正及盒高深由 `impe-fonts-interface.tex` 共用，外層段落可在詞間換行。只處理行內嵌入。

在上述工作樹環境執行 `python tests/check_vertical_global.py $out`。每種入口獨立編譯，比對直接輸入及局部豎排的 PDF 字形、方向、座標與像素，另驗橫躺、覆寫及共享區段順序。公開測試字庫加 `--public`，只驗可用的蒙古文及自訂區段。另編譯 `tests/vertical-wrapping.tex` 後執行 `python tests/check_vertical_wrapping.py "$out/vertical-wrapping.pdf"`，並跑 `tests/shaping.tex` 核對連寫、變體選擇符與字形偏移。

`run_regressions.ps1` 以 `@($BuildRoot)` 建立參數陣列，公開模式再追加 `--public`。避免把 `if` 輸出的單一字串直接用於參數展開。改動入口後，含空格的輸出目錄也應只佔一個參數。公開字庫預期 `NotoSansMongolian`，完整字庫預期 `MongolianWhite`。若報錯顯示前者且 `public=False`，先核對 Python 收到的參數和 `impe.local.tex` 的來源。

### 西夏文、女書與契丹小字橫排

`impe-router.lua` 的 `east_asian` 回傳是否採用漢文間距，以及字體是否獨立於 CJK 選擇。後者不觸發預設漢字字體、楷體覆蓋檢查及漢字別名處理。西夏文綁定另在 `impe-font-range-profiles.tex` 收入 Tangut Components Supplement 及 U+16FE0。女書沿用原稿的字體綁定，沒有內置字體預設。更新 Unicode 資料時須分別核對已分配字符、區段和字體實際覆蓋。U+16FE0、U+16FE1 是重文號，前方不斷行。附標邊界按需使用 luaotfload 已依賴的 `lua-uni-graphemes`。

原始契丹符號只供相鄰標點及數學預判。U+16FE4 參與疊合，U+200B 分塊。渲染器回傳首盒與未消耗的下一節點，路由在兩者之間逐盒套用 `spacing`，以同一份可伸展膠取代塊間的零代價 penalty。普通空格仍是 TeX 空格。不要在字塊內按碼位加入斷點。

用上述本地字庫環境編譯 `tests/ideographic-spacing.tex`，查 `IMPE-TEST-IDEOGRAPHIC-SPACING-PASS`。Lua 測例檢查塑形前的字體、膠、禁則和控制符，再核對數學、空格及斷行後的字塊。女書與字庫未收字形用合成節點查邊界，實際字形另以有覆蓋的字體出樣。另驗 `cjk-punctuation` 與 `cjk-punctuation-beamer`，執行 `python tests/check_cjk_punctuation.py <輸出目錄> --local`。

### 梵語天城體斷行

安裝 TeX Live 的 `hyphen-sanskrit` 後以 `kpsewhich hyph-sa.pat.txt` 核對路徑。CI 透過 `.github/texlive.packages` 安裝。IMPE 不附規則檔。首次有足夠長的梵語段落文字時，`impe-router.lua` 以 `kpse.find_file` 查找並讀取 Yves Codet 的 Sanskrit and Prakrit patterns（本次驗證 0.6 版）。只接受天城體、相關附標及連接控制符的規則。缺檔時每次編譯警告一次，仍按原路由排印。成功和缺檔的查找結果都在本次編譯內復用。

`sanskrit` 和 `hindi` 同屬 `devanagari`。`impe-fonts-fallback.tex` 將預設或 Writing 資源的來源識別符一併交給 Lua。`\UseFont{sanskrit}`、`\UseTemplateSet{fonts={libertinus,sanskrit}}`、`\UseWriting{[tiro]devanagari}` 及相應的局部選擇均以 `sanskrit` 爲來源。全域依既有路由決定，局部以節點上的 `IMPEForced` 爲準。字體檔名及實際備援字形不決定語言。只指定通用 `devanagari`、印地語、拉丁轉寫或其他印度文字不會啓用這項處理。

引擎的原生斷詞早於 `pre_shaping_filter`。在 `impe.route` 已決定綁定後，依段落內的綁定、字體及語言收集連續文字。顯式斷點、空格、數字、標點等隔開各段。略過數學、原生 verbatim、水平盒、已有引擎斷點的相鄰片段，以及已載入天城體規則或指定不斷詞的語言。每個語言編號只在首次使用時查驗規則。若套件其後原地替換同一編號的規則，快取不會自動失效。IMPE 不更改 `\language`、hjcode 或斷詞回調，其他套件自行產生的斷點由該套件負責。

梵語與泰文共用規則前綴樹的讀取和最大權重匹配，分別快取。梵語以 Unicode 碼位計算左右最小長度 1 和 3。奇數權重只允許在獨立元音或輔音前斷行。virāma、ZWJ、ZWNJ 及 avagraha 保護後續基字，跨過附標，另保護以 virāma 收尾的末組。這些局部限制補足 nukta、吠陀重音與擴展附標的保護，不涉及正規化、構詞分析或完整的 UAX #14、#29。空的 discretionary 成本爲 75，普通空格優先，TeX 選擇實際斷行。未斷處應連同 HarfBuzz 填入的 `replace` 串列核對。梵語不插入伸縮膠，泰文仍使用原有伸縮膠。行寬短於不可分割的組合時仍可能溢出。

以同一輸出目錄編譯 `tests/sanskrit-{linebreaking,scope,writing,beamer,missing}.tex` 五份測例，再執行 `python tests/check_sanskrit.py <輸出目錄>`。Lua 驗證候選點、局部作用域、行盒和句讀，技術字符在塑形前直接測試，以免混淆字體覆蓋與斷點。Python 比對 PDF 中整詞與斷行文本的字形編號、未斷行位置及提取結果。另跑泰文與下列句讀回歸。

### 雙向文字及句讀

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
