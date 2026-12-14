\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextbook}[2026/12/14 v1.1.5 Compatibility alias for impebook]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebook}}
\ProcessOptions\relax
\LoadClass{impebook}
\makeatother
