# IMPE 2.0.0

[English](README-en.md)

請先解壓。Windows 用戶執行 `install.bat`，Linux 及 macOS 用戶執行 `sh ./install.sh`。
安裝後執行 `kpsewhich impeart.cls`，核對載入位置，從[八份模板](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/templates/README.md)中選一份，在其目錄下執行 `latexmk -lualatex main.tex`。論文模板還會調用 Biber。

Full 附帶核准分發的字體。Core 不附字體，請安裝 TeX Live 的 `libertinus-fonts`，中文另需尙古、霞鶩文楷 TC 和文津，或自行指定其他字體。手冊和展示冊請從[專案頁](https://github.com/KelvinYangBK67/IMPE-LaTeX-System)另行下載。
