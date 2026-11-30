# Assembly

Build order, one step per section. In each picture the parts of that step are in color and the finished robot is grey. Fasteners and counts come from [bom.md](bom.md); print settings from [print.md](print.md).

Pictures: `xvfb-run -a python tools/clash_check.py` renders them from `install_view(step)` in cad/robot.scad.

![Finished robot](img/assembly.png)

## 1. Drive wheels and tires on the motors

Stretch a `tire` into each `wheel` groove. Push the wheel onto the motor's D shaft and tighten the set screw onto the flat side of the D.

Parts:

- `wheel` x2, `tire` x2
- 12V 100RPM gear motor x2 (bought)

Fasteners:

- M3x6 grub screw + M3 nut, 1 per wheel x2 (set screw onto the D flat)

![Drive wheels and tires on the motors](img/install_wheels.png)

## 2. Motor brackets and cradles on the board

Bolt each `motor_bracket` to its gearbox face, then bolt the bracket flange and the `motor_cradle` up through the board.

Parts:

- `motor_bracket` x2
- `motor_cradle` x2

Fasteners:

- M3x8 socket/pan, 6 per bracket into the gearbox x2 = 12 (no longer, it hits the gears)
- M3x12 countersunk + M3 nut, 4 per bracket flange x2 = 8
- M3x12 countersunk + M3 nut, 2 per cradle x2 = 4

![Motor brackets and cradles on the board](img/install_motor_mounts.png)

## 3. Caster

Shown exploded. Trap the M8 head in `caster_mount`, screw the mount to the board, then stack the 608 bearing (or the printed `caster_bushing`) and `caster_fork` on the pivot and lock it with the nylock nut. Stretch `caster_tire` onto `caster_wheel` and run the M4 axle through the fork legs and the wheel.

Parts:

- `caster_mount`
- `caster_fork`
- 608 bearing (bought) or `caster_bushing`
- `caster_wheel`
- `caster_tire`

Fasteners:

- M8 bolt + M8 nylock nut (pivot, head trapped in `caster_mount`)
- M4x40 bolt + M4 nylock nut (wheel axle)
- #6 / 3.5 mm screw (or M3 bolt + nut), 2 for `caster_mount`

![Caster](img/install_caster.png)

## 4. Skids

Screw the skids under the board; they only touch the floor if the robot tips.

Parts:

- `skid` x2

Fasteners:

- #6 / 3.5 mm screw (or M3 bolt + nut), 2 per skid x2 = 4

![Skids](img/install_skids.png)

## 5. Electronics mounts

Screw the L298N and LM2596 mounts to the board and the boards onto their standoffs. Bolt the PD trigger mount, fuse clip and switch mount through the board.

Parts:

- `l298n_mount`
- `lm2596_mount`
- `pd_trigger_mount`
- `fuse_clip`
- `switch_mount`
- L298N, LM2596, PD trigger, inline fuse holder, rocker switch (bought)

Fasteners:

- #6 / 3.5 mm screw (or M3 bolt + nut), 2 per mount for `l298n_mount` and `lm2596_mount` = 4
- M3x6 pan, PCB to standoffs: L298N 4, LM2596 2 = 6
- M3x12 countersunk + M3 nut, 2 each for `pd_trigger_mount`, `fuse_clip`, `switch_mount` = 6

![Electronics mounts](img/install_electronics.png)

## 6. Power bank straps

Screw both straps under the board with the power bank between them.

Parts:

- `bank_strap` x2
- INIU P512 power bank (bought)

Fasteners:

- #6 / 3.5 mm screw (or M3 bolt + nut), 2 per strap x2 = 4

![Power bank straps](img/install_bank_strap.png)

## 7. Camera cradle

Screw the ESP32 camera board into `cam_cradle`, then bolt the cradle to the board.

Parts:

- `cam_cradle`
- ESP32-S3 camera board (bought)

Fasteners:

- M3x16 countersunk + M3 nut x2 (cradle to board)
- M2.5 self-tapping x2, length `cam_screw_len` (board into cradle)

![Camera cradle](img/install_camera.png)

## 8. Can tabs and can

Bolt the four `can_tab`s through the board, then drop the can in between them.

Parts:

- `can_tab` x4
- the trash can

Fasteners:

- M4 bolt + M4 nut, 1 per tab x4

![Can tabs and can](img/install_can.png)

## 9. Eyes (shelved)

**Shelved** (`eyes = false` in cad/params.scad); rendered with `eyes = true`. The two front tabs become `eye_tab`s with an `eye` and `eye_pupil` each.

Parts:

- `eye_tab` x2 (instead of 2 `can_tab`s)
- `eye` x2
- `eye_pupil` x2

Fasteners:

- M4 bolt + M4 nut, 1 per tab (same as the can tabs)

![Eyes (shelved)](img/install_eyes.png)
