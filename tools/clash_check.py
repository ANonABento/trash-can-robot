#!/usr/bin/env python3
"""Clash check + views for assembly() in cad/robot.scad.

Renders every placed part (assembly_items) alone to STL, intersects every pair
with manifold3d and fails on any overlap over 1 mm^3. Ghosts (bought parts) are
keep-outs only: the can counts against the can tabs, the others are skipped.
Also checks that all 3 wheels touch the floor (z = 0) within 0.5 mm, renders
docs/img/assembly.png, assembly_{front,side,top,bottom,iso}.png and one close-up per install step
(install_<step>.png, step parts in color, the rest grey) and writes docs/assembly_review.md.

Usage: python tools/clash_check.py [--no-images]   (headless Linux: xvfb-run -a for the PNGs)
"""
import argparse
import itertools
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import manifold3d
import numpy as np
import trimesh

ROOT = Path(__file__).resolve().parent.parent
SCAD = ROOT / "cad" / "robot.scad"
IMG = ROOT / "docs" / "img"
REVIEW = ROOT / "docs" / "assembly_review.md"

MAX_OVERLAP = 1.0      # mm^3
FLOOR_TOL = 0.5        # mm
GHOSTS = {"motor_l", "motor_r", "bearing", "m8_pivot", "m4_axle", "l298n", "lm2596", "bank", "camera", "can"}
CAN_KEEPOUT = ("can_tab_", "tab_eye_")   # what the can is checked against
# Intended overlaps: (part, part) -> why. Bolts through their own holes go here.
ALLOWED = {}
# Parts that touch the floor, one entry per wheel; the first one rendered counts.
WHEELS = {"left drive": ["tire_l", "wheel_l"], "right drive": ["tire_r", "wheel_r"],
          "caster": ["caster_tire", "caster_wheel"]}
ROLLING = {"wheel_l", "tire_l", "wheel_r", "tire_r", "caster_wheel", "caster_tire", "caster_fork", "bearing", "m8_pivot", "m4_axle"}
VIEWS = {   # openscad --camera eye x,y,z, center x,y,z; the camera end (+y) is the front
    "front": "0,1100,190,0,0,190",
    "side": "1100,0,190,0,0,190",
    "top": "0,0,1100,0,0,0",
    "bottom": "0,0,-1100,0,0,0",
    "iso": "640,640,740,0,0,190",
}
HERO = "-560,700,640,0,0,170"   # docs/img/assembly.png, front left, for the README
# Close-ups look down from front right, or up from below when the step's parts sit mostly under the board.
LOOK_DOWN, LOOK_UP = (0.5, 0.7, 0.6), (0.6, 0.7, -0.5)
IMG_SIZE = "--imgsize=1600,1200"
SHELVED = {"eyes": ["-D", "eyes=true"]}   # install steps for parts that are off by default


def openscad():
    exe = os.environ.get("OPENSCAD") or shutil.which("openscad")
    if not exe:
        sys.exit("openscad not found; install it or set OPENSCAD")
    return exe


def run(args):
    r = subprocess.run([openscad(), *args, str(SCAD)], capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(f"openscad {' '.join(args)} failed:\n{r.stderr[-2000:]}")
    return r


def parse_items(echo_text, key="assembly_items"):
    m = re.search(rf"ECHO: {key} = \[(.*?)\]", echo_text)
    if not m:
        raise RuntimeError(f"robot.scad did not echo {key}")
    return re.findall(r'"([^"]+)"', m.group(1))


def items(tmp):
    out = tmp / "items.echo"
    run(["-o", str(out)])
    return parse_items(out.read_text())


def install_names(tmp):
    out = tmp / "install.echo"
    run(["-o", str(out)])
    return parse_items(out.read_text(), "install_names")


def render(name, tmp):
    stl = tmp / f"{name}.stl"
    run(["-D", f'only="{name}"', "-o", str(stl)])
    return trimesh.load_mesh(stl, force="mesh")


def checked(a, b):
    """Whether the pair a, b is checked for overlap."""
    ga, gb = a in GHOSTS, b in GHOSTS
    if not (ga or gb):
        return True
    if ga and gb:
        return False
    ghost, part = (a, b) if ga else (b, a)
    return ghost == "can" and part.startswith(CAN_KEEPOUT)


def to_manifold(mesh):
    m = manifold3d.Manifold(manifold3d.Mesh(
        vert_properties=np.asarray(mesh.vertices, dtype=np.float32),
        tri_verts=np.asarray(mesh.faces, dtype=np.uint32)))
    if m.status() != manifold3d.Error.NoError:
        raise RuntimeError(f"mesh is not a manifold: {m.status()}")
    return m


def overlap(ma, mb, ba, bb):
    lo, hi = np.maximum(ba[0], bb[0]), np.minimum(ba[1], bb[1])
    if np.any(lo >= hi):
        return 0.0
    return (ma ^ mb).volume()


def clashes(meshes):
    mans = {n: to_manifold(m) for n, m in meshes.items()}
    found = []
    for a, b in itertools.combinations(meshes, 2):
        if not checked(a, b) or frozenset((a, b)) in ALLOWED:
            continue
        v = overlap(mans[a], mans[b], meshes[a].bounds, meshes[b].bounds)
        if v > MAX_OVERLAP:
            found.append((a, b, v))
    return found


def wheel_contact(meshes):
    out = {}
    for wheel, names in WHEELS.items():
        name = next(n for n in names if n in meshes)
        out[wheel] = (name, float(meshes[name].bounds[0][2]))
    return out


def clearance(meshes):
    board = float(meshes["board"].bounds[0][2])
    low = min((float(m.bounds[0][2]), n) for n, m in meshes.items() if n not in ROLLING)
    return board, low


def install_camera(bounds, board_top):
    """Eye and center for a close-up: center of the parts' box, far enough to fit its diagonal."""
    lo, hi = np.asarray(bounds)
    c = (lo + hi) / 2
    d = np.asarray(LOOK_UP if c[2] < board_top else LOOK_DOWN)
    eye = c + d / np.linalg.norm(d) * (1.5 * float(np.linalg.norm(hi - lo)) + 60)
    return ",".join(f"{v:.1f}" for v in (*eye, *c))


def install_view(step, tmp, board_top):
    extra = SHELVED.get(step, [])
    stl = tmp / f"install_{step}.stl"
    run([*extra, "-D", f'install_view="{step}"', "-D", "install_grey=false", "-o", str(stl)])
    cam = install_camera(trimesh.load_mesh(stl, force="mesh").bounds, board_top)
    run([*extra, IMG_SIZE, "--colorscheme=Tomorrow", "--projection=p", "--view=edges", "-D", f'install_view="{step}"',
         f"--camera={cam}", "-o", str(IMG / f"install_{step}.png")])


def views(tmp):
    IMG.mkdir(parents=True, exist_ok=True)
    board_top = float(render("board", tmp).bounds[1][2])
    run([IMG_SIZE, "--colorscheme=Tomorrow", "--projection=p", "--view=edges", f"--camera={HERO}",
         "-o", str(IMG / "assembly.png")])
    with ThreadPoolExecutor(os.cpu_count() or 2) as pool:
        list(pool.map(lambda s: install_view(s, tmp, board_top), install_names(tmp)))
    for view, cam in VIEWS.items():
        run([IMG_SIZE, "--view=edges", "--colorscheme=Tomorrow", "--projection=o" if view != "iso" else "--projection=p",
             f"--camera={cam}", "-o", str(IMG / f"assembly_{view}.png")])


def review(found, wheels, clear):
    board, (low_z, low_name) = clear
    lines = ["# Assembly review", "",
             "Written by `python tools/clash_check.py` from `assembly()` in cad/robot.scad. "
             "Dimensions of bought parts are estimates, so a clean check is not a real fit.", "",
             "## Clashes", "",
             f"Every pair of placed parts, overlap over {MAX_OVERLAP:g} mm³ fails. Ghosts (bought parts: "
             f"{', '.join(sorted(GHOSTS))}) are skipped, except the can against the can tabs.", ""]
    if found:
        lines += ["| part | part | overlap (mm³) |", "|---|---|---|"]
        lines += [f"| {a} | {b} | {v:.1f} |" for a, b, v in found]
    else:
        lines.append("None.")
    lines += ["", "## Ground clearance", "",
              f"- Board underside: {board:.1f} mm above the floor.",
              f"- Lowest part under the board (wheels and caster left out): {low_name}, {low_z:.1f} mm.", "",
              "## Wheels on the floor", "",
              f"All 3 must reach z = 0 within {FLOOR_TOL:g} mm.", "",
              "| wheel | part | lowest z (mm) | ok |", "|---|---|---|---|"]
    lines += [f"| {w} | {n} | {z:.2f} | {'yes' if abs(z) <= FLOOR_TOL else 'NO'} |" for w, (n, z) in wheels.items()]
    lines += ["", "## Views", "", "Install close-ups per step: [assembly.md](assembly.md).", ""]
    lines += [f"![{v}](img/assembly_{v}.png)" for v in VIEWS]
    REVIEW.write_text("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--no-images", action="store_true", help="skip the PNG views")
    args = ap.parse_args()
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        names = items(tmp)
        with ThreadPoolExecutor(os.cpu_count() or 2) as pool:
            if not args.no_images:
                img = pool.submit(views, tmp)
            meshes = dict(zip(names, pool.map(lambda n: render(n, tmp), names)))
            if not args.no_images:
                img.result()
    found = clashes(meshes)
    wheels = wheel_contact(meshes)
    review(found, wheels, clearance(meshes))
    for a, b, v in found:
        print(f"CLASH {a} x {b}: {v:.1f} mm3")
    off = [w for w, (_, z) in wheels.items() if abs(z) > FLOOR_TOL]
    for w in off:
        print(f"OFF FLOOR {w}: lowest z {wheels[w][1]:.2f} mm")
    print(f"{len(names)} parts, {len(found)} clashes, {3 - len(off)}/3 wheels on the floor -> {REVIEW.relative_to(ROOT)}")
    return 1 if found or off else 0


if __name__ == "__main__":
    sys.exit(main())
