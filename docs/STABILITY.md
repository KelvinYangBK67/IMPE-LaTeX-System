# IMPE 2.x compatibility

[繁體中文](STABILITY-zh.md)

## Public interfaces

The four classes, `lang` option and `impe` package are the document entry
points. The supported authoring surface includes `\UseTemplateSet`,
[layout controls](LAYOUTS.md), [feature IDs and aliases](FEATURES.md),
[font presets, shortcuts and Writing Profiles](FONTS.md), and the documented
inline glyph and stack commands. Catalog extensions use the registration
interfaces described in [Extending IMPE](EXTENDING.md).

## What a document can rely on

Explicit choices take priority over class defaults. The first explicit choice
wins within a priority tier. A local binding ends with its group. Activating
a script prepares its route or shortcut. Check file availability by typesetting
the script. Invalid declarations can fail earlier. See [migration from 1.x](MIGRATING.md)
for retired entry points and replacement commands.

## What can vary

A font revision, TeX update or changed default can affect glyph selection,
line breaks, PDF object numbers and page count. For a fixed edition retain
the source, font versions, TeX environment and final PDF. Internal expl3
names, Lua tables, callback order, cache keys and generated NFSS names can
change. Extend through the catalog and native package APIs.

Use LuaLaTeX. Windows and Linux are CI targets. Check local fonts and tools on
macOS. Vertical commands rotate inline word boxes. Choose a regional Han
profile explicitly. The SVG reader implements a limited path vocabulary.
See [build verification](RELEASE.md) for what the public fixtures cover.
