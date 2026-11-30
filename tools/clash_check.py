#!/usr/bin/env python3
"""Clash check + views for assembly() in cad/robot.scad.

Renders every placed part (assembly_items) alone to STL, intersects every pair
with manifold3d and fails on any overlap over 1 mm^3. Ghosts (bought parts) are
keep-outs only: the can counts against the can tabs, the others are skipped.
Also checks that all 3 wheels touch the floor (z = 0) within 0.5 mm, renders
docs/img/assembly_{front,side,top,bottom,iso}.png and writes docs/assembly_review.md.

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
GHOSTS = {"motor_l", "motor_r", "bearing", "l298n", "lm2596", "bank", "camera", "can"}
CAN_KEEPOUT = ("can_tab_", "tab_eye_")   # what the can is checked against
# Intended overlaps: (part, part) -> why. Bolts through their own holes go here.
ALLOWED = {}
# Parts that touch the floor, one entry per wheel; the first one rendered counts.
WHEELS = {"left drive": ["tire_l", "wheel_l"], "right drive": ["tire_r", "wheel_r"],
          "caster": ["caster_tire", "caster_wheel"]}
ROLLING = {"wheel_l", "tire_l", "wheel_r", "tire_r", "caster_wheel", "caster_tire", "caster_fork", "bearing"}
VIEWS = {   # openscad --camera eye x,y,z, center x,y,z; the camera end (+y) is the front
    "front": "0,1000,150,0,0,150",
    "side": "1000,0,150,0,0,150",
    "top": "0,0,1000,0,0,0",
    "bottom": "0,0,-1000,0,0,0",
    "iso": "700,700,600,0,0,150",
}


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


def parse_items(echo_text):
    m = re.search(r"ECHO: assembly_items = \[(.*?)\]", echo_text)
    if not m:
        raise RuntimeError("robot.scad did not echo assembly_items")
    return re.findall(r'"([^"]+)"', m.group(1))


def items(tmp):
    out = tmp / "items.echo"
    run(["-o", str(out)])
    return parse_items(out.read_text())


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


def views():
    IMG.mkdir(parents=True, exist_ok=True)
    for view, cam in VIEWS.items():
        run(["--imgsize=1200,900", "--colorscheme=Tomorrow", "--projection=o" if view != "iso" else "--projection=p",
             "--viewall", f"--camera={cam}", "-o", str(IMG / f"assembly_{view}.png")])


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
    lines += ["", "## Views", ""] + [f"![{v}](img/assembly_{v}.png)" for v in VIEWS]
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
                img = pool.submit(views)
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
