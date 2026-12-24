# Printing

## Print order

1. Fit tests: [`shaft_fit_test`](../stl/shaft_fit_test.stl), [`gb_fit_test`](../stl/gb_fit_test.stl), [`cam_fit_test`](../stl/cam_fit_test.stl). Adjust the sizes in `cad/params.scad` until the hub fits the motor shaft snugly and the gearbox holes line up (and the ESP32/camera sits in `cam_fit_test`), then reprint to confirm.
2. Wheel test piece: [`wheel_coupon`](../stl/wheel_coupon.stl). Do the hanging-weight test in [docs/wheel_test.md](wheel_test.md), and only go on if it passes.
3. Wheels and tires: [`wheel`](../stl/wheel.stl) in PLA and [`tire`](../stl/tire.stl) in TPU. Print the TPU slowly.
4. Drive parts: [`motor_bracket`](../stl/motor_bracket.stl), [`motor_cradle`](../stl/motor_cradle.stl), [`caster_mount`](../stl/caster_mount.stl), [`caster_fork`](../stl/caster_fork.stl), [`caster_wheel`](../stl/caster_wheel.stl), [`caster_tire`](../stl/caster_tire.stl) (TPU), [`caster_bushing`](../stl/caster_bushing.stl), [`skid`](../stl/skid.stl).
5. Electronics mounts: [`l298n_mount`](../stl/l298n_mount.stl), [`lm2596_mount`](../stl/lm2596_mount.stl), [`cam_cradle`](../stl/cam_cradle.stl), [`bank_strap`](../stl/bank_strap.stl), and the power holders [`pd_trigger_mount`](../stl/pd_trigger_mount.stl), [`fuse_clip`](../stl/fuse_clip.stl), [`switch_mount`](../stl/switch_mount.stl).
6. Can parts: [`can_tab`](../stl/can_tab.stl).
7. Weigh the parts as they come off the printer and write the total into [docs/wheel_loads.md](wheel_loads.md).

Parts come from `cad/render.sh` (`PARTS`); ready-made STLs are committed in `stl/` (linked above), already in print orientation; `./cad/render.sh --release` rebuilds them after a `cad/params.scad` change. Defaults: PLA (TPU for tires), 0.2 mm layers, 0.4 mm nozzle. Print the fit tests first and adjust `cad/params.scad` before printing full parts.

## Test prints

Print these first, at the settings of the part they stand in for.

| Part | Checks | Pass condition |
|---|---|---|
| <a id="shaft_fit_test"></a>[shaft_fit_test](../stl/shaft_fit_test.stl) | Wheel hub bore and set screw on the real motor D-shaft | Slides on by hand with no wobble, and the set screw locks it |
| <a id="gb_fit_test"></a>[gb_fit_test](../stl/gb_fit_test.stl) | Gearbox bolt circle and boss | Boss drops in and all bolts go in without forcing |
| <a id="wheel_coupon"></a>[wheel_coupon](../stl/wheel_coupon.stl) | Hub + one spoke + rim segment under a hanging weight, see [docs/wheel_test.md](wheel_test.md) | Holds the test load in [docs/wheel_test.md](wheel_test.md) without cracking |
| <a id="cam_fit_test"></a>[cam_fit_test](../stl/cam_fit_test.stl) | ESP32-CAM board pocket and lens hole of `cam_cradle` | Board drops in without forcing, does not rattle, and the lens sits centred in its hole |

## Final parts

| Part | Count | Orientation | Infill | Walls | Notes |
|---|---|---|---|---|---|
| <a id="motor_bracket"></a>[motor_bracket](../stl/motor_bracket.stl) | 2 | Flange on bed | 40% | 4 | Load-bearing |
| <a id="motor_cradle"></a>[motor_cradle](../stl/motor_cradle.stl) | 2 | Flat side on bed | 30% | 3 | |
| <a id="wheel"></a>[wheel](../stl/wheel.stl) | 2 | Hub face on bed | 40% | 5 | Hub wall ≥3 mm; M3 nut trap + set screw on the flat |
| <a id="tire"></a>[tire](../stl/tire.stl) | 2 | Flat face down (as exported) | 15% | 3 | TPU 95A; stretch on, inside notch over the seat bead |
| <a id="caster_mount"></a>[caster_mount](../stl/caster_mount.stl) | 1 | Flange on bed | 40% | 4 | |
| <a id="caster_fork"></a>[caster_fork](../stl/caster_fork.stl) | 1 | As exported | 40% | 4 | |
| <a id="caster_wheel"></a>[caster_wheel](../stl/caster_wheel.stl) | 1 | Side on bed | 30% | 3 | |
| <a id="caster_tire"></a>[caster_tire](../stl/caster_tire.stl) | 1 | Flat face down (as exported) | 15% | 3 | TPU 95A; stretch into the caster wheel groove |
| <a id="caster_bushing"></a>[caster_bushing](../stl/caster_bushing.stl) | 1 | Standing on end | 100% | 3 | Small; solid for wear |
| <a id="skid"></a>[skid](../stl/skid.stl) | 2 | Flat on bed | 30% | 3 | Tip-over guards |
| <a id="l298n_mount"></a>[l298n_mount](../stl/l298n_mount.stl) | 1 | Base on bed | 20% | 3 | |
| <a id="lm2596_mount"></a>[lm2596_mount](../stl/lm2596_mount.stl) | 1 | Base on bed | 20% | 3 | |
| <a id="cam_cradle"></a>[cam_cradle](../stl/cam_cradle.stl) | 1 | On its back (as exported) | 30% | 3 | |
| <a id="bank_strap"></a>[bank_strap](../stl/bank_strap.stl) | 2 | On its side (as exported) | 30% | 3 | |
| <a id="pd_trigger_mount"></a>[pd_trigger_mount](../stl/pd_trigger_mount.stl) | 1 | Plate on bed | 30% | 3 | PD trigger snaps in; 2x M3 to the board |
| <a id="fuse_clip"></a>[fuse_clip](../stl/fuse_clip.stl) | 1 | Plate on bed | 30% | 3 | Fuse holder snaps in; 2x M3 to the board |
| <a id="switch_mount"></a>[switch_mount](../stl/switch_mount.stl) | 1 | Wall down (as exported) | 30% | 3 | Rocker switch through the wall; 2x M3 to the board |
| <a id="can_tab"></a>[can_tab](../stl/can_tab.stl) | 8 | Flat on bed | 40% | 4 | Same part all round; the side pairs go on turned around. Reprint if yours are from before Dec 11 (these fit the measured 30 x 23 cm can on the holes already drilled) |
| **Total** | **31** | | | | |

## Shelved (eyes = false)

The eyes are off (`eyes = false` in `cad/params.scad`), so skip these for now. The STLs stay in `stl/` for when the eyes come back.

| Part | Count | Orientation | Infill | Walls | Notes |
|---|---|---|---|---|---|
| <a id="eye_tab"></a>[eye_tab](../stl/eye_tab.stl) | 2 | Flat on bed | 40% | 4 | Front tabs with eye stalk |
| <a id="eye"></a>[eye](../stl/eye.stl) | 2 | Face down | 15% | 2 | White |
| <a id="eye_pupil"></a>[eye_pupil](../stl/eye_pupil.stl) | 2 | Disc down | 100% | 2 | Black; press washer on |

No supports are needed in the exported orientations.
