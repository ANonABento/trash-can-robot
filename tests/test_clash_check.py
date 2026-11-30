import os
import shutil
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import clash_check as cc  # noqa: E402


def test_parse_items():
    assert cc.parse_items('ECHO: assembly_items = ["board", "wheel_l"]\n') == ["board", "wheel_l"]
    with pytest.raises(RuntimeError):
        cc.parse_items("ECHO: nothing")
    assert cc.parse_items('ECHO: install_names = ["wheels", "eyes"]\n', "install_names") == ["wheels", "eyes"]


def test_ghosts_are_keep_outs_only():
    assert cc.checked("wheel_l", "tire_l")
    assert not cc.checked("motor_l", "motor_bracket_l")
    assert not cc.checked("can", "motor_l")
    assert cc.checked("can_tab_0", "can")
    assert not cc.checked("can", "board")


@pytest.mark.skipif(not (os.environ.get("OPENSCAD") or shutil.which("openscad")), reason="needs openscad")
def test_assembly_is_clean(tmp_path):
    names = cc.items(tmp_path)
    assert len(names) == len(set(names))
    meshes = {n: cc.render(n, tmp_path) for n in names}
    assert cc.clashes(meshes) == []
    assert all(abs(z) <= cc.FLOOR_TOL for _, z in cc.wheel_contact(meshes).values())
