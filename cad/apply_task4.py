"""Task 4: beaded tire + wheel_coupon. Run in a clone at /tmp/repo."""
import re
R = '/tmp/repo/'
p = R + 'cad/robot.scad'; s = open(p).read()
old_sp = s[s.index("    n = 12;                                                    // segments per spoke\n"):s.index("    difference() {\n        // web")]
s = s.replace(old_sp, "")
s = s.replace("module wheel() {", '''// One curved spoke, 2D: hub_r - 1 out to the rim, sweeping spoke_sweep degrees.
module spoke2d(rim_in) {
    n = 12;                                                    // segments per spoke
    for (k = [0:n - 1]) hull() for (j = [k, k + 1]) let (
            t = j / n, r = hub_r - 1 + t * (rim_in - hub_r + 2), a = t * spoke_sweep,
            w = spoke_w_hub + t * (spoke_w_rim - spoke_w_hub))
        rotate(a) translate([r, 0]) circle(d = w, $fn = 24);
}

module wheel() {''', 1)
s = s.replace("i * 360 / wheel_spokes) spoke2d();", "i * 360 / wheel_spokes) spoke2d(rim_in);")
old_tire = s[s.index("// TPU tire: ID"):s.index("// ---------------------------------------------------------------- casters")]
s = s.replace(old_tire, '''// TPU tire: ID tire_stretch under the groove, stretched on. Modelled as it sits on the
// wheel (z=0 at the lower dovetail lip): the bottom face leans up like the lip, and an
// inside notch takes the wheel's seat bead, so the band can't walk off sideways.
// Printed flipped (flat face down), see print_raw.
module tire() {
    ri = tire_id / 2;
    ro = tire_od / 2;
    lip_run = wheel_r - groove_d / 2;                                    // radial run of the lip
    bz = (groove_edge + lip_undercut + wheel_w - groove_edge - tire_groove / 2) / 2
         - groove_edge - tire_fit_w / 2;                                 // bead height, tire coords
    rotate_extrude($fn = 180) polygon([
        [ri, 0], [ri + lip_run, lip_undercut], [ro, lip_undercut], [ro, tire_w], [ri, tire_w],
        [ri, bz + bead_h + tire_bead_clr], [ri + bead_h, bz], [ri, bz - bead_h - tire_bead_clr]]);
}

// Wheel test coupon: hub + one spoke + a rim segment, same section as the wheel.
// Bore on a horizontal rod, weights hang from the hole at the rim (docs/wheel_test.md).
coupon_arc  = 30;     // rim segment, degrees
coupon_hole = 4.2;    // 4 mm hanger hole (+0.2), vertical
module wheel_coupon() {
    gr = groove_d / 2;
    rim_in = gr - rim_t;
    rim_mid = (gr + rim_in) / 2;
    hole_a = spoke_sweep;                                                 // where the spoke meets the rim
    difference() {
        linear_extrude(wheel_w) offset(r = -spoke_fillet, $fn = 32) offset(r = spoke_fillet, $fn = 32) union() {
            intersection() {
                difference() { circle(r = gr, $fn = 180); circle(r = rim_in, $fn = 180); }
                polygon([[0, 0], for (a = [hole_a - coupon_arc / 2 : 5 : hole_a + coupon_arc / 2]) (gr + 5) * [cos(a), sin(a)]]);
            }
            circle(r = hub_r, $fn = 64);
            spoke2d(rim_in);
            rotate(hole_a) translate([rim_mid, 0]) circle(d = coupon_hole + 2 * 3, $fn = 48);   // boss: 3 mm wall round the hole
        }
        translate([0, 0, -1]) d_bore(wheel_w + 2);
        rotate(hole_a) translate([rim_mid, 0, -1]) cylinder(d = coupon_hole, h = wheel_w + 2, $fn = 32);
    }
}

''')
s = s.replace('else if (p == "tire") tire();', 'else if (p == "tire") translate([0, 0, tire_w]) mirror([0, 0, 1]) tire();   // flat face down\n    else if (p == "wheel_coupon") wheel_coupon();')
open(p, 'w').write(s)
q = R + 'cad/params.scad'; t = open(q).read()
t = t.replace("tire_fit_w   = 0.4;", "tire_bead_clr = 0.2;  // tire's inside notch this much wider than the seat bead, each flank\ntire_fit_w   = 0.4;")
open(q, 'w').write(t)
r = R + 'cad/render.sh'; u = open(r).read()
open(r, 'w').write(u.replace("wheel tire caster_mount", "wheel tire wheel_coupon caster_mount"))
d = R + 'docs/print.md'; v = open(d).read()
v = v.replace("| caster_mount |", "| tire | 2 | Flat face down (as exported) | 15% | 3 | TPU 95A; stretch on, inside notch over the seat bead |\n| wheel_coupon | 1 | Hub face on bed (as exported) | 40% | 5 | Same settings as the wheel; hanging-weight test, see docs/wheel_test.md |\n| caster_mount |", 1)
open(d, 'w').write(v)
