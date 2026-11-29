# Wheel load cases

Read by tools/wheel_fea.py (`| case | value | unit |` rows; case starts with radial, torque or side).
The original research file (task 1) was never committed, so these values are rebuilt from the
numbers already used on this branch. All are **assumed** until the robot and motor are measured;
rerun `python tools/wheel_fea.py` with real numbers.

Basis (assumed): robot + full can = 3.5 kg, carried on 2 drive wheels -> 1.75 kg = 17.2 N per wheel.
The 3 g bump value (51.5 N) is the one docs/wheel_test.md sizes the coupon test from.

| case | value | unit | source |
|---|---|---|---|
| radial 3 g bump | 51.5 | N | assumed: 17.2 N static x 3 |
| torque stall | 0.6 | N·m | assumed: Greartisan 12V 100RPM gearmotor stall, placeholder from tests/test_wheel_fea.py; check the seller's spec |
| side 0.5 g | 8.6 | N | assumed: 17.2 N x 0.5 |

Static load (17.2 N) is not run on its own: the bump case is the same direction at 3x.
