\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impeart_zh}[2026/12/14 v1.1.5 Compatibility alias for impeart with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impeart}
\makeatother
