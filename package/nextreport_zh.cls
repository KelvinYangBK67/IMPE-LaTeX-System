\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextreport_zh}[2026/12/01 v1.1.4 Compatibility alias for impereport_zh]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impereport_zh}}
\ProcessOptions\relax
\LoadClass{impereport_zh}
\makeatother
