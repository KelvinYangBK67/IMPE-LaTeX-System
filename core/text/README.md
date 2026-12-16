# Text direction

The pre-shaping callback in core/lua/impe-router.lua reads Unicode bidi
ranges from the generated catalog and emits paired LuaTeX direction nodes.
The paragraph direction determines which runs need explicit nodes. Manual
direction spans carry a scoped attribute. core/fonts/impe-fonts-bidi.tex
defines the public commands and loads impe-list-context.tex for list labels.

Run tests/rtl-auto-runs.tex for node assertions and declared-bidi-audit.tex
for visual checks. Neutral punctuation, numbers within opposite-direction
runs and nested embeddings still require review against the reference.
This implementation covers a subset of UAX #9.
