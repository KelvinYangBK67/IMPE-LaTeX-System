\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextart_zh}[2026/12/01 v1.1.4 Compatibility alias for impeart_zh]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart_zh}}
\ProcessOptions\relax
\LoadClass{impeart_zh}
\makeatother
