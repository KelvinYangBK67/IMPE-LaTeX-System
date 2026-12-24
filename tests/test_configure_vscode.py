"""Run with: python tests/test_configure_vscode.py"""
import json
from pathlib import Path
import os
import shutil
import stat
import subprocess
from tempfile import TemporaryDirectory
import unittest

ROOT = Path(__file__).resolve().parents[1]
HELPER = ROOT / "scripts/configure_vscode.ps1"
PS = Path(shutil.which("powershell.exe" if os.name == "nt" else "pwsh"))
RECIPE_NAME = "IMPE LuaLaTeX"
TOOL_NAME = "impe-lualatexmk"


def isolated(root):
    paths = [PS.parent]
    if os.name == "nt":
        paths.extend([Path(os.environ["SystemRoot"]) / "System32",
                      Path(shutil.which("texlua")).parent])
    env = dict(os.environ, PATH=os.pathsep.join(map(str, paths)), APPDATA=str(root), CI="1")
    for exe in ("python", "python3", "py", "pip", "pip3"):
        assert not shutil.which(exe, path=env["PATH"]), exe
    return env


def run_ps(root, script, *args):
    return subprocess.run([PS, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                           script, *args], env=isolated(root), cwd=root,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)


def configure(settings, latexmk):
    root = settings.parents[0]
    while not root.exists():
        root = root.parent
    result = run_ps(root, HELPER, "--settings", settings, "--latexmk", latexmk)
    if result.returncode == 2:
        raise ValueError(result.stdout)
    assert result.returncode == 0, result.stdout
    return b"already current" not in result.stdout


EXAMPLE = r'''{
  // Unrelated settings and comments must not be discarded.
  "editor.fontFamily": "Consolas",
  "latex-workshop.latex.tools": [
    {"name": "latexmk-xelatex", "command": "legacy-latexmk", "args": ["-xelatex"]}
  ],
  "latex-workshop.latex.recipes": [
    {"name": "old recipe", "tools": ["latexmk-xelatex"]}
  ],
  "latex-workshop.latex.recipe.default": "old recipe",
  "remote.SSH.remotePlatform": {"my-host": "linux"},
}'''


class ConfigureVSCodeTests(unittest.TestCase):
    def test_preserves_jsonc_comments_and_custom_settings(self):
        with TemporaryDirectory() as temp:
            settings = Path(temp) / "settings.json"
            settings.write_text(EXAMPLE, encoding="utf-8")
            changed = configure(settings, "C:/texlive/bin/latexmk.exe")
            self.assertTrue(changed)
            source = settings.read_text(encoding="utf-8")
            self.assertIn("// Unrelated settings", source)
            parsed = json.loads(source.replace("// Unrelated settings and comments must not be discarded.", "")
                                .replace('{"my-host": "linux"},', '{"my-host": "linux"}'))
            self.assertEqual(parsed["editor.fontFamily"], "Consolas")
            self.assertEqual(parsed["remote.SSH.remotePlatform"]["my-host"], "linux")
            self.assertEqual(parsed["latex-workshop.latex.recipe.default"], RECIPE_NAME)
            self.assertEqual(len(parsed["latex-workshop.latex.recipes"]), 2)
            self.assertEqual(len(parsed["latex-workshop.latex.tools"]), 2)
            tools = {tool["name"]: tool for tool in parsed["latex-workshop.latex.tools"]}
            self.assertIn(TOOL_NAME, tools)
            self.assertEqual(tools["latexmk-xelatex"]["command"], "legacy-latexmk")
            self.assertEqual(tools[TOOL_NAME]["cwd"], "%DIR%")
            self.assertNotIn("-shell-escape", " ".join(tools[TOOL_NAME]["args"]))
            self.assertIn("-lualatex", " ".join(tools[TOOL_NAME]["args"]))
            self.assertIn("-outdir=%OUTDIR%", tools[TOOL_NAME]["args"])
            self.assertEqual(len(list(Path(temp).glob("settings.json.impe-*.bak"))), 1)
            self.assertFalse(configure(settings, "C:/texlive/bin/latexmk.exe"))

    def test_creates_fresh_settings_and_keeps_user_outdir(self):
        with TemporaryDirectory() as temp:
            settings = Path(temp) / "Code" / "User" / "settings.json"
            self.assertTrue(configure(settings, "latexmk"))
            parsed = json.loads(settings.read_text(encoding="utf-8"))
            self.assertEqual(parsed["latex-workshop.latex.recipe.default"], RECIPE_NAME)
            self.assertNotIn("latex-workshop.latex.outDir", parsed)

    def test_fails_without_overwriting_invalid_settings(self):
        with TemporaryDirectory() as temp:
            settings = Path(temp) / "settings.json"
            settings.write_text('{"broken": }', encoding="utf-8")
            with self.assertRaises(ValueError):
                configure(settings, "latexmk")
            self.assertEqual(settings.read_text(encoding="utf-8"), '{"broken": }')


    def test_lossless_and_idempotent(self):
        for nl, bom in [("\n", b""), ("\r\n", b"\xef\xbb\xbf")]:
            with self.subTest(nl=nl), TemporaryDirectory() as d:
                path = Path(d) / "中文 日本語 ä" / "settings.json"
                path.parent.mkdir()
                lines = [
                    r'{ // "latex-workshop.latex.tools": []',
                    r'  "path": "C:\\a // /* */ \" https://example.org/,} 日本語",',
                    r'  "nested": [{"key":[true,false,null,-1.2e+3,]},],',
                    r'  "latex-workshop.latex.\u0074ools": [ /* keep */',
                    r'    {"name":"impe-xelatexmk-xsr","args":["-xelatex"]}, // legacy',
                    r'    {"name":"impe-lualatexmk-custom","env":{"x":"中"}}, ],',
                    r'  "latex-workshop.latex.recipes": [ // custom',
                    r'    {"name":"IMPE XeLaTeX + XSR","tools":["impe-xelatexmk-xsr"]},],',
                    r'  "latex-workshop.latex.outDir": "out", /* end */',
                    '}']
                original = bom + nl.join(lines).encode()
                path.write_bytes(original)
                exe = r"C:\我的 TeX\latexmk.exe"
                self.assertTrue(configure(path, exe))
                data = path.read_bytes()
                self.assertEqual(next(path.parent.glob("*.bak")).read_bytes(), original)
                self.assertTrue(data.startswith(bom + b"{"))
                self.assertTrue(data.endswith(b"}"))
                text = data.decode("utf-8-sig")
                self.assertIn(lines[0][1:], text)
                for line in lines[1:]:
                    for part in line.split("[", 1) if "latex-workshop.latex." in line else [line]:
                        self.assertIn(part, text)
                self.assertIn("C:/我的 TeX/latexmk.exe", text)
                self.assertNotIn("\n", text.replace(nl, ""))
                timestamp = path.stat().st_mtime_ns
                self.assertFalse(configure(path, exe))
                self.assertEqual((data, timestamp), (path.read_bytes(), path.stat().st_mtime_ns))
                self.assertEqual(len(list(path.parent.glob("*.bak"))), 1)

    def test_empty_and_update(self):
        with TemporaryDirectory() as d:
            for n, data in enumerate((b"", b"{}", b'{"a":1, // trailing\n}\n')):
                path = Path(d) / f"{n}.json"
                path.write_bytes(data)
                self.assertTrue(configure(path, "latexmk"))
                self.assertTrue(configure(path, "C:/TeX/latexmk.exe"))
                self.assertEqual(path.read_bytes().count(b'"command"'), 1)
                self.assertEqual(len(list(path.parent.glob(path.name + "*.bak"))), 2)

    def test_refuse_ambiguous_or_malformed(self):
        with TemporaryDirectory() as d:
            path = Path(d) / "settings.json"
            for data in [b'{"x":[1,', b'{"x":1,"\\u0078":2}', b'{"x":{"a":1,"a":2}}',
                         b'{"x":"\\q"}', b'{} /*', b'{}{}', b'{"x":01}', b'\xff', b'[]',
                         b'{"latex-workshop.latex.tools":{}}',
                         b'{"latex-workshop.latex.recipes":[false]}',
                         b'{"latex-workshop.latex.recipe.default":null}',
                         b'{"latex-workshop.latex.tools":[{"name":"impe-lualatexmk","command":"mine"}]}']:
                with self.subTest(data=data):
                    path.write_bytes(data)
                    with self.assertRaises(ValueError):
                        configure(path, "latexmk")
                    self.assertEqual(path.read_bytes(), data)
            self.assertFalse(list(path.parent.glob("*.bak")))
            path.write_bytes(b"{}")
            path.chmod(stat.S_IREAD)
            try:
                with self.assertRaises(ValueError):
                    configure(path, "latexmk")
                self.assertEqual(path.read_bytes(), b"{}")
            finally:
                path.chmod(stat.S_IREAD | stat.S_IWRITE)

    def test_external_save_after_backup(self):
        # Simulate an editor atomically saving a replacement between the
        # backup and the last content check. Never touch the real APPDATA.
        with TemporaryDirectory() as d:
            root = Path(d)
            path = root / "settings.json"
            path.write_bytes(b"{}")
            (root / "editor").write_bytes(b'{"concurrent":true}')
            driver = root / "race.ps1"
            driver.write_text(r"""
param($Helper, $Target)
function Write-Host($Message) {
    if ($Message -like 'Backup:*') {
        [IO.File]::Replace((Join-Path $PSScriptRoot 'editor'), $Target, [NullString]::Value)
    }
}
& $Helper -Settings $Target
exit $LASTEXITCODE
""", encoding="ascii")
            result = run_ps(root, driver, HELPER, path)
            self.assertEqual(result.returncode, 2, result.stdout)
            self.assertEqual(path.read_bytes(), b'{"concurrent":true}')
            self.assertEqual(next(root.glob("*.bak")).read_bytes(), b"{}")
            self.assertFalse(list(root.glob("*.tmp")))

    @unittest.skipUnless(os.name == "nt", "Windows installer")
    def test_installer_without_python(self):
        with TemporaryDirectory() as d:
            root = Path(d)
            tree = root / "臨時 texmf"
            path = root / "Code/User/settings.json"
            # Stage both release layouts, using a tiny font tree for Full.
            for flavor in ("core", "full"):
                stage = root / ("測試 " + flavor)
                shutil.copytree(ROOT / "package", stage)
                for folder in ("core", "catalog", "modules"):
                    shutil.copytree(ROOT / folder, stage / folder)
                for name in ("install.ps1", "install.bat", HELPER.name):
                    shutil.copy(ROOT / "scripts" / name, stage)
                if flavor == "full":
                    (stage / "assets/fonts").mkdir(parents=True)
                def install(*args):
                    result = run_ps(root, stage / "install.ps1", "-TexmfRoot", tree, "-NoRefresh", *args)
                    self.assertEqual(result.returncode, 0, result.stdout)
                    self.assertEqual((tree / "tex/latex/impe/core/lua/impe-router.lua").read_bytes(),
                                     (ROOT / "core/lua/impe-router.lua").read_bytes())
                    return result.stdout
                install()
                install("-SkipVSCodePrompt")
                self.assertFalse(path.exists())
                self.assertIn(b"configured", install("-ConfigureVSCode"))
                self.assertIn(b"already current", install("-ConfigureVSCode"))
                self.assertEqual(json.loads(path.read_bytes())["latex-workshop.latex.recipe.default"], RECIPE_NAME)
                path.write_bytes(b"{")
                self.assertIn(b"configuration failed", install("-ConfigureVSCode"))
                self.assertEqual(path.read_bytes(), b"{")
                path.unlink()


if __name__ == "__main__":
    unittest.main()
