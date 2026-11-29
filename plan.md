# Trash-can robot: finish CAD, print, wire

## Handoff — Task 3: Render check
- Done: tests/test_cad.py renders every part in cad/render.sh PARTS with openscad and fails on non-zero exit, any ERROR/WARNING line, or an STL with open/non-manifold edges (directed-edge check, no extra deps). All 19 parts pass.
- Left: nothing for R3. Run with `python -m pytest -q tests/test_cad.py`; needs openscad on PATH or `OPENSCAD=...`.
- Surprises: no part needed fixing. Test omits render.sh's `--backend=manifold` because Debian's openscad 2021.01 lacks it; CGAL output passes anyway.
