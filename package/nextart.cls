\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextart}[2026/12/01 v1.1.4 Compatibility alias for impeart]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart}}
\ProcessOptions\relax
\LoadClass{impeart}
\makeatother
