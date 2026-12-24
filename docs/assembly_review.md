# Assembly review

Written by `python tools/clash_check.py` from `assembly()` in cad/robot.scad. Dimensions of bought parts are estimates, so a clean check is not a real fit.

## Clashes

Every pair of placed parts, overlap over 1 mm³ fails. Ghosts (bought parts: bank, bearing, camera, can, l298n, lm2596, m4_axle, m8_pivot, motor_l, motor_r) are skipped, except the can against the can tabs.

None.

## Ground clearance

- Board underside: 85.1 mm above the floor.
- Lowest part under the board (wheels and caster left out): skid_0, 8.0 mm.

## Wheels on the floor

All 3 must reach z = 0 within 0.5 mm.

| wheel | part | lowest z (mm) | ok |
|---|---|---|---|
| left drive | tire_l | -0.00 | yes |
| right drive | tire_r | -0.00 | yes |
| caster | caster_tire | 0.40 | yes |

## Views

Install close-ups per step: [assembly.md](assembly.md).

![front](img/assembly_front.png)
![side](img/assembly_side.png)
![top](img/assembly_top.png)
![bottom](img/assembly_bottom.png)
![iso](img/assembly_iso.png)
