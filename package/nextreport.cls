\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextreport}[2026/12/01 v1.1.4 Compatibility alias for impereport]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impereport}}
\ProcessOptions\relax
\LoadClass{impereport}
\makeatother
