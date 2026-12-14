\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextbook_zh}[2026/12/14 v1.1.5 Compatibility alias for impebook_zh]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebook_zh}}
\ProcessOptions\relax
\LoadClass{impebook_zh}
\makeatother
