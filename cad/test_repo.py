"""Generated CAD output stays out of git except stl/ (one STL per part, fresh), PNGs only in docs/img/, cad/ scripts only render.sh."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT_EXT = (".py", ".sh")
SHELVED = "Shelved (eyes = false)"


def tracked():
    return subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()


def parts():
    return re.search(r"^PARTS=\((.*)\)", (ROOT / "cad/render.sh").read_text(), re.M).group(1).split()


def source_hash():
    """sha256 of cad/robot.scad and everything it includes/uses, sorted by name; same as sources() in render.sh."""
    todo, seen = ["robot.scad"], set()
    while todo:
        f = todo.pop()
        if f not in seen:
            seen.add(f)
            todo += re.findall(r"^\s*(?:include|use)\s*<([^>]+)>", (ROOT / "cad" / f).read_text(), re.M)
    return hashlib.sha256(b"".join((ROOT / "cad" / f).read_bytes() for f in sorted(seen))).hexdigest()


def manifest():
    return json.loads((ROOT / "stl/manifest.json").read_text())


def test_stl_only_in_stl_dir():
    assert [f for f in tracked() if f.lower().endswith(".stl") and not f.startswith("stl/")] == []


def test_stl_dir_matches_parts():
    want = sorted(f"{p}.stl" for p in parts())
    assert sorted(f[4:] for f in tracked() if f.startswith("stl/") and f != "stl/manifest.json") == want
    assert sorted(f.name for f in (ROOT / "stl").iterdir() if f.name != "manifest.json") == want
    assert sorted(manifest()) == sorted(parts())


def test_stl_up_to_date():
    fresh = source_hash()
    stale = [p for p, entry in manifest().items() if entry["sha256"] != fresh]
    assert not stale, "STLs out of date: run ./cad/render.sh --release"


def test_relative_links_exist():
    broken = []
    for doc in [ROOT / "README.md", *sorted((ROOT / "docs").glob("*.md"))]:
        for target in re.findall(r"\]\(([^)\s]+)\)", doc.read_text()):
            path = target.split("#", 1)[0]
            if path and not re.match(r"[a-z]+:", path) and not (doc.parent / path).exists():
                broken.append(f"{doc.relative_to(ROOT)}: {target}")
    assert broken == []


def test_png_only_in_docs_img():
    assert [f for f in tracked() if f.lower().endswith(".png") and not f.startswith("docs/img/")] == []


def test_cad_scripts_only_render_sh():
    assert [f for f in tracked() if f.startswith("cad/") and f.endswith(SCRIPT_EXT) and f != "cad/render.sh"] == []


def test_print_order_lists_every_part():
    doc = (ROOT / "docs/print.md").read_text()
    order = doc.split("## Print order", 1)[1].split("\n|", 1)[0]
    shelved = table_parts(section(doc, SHELVED))
    assert [p for p in parts() if p not in shelved and f"[`{p}`](../stl/{p}.stl)" not in order] == []
    assert [p for p in shelved if f"(../stl/{p}.stl)" in order] == []
    assert doc.index("## Print order") < doc.index("\n|")


def section(doc, title):
    return doc.split(f"## {title}\n", 1)[1].split("\n## ", 1)[0]


def table_parts(text):
    return re.findall(r"^\|[^|]*\[(\w+)\]\(\.\./stl/\1\.stl\)", text, re.M)


def test_print_tables_split_parts():
    doc = (ROOT / "docs/print.md").read_text()
    assert re.findall(r"^## (.+)$", doc, re.M) == ["Print order", "Test prints", "Final parts", SHELVED]
    tests, final = table_parts(section(doc, "Test prints")), table_parts(section(doc, "Final parts"))
    shelved = table_parts(section(doc, SHELVED))
    assert sorted(tests + final + shelved) == sorted(parts())
    assert [p for p in tests + shelved if p in final] == []
    assert sorted(shelved) == ["eye", "eye_pupil", "eye_tab"]
    assert sorted(tests) == ["cam_fit_test", "gb_fit_test", "shaft_fit_test", "wheel_coupon"]
    assert "(wheel_test.md)" in section(doc, "Test prints")


def test_parts_sheet_has_every_part():
    sheet = re.search(r"^print_parts = \[(.*?)\];", (ROOT / "cad/robot.scad").read_text(), re.M | re.S).group(1)
    assert [p for p in parts() if f'"{p}"' not in sheet] == []
