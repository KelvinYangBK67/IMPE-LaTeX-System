\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{impebeamer}[2026/12/14 v2.0.0 IMPE class for beamer]
\def\IMPEClassBase{beamer}
\def\IMPEClassBeamerTag{beamer}
\def\IMPEClassLayoutEn{beamer}
\def\IMPEClassLayoutZh{beamer_zh}
\input{impe-class-options.tex}
\ifIMPEClassAspectSeen\else
  \PassOptionsToClass{aspectratio=169}{beamer}
\fi
\LoadClass{beamer}
\usefonttheme{professionalfonts}
\RequirePackage{impe}

% Beamer themes accumulate. Keep the native canvas clean until an explicit
% full theme is requested, or the preamble ends. Queue only public style
% declarations. Restore the original commands before loading any package.
\ExplSyntaxOn
\tl_new:N \l__impe_beamer_pending_tl
\tl_new:N \l__impe_beamer_restore_tl
\cs_new_protected:Npn \__impe_beamer_defer:NN #1#2
  {
    \cs_new_eq:cN { __impe_native_\cs_to_str:N #1 : } #1
    \tl_put_right:Nn \l__impe_beamer_restore_tl
      { \cs_set_eq:Nc #1 { __impe_native_\cs_to_str:N #1 : } }
    \cs_set_protected:Npn #1 { #2 #1 }
  }
\cs_new_protected:Npn \__impe_beamer_select:n #1
  {
    \tl_use:N \l__impe_beamer_restore_tl
    \cs_set_eq:NN \__impe_beamer_default: \prg_do_nothing:
    #1
    \tl_use:N \l__impe_beamer_pending_tl
  }
\cs_new_protected:Npn \__impe_beamer_default:
  { \__impe_beamer_select:n { \usetheme{Ying} } }
\cs_new_protected:Npn \__impe_beamer_full:N #1
  { \__impe_beamer_select:n {} #1 }
\__impe_beamer_defer:NN \usetheme \__impe_beamer_full:N

\NewDocumentCommand \__impe_beamer_component: { m O{} m }
  { \tl_put_right:Nn \l__impe_beamer_pending_tl { #1[#2]{#3} } }
\clist_map_inline:nn { \usecolortheme,\usefonttheme,\useinnertheme,\useoutertheme }
  { \__impe_beamer_defer:NN #1 \__impe_beamer_component: }
\NewDocumentCommand \__impe_beamer_setting: { m t* m +m }
  {
    \tl_put_right:Nn \l__impe_beamer_pending_tl {#1}
    \IfBooleanT{#2}{\tl_put_right:Nn \l__impe_beamer_pending_tl {*} }
    \tl_put_right:Nn \l__impe_beamer_pending_tl { {#3}{#4} }
  }
\__impe_beamer_defer:NN \setbeamerfont \__impe_beamer_setting:
\__impe_beamer_defer:NN \setbeamercolor \__impe_beamer_setting:
\cs_new_protected:Npn \__impe_beamer_size:Nn #1#2
  { \tl_put_right:Nn \l__impe_beamer_pending_tl { #1{#2} } }
\__impe_beamer_defer:NN \setbeamersize \__impe_beamer_size:Nn
\cs_new_protected:Npn \__impe_beamer_add:Nnnn #1#2#3#4
  { \tl_put_right:Nn \l__impe_beamer_pending_tl { #1{#2}{#3}{#4} } }
\__impe_beamer_defer:NN \addtobeamertemplate \__impe_beamer_add:Nnnn
% Named templates may take further arguments, depending on the template.
\NewDocumentCommand \__impe_beamer_template: { m m o }
  {
    \IfNoValueTF{#3}
      { \__impe_beamer_template_body:Nnn #1{#2} }
      {
        \tl_put_right:Nn \l__impe_beamer_pending_tl { #1{#2}[#3] }
        \__impe_beamer_template_args:
      }
  }
\cs_new_protected:Npn \__impe_beamer_template_body:Nnn #1#2#3
  { \tl_put_right:Nn \l__impe_beamer_pending_tl { #1{#2}{#3} } }
\NewDocumentCommand \__impe_beamer_template_args: { o +g }
  {
    \IfValueT{#1}{\tl_put_right:Nn \l__impe_beamer_pending_tl { [#1] }}
    \IfValueT{#2}{\tl_put_right:Nn \l__impe_beamer_pending_tl { {#2} }}
    \IfValueTF{#1}{\__impe_beamer_template_args:}
      {\IfValueT{#2}{\__impe_beamer_template_args:}}
  }
\__impe_beamer_defer:NN \setbeamertemplate \__impe_beamer_template:
\AddToHook{begindocument/before}{\__impe_beamer_default:}
\ExplSyntaxOff
