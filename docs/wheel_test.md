# Wheel coupon hanging-weight test

The FEA treats PLA as solid and the same in every direction. This test checks the real print.

## Target load
- Worst radial case per wheel in docs/wheel_loads.md: 3 g bump = **51.5 N**.
- Test at 2x: **103 N = 10.5 kg** hanging (kg = N / 9.81).
- The coupon has one spoke and puts the whole load on it. The real wheel shares it over 6 spokes, so this is a harsh test.

## You need
- `wheel_coupon` printed with the same slicer settings as `wheel` (40% infill, 5 walls, hub face on bed, PLA).
- A 6 mm steel rod or bolt for the bore (or the motor shaft, flat up), held level in a vise or across two chairs.
- An S-hook or loop of cord through the 4 mm hole. A bucket you can fill with water or sand, and a luggage or kitchen scale.
- Safety glasses. Keep feet out from under the bucket.

## Steps
1. Slide the coupon onto the rod. Turn it so the spoke points sideways (level) and the rim hole is at the far end. This bends the spoke, like a bump does.
2. Hang the empty bucket from the hole. Note how far the hole sits below the rod (ruler).
3. Add load in 2 kg steps, weighing the bucket each time. Wait 1 minute at each step. Note the drop and any white stress marks or cracking sounds.
4. Go up to **10.5 kg**. Hold it for **5 minutes**.
5. Take the load off. Check for cracks at the hub, the two spoke fillets and the hole.
6. Optional: keep adding load until it breaks. Note the load and where it broke.

## Pass / fail
**PASS:** holds 10.5 kg for 5 minutes with no crack, no layer split, and it springs back to within 1 mm of where it started. **FAIL:** anything else; note where it broke, and thicken that spot (spoke_w_hub, spoke_fillet or rim_t in cad/params.scad) before printing the wheels.
