\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impebeamer_zh}[2026/12/01 v1.1.4 Compatibility alias for impebeamer with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebeamer}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impebeamer}
\makeatother
