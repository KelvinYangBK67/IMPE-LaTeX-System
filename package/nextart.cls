\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextart}[2026/12/14 v1.1.5 Compatibility alias for impeart]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impeart}}
\ProcessOptions\relax
\LoadClass{impeart}
\makeatother
