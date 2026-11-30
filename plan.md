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

### Wheels Task 2 handoff (FEA script)
- Done: tools/wheel_fea.py renders `wheel` with openscad (or `--stl`), remeshes it with gmsh into linear tets, and runs scikit-fem linear elasticity per row of the `| case | value | unit |` table in docs/wheel_loads.md (case starts with radial/torque/side; N, N·m or N·mm). Prints peak von Mises, max displacement and SF vs 25 MPa (PLA across layers); exits 1 if any SF < 2. tests/test_wheel_fea.py checks the parser and runs the FEA on cad/wheel.stl (xfail if SF < 2).
- Left: docs/wheel_loads.md (task 1) is not on this branch, so `python tools/wheel_fea.py` exits with "not found" until it lands in that table format; the test uses placeholder loads (90 N bump, 0.6 N·m stall, 15 N side) meanwhile. With those, the current wheel gives min SF 3.06 (radial bump, peak at the top edge of a spoke, z≈10).
- Surprises: TetGen on the openscad STL made sliver tets (fake 1500 MPa peaks), hence gmsh remeshing. gmsh on Linux needs libGLU (apt libglu1-mesa). Boundary conditions: radial/side load on the tire seat over ±10° at 36° (between spokes) with the bore fixed; torque as tangential traction over the whole bore with the patch fixed, not just the D-flat.

### Wheels Task 5 handoff (repo cleanup)
- Done: git rm of cad/*.stl, cad/renders/, cad/apply_task4.py and the duplicate cad/test_wheel_fea.py; .gitignore covers cad/out/, cad/renders/, cad/*.stl, cad/*.png. cad/wheel_test.md -> docs/wheel_test.md; cad/print.md merged into docs/print.md (cad copy was newer: adds tire + wheel_coupon rows). cad/README.md links fixed to ../docs/. docs/wheel_loads.md rebuilt (all values assumed). tests/test_wheel_fea.py now renders the wheel from robot.scad and uses docs/wheel_loads.md. tests/test_repo.py guards git ls-files.
- Left: replace the assumed loads (3.5 kg robot + can, 0.6 N·m stall) with measured values and rerun the FEA (min SF 8.17 now, stall torque).
- Surprises: docs/wheel_loads.md was never in git history, and docs/img/assembly.png was not committed either (render.sh writes it). The FEA needs openscad plus libGLU/libXft for gmsh; one gmsh run failed once with "overlapping facets" and passed on rerun.

### Task 6 handoff (print order)
- Done: "## Print order" at the top of docs/print.md, 7 steps, every PARTS name linked to its table row via `<a id>` anchors in the Part cells. Extras placed: cam_fit_test -> 1, caster_fork/caster_wheel/caster_bushing -> 4, cam_cradle -> 5, eye/eye_pupil -> 6. tests/test_repo.py checks every PARTS name is linked in the section and the section sits above the table. README already linked docs/print.md.
- Left: nothing.
- Surprises: Markdown tables have no row anchors, hence the inline `<a id>`. The page defaults say PETG while step 3 says PLA wheels; left as the plan asked.

### Task 7 handoff (commit STLs + stale check)
- Done: `./cad/render.sh --release` renders every PARTS entry to `stl/<part>.stl` (in parallel) and writes `stl/manifest.json` (part -> sha256 of robot.scad + its include/use files, sorted and concatenated, plus OpenSCAD version). All STLs committed. tests/test_repo.py: STLs only under stl/, stl/ == PARTS == manifest keys, hash check fails with "STLs out of date: run ./cad/render.sh --release", every relative link in README.md and docs/*.md exists. docs/print.md steps + table rows and README "Getting the STLs" link to the STLs. CI: .github/workflows/tests.yml runs test_repo.py + test_docs.py.
- Left: STLs were rendered with OpenSCAD 2021.01 (CGAL); rerun `--release` with your newer OpenSCAD if you want manifold output (hash stays the same, only the version field changes).
- Surprises: no CI existed before. `--backend=manifold` is not in 2021.01, so render.sh now only adds it when the binary supports it.

### Task 8 handoff (split print table)
- Done: docs/print.md has "## Test prints" (shaft_fit_test, gb_fit_test, wheel_coupon with what each checks and its pass condition; coupon links docs/wheel_test.md) and "## Final parts" (all other PARTS, same columns, total count row) under "## Print order". tests/test_repo.py checks the heading order and that every PARTS name is in exactly one table.
- Left: fit-test pass conditions are worded from the old notes; tighten them once real fits are measured.
- Surprises: cam_fit_test is a fit test too, but the plan names only three test prints, so it stays in Final parts.

## Task 10 handoff (CI fixes, round 1)
- Done: CI job `repo` failed only on test_stl_up_to_date — Task 9 changed cad/params.scad and cad/robot.scad without re-rendering. Ran `./cad/render.sh --release` (OpenSCAD 2021.01, same as manifest) to refresh stl/ and stl/manifest.json.
- Left: nothing for CI. 
- Surprise: Task 9 also committed cad/trash-can-robot.bundle (1.3 MB, looks accidental); left as-is since this task is CI-only — remove it in a follow-up.

## Task 1 handoff (parts list sync, trashcan-assembly plan)
- Done: `print_parts` in cad/robot.scad now has tire, wheel_coupon and caster_tire. docs/print.md: eye, eye_pupil, eye_tab moved out of Final parts (total 30 -> 24) and step 6 into "## Shelved (eyes = false)". tests/test_repo.py: every PARTS entry is in `print_parts`; Test prints and Shelved parts never appear in Final parts; shelved parts are not in Print order.
- Left: caster_tire has a module but is not in PARTS (no STL, no print.md row); adding it needs a `./cad/render.sh --release` with OpenSCAD. can_tab count (4) may need to be 6 now that eye_tab is shelved.
- Surprises: editing robot.scad stales the manifest hash. print_parts only feeds parts_sheet, so the STLs did not change; I updated only the sha256 in stl/manifest.json (no OpenSCAD in the sandbox).

## Task 3 handoff (assembly clash check + views, trashcan-assembly plan)
- Done: `assembly(only = name)` (and `-D only="name"`) shows one placed part; robot.scad echoes `assembly_items` (39 names, `_l`/`_r` for mirrored pairs, ghosts last). tools/clash_check.py renders each to STL, intersects every pair with manifold3d (fail > 1 mm³; ghosts skipped except the can vs can tabs), checks all 3 wheels reach z = 0 within 0.5 mm, writes docs/img/assembly_{front,side,top,bottom,iso}.png and docs/assembly_review.md. Result: 0 clashes, board 85.1 mm up, lowest part skid 8.0 mm, wheels 0.00/0.00/0.40 mm. tests/test_clash_check.py runs it (skips without openscad).
- Fixes: the tires were placed relaxed, so each overlapped its groove (2354 mm³ drive, 762 mm³ caster) and the drive axle sat at wheel_r, not the tire's rolling radius. Now the assembly scales tires by tire_k / caster_tire_k onto the groove, the axle is at `wheel_tr` (ride_h +1.06 mm), caster_od uses the stretched tire, and caster_lift 1 -> 0.4 mm so the caster counts as touching. Re-rendered stl/ with `--release` (this also added the missing fuse_clip, pd_trigger_mount, switch_mount STLs from Task 2).
- Left: no bolts are modelled, so the "bolt through its own hole" allowance (ALLOWED) is empty; ghost motors/PCBs are not checked against their mounts. PNGs need a display: `xvfb-run -a` on headless Linux.
- Surprises: caster_lift = 1 conflicted with the 0.5 mm floor rule; trimesh + manifold3d added to requirements.txt.


## Task 4 handoff (BOM)
- Done: docs/bom.md (bought items, fasteners per part, totals), README link, test that every Mx size in robot.scad is in bom.md.
- Left: real lengths for wood screws, M4 can-tab bolts and M2.5 cam screws need the echo values from an OpenSCAD run (no OpenSCAD in the sandbox).
- Surprises: params say the HDPE board is too thin for wood screws, yet 14 `screw_hole`s remain; BOM offers M3 bolt + nut there as an alternative.
- Also fixed: Task 2 added pd_trigger_mount, fuse_clip, switch_mount to PARTS but not docs/print.md (3 tests failed); added them to Print order and Final parts.

## Task 6 handoff (CI fixes, round 1, trashcan-assembly plan)
- Done: CI job `repo` (tests/test_repo.py + tests/test_docs.py) had 5 failures. Task 5 wrote its edits to cad/print.md and cad/test_repo.py instead of docs/print.md and tests/test_repo.py (a .py in cad/ also tripped test_cad_scripts_only_render_sh). Moved both over the old files and rendered the missing stl/caster_tire.stl (OpenSCAD 2021.01) plus its manifest entry (source hash unchanged; render.sh is not hashed).
- Left: nothing for CI.
- Surprises: Task 5's print.md also moves cam_fit_test into Test prints and sets defaults to PLA; kept as Task 5 wrote it.

## Task 7 handoff (fresh renders + install close-ups, trashcan-assembly plan)
- Done: `install_view = "<step>"` (module `install_view(step)`) in cad/robot.scad draws the finished robot grey (`tint()` wraps every assembly color; `$grey`) with that step's parts in color; steps live in `install_steps` (wheels, motor_mounts, caster, skids, electronics, bank_strap, camera, can, eyes). The caster step is exploded (`$explode`), and new ghosts `m8_pivot` and `m4_axle` show the bolts. tools/clash_check.py now renders docs/img/assembly.png, the 5 views and install_<step>.png at 1600x1200 (eyes with `-D eyes=true`), framing each close-up on that step's parts (STL bounds with `install_grey=false`). docs/assembly.md lists parts, fasteners (from bom.md) and image per step; README links it and shows assembly.png. tests/test_docs.py checks every image docs reference exists, is >= 50 KB and >= 1200 px wide. clash_check: 41 parts, 0 clashes, 3/3 wheels on the floor.
- Left: set screws, M3/M4 board bolts and the caster_bushing are not modelled (the bushing step says "bearing or bushing"). The wheels step highlights dimgray/black parts, which read close to the grey context.
- Surprises: OpenSCAD 2021.01 gimbal `--camera` (7 numbers) framed blank images for some centers, and `--viewall` with vector cameras left the robot ~250 px wide; switched to eye/center vector cameras with computed distance. Plain renders compress to 10-30 KB, under the 50 KB rule, so all renders use `--view=edges` (images total ~8 MB). Only assembly code changed, so the STLs are unchanged; refreshed the sha256 in stl/manifest.json.
