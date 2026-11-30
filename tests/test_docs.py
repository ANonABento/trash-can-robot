"""Wiring and print docs cover every pin and every printed part."""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_wiring_lists_every_pin():
    pins = re.findall(r"^#define\s+(PIN_\w+)", (ROOT / "firmware/src/config.h.example").read_text(), re.M)
    doc = (ROOT / "docs/wiring.md").read_text()
    assert pins
    assert [p for p in pins if not re.search(rf"\b{p}\b", doc)] == []


def test_print_lists_every_part():
    m = re.search(r"^PARTS=\((.*?)\)", (ROOT / "cad/render.sh").read_text(), re.M)
    doc = (ROOT / "docs/print.md").read_text()
    assert [p for p in m.group(1).split() if not re.search(rf"\b{p}\b", doc)] == []


def test_readme_links_docs():
    readme = (ROOT / "README.md").read_text()
    assert "docs/wiring.md" in readme and "docs/print.md" in readme and "docs/bom.md" in readme and "docs/assembly.md" in readme


def test_bom_lists_every_metric_size():
    sizes = set(re.findall(r"\bM(\d+(?:\.\d+)?)\b", (ROOT / "cad/robot.scad").read_text()))
    bom = (ROOT / "docs/bom.md").read_text()
    assert sizes
    assert [s for s in sorted(sizes) if not re.search(rf"\bM{re.escape(s)}\b", bom)] == []


def png_width(path):
    head = path.read_bytes()[:24]
    assert head[:8] == b"\x89PNG\r\n\x1a\n", f"{path} is not a PNG"
    return int.from_bytes(head[16:20], "big")


def test_doc_images_exist_and_are_big():
    docs = [ROOT / "README.md", ROOT / "cad/README.md", *sorted((ROOT / "docs").glob("*.md"))]
    refs = [(d, (d.parent / src).resolve()) for d in docs
            for src in re.findall(r"!\[[^\]]*\]\(([^)\s]+)\)", d.read_text()) if not src.startswith("http")]
    assert any(p.name.startswith("install_") for _, p in refs)
    bad = [f"{d.name}: {p.relative_to(ROOT)}" for d, p in refs
           if not p.is_file() or p.stat().st_size < 50_000 or png_width(p) < 1200]
    assert bad == []
