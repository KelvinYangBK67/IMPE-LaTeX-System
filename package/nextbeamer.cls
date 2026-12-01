\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextbeamer}[2026/12/01 v1.1.3 Compatibility alias for impebeamer]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebeamer}}
\ProcessOptions\relax
\LoadClass{impebeamer}
\makeatother
