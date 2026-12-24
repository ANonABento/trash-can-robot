# Bill of materials

Everything you buy, plus every fastener by size and count. Fastener counts come from the
`board_bolt` / `screw_hole` calls in `cad/robot.scad` times the part counts in
[print.md](print.md); M3 lengths come from `m3_len()` (board 7 mm + part flange).
Printed parts are in [print.md](print.md), wiring in [wiring.md](wiring.md).

## Bought items

| Item | Qty | Notes |
|---|---|---|
| 12V 100RPM DC gear motor (D-shaft) | 2 | Differential drive |
| L298N H-bridge module | 1 | On `l298n_mount` |
| LM2596S buck module (B0D7ZWVSFW) | 1 | Set to 5.0V before connecting the ESP32 |
| FORIOT ESP32-S3-WROOM N16R8 camera board | 1 | In `cam_cradle` |
| INIU P512 power bank (USB-C PD) | 1 | Held by 2x `bank_strap` |
| USB-C PD trigger, set to 12V | 1 | On `pd_trigger_mount` |
| Inline blade fuse holder + 3A blade fuse | 1 + 1 | On `fuse_clip`, right after the trigger |
| Panel rocker switch | 1 | In `switch_mount` |
| 1000µF ≥25V electrolytic capacitor | 1 | Across L298N +12V/GND |
| 608 skate bearing | 1 | Caster pivot (or print `caster_bushing` until you have one) |
| USB-C cable (bank to trigger) | 1 | Short |
| 20 AWG wire, red + black | ~1 m each | Power and motor runs |
| 22 AWG wire | ~1 m | LM2596, ESP32 and logic runs |

## Fasteners

| Fastener | Where | Count |
|---|---|---|
| M3x8 socket/pan | `motor_bracket` face into gearbox, 6 per bracket x2 (no longer, it hits the gears) | 12 |
| M3x12 countersunk + M3 nut | `motor_bracket` flange `board_bolt`, 4 per bracket x2 | 8 |
| M3x12 countersunk + M3 nut | `motor_cradle` `board_bolt`, 2 per cradle x2 | 4 |
| M3x12 countersunk + M3 nut | `pd_trigger_mount`, `fuse_clip`, `switch_mount`, 2 each | 6 |
| M3x16 countersunk + M3 nut | `cam_cradle` `board_bolt` | 2 |
| M3x6 pan | PCB to standoffs: L298N 4, LM2596 2 | 6 |
| M3x6 grub screw + M3 nut | Wheel hub set screw onto the D flat, 1 per wheel x2 | 2 |
| M2.5x10 self-tapping | ESP32 into `cam_cradle` | 2 |
| #6 / 3.5 mm screw (or M3 bolt + nut through the board) | `screw_hole`: caster_mount 2, skid 2x2, l298n_mount 2, lm2596_mount 2, bank_strap 2x2 | 14 |
| M4x16 button/pan head + M4 nut + 2 washers | `can_tab`, 1 per tab x8 (head in the plate's channel, 3.5 mm floor + 7 mm board + nut) | 8 |
| M4x40 bolt + M4 nylock nut | Caster wheel axle through the fork legs | 1 |
| M8x35 hex-head bolt + M8 washer (16 mm OD) + M8 nylock nut | Caster pivot, head trapped in `caster_mount`; washer goes up inside the fork onto the bearing's inner ring | 1 |

## Totals

| Size | Bolts/screws | Nuts |
|---|---|---|
| M2.5 | 2 | 0 |
| M3 | 40 (12x M3x8, 18x M3x12, 2x M3x16, 6x M3x6, 2x grub) | 20 |
| M4 | 9 | 9 |
| M8 | 1 | 1 |
| #6 / 3.5 mm wood screw | 14 | 0 |
| 608 bearing | 1 | |

No heat-set inserts with the defaults (`hub_insert = false`); set it true and swap the 2 hub nuts for 2 M3 inserts.
The 3 power holders bolt down; if you skip printing them, zip-tie or double-sided tape the parts instead.
