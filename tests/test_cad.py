"""Render every part listed in cad/render.sh and check each STL is a closed manifold."""
import os
import re
import shutil
import struct
import subprocess
from collections import Counter
from pathlib import Path

import pytest

CAD = Path(__file__).resolve().parent.parent / "cad"


def parts():
    m = re.search(r"^PARTS=\((.*?)\)", (CAD / "render.sh").read_text(), re.M)
    assert m, "PARTS=(...) not found in cad/render.sh"
    return m.group(1).split()


def openscad():
    exe = os.environ.get("OPENSCAD") or shutil.which("openscad")
    assert exe, "openscad not found; install it or set OPENSCAD"
    return exe


def triangles(path):
    data = path.read_bytes()
    if data[:5] == b"solid" and b"facet" in data[:400]:
        verts = [tuple(float(v) for v in n) for n in re.findall(rb"vertex\s+(\S+)\s+(\S+)\s+(\S+)", data)]
    else:
        (n,) = struct.unpack_from("<I", data, 80)
        verts = [struct.unpack_from("<3f", data, 84 + 50 * i + 12 + 12 * k) for i in range(n) for k in range(3)]
    return [verts[i:i + 3] for i in range(0, len(verts), 3)]


def bad_edges(tris):
    """A closed, consistently oriented manifold uses each directed edge once and its reverse once."""
    edges = Counter()
    for a, b, c in tris:
        for e in ((a, b), (b, c), (c, a)):
            edges[e] += 1
    return [e for e, n in edges.items() if n != 1 or edges.get((e[1], e[0]), 0) != 1]


@pytest.mark.parametrize("part", parts())
def test_part_renders_manifold(part, tmp_path):
    stl = tmp_path / f"{part}.stl"
    r = subprocess.run(
        [openscad(), "-D", f'part="{part}"', "-o", str(stl), str(CAD / "robot.scad")],
        capture_output=True, text=True, timeout=600,
    )
    log = r.stdout + r.stderr
    assert r.returncode == 0, log
    assert not re.search(r"^(ERROR|WARNING)", log, re.M), log
    assert "not a valid 2-manifold" not in log, log
    tris = triangles(stl)
    assert tris, f"{part}: empty STL"
    bad = bad_edges(tris)
    assert not bad, f"{part}: {len(bad)} non-manifold edges, e.g. {bad[:3]}"
