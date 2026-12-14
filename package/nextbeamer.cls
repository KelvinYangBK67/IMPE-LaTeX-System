\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{nextbeamer}[2026/12/14 v1.1.5 Compatibility alias for impebeamer]

\makeatletter
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{impebeamer}}
\ProcessOptions\relax
\LoadClass{impebeamer}
\makeatother
