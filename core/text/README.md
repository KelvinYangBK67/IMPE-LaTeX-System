# Text direction internals

Font routing selects faces and maintains its existing line-breaking callbacks.
The Bidi Controller consumes semantic `ltr`, `rtl`, `neutral`, and `boundary`
events. It does not read font identities, writing-model metadata, or XeTeX class
numbers. Local font overrides do not suspend the controller.

The XeTeX Engine Adapter owns the shared inter-character transport. At the end
of the preamble it snapshots existing callbacks and refines a transport class
into `(original class, Unicode direction)` pairs. Unicode R/AL and non-strong
ranges are assigned precisely, even when an external class contains both LTR
and RTL characters. Original class numbers remain available for callback
lookup; they never determine direction. Font groups close before controller
callbacks run. This replaces block sampling and class-wide direction voting.

The first strong event chooses the paragraph base. An RTL outer segment stays
open across embedded LTR runs until paragraph end. Native bidi LTR/RTL scopes
and LR/RL/LRE/RLE commands provide author overrides; no public API is added.

## Validation and limits

`rtl-auto-runs.tex` checks mixed Chinese/Arabic, Hebrew, Syriac, and table cells.
`bidi-engine-independence.tex` loads no IMPE font router and deliberately places
Latin, Hebrew and a combining mark in one external class. Existing local-font,
shaping, routing-scalability and Thai line-breaking regressions also apply.

This is a first-strong run controller, not full UAX #9 paragraph resolution.
Weak numbers, paired brackets, directional isolates, leading neutrals and
arbitrary nested boxes still need a paragraph-level implementation for complete
Unicode bidi conformance. The adapter snapshots preamble registrations; changing
character classes or registering global routes after initialization is not
supported. Packages that inspect raw XeTeX class numbers at runtime may require
specific integration. Keep the PR Draft until these boundaries are reviewed.
