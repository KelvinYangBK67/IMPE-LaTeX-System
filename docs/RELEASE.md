# 安裝和建製 IMPE 2.0.0

[English](RELEASE-en.md)

## 安裝及更新

將 Full 或 Core 解壓至新目錄。兩者均安裝到個人 TEXMF 的 `tex/latex/impe`。Full 另附[核准分發的字體](../font_licenses/AUDIT-2.0.0.md)。Core 需要 TeX Live 的 libertinus-fonts，中文另請依[字體說明](FONTS.md)配置。壓縮包附[八份起稿模板](../templates/README.md)，手冊和展示冊另行下載。

Windows 執行 `install.bat` 或 `.\install.ps1 -SkipVSCodePrompt`。Linux 和 macOS 執行 `sh ./install.sh`。從原始碼安裝時使用 `scripts/` 下的同名腳本。預設裝入 `~/texmf`，Windows 可用 `-TexmfRoot`，POSIX 可用第一個位置參數另選目錄。更新前請備份本機設定和自行取得的字體。從原始碼安裝的字體未必可以再分發。

在命令行執行 `kpsewhich impeart.cls` 和 `kpsewhich core/lua/impe-router.lua`，核對兩者都指向新安裝的位置。若仍讀到舊版，檢查 TEXINPUTS 和 TEXMF，必要時執行 `mktexlsr`。在模板目錄下執行 `latexmk -lualatex main.tex`。論文示例需要 Biber，泰文斷詞需要 hyphen-thai。Windows CP1252 下若 latexmk 4.90 破壞 Unicode 路徑，可直接調用 lualatex。使用 `\include` 時，請預建輸出子目錄。

Windows 執行 `.\install.ps1 -ConfigureVSCode` 可加入 LaTeX Workshop 的 **IMPE LuaLaTeX** 配方，修改前會備份設定。另指定設定檔可用 `.\configure_vscode.ps1 -Settings path/to/settings.json`。工作區設定可能優先。升級時請參閱[遷移指南](MIGRATING.md)。

## 在本機建製

Windows 上需備妥 TeX Live、Biber、texindy、裝有 PyMuPDF 和 fonttools 的 Python、[本機字體庫](../assets/FONT-LIBRARY.md)及展示冊另用的字體。請指定新的輸出目錄，預設的 `dist/` 會被清理。

```powershell
.\scripts\build_release.ps1 -OutputRoot tmp/candidate -KeepStage -SkipManualReproducibility
python tests/check_release_assets.py tmp/candidate
foreach ($suffix in '', '-en', '-de') {
    python tests/check_manual_pdf.py "tmp/candidate/impe-manual$suffix-2.0.0.pdf" tmp/candidate/impe-showcase-2.0.0.pdf
}
```

展示冊在第一遍 LuaLaTeX 後執行 Biber，第二遍後在輸出目錄執行 `texindy -L english -C utf8 -M impe-showcase-impe impe-showcase.idx`，第三遍排入索引。請核對末頁的索引詞及頁碼連結。

腳本先建製展示冊，再將同一份 PDF 附在各語言手冊之後，最後建立 full 和 core 兩個 ZIP。移去 `-SkipManualReproducibility` 會獨立建製兩次手冊並比對雜湊。`-KeepStage` 保留暫存目錄及驗證記錄。核對 PDF 後再更新倉庫中的正式副本。

Full 必須逐項核對清單和 SHA-256，字體變動須重新審覈。Core 不附字體。分別解壓安裝到空目錄，在倉庫以外用 `-recorder` 核實載入路徑。Full 試編 `tests/default-fonts.tex`，Core 試編 `tests/default-override.tex`，並執行 `python tests/check_installed_flow.py`。Windows 與 POSIX 入口須分別驗證。

已建好手冊時可用 `tests/run_regressions.ps1 -SkipRelease -SkipManualBuilds`。單獨測試前用 `python tests/prepare_cjk.py` 產生三個可辨識的字體子集。CI 的 `-PublicFonts` 以公開字體代替部分本機資源，不能據此核准發行字體。發行前核對日誌日期、套件版本、PDF、壓縮包雜湊、授權及跨平台結果。

## 雙向排版

用 `tlmgr install unibidi-lua luakeyval` 安裝依賴。若缺 reorder 或 resetlines，檢查 TeX Live 更新。執行時判斷接口是否可用。詳見[處理順序](../core/text/README.md)。升級時可按[上游說明](https://mirrors.ctan.org/macros/luatex/generic/unibidi-lua/README.md)，選用相同 Unicode 版本的 BidiTest.txt 和 BidiCharacterTest.txt，執行上游 l3build check。IMPE 的抽樣驗證不能替代完整的符合性測試。
