# Printing

## Print order

1. Fit tests: [`shaft_fit_test`](#shaft_fit_test), [`gb_fit_test`](#gb_fit_test), [`cam_fit_test`](#cam_fit_test). Adjust the sizes in `cad/params.scad` until the hub fits the motor shaft snugly and the gearbox holes line up (and the ESP32/camera sits in `cam_fit_test`), then reprint to confirm.
2. Wheel test piece: [`wheel_coupon`](#wheel_coupon). Do the hanging-weight test in [docs/wheel_test.md](wheel_test.md), and only go on if it passes.
3. Wheels and tires: [`wheel`](#wheel) in PLA and [`tire`](#tire) in TPU. Print the TPU slowly.
4. Drive parts: [`motor_bracket`](#motor_bracket), [`motor_cradle`](#motor_cradle), [`caster_mount`](#caster_mount), [`caster_fork`](#caster_fork), [`caster_wheel`](#caster_wheel), [`caster_bushing`](#caster_bushing), [`skid`](#skid).
5. Electronics mounts: [`l298n_mount`](#l298n_mount), [`lm2596_mount`](#lm2596_mount), [`cam_cradle`](#cam_cradle), [`bank_strap`](#bank_strap).
6. Can and face parts: [`can_tab`](#can_tab), [`eye_tab`](#eye_tab), [`eye`](#eye), [`eye_pupil`](#eye_pupil).
7. Weigh the parts as they come off the printer and write the total into [docs/wheel_loads.md](wheel_loads.md).

Parts come from `cad/render.sh` (`PARTS`); STLs land in `cad/out/stl/` already in print orientation. Defaults: PETG, 0.2 mm layers, 0.4 mm nozzle. Print the fit tests first and adjust `cad/params.scad` before printing full parts.

| Part | Count | Orientation | Infill | Walls | Notes |
|---|---|---|---|---|---|
| <a id="shaft_fit_test"></a>shaft_fit_test | 1 | As exported, flat on bed | 20% | 4 | Check wheel hub on the real D-shaft |
| <a id="gb_fit_test"></a>gb_fit_test | 1 | As exported, flat on bed | 20% | 3 | Check gearbox bolt circle and boss |
| <a id="cam_fit_test"></a>cam_fit_test | 1 | On its back (as exported) | 20% | 3 | Check ESP32/camera fit before the cradle |
| <a id="motor_bracket"></a>motor_bracket | 2 | Flange on bed | 40% | 4 | Load-bearing |
| <a id="motor_cradle"></a>motor_cradle | 2 | Flat side on bed | 30% | 3 | |
| <a id="wheel"></a>wheel | 2 | Hub face on bed | 40% | 5 | Hub wall ≥3 mm; M3 nut trap + set screw on the flat |
| <a id="tire"></a>tire | 2 | Flat face down (as exported) | 15% | 3 | TPU 95A; stretch on, inside notch over the seat bead |
| <a id="wheel_coupon"></a>wheel_coupon | 1 | Hub face on bed (as exported) | 40% | 5 | Same settings as the wheel; hanging-weight test, see docs/wheel_test.md |
| <a id="caster_mount"></a>caster_mount | 1 | Flange on bed | 40% | 4 | |
| <a id="caster_fork"></a>caster_fork | 1 | As exported | 40% | 4 | |
| <a id="caster_wheel"></a>caster_wheel | 1 | Side on bed | 30% | 3 | |
| <a id="caster_bushing"></a>caster_bushing | 1 | Standing on end | 100% | 3 | Small; solid for wear |
| <a id="skid"></a>skid | 2 | Flat on bed | 30% | 3 | Tip-over guards |
| <a id="l298n_mount"></a>l298n_mount | 1 | Base on bed | 20% | 3 | |
| <a id="lm2596_mount"></a>lm2596_mount | 1 | Base on bed | 20% | 3 | |
| <a id="cam_cradle"></a>cam_cradle | 1 | On its back (as exported) | 30% | 3 | |
| <a id="bank_strap"></a>bank_strap | 2 | On its side (as exported) | 30% | 3 | |
| <a id="can_tab"></a>can_tab | 4 | Flat on bed | 40% | 4 | Tabs without an eye stalk |
| <a id="eye_tab"></a>eye_tab | 2 | Flat on bed | 40% | 4 | Front tabs with eye stalk |
| <a id="eye"></a>eye | 2 | Face down | 15% | 2 | White |
| <a id="eye_pupil"></a>eye_pupil | 2 | Disc down | 100% | 2 | Black; press washer on |

No supports are needed in the exported orientations.
