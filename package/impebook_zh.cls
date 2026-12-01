\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impebook_zh}[2026/12/01 v1.1.4 Compatibility alias for impebook with lang=zh]
\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebook}}
\ProcessOptions\relax
\LoadClass[lang=zh]{impebook}
\makeatother
