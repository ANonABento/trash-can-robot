# Trash-can robot: finish CAD, print, wire

## Handoff — Task 3: Render check
- Done: tests/test_cad.py renders every part in cad/render.sh PARTS with openscad and fails on non-zero exit, any ERROR/WARNING line, or an STL with open/non-manifold edges (directed-edge check, no extra deps). All 19 parts pass.
- Left: nothing for R3. Run with `python -m pytest -q tests/test_cad.py`; needs openscad on PATH or `OPENSCAD=...`.
- Surprises: no part needed fixing. Test omits render.sh's `--backend=manifold` because Debian's openscad 2021.01 lacks it; CGAL output passes anyway.

## Handoff — Task 4: Motor PWM ramp
- Done: firmware/src/ramp.h has pure `ramp(current, target, max_step)`; motorTask steps both motors toward the command by MOTOR_ACCEL_STEP every 10 ms tick (config.h.example, default 5 ≈ 0.5 s to full). Native env + Unity tests in firmware/test/test_ramp; `cd firmware && pio test -e native` passes (7 cases).
- Left: device build (`pio run -e esp32s3`) on the user's machine. Existing firmware/src/config.h needs the MOTOR_ACCEL_STEP line added; main.cpp #errors without it.
- Surprises: ramp also applies to stops and the failsafe, so stopping from full takes ~0.5 s at step 5 (helps the tip risk, finding 4). Set 0 to disable.

### Task 5 handoff (wiring + print docs)
- Done: docs/wiring.md (bank → 12V PD trigger → 3A fuse → L298N + 1000µF cap, LM2596 5V → ESP32, all PIN_ defines, shared ground), docs/print.md (all PARTS with count/orientation/infill/walls), README links, tests/test_docs.py keeps both in sync.
- Left: confirm can_tab/skid counts against the assembly render; 3A fuse is a choice, not measured.
- Surprises: camera pins are board traces, so only the six motor signals need wires.

### Polish Task 1 handoff (repo cleanup)
- Done: removed committed cad/wheel.stl, cad/shaft_fit_test.stl, cad/gb_fit_test.stl and cad/renders/; README Wiring section now points to `cad/render.sh` → `cad/out/`.
- Left: nothing for R1.
- Surprises: `cad/out/` was already in .gitignore, so no change there.
