# ADR 001　IMPE 2.0 預設字體

[English](ADR-001-default-fonts-en.md)

2026 年 12 月 15 日通過，16 日修訂。適用於 impeart、impebook、impereport、impebeamer。

英文使用 Libertinus 的襯線、無襯線和等寬字體。中文另用尙古，斜體配霞鶩文楷 TC，缺字用文津。數學配置不變。若希望沿用 1.1.5 的西文字體，請先寫 `\UseFont{cmu}`。選擇這些字體兼顧覆蓋、字形及隨包分發條件，詳見[字體稽覈](../../font_licenses/AUDIT-2.0.0.md)。

尙古與文津同源於思源系列。文津部分字採用中國大陸字形，罕用字暫接受這一差異。預設只嘗試尙古及文津相應平面，均無字才提示。已安裝的日韓字體、Fandol、Noto 不會自動加入。使用者顯式選定的重疊區段依宣告先後選字。HaranoAji 僅用於西夏文標點，中易字體須另備。

類別載入時註冊次序，延至 begindocument/before 才設定 NFSS。明確指定西文主字體後清除待用預設，保留各字族的 fontspec 覆寫。先找字體根目錄，再查 kpathsea，系統名稱由 fontspec 處理。CJK 按需載入。Full 內附八款 Libertinus、四款尙古、文楷 TC v1.530 Regular 和 Medium、文津 v2.010 P0、P2、P3。朱雀可用於 `italic=zhuque`。Core 詳見[字體配置](../FONTS.md)。

文楷缺字或缺檔時，按同一段落或文字盒中的綁定、樣式與斜體作用域，在塑形斷行前統一改用 95% 正體。空格、標點、拉丁文和換行不分割判斷，嵌套字重分開處理。數學與強制局部字體保留原選擇。異體字選擇符跟隨基字，保守地改用正體，實際變體仍需字體支持。`tests/chinese-scale.tex` 可比較 90% 與 95%，後者與原字高較接近，基線與行距不動。粗斜體退回尙古粗體。文津僅有正體，不合成字重。
