"""Run against the 1.1.5 archive with PYTHONPATH pointing at vendor/xsr/src."""
from itertools import product
from pathlib import Path
import subprocess
import tempfile

from xsr.egyptian.egyptian_parser import EgyptianParser
from xsr.errors import XSRError


def tree(n):
    fields = [n.kind]
    if n.codepoint:
        fields.append(str(n.codepoint))
    return "(" + " ".join(fields + list(n.slots) + [tree(c) for c in n.children]) + ")"


parser = EgyptianParser()
inputs = ["".join(t) for length in range(1, 5)
          for t in product("𓀀𓁐𓐰𓐱𓐶𓐲𓐷𓐸𓐼𓐽", repeat=length)]
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "inputs.txt"
    path.write_text("\n".join(inputs), encoding="utf8")
    lines = subprocess.check_output(["texlua", "tests/parser.lua", path]).decode().splitlines()
    for text, line in zip(inputs, lines, strict=True):
        try:
            expected = tree(parser.parse(text).structure)
        except XSRError:
            expected = "invalid"
        assert line == expected, (text, line, expected)
print(len(inputs), "Egyptian tree/rejection comparisons passed")
