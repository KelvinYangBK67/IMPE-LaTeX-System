# 擴充 IMPE

[English](EXTENDING.md)

字體、版面與功能應優先透過 catalog 及命名明確的 module 擴充。
跨多個字族或文字系統共用的機制則實作於 `core/`。

## 新增一般字族

在 `catalog/impe-fonts-catalog.tex` 加入 `\FontRegisterFamily{...}`，設定
`id`、`defaultmode` 與所需的 `local`／`global` metadata。優先使用既有的
`script`、`language`、`features`、`unicodeblocks`、`inlinebehavior` 與 `layout`
欄位。選用本地字體庫中的檔案應透過 `\CatalogFontRoot` 定位。

註冊階段只保存字體名稱、路徑和樣式資料。測試時先確認純西文文件不會載入新增的字體，
再實際使用新文字、切換樣式並重複選用。為嚴格模式與允許備援的字族各驗證一次缺失檔案診斷。
見 `tests/lazy-fonts.tex` 與 `tests/check_installed_flow.py`。

同一字體若用於多種文字，應將字體資源與 Unicode 書寫系統設定檔
分開註冊，並使用 `\UseWriting`、`\DeclareWriting`、`\Font`、
`\Writing` 檢查綁定。既有 `\UseFont` preset 與專用局部命令仍照常使用。
實作位於 `core/fonts/impe-fonts-usewriting.tex` 及其樣式／備援模組。
詳見 [Writing API](USEWRITING-1.0.5.md)。

## 新增特定文字行為

先使用 catalog metadata 以及
`catalog/fonts/impe-font-range-profiles.tex` 的 range 宣告。需要專用 builder
或命令時，透過 `specialmodule` 加入帶 namespace 的
`modules/fonts/impe-font-<name>.tex`。通用路由規則歸於 core。

## 新增版面

在 `modules/layout/impe-layout-components.tex` 實作可重用的內部 component，
再於 `catalog/impe-layouts-catalog.tex` 使用 `\LayoutPresetRegister{...}`
註冊公開 preset。設定 `targets` 及適用的 `page`、`text`、`head`、`book` 或
`slides` component。兩種語言的版面參考文件都要記錄公開 id，並對每個宣告的 class
target 進行測試。

## 新增功能

將實作放在帶 namespace 的 `modules/features/impe-feature-<id>.tex`，並於
`catalog/impe-features-catalog.tex` 使用 `\FeatureCatalogEntry{id}{file}`
映射公開 id。若 alias 是刻意提供的公開名稱，可映射到同一 module。兩種語言的功能
參考文件都要記錄介面，並測試透過 `\UseFeature` 或 `\UseFeatures` 載入。

## 何時適合修改 Core

跨字體或文字系統共用的新機制應放入 `core/`。
`script`、`language`、`features`、`unicodeblocks`、`inlinebehavior`/layout metadata
或 `specialmodule` 的值由 catalog 或特殊模組表達。新通用機制可採用範圍
明確的 core 改動，並須加入回歸覆蓋。

## 測試與文件

若擴充行為需要長期保護，應加入最小回歸測試，並同步更新英文與繁體中文參考文件，
以及必要的手冊或 showcase。公開字體可用於跨平台回歸測試，發行包則依[核准字體清單](RELEASE.md)驗證。
