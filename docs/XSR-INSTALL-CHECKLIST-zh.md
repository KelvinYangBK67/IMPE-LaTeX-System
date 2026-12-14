# IMPE 1.1.5 開發版與 XSR 1.6 安裝驗證

Windows 安裝可選 LaTeX Workshop recipe。其他編輯器需設定主檔目錄為工作目錄，
由安裝的私有 Python 執行 `scripts/impe/impe_build.py`。單獨載入套件不會改變編輯器的命令。
Unix 的 Python 位於 `scripts/impe/xsr-venv/bin/python`。以下 PowerShell 範例假設使用預設安裝位置。

```powershell
$tools = Join-Path $HOME 'texmf/scripts/impe'
& "$tools/xsr-venv/Scripts/python.exe" "$tools/impe_build.py" --output-dir=build main.tex
```

1. 用 README 的例子測試相鄰 PNG、含 `title` 的 SVG 及聖書文。另以 `\UseFonts{khitan_small}` 和 `\KHS{𘬁𖿤𘬂𘬃}` 檢查契丹小字。
2. 確認有請求時先收集，再批次渲染，最後由 latexmk 執行 XeLaTeX 與必要的 Biber。XeLaTeX 應使用 `-no-shell-escape`。一般文件應略過收集並且不留下空的 `.xsr`。
3. 更新圖片或目錄字體後重新建製，檢查 `build/.xsr/main.responses.tex` 與 PDF。缺字體時檢查 `IMPE-XSR-FONT-MISSING` 和目錄路徑，缺圖片時檢查 `XSR-ASSET-MISSING`。
4. 收集和正式排版須提出相同請求。若條件依賴排版尺寸或生成中的外部輸入而使請求改變，請先固定輸入。動態產生的 `\include` 路徑可能需要預建輔助檔子目錄。
5. 需要顯式 shell 模式時，仍可在可信任的專案獨立選用。建製器不會修改 TeX Live 的全域策略。

## 歷史參考：IMPE 1.1.0 與 XSR 1.3

狀態：IMPE 1.1.0 內附 XSR 1.3。本清單保留作為 1.1.0 的本地安裝與驗證指引；
這份清單專門驗證 GitHub CI 無法替使用者確認的本地安裝環境。
CI 綠燈不代表已在使用者自己的電腦上完成本地安裝驗證。

## A. 準備（Windows PowerShell）

先確認 IMPE 工作目錄沒有需要保留的未提交修改：

    cd D:\Repositories\IMPE
    git status -sb
    git fetch origin
    git switch main
    git pull --ff-only origin main

使用已同步的 main 進行驗證；不需切回過時的整合分支。不要 reset --hard。

需要 XeLaTeX（建議 TeX Live 2026）、Python 3.11+ 及可用 pip。
首次建立虛擬環境時，pip 可能需要網路以獲取 XSR 的依賴。

## B. 驗證來源與安裝

    python scripts/check_xsr_vendor.py
    .\scripts\install.ps1
    kpsewhich impe.sty
    kpsewhich xsr-core.sty
    & "$HOME\texmf\scripts\impe\xsr-venv\Scripts\python.exe" -c "import xsr; print(xsr.__version__, xsr.__file__)"

預期：來源校驗通過；兩個 kpsewhich 路徑均指向同一份新安裝的
TEXMF（其中 xsr-core.sty 位於 tex/latex/impe/xsr/）；XSR Python
版本為 1.3，路徑位於專用 xsr-venv，不是全域 site-packages。
自定義 -TexmfRoot 時請相應替換以上路徑。

同時檢查安裝器生成的
$HOME\texmf\tex\latex\impe\impe-xsr-runtime.tex，確認其中使用的是
正確的私有 Python 執行檔案；原本使用者管理的 impe.local.tex
仍然保留。

## C. 從已安裝環境編譯（不依賴第二個 XSR 倉庫）

    New-Item -ItemType Directory -Force build | Out-Null
    xelatex -shell-escape -output-directory=build -interaction=nonstopmode -halt-on-error tests/xsr-installed-only.tex

預期生成 build/xsr-installed-only.pdf，log 出現
IMPE-PRIVATE-XSR-RUNNER-SELECTED。這份測試不需要額外的埃及或
契丹字體。

對真實二維字形編譯，確認相關 Noto 字體檔案位於 IMPE 設定的字體根目錄後：

    xelatex -shell-escape -output-directory=build -interaction=nonstopmode -halt-on-error tests/xsr-integration.tex

應產生 build/xsr-integration.pdf，沒有 XSR-UNAVAILABLE 或
XSR-FONT-MISSING。該測試的字體配置可能使用 repository fixture；
使用者自己的文章須另行檢查實際字體根目錄。

## D. 需要人工確認的事項

- 第一次安裝與第二次安裝都能成功，且不修改全域 Python 環境。
- 舊 IMPE 安裝升級後，普通排版、字體覆寫與既有 local override 未被破壞。
- 實際的中文論文段落內插入未編碼字形，檢查基線、行距與裁切。
- 埃及文控制符、契丹小字 U+16FE4 能正常二維排列，並可在 PDF 中視覺辨認。
- 在真實工作路徑（包括含空格或中文的資料夾）使用 -output-directory 成功。
- 關閉 shell-escape 時，按 XSR 預處理流程檢查輸出；core 封裝不內附字體。
- 在沒有網路的機器首次安裝，應有明確 pip 失敗提示；如需離線部署，
  需預先準備依賴 wheel，不能假定 core zip 已包含第三方 Python wheel。

## E. Unix／Linux

從 IMPE 倉庫執行：

    sh scripts/install.sh
    ~/texmf/scripts/impe/xsr-venv/bin/python -c "import xsr; print(xsr.__version__)"
    kpsewhich xsr-core.sty

需要 python3-venv 和 pip。明確選擇只裝 TeX：
IMPE_SKIP_XSR_PYTHON=1 sh scripts/install.sh。
在此模式下，不能宣稱 Python 渲染環境已自動配置。

## F. 完全隔離的本地安裝驗證（更嚴格）

上面的直接編譯在 IMPE 工作目錄內，TeX 仍可能優先讀取
./core、./catalog 與 ./modules 中的倉庫原始檔案。因此要對安裝
結果作最終確認，另開一個不含 IMPE 原始碼的目錄，複製測試文件
後再從該目錄編譯：

    cd D:\Repositories\IMPE
    New-Item -ItemType Directory -Force "$env:TEMP\impe-isolated-check" | Out-Null
    Copy-Item tests\xsr-installed-only.tex "$env:TEMP\impe-isolated-check\"
    Push-Location "$env:TEMP\impe-isolated-check"
    New-Item -ItemType Directory -Force build | Out-Null
    xelatex -shell-escape -output-directory=build -interaction=nonstopmode -halt-on-error xsr-installed-only.tex
    Pop-Location

預期日誌出現 IMPE-PRIVATE-XSR-RUNNER-SELECTED，並且 core、
catalog 與 modules 均從 C:/Users/.../texmf/tex/latex/impe/ 載入，
而不是 (./core/...)。此配置測試不需要埃及／契丹字體。

若要實際檢查二維字形，需把 xsr-integration.tex 和
tests/fixtures/xsr-square.svg 按原來相對路徑複製到隔離目錄；
還要先確認 \SetCatalogFontRoot 所指定的 Egyptian/Khitan
字體檔案確實存在。舊日誌的字體警告表示「沒有完成該字體的驗證」，
不應當視為自動渲染測試通過。

## G. PDF Unicode 提取驗證（1.0.8）

使用 PyMuPDF 或 Poppler 實際複製／提取 PDF，確認契丹小字
U+16FE4、埃及文格式控制符及其他補充平面字符仍保持原始序列。
文字層採用原子排版單位的 `/ActualText`，不覆蓋普通文字
的原生 `ToUnicode`；各閱讀器對 `/ActualText` 支援可能不同。

CI 的 `tests/unicode-text-extraction.tex` 另外驗證 TeX Live
提供的拉丁、希臘、西里爾、漢字與泰文字型的 PDF 提取結果。
這些檢查不能替所有外部字型作完整保證。
