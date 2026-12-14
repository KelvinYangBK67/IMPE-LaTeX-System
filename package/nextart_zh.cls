\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextart_zh}[2026/12/14 v1.1.5 Compatibility alias for impeart_zh]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart_zh}}
\ProcessOptions\relax
\LoadClass{impeart_zh}
\makeatother
