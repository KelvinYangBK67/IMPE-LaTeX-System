# Text direction in XeLaTeX

Font routing selects faces and maintains line breaking. The direction controller
consumes Unicode properties without reading font faces, fallbacks or class IDs.
The XeTeX adapter snapshots the original callbacks at the end of the preamble
and dispatches both routing and direction events. It owns the TeX--XeT run
primitives and native bidi interface hooks.

The generator preserves all 23 Unicode 18.0.0 Bidi_Class values. It incorporates
BidiBrackets.txt to retain opener identity, including the canonically equivalent
angle brackets. For a plain delimiter in an RTL run, the adapter uses its
BidiMirroring.txt counterpart in an isolated LTR box. Only that path performs
an explicit mirror. Delimiters owned by a font-routing class remain with its
existing callback and shaping path.

xeCJK can reinsert a scalar during fallback and temporarily replace transition
callbacks by its original class IDs. For example, the full-width slash may be
in the generic CJK class rather than a dedicated punctuation class. The adapter
preserves the IDs and internal transitions of xeCJK's registered CJK classes.
It identifies those classes by the xeCJK registry and projects other
transport IDs back to their original classes for xeCJK token lookahead.
The existing full-width punctuation classes supply ON, as does PoZheHao when
xeCJK registers it. The latter preserves the neutral direction of U+2014 and
U+2015 with PoZheHaoLigature enabled. The combining class
supplies NSM. Generic CJK classes supply L at their boundaries. A weak
character in a generic CJK class does not generate an independent direction
event, so the Unicode property table and the engine events differ there.

xeCJK can load either before IMPE or later in the LaTeX preamble. In both
cases the adapter snapshots the completed registry at begindocument/end.
Loading the package after the document has begun and arbitrary runtime
reassignment of classes are outside the supported setup. The two load-order
fixtures assert raw classes and callback identity and check FandolSong glyphs
in both LTR and RTL contexts.

The paragraph base defaults to LTR and is read from the native bidi scope at
paragraph initialization. Text and font changes only affect inline runs.
Standard list environments capture their direction when opened. The label
box uses an isolated controller frame with the list base, while the paragraph
uses the current scope. Only the label’s own horizontal list receives its
direction events. Nested boxes retain native explicit direction commands.
In a dot-separated RTL label, the levels appear in reverse order while each
digit group keeps its order (for example, 12.34. appears as .34.12).
Complex custom labels that require full weak and neutral resolution remain
covered by Issue #66. The Chinese layout uses
a two-em label inset and enumitem computes the hanging body offset. Native
direction nodes at an empty paragraph start are excluded from xeCJK's
math-to-CJK spacing rule to preserve the effect of noindent.

IMPEFormatNumber accepts a counter value or integer expression. The optional
system is western, arabic-indic or persian. This expandable formatter leaves
the counter untouched and can be used in a custom label or counter display.
For example: IMPEFormatNumber[persian]{value{enumi}}.
Native RTL and setRTL initialize an RTL base and still allow automatic LTR runs.
A numeric span within an RTL run can use a nested LTR segment, including simple
number separators. Interword glue between two numeric fields returns to the
surrounding RTL level so the fields follow RTL order. A matched closing bracket can return to the opener's run.
This handles cases such as LTR text enclosing Hebrew in parentheses. The PDF probe covers round and square delimiters, nesting, and brackets around
LTR text in an RTL paragraph. Complete UAX #9 N0 resolution still requires
paragraph context.

## Engine experiments

Compile tests/bidi-xetex-observation.tex with XeLaTeX. The transition from the
boundary into the shared AB class fires once for ABBA. Installing a same-class
transition hook raises the count to four, so the missing events are a property
of the current adapter, not an inherent inability to trigger on those tokens.
Capturing a paragraph by typesetting it in a box executes its macros. Replaying
the probe's macro increments its global counter again. Unboxing the shaped
native text does not expose the original scalar sequence through lastnodetype
or lastbox. These observations rule out resolving a paragraph from the current class transition stream and rule out naive
box-and-replay, without proving that another token-capture design is impossible.

Nested primitive hboxes reproduced mismatched direction nodes because the
parent and child lists shared runtime state. The adapter skips automatic events in restricted horizontal lists and lets
explicit native bidi scopes work there. LaTeX paragraph hooks save and restore
the active controller state for a nested paragraph in its own box. Ordinary paragraphs in p-column cells still get automatic handling.
Automatic direction inside arbitrary restricted boxes remains unfinished.
The late font fallback regression passes. Reassigning raw XeTeX classes or
registering new transport routes after the snapshot can still invalidate the
adapter's mapping. Package-specific callbacks that read or mutate raw class
numbers are outside the verified compatibility cases.

## Verification

Run python scripts/generate_unicode_bidi.py --check to verify reproducibility.
Run python tests/audit_bidi_vectors.py to sample 512 cases per Unicode 18.0.0
suite with a fixed seed. The test checks the emitted direction-level trace and
computes L2 ordering independently of the PDF. It exits nonzero on mismatches.
These are sampled diagnostics. Complete paragraph resolution including
embeddings, overrides, isolates, W1--W7, N0--N2 and per-line L1 processing still
requires a resolver with reliable scalar and layout boundaries.

Compile rtl-auto-runs.tex and bidi-box-mixed.tex and inspect the rendered PDFs
for mixed Chinese/Arabic, Hebrew/Syriac, numbers, native RTL, brackets and box
boundaries. Run tests/check_bidi_box_mixed.py with the rendered box fixture PDF to check
the painted character order using horizontal coordinates, and inspect the PDF
for glyph orientation and spacing. The independence fixture drives an external mixed
class without IMPE font routing, including both native RTL entry points.
