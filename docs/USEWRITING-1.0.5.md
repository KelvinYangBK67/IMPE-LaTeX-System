# Writing 與字體選擇

[English](USEWRITING-1.0.5-en.md)

檔名中的 1.0.5 是這套接口首次出現的版本。下文以 2.0.0 爲準。

## 先看兩個例子

```tex
\UseTemplateSet{fonts={shanggu}}
\UseFont{japanese,korean}
\UseWriting{[tiro]devanagari,[naskh]arabic}
\DeclareWriting{my-han}{[shanggu,stylemap=full,italic=zhuque]chinese}
```

正文直接輸入漢字、假名和諺文，分別用尙古、日文和韓文字體。前兩行對調，漢字也先用日文字體。三個全域入口都按書寫順序處理，在每段重疊範圍內先宣告的優先。類別隱式預設排在使用者的選擇之後，自己寫出原來的預設時，按這一次的次序加入。重複寫不會重新排序。

```tex
\Font{my-han}{漢字}
\Font{mongolian}[writing=vertical]{ᠮᠣᠩᠭᠣᠯ}
\Writing{[tiro]devanagari}{संस्कृतम्}
\JP{漢字の研究}
```

`\DeclareWriting{名稱}{設定}` 只儲存設定。`\Font{名稱}[覆寫]{文字}` 和 `\Writing{設定}{文字}` 只在參數內選用一套設定，內層結束即回到外層。內建簡寫無須預先調用 `\UseFont`。局部可只填 `file=lmroman10-regular.otf` 這類來源，省略文種後不會附帶特殊處理。全域須有區段設定，不支援全域豎排。`\MOv[0pt]{文字}` 的選項是局部位移。

同一次局部調用只接受一項設定。該資源用於整個文字參數，並不只用於設定檔列出的碼位。局部字體的快取以完整設定和本次覆寫爲準。`\SA`、`\MO` 等簡寫仍可直接用。全域宣告則按設定檔的覆蓋範圍處理。若把不含文種的設定存成名字，可以用 `\Font` 調用，卻不能拿來作全域路由。

## 設定與資源

`\UseWriting{[資源,選項]文種}` 可在方括號與花括號之外用逗號分隔多項。只有方括號內的第一項可以省略鍵名。字體包別名、`font=系統字體名稱`、`file={字體路徑}` 三選一。省略資源時查文種的預設值。`writing` 可選 horizontal 或受支持的局部 vertical。

`stylemap=native` 保留原系列樣式。`full` 亦可使用跨字族的歷史搭配。basic、cmu、times、gentium、charis、libertinus、latinmodern 預設 full，其餘預設 native。因此若想沿用尙古預設的文楷斜體，可明寫 `[shanggu,stylemap=full]chinese`。另指定的 bold、italic、bolditalic、sans、sansbold、sansitalic、sansbolditalic、mono、monobold 優先，值可用 normal 或已註冊的樣式別名。

`han` 包含漢字及 CJK 標點。`chinese` 增加注音，`japanese` 增加假名，`korean` 增加諺文。`greek` 排除科普特字母 U+03E2 至 U+03EF。`basic` 涵蓋拉丁、希臘與西里爾字母。`devanagari` 和 `arabic` 是文種，tiro 和 naskh 是資源。字體包決定字面，文種決定涵蓋區段及塑形方式。`jurchen`、`seal`、`proto-cuneiform` 要另指定字體。完整對照見[手冊附錄](../manual/zh/impe-manual.pdf)。

區段表取自 UCD 18.0.0，庫中另有 69 項設定檔、85 項資源及字族別名和 59 項字體預設。更新區段表並不自動增添設定檔。譬如 `sanskrit` 是預設，`devanagari` 纔是文種。`latin`、`greek` 和 `cyrillic` 均預設用 `basic`。`coptic` 除科普特區段外，還包括上述從希臘文中劃出的字母。`mongolian` 包括補充區段，預設使用 `mnglwhite`。區段、塑形和局部豎排等處理隨設定檔選定，字面和缺字備援則取決於資源。Lua 在 luaotfload 塑形前選字。

## 備援和驗證

先查當前字體的樣式矩陣，再查同一範圍內符合條件的候選字體。顯式重疊的漢字區段可跨地區補字，局部指定仍保留地區限制。文津按平面選字，並非樣式替換。詳見[字體說明](FONTS.md)。日誌的 `Glyph fallback` 列出碼位和原綁定，下一行 `Using` 標示補字來源。

維護時分別核對 Unicode 區段、文種、字體包及預設 ID。更新區段表可用 `python scripts/generate_unicode_blocks.py --download`。以 `tests/check_route_order.py`、`tests/fallback-profile-identity.tex`、`tests/check_fallback_cjk_matrix.py` 驗證選字、設定檔及樣式。
