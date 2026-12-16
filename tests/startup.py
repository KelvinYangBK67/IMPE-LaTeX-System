"""Cold output single-process probes. Run at the repository root."""
import json
import os
from pathlib import Path
from benchmark import measure

out = Path("tmp/startup")
out.mkdir(parents=True, exist_ok=True)
os.environ["TEXINPUTS"] = os.pathsep.join([".", "./package", ""])
for name, preamble in (
    ("article", r"\documentclass{article}"),
    ("fontspec", r"\documentclass{article}\usepackage{fontspec}\setmainfont{LibertinusSerif-Regular.otf}"),
    ("impe", r"\documentclass{impeart}"),
    ("override", r"\documentclass{impeart}\UseFont{cmu}[global]"),
):
    source = out / (name + ".tex")
    source.write_text(preamble + r"\begin{document}Hello.\end{document}")
    result = measure(["lualatex", "-no-shell-escape", "-halt-on-error",
                      "-interaction=nonstopmode", "-output-directory=" + str(out),
                      source.as_posix()], out / (name + ".txt"))
    print(json.dumps(dict(case=name, **result)), flush=True)
    assert result["status"] == 0
