\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextbeamer}[2026/12/01 v1.1.4 Compatibility alias for impebeamer]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebeamer}}
\ProcessOptions\relax
\LoadClass{impebeamer}
\makeatother
