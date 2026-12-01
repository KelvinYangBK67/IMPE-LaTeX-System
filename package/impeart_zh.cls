\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impeart_zh}[2026/12/01 v1.1.3 Compatibility alias for impeart with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impeart}
\makeatother
