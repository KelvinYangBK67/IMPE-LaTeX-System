\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impereport_zh}[2026/12/01 v1.1.4 Compatibility alias for impereport with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impereport}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impereport}
\makeatother
