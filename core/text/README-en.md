# Bidirectional text

[繁體中文](README.md)

In pre_shaping_filter, `core/fonts/impe-fonts-bidi.tex` runs IMPE routing, then unibidi-lua for [UAX #9](https://www.unicode.org/reports/tr9/) resolution, then strips the twelve Bidi_Control characters. ZWJ and ZWNJ reach the shaper. Existing paragraph and box directions are respected. HarfBuzz handles mirroring for its fonts. The post_linebreak_filter calls resetlines.

Use `tests/rtl-auto-runs.tex` for node assertions, `tests/declared-bidi-audit.tex` for visual examples and `python tests/check_controls.py` for painted full stop positions in articles and slides and zero control widths.
