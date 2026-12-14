\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impereport_zh}[2026/12/14 v1.1.5 Compatibility alias for impereport with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impereport}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impereport}
\makeatother
