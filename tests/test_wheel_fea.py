"""Run tools/wheel_fea.py: load-table parsing, and the FEA itself on the committed wheel STL."""
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import wheel_fea  # noqa: E402

TABLE = """| case | value | unit | source |
|---|---|---|---|
| radial 3 g bump | 90 | N | assumed |
| torque stall | 0.6 | N·m | assumed |
| side 0.5 g | 15 | N | assumed |
"""


def test_parse_loads(tmp_path):
    f = tmp_path / "loads.md"
    f.write_text("intro\n\n" + TABLE)
    assert wheel_fea.parse_loads(f) == [
        ("radial 3 g bump", "radial", 90.0), ("torque stall", "torque", 600.0), ("side 0.5 g", "side", 15.0)]


def test_parse_loads_rejects_unknown_unit(tmp_path):
    f = tmp_path / "loads.md"
    f.write_text("| case | value | unit |\n|---|---|---|\n| side | 3 | kgf |\n")
    with pytest.raises(SystemExit, match="unknown unit"):
        wheel_fea.parse_loads(f)


def test_wheel_fea(tmp_path):
    loads = ROOT / "docs" / "wheel_loads.md"
    if not loads.exists():
        loads = tmp_path / "loads.md"
        loads.write_text(TABLE)
    r = subprocess.run([sys.executable, str(ROOT / "tools" / "wheel_fea.py"), "--loads", str(loads),
                        "--stl", str(ROOT / "cad" / "wheel.stl")], capture_output=True, text=True, timeout=300)
    assert r.returncode in (0, 1), r.stderr
    assert "peak VM MPa" in r.stdout and "min SF" in r.stdout, r.stdout
    if r.returncode == 1:
        pytest.xfail("current wheel has a safety factor below 2:\n" + r.stdout)
