# 雙向排版

[English](README-en.md)

`core/fonts/impe-fonts-bidi.tex` 在 pre_shaping_filter 先調用 IMPE 路由，再交給 unibidi-lua 依 [UAX #9](https://www.unicode.org/reports/tr9/) 解出方向，最後才移除十二個 Bidi_Control 字符。ZWJ、ZWNJ 仍須交給塑形器。段落或文字盒已有方向時沿用該方向。HarfBuzz 字體的鏡像由 HarfBuzz 處理。斷行後在 post_linebreak_filter 執行 resetlines。

`tests/rtl-auto-runs.tex` 檢查節點，`tests/declared-bidi-audit.tex` 提供排印示例。`python tests/check_controls.py` 比對文章及簡報中句號的實際位置，並核對控制字符不佔寬度。
