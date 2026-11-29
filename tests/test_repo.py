"""Generated CAD output stays out of git: no STLs, PNGs only in docs/img/, cad/ scripts only render.sh."""
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT_EXT = (".py", ".sh")


def tracked():
    return subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()


def test_no_stl():
    assert [f for f in tracked() if f.lower().endswith(".stl")] == []


def test_png_only_in_docs_img():
    assert [f for f in tracked() if f.lower().endswith(".png") and not f.startswith("docs/img/")] == []


def test_cad_scripts_only_render_sh():
    assert [f for f in tracked() if f.startswith("cad/") and f.endswith(SCRIPT_EXT) and f != "cad/render.sh"] == []


def test_print_order_lists_every_part():
    parts = re.search(r"^PARTS=\((.*)\)", (ROOT / "cad/render.sh").read_text(), re.M).group(1).split()
    doc = (ROOT / "docs/print.md").read_text()
    order = doc.split("## Print order", 1)[1].split("\n|", 1)[0]
    assert [p for p in parts if f"[`{p}`](#{p})" not in order] == []
    assert doc.index("## Print order") < doc.index("\n|")
