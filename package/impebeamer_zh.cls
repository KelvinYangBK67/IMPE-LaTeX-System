\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impebeamer_zh}[2026/12/14 v1.1.5 Compatibility alias for impebeamer with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebeamer}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impebeamer}
\makeatother
