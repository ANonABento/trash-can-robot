#!/usr/bin/env python3
"""Linear static FEA of the printed wheel for every load case in docs/wheel_loads.md.

Renders the `wheel` part with OpenSCAD, meshes it with gmsh (linear tets) and
solves linear elasticity with scikit-fem. Prints peak von Mises stress and the
safety factor against PLA's across-layer strength; exits 1 if any SF < 2.

Load table format in docs/wheel_loads.md (any markdown table with these columns):
    | case | value | unit | ...
`case` starts with `radial`, `torque` or `side`; unit is N, N·m or N·mm.
    radial: force toward the axis on the tire seat at the contact patch, bore fixed
    side:   axial force on the tire seat at the contact patch, bore fixed
    torque: tangential traction on the D bore, contact patch fixed (tire grip)
Units: mm, N, MPa. PLA is treated as solid and isotropic.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import gmsh
from skfem import Basis, ElementTetP1, ElementVector, FacetBasis, LinearForm, MeshTet, asm, condense, solve
from skfem.models.elasticity import lame_parameters, linear_elasticity, linear_stress

ROOT = Path(__file__).resolve().parent.parent
E_PLA = 3500.0          # MPa
NU_PLA = 0.36
STRENGTH = 25.0         # MPa, PLA across layers (plan R2); 40 MPa along layers
SF_MIN = 2.0
SHAFT_R = 3.0           # cad/params.scad shaft_d / 2
PATCH_HALF_DEG = 10.0   # contact patch half-angle on the tire seat


def openscad():
    exe = os.environ.get("OPENSCAD") or shutil.which("openscad")
    if not exe:
        sys.exit("openscad not found; install it or set OPENSCAD")
    return exe


def render_wheel(out):
    subprocess.run([openscad(), "-q", "-D", 'part="wheel"', "-o", str(out), str(ROOT / "cad" / "robot.scad")], check=True)


def tet_mesh(stl, size):
    """Remesh the STL surface (its long rotate_extrude slivers make bad tets) and fill it with tets."""
    gmsh.initialize()
    try:
        gmsh.option.setNumber("General.Terminal", 0)
        gmsh.merge(str(stl))
        gmsh.model.mesh.classifySurfaces(np.radians(40), True, True, np.pi)
        gmsh.model.mesh.createGeometry()
        loop = gmsh.model.geo.addSurfaceLoop([tag for _, tag in gmsh.model.getEntities(2)])
        gmsh.model.geo.addVolume([loop])
        gmsh.model.geo.synchronize()
        gmsh.option.setNumber("Mesh.MeshSizeMax", size)
        gmsh.option.setNumber("Mesh.MeshSizeMin", size / 3)
        gmsh.model.mesh.generate(3)
        tags, xyz, _ = gmsh.model.mesh.getNodes()
        _, conn = gmsh.model.mesh.getElementsByType(4)
    finally:
        gmsh.finalize()
    index = np.zeros(int(tags.max()) + 1, dtype=np.int64)
    index[tags.astype(np.int64)] = np.arange(len(tags))
    t = index[conn.astype(np.int64)].reshape(-1, 4)
    used, t = np.unique(t, return_inverse=True)
    return MeshTet(np.ascontiguousarray(xyz.reshape(-1, 3)[used].T), np.ascontiguousarray(t.reshape(-1, 4).T))


def parse_loads(path):
    if not path.exists():
        sys.exit(f"{path} not found; it holds the load cases (see the docstring for its format)")
    cases, cols = [], None
    for line in path.read_text().splitlines():
        if not line.strip().startswith("|"):
            cols = None
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        low = [c.lower() for c in cells]
        if "case" in low and "value" in low and "unit" in low:
            cols = (low.index("case"), low.index("value"), low.index("unit"))
            continue
        if cols is None or set(line.strip()) <= set("|-: "):
            continue
        name, value, unit = (cells[i] for i in cols)
        kind = name.lower().split()[0] if name else ""
        if kind not in ("radial", "torque", "side"):
            continue
        unit = unit.replace("·", "*").replace(" ", "").lower()
        scale = {"n": 1.0, "n*m": 1000.0, "nm": 1000.0, "n*mm": 1.0, "nmm": 1.0}.get(unit)
        if scale is None:
            sys.exit(f"{path}: unknown unit {unit!r} for case {name!r}")
        cases.append((name, kind, float(value) * scale))
    if not cases:
        sys.exit(f"{path}: no radial/torque/side rows in a | case | value | unit | table")
    return cases


def facets(mesh, test):
    bf = mesh.boundary_facets()
    mid = mesh.p[:, mesh.facets[:, bf]].mean(axis=1)
    return bf[test(mid)]


def solve_case(mesh, kind, value, patch_deg):
    e = ElementVector(ElementTetP1())
    ib = Basis(mesh, e)
    lam, mu = lame_parameters(E_PLA, NU_PLA)
    K = asm(linear_elasticity(lam, mu), ib)
    r_out = np.hypot(mesh.p[0], mesh.p[1]).max()
    a0 = np.radians(patch_deg)
    c = np.array([np.cos(a0), np.sin(a0), 0.0])

    def in_patch(m):
        ang = np.abs(np.angle(np.exp(1j * (np.arctan2(m[1], m[0]) - a0))))
        return (np.hypot(m[0], m[1]) > r_out - 3.0) & (ang < np.radians(PATCH_HALF_DEG))

    def in_bore(m):
        return np.hypot(m[0], m[1]) < SHAFT_R + 0.6

    patch, bore = facets(mesh, in_patch), facets(mesh, in_bore)
    if len(patch) == 0 or len(bore) == 0:
        sys.exit(f"{kind}: found {len(patch)} contact-patch and {len(bore)} bore facets; check the wheel geometry")
    loaded, fixed = (bore, patch) if kind == "torque" else (patch, bore)
    sb = FacetBasis(mesh, ElementTetP1(), facets=loaded)
    area = asm(LinearForm(lambda v, w: v), sb).sum()

    if kind == "torque":
        r_mean = asm(LinearForm(lambda v, w: np.hypot(w.x[0], w.x[1]) * v), sb).sum() / area
        q = value / (area * r_mean)

        @LinearForm
        def load(v, w):
            r = np.hypot(w.x[0], w.x[1])
            return q * (-w.x[1] / r * v[0] + w.x[0] / r * v[1])
    else:
        d = -c if kind == "radial" else np.array([0.0, 0.0, 1.0])
        q = value / area

        @LinearForm
        def load(v, w):
            return q * (d[0] * v[0] + d[1] * v[1] + d[2] * v[2])

    f = asm(load, FacetBasis(mesh, e, facets=loaded))
    u = solve(*condense(K, f, D=ib.get_dofs(facets=fixed).all()))
    grad = ib.interpolate(u).grad
    s = linear_stress(lam, mu)(0.5 * (grad + np.einsum("ij...->ji...", grad))).mean(axis=-1)
    vm = np.sqrt(0.5 * ((s[0, 0] - s[1, 1]) ** 2 + (s[1, 1] - s[2, 2]) ** 2 + (s[2, 2] - s[0, 0]) ** 2)
                 + 3 * (s[0, 1] ** 2 + s[1, 2] ** 2 + s[0, 2] ** 2))
    return vm.max(), np.abs(u).max()


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--loads", type=Path, default=ROOT / "docs" / "wheel_loads.md")
    ap.add_argument("--stl", type=Path, help="use this STL instead of rendering the wheel")
    ap.add_argument("--size", type=float, default=1.5, help="max tet edge length, mm")
    ap.add_argument("--patch-deg", type=float, default=36.0,
                    help="contact patch angle from +x; 36 = between the first two spokes")
    a = ap.parse_args(argv)
    cases = parse_loads(a.loads)
    with tempfile.TemporaryDirectory() as tmp:
        stl = a.stl or Path(tmp) / "wheel.stl"
        if not a.stl:
            render_wheel(stl)
        mesh = tet_mesh(stl, a.size)
    print(f"wheel mesh: {mesh.p.shape[1]} nodes, {mesh.t.shape[1]} tets; "
          f"PLA E={E_PLA:.0f} MPa, strength {STRENGTH:.0f} MPa (across layers)")
    print(f"{'case':<28} {'load':>12} {'peak VM MPa':>12} {'max |u| mm':>11} {'SF':>6}")
    worst = np.inf
    for name, kind, value in cases:
        vm, umax = solve_case(mesh, kind, value, a.patch_deg)
        sf = STRENGTH / vm
        worst = min(worst, sf)
        load = f"{value / 1000:.2f} N·m" if kind == "torque" else f"{value:.1f} N"
        print(f"{name[:28]:<28} {load:>12} {vm:>12.2f} {umax:>11.4f} {sf:>6.2f}{'  FAIL' if sf < SF_MIN else ''}")
    print(f"min SF {worst:.2f} (need >= {SF_MIN})")
    return 0 if worst >= SF_MIN else 1


if __name__ == "__main__":
    sys.exit(main())
