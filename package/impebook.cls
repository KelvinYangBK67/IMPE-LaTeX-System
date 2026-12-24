\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impebook}[2026/12/14 v2.0.0 IMPE class for book]
\def\IMPEClassBase{book}
\def\IMPEClassBeamerTag{beamer}
\input{impe-class-options.tex}
\LoadClass{book}
\makeatletter
\let\IMPEUnsetAuthor\@author
\makeatother
\RequirePackage{impe}
