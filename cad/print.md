# Printing

Parts come from `cad/render.sh` (`PARTS`); STLs land in `cad/out/stl/` already in print orientation. Defaults: PETG, 0.2 mm layers, 0.4 mm nozzle. Print the fit tests first and adjust `cad/params.scad` before printing full parts.

| Part | Count | Orientation | Infill | Walls | Notes |
|---|---|---|---|---|---|
| shaft_fit_test | 1 | As exported, flat on bed | 20% | 4 | Check wheel hub on the real D-shaft |
| gb_fit_test | 1 | As exported, flat on bed | 20% | 3 | Check gearbox bolt circle and boss |
| cam_fit_test | 1 | On its back (as exported) | 20% | 3 | Check ESP32/camera fit before the cradle |
| motor_bracket | 2 | Flange on bed | 40% | 4 | Load-bearing |
| motor_cradle | 2 | Flat side on bed | 30% | 3 | |
| wheel | 2 | Hub face on bed | 40% | 5 | 5-spoke rim, 4 mm wall under the tire groove; M3 nut trap + set screw on the flat |
| tire | 2 | Flat on bed | 100% | 3 | **TPU** (95A). ID 2% under the groove: stretch it on, no glue |
| caster_mount | 1 | Flange on bed | 40% | 4 | |
| caster_fork | 1 | As exported | 40% | 4 | |
| caster_wheel | 1 | Side on bed | 30% | 3 | |
| caster_bushing | 1 | Standing on end | 100% | 3 | Small; solid for wear |
| skid | 2 | Flat on bed | 30% | 3 | Tip-over guards |
| l298n_mount | 1 | Base on bed | 20% | 3 | |
| lm2596_mount | 1 | Base on bed | 20% | 3 | |
| cam_cradle | 1 | On its back (as exported) | 30% | 3 | |
| bank_strap | 2 | On its side (as exported) | 30% | 3 | |
| can_tab | 4 | Flat on bed | 40% | 4 | Tabs without an eye stalk |
| eye_tab | 2 | Flat on bed | 40% | 4 | Front tabs with eye stalk |
| eye | 2 | Face down | 15% | 2 | White |
| eye_pupil | 2 | Disc down | 100% | 2 | Black; press washer on |

No supports are needed in the exported orientations.
