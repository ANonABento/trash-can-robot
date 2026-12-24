// Trash Can Robot — parametric chassis parts.
// All dimensions come from params.scad. Pick what to render with -D 'part="..."':
//   assembly (default), motor_bracket, motor_cradle, wheel, caster_mount, caster_fork,
//   caster_wheel, caster_tire, caster_bushing, skid, l298n_mount, lm2596_mount, cam_cradle, cam_fit_test,
//   bank_strap, pd_trigger_mount, fuse_clip, switch_mount, can_tab, eye_tab, eye, eye_pupil, drill_template (2D, export SVG)
// Printable parts are modelled in print orientation. The assembly places them.
//
// Layout: the cutting board is the chassis. The can sits on top; motors,
// electronics, battery and camera hang underneath. Origin = board center on the
// floor, +y = front, +x = right.

include <params.scad>

part = "assembly";
only = "";          // with part = "assembly": one placed part (see assembly_items)
show_can = true;   // preview only
install_view = ""; // with part = "assembly": one install step (see install_steps), finished parts grey
install_grey = true; // false: leave the grey finished parts out (tools/clash_check.py frames the camera on that)

// ---------------------------------------------------------------- helpers

// Place a part whose local z=0 face bolts to the board underside, hanging down.
module hang(x = 0, y = 0, rz = 0)
    translate([x, y, ride_h]) mirror([0, 0, 1]) rotate([0, 0, rz]) children();

// color(), except under $grey (install views): finished parts turn grey, keeping any see-through alpha.
grey_c = [0.72, 0.72, 0.72];
module tint(c, a = 1) {
    if (!is_undef($grey) && $grey) color(is_list(c) && len(c) == 4 ? concat(grey_c, c[3]) : grey_c, a) children();
    else color(c, a) children();
}

// Chamfer the bed edges of a part in print orientation (z=0 on the bed), as
// one-layer steps edge_chamfer deep. Only the outer outline is cut: holes and
// slots narrower than 2*chamfer_fill are filled first, so bores and slots keep
// their size. Nothing above z=edge_chamfer changes, nor the bounding box.
chamfer_fill  = 10;
chamfer_steps = 3;
module bottom_chamfer(c = edge_chamfer) {
    if (c <= 0) children();
    else difference() {
        children();
        for (i = [0:chamfer_steps - 1]) let (z = i * c / chamfer_steps, d = c - z)
            translate([0, 0, i == 0 ? -1 : z]) linear_extrude(c / chamfer_steps + (i == 0 ? 1 : 0.001))
                difference() {
                    offset(delta = 5) offset(r = -chamfer_fill) offset(r = chamfer_fill) projection(cut = true) translate([0, 0, -0.01]) children();
                    offset(delta = -d) offset(r = -chamfer_fill) offset(r = chamfer_fill) projection(cut = true) translate([0, 0, -0.01]) children();
                }
    }
}

module screw_hole(h = 50) cylinder(d = wood_screw_d, h = h, center = true);

// M3 through the board: countersunk head flush on the board top, nut trapped in
// a hex pocket in the part's far face (z = t), so it all tightens from above.
module board_bolt(t) {
    cylinder(d = m3_clear_d, h = 50, center = true);
    translate([0, 0, t - m3_nut_t - 0.6]) cylinder(d = (m3_nut_af + m3_nut_fit) / cos(30), h = 10, $fn = 6);
}
// shortest stock M3 length that passes the nut
function m3_len(t) = let (need = board_t + t) [for (l = [8, 10, 12, 16, 20, 25, 30]) if (l >= need) l][0];

// Rectangular flange plate with a wood-screw hole at each listed [x, y].
module flange(size, holes, t = 4) {
    difference() {
        translate([-size[0] / 2, -size[1] / 2, 0]) cube([size[0], size[1], t]);
        for (p = holes) translate([p[0], p[1], 0]) screw_hole();
    }
}

// ---------------------------------------------------------------- motor mounts

motor_zc = axle_below - shaft_offset;     // gearbox/can axis, below the board

// Face-mount L-bracket: the gearbox face screws to a plate (6 slotted M3 holes, so
// a 28 or a 31 PCD both fit), a flange on top bolts through the board, two ribs
// tie them together. Local x = along the motor axis, plate at x 0..mbr_t with the
// gearbox on the -x side and the wheel on the +x side.
mbr_w      = gearbox_d + 4;               // plate width
mbr_fl_t   = 5;                           // flange thickness
mbr_fl_l   = 26;                          // flange length inboard of the plate
mbr_fl_w   = mbr_w + 20;                  // flange width, bolts outside the ribs
mbr_rib_t  = 4;
mbr_rib_h  = motor_zc - gearbox_d / 2 - 1;   // ribs stop just above the gearbox
mbr_plate_r = gb_pcd_range[1] / 2 + 5;
mbr_bolts  = [for (x = [-6, -mbr_fl_l + 6], s = [-1, 1]) [x, s * (mbr_fl_w / 2 - 5)]];

module motor_bracket() {
    difference() {
        union() {
            translate([-mbr_fl_l, -mbr_fl_w / 2, 0]) cube([mbr_fl_l + mbr_t, mbr_fl_w, mbr_fl_t]);
            // plate: straight sides down to the axis, round below it
            translate([0, 0, 0]) rotate([0, 90, 0]) linear_extrude(mbr_t) hull() {
                translate([-motor_zc, 0]) circle(r = mbr_plate_r);
                translate([-1, -mbr_w / 2]) square([1, mbr_w]);
            }
            for (s = [-1, 1]) translate([0, s * (mbr_w / 2 - mbr_rib_t / 2) - mbr_rib_t / 2, 0])
                rotate([90, 0, 0]) mirror([0, 0, 1]) linear_extrude(mbr_rib_t) polygon([
                    [0, 0], [-(mbr_fl_l - 2), 0], [0, mbr_rib_h]]);
        }
        // boss and shaft
        translate([-1, 0, motor_zc]) rotate([0, 90, 0]) cylinder(d = gb_boss_d + 1, h = mbr_t + 2);
        // 6 slotted M3 holes, one at 12 o'clock (toward the board)
        for (a = [0:60:359]) translate([-1, 0, motor_zc]) rotate([a, 0, 0]) rotate([0, 90, 0])
            hull() for (r = gb_pcd_range / 2) translate([r, 0, 0]) cylinder(d = m3_clear_d, h = mbr_t + 2, $fn = 24);
        for (b = mbr_bolts) translate([b[0], b[1], 0]) board_bolt(mbr_fl_t);
    }
}
echo(str("motor_bracket: 6x M3x", mbr_t + gb_thread, " (no longer!)", " into the gearbox, 4x M3x", m3_len(mbr_fl_t),
         " countersunk + nut through the board; wheel gets ", shaft_in_wheel, " mm of shaft"));
if (shaft_in_wheel < 8) echo(str("WARNING: only ", shaft_in_wheel, " mm of shaft in the wheel — thin the plate or check shaft_l"));
if (gb_holes_pcd < gb_pcd_range[0] || gb_holes_pcd > gb_pcd_range[1]) echo("WARNING: gb_holes_pcd is outside the slots");

// Zip-tie cradle under the motor can, so the motor isn't cantilevered off the gearbox.
module motor_cradle() {
    cw = 12;
    cr = motor_d / 2 + fit;
    difference() {
        union() {
            translate([-cw / 2, -(cr + 4), 0]) cube([cw, 2 * (cr + 4), motor_zc]);
            flange([cw, 2 * (cr + 4) + 24], [], 5);
        }
        translate([0, 0, motor_zc]) rotate([0, 90, 0]) cylinder(r = cr, h = cw + 2, center = true);
        // tie channel just above the can
        translate([-2, -50, motor_zc - cr - 5]) cube([4, 100, 2.5]);
        for (s = [-1, 1]) translate([0, s * (cr + 10), 0]) board_bolt(5);
    }
}

// ---------------------------------------------------------------- wheel

module d_bore(h) {
    intersection() {
        cylinder(d = shaft_d + fit, h = h);
        translate([-shaft_d, -shaft_d, 0]) cube([2 * shaft_d, shaft_d + shaft_flat - shaft_d / 2 + fit / 2, h]);
    }
}

// One curved spoke, 2D: hub_r - 1 out to the rim, sweeping spoke_sweep degrees.
module spoke2d(rim_in) {
    n = 12;                                                    // segments per spoke
    for (k = [0:n - 1]) hull() for (j = [k, k + 1]) let (
            t = j / n, r = hub_r - 1 + t * (rim_in - hub_r + 2), a = t * spoke_sweep,
            w = spoke_w_hub + t * (spoke_w_rim - spoke_w_hub))
        rotate(a) translate([r, 0]) circle(d = w, $fn = 24);
}

module wheel() {
    set_z = hub_set_z;
    nut_w = m3_nut_af + m3_nut_fit;
    gr = groove_d / 2;
    rim_in = gr - rim_t;
    seat_top = wheel_w - groove_edge - tire_groove / 2;      // top of the flat seat
    bead_z = (groove_edge + lip_undercut + seat_top) / 2;
    difference() {
        // web: full-width curved spokes + hub + rim, filleted where they meet
        linear_extrude(wheel_w) offset(r = -spoke_fillet, $fn = 32) offset(r = spoke_fillet, $fn = 32) union() {
            difference() { circle(r = wheel_r); circle(r = rim_in); }
            circle(r = hub_r);
            for (i = [0:wheel_spokes - 1])     // clear of the set-screw access at +Y
                rotate(90 + 180 / wheel_spokes - spoke_sweep / 2 + i * 360 / wheel_spokes) spoke2d(rim_in);
        }
        translate([0, 0, -1]) d_bore(min(shaft_l, wheel_w) + 1);
        // set screw onto the D flat, with a driver access hole through the rim
        translate([0, 0, set_z]) rotate([-90, 0, 0]) cylinder(d = m3_clear_d, h = wheel_r + 1, $fn = 24);
        if (hub_insert)                       // heat-set insert pressed in radially from the hub face
            translate([0, hub_r - insert_l, set_z]) rotate([-90, 0, 0]) cylinder(d = insert_d, h = insert_l + 1, $fn = 24);
        else                                  // nut slot: nut drops in from the bed face
            translate([-nut_w / 2, hub_nut_y0, -1]) cube([nut_w, hub_nut_y1 - hub_nut_y0, set_z + nut_w / 2 + 1]);
        translate([0, hub_r + 1, set_z]) rotate([-90, 0, 0]) cylinder(d = 6, h = wheel_r);
        if (tire_groove > 0)                  // dovetail tire groove with a centre bead, no support needed:
            rotate_extrude($fn = 180) polygon([   // lower lip leans over the seat, upper flank 45°, bead 45°
                [gr, groove_edge], [wheel_r + 1, groove_edge + lip_undercut * (wheel_r + 1 - gr) / (wheel_r - gr)],
                [wheel_r + 1, wheel_w - groove_edge + 1], [gr, seat_top],
                [gr, bead_z + bead_h], [gr + bead_h, bead_z], [gr, bead_z - bead_h]]);
        if (edge_chamfer > 0)                 // bed-edge chamfer on the rim
            translate([0, 0, -0.01]) difference() {
                cylinder(r = wheel_r + 1, h = edge_chamfer + 1);
                cylinder(r1 = wheel_r - edge_chamfer, r2 = wheel_r + 1, h = edge_chamfer + 1);
            }
    }
}

// TPU tire: ID tire_stretch under the groove, stretched on. Modelled as it sits on the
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

// ---------------------------------------------------------------- casters

// Swivel caster, three printed parts plus bolts:
//   caster_mount  screws to the board; M8 bolt head trapped in its top face
//   caster_fork   holds the 608 (or caster_bushing) in a pocket, swivels on the bolt
//   caster_wheel  spins on an M4 bolt through the fork legs
// Stack on the M8, top down: head (in the mount), mount, collar, bearing inner
// race, washer, nyloc. The collar and washer only touch the inner race, so the
// fork turns freely; snug the nyloc, don't crank it.
caster_leg_t = 5;
caster_gap   = 1;                                     // wheel to leg, each side
caster_fw    = caster_wheel_w + 2 * (caster_gap + caster_leg_t);
collar_d     = 11.5;                                  // under a 608 inner race (12mm OD)
lip_hole_d   = 17;                                    // washer reaches the inner race; outer race sits on the lip
m8_head_af   = 13;

module caster_mount() {
    fl = [64, 30];
    difference() {
        union() {
            flange(fl, [], 5);
            cylinder(d = brg_od + 12, h = caster_mount_h);
            translate([0, 0, caster_mount_h]) cylinder(d = collar_d, h = 1);
        }
        cylinder(d = pivot_bolt_d, h = 3 * caster_mount_h, center = true);
        translate([0, 0, -1]) cylinder(d = m8_head_af / cos(30) + fit, h = 6.5, $fn = 6);  // head trap, board side
        for (s = [-1, 1]) translate([s * (fl[0] / 2 - 6), 0, 0]) screw_hole();
    }
}

// Fork frame: pivot on the z axis, z=0 = plate top, wheel axle at y=-trail below.
caster_axle_zl = caster_tr + caster_lift - (caster_plate_bot + caster_plate_t);

module caster_fork() {
    bw = 20;   // leg width along y
    difference() {
        union() {
            hull() {
                translate([0, 0, -caster_plate_t]) cylinder(d = brg_od + 8, h = caster_plate_t);
                translate([-caster_fw / 2, -caster_trail - bw / 2, -caster_plate_t]) cube([caster_fw, bw, caster_plate_t]);
            }
            for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0])
                hull() {
                    translate([caster_fw / 2 - caster_leg_t, -caster_trail - bw / 2, -caster_plate_t]) cube([caster_leg_t, bw, 1]);
                    translate([caster_fw / 2 - caster_leg_t, -caster_trail, caster_axle_zl]) rotate([0, 90, 0]) cylinder(d = bw * 0.7, h = caster_leg_t);
                }
        }
        translate([0, 0, -brg_t]) cylinder(d = brg_od + fit / 2, h = brg_t + 1);   // bearing pocket, opens toward the mount
        cylinder(d = lip_hole_d, h = 50, center = true);
        translate([0, -caster_trail, caster_axle_zl]) rotate([0, 90, 0]) cylinder(d = caster_axle_d, h = 60, center = true);
    }
}

module caster_wheel() {
    hub_boss = caster_gap - 0.3;   // spacers on the hub so the wheel can't rub the legs
    translate([0, 0, hub_boss]) difference() {
        union() {
            cylinder(r = caster_wr, h = caster_wheel_w);
            for (z = [-hub_boss, caster_wheel_w]) translate([0, 0, z]) cylinder(d = 10, h = hub_boss);
        }
        cylinder(d = caster_axle_d + fit, h = 3 * caster_wheel_w, center = true);
        for (a = [0:60:359]) rotate([0, 0, a]) translate([caster_wr * 0.55, 0, -1]) cylinder(d = caster_wr * 0.45, h = caster_wheel_w + 2);
        if (caster_tire_groove > 0)
            translate([0, 0, (caster_wheel_w - caster_groove_w) / 2]) difference() {
                cylinder(r = caster_wr + 1, h = caster_groove_w);
                translate([0, 0, -1]) cylinder(r = caster_wr - caster_tire_groove / 2, h = caster_groove_w + 2);
            }
    }
}

// TPU band for the caster groove. Plain band (the fork legs stop it walking off).
// Print flat face down.
module caster_tire() {
    difference() {
        cylinder(d = caster_tire_id + 2 * tire_t, h = caster_tire_w);
        translate([0, 0, -1]) cylinder(d = caster_tire_id, h = caster_tire_w + 2);
    }
}

// PLA stand-in for the 608: same outside size, so the fork doesn't change when
// you swap. Grease it; the fork turns on its outside.
module caster_bushing() {
    difference() {
        cylinder(d = brg_od, h = brg_t);
        translate([0, 0, -1]) cylinder(d = pivot_bolt_d + fit, h = brg_t + 2);
    }
}

// Domed post that sits skid_gap off the floor: harmless in normal driving,
// catches the board if a hard stop rocks the can forward.
module skid() {
    h = ride_h - skid_gap;
    difference() {
        union() {
            flange([40, 16], [], 5);
            cylinder(d = 14, h = h - 7);
            translate([0, 0, h - 7]) sphere(d = 14);
        }
        for (s = [-1, 1]) translate([s * 14, 0, 0]) screw_hole();
    }
}

// ---------------------------------------------------------------- electronics

// Plate with M3 standoffs for a PCB, screwed to the board through its end tabs.
module pcb_mount(size, holes) {
    pw = size[0] + 20;
    ph = size[1] + 6;
    difference() {
        union() {
            translate([-pw / 2, -ph / 2, 0]) cube([pw, ph, 3]);
            for (p = holes) translate([p[0], p[1], 0]) cylinder(d = 6.5, h = 3 + standoff_h);
        }
        for (p = holes) translate([p[0], p[1], 0]) cylinder(d = m3_tap_d, h = 50, center = true);
        for (s = [-1, 1]) translate([s * (pw / 2 - 4.5), 0, 0]) screw_hole();
        // wiring window under the board
        translate([-size[0] / 2 + 8, -size[1] / 2 + 5, -1]) cube([size[0] - 16, size[1] - 10, 5]);
    }
}

l298n_hole_list = [for (x = [-1, 1], y = [-1, 1]) [x * l298n_holes[0] / 2, y * l298n_holes[1] / 2]];
lm2596_hole_list = [[-lm2596_holes[0] / 2, -lm2596_holes[1] / 2], [lm2596_holes[0] / 2, lm2596_holes[1] / 2]];

module l298n_mount()  pcb_mount(l298n, l298n_hole_list);
module lm2596_mount() pcb_mount(lm2596, lm2596_hole_list);

// Sideways cradle for the ESP32-S3-CAM (the camera is on the PCB, so this is also
// the camera bracket). Headers cover both long edges front and back, so only the
// short ends are held: the antenna tab (ant_*) slides into a pocket, then the USB end
// swings back onto two pads and two M2.5 screws go through its corner holes. The
// holes set the position along x; the pocket is left long so a board a mm off in
// length still lines up. The back stays open for the dupont wires, the right end
// for the USB plugs.
// Built in a PCB frame: x along the PCB (lens at 0, USB end +x), y out of the
// camera face (PCB back at 0), z down the PCB width (top edge at 0).
cam_L   = esp32[0];
cam_W   = esp32[1];
cam_T   = esp32[2];
cam_xa  = -esp32_lens;          // antenna tab tip
cam_xu  = cam_L - esp32_lens;   // USB edge
ant_l   = esp32_tab[0];
ant_w   = esp32_tab[1];
ant_t   = esp32_tab[2];
ant_z0  = cam_W / 2 - ant_w / 2;
ant_z1  = cam_W / 2 + ant_w / 2;
cam_bk  = 10;     // solid depth behind the PCB; this face prints on the bed
cam_end = 2.4;    // antenna-end wall
lip_t   = 1.2;
lip_over = 1.5;   // how far the pocket lip reaches over the tab tip
ant_slack = 2;    // extra pocket length: the screw holes locate x, not the tab tip
ant_shoulder_gap = 2; // side blocks stop this short of the PCB shoulders, so they never locate x either
ant_side_clear = 0;   // extra per side between the tab and the side blocks; they only guide, the screws locate
ledge   = 2;
usb_shift = 2;    // [FIT] the whole USB-end block (pads, ledge, screw holes) sits this far toward the antenna end
usb_x0  = cam_xu - esp32_usb_clear + 1 - usb_shift;   // was 1mm clear of the last header
usb_x1  = cam_xu - usb_shift;
usb_relief = 2.5; // the USB shells' legs poke through the back between the corners
cam_holes = [for (z = [esp32_hole[1], cam_W - esp32_hole[1]]) [cam_xu - usb_shift - esp32_hole[0], z]];
cam_screw_len = floor(cam_T + cam_bk - 1.5);

// frame -> hang coordinates, and the placement that does it
function cam_to_hang(p) = [p[0], p[1] * cos(cam_tilt) + p[2] * sin(cam_tilt),
                           cam_drop - p[1] * sin(cam_tilt) + p[2] * cos(cam_tilt)];
module cam_place() translate([0, 0, cam_drop]) rotate([-cam_tilt, 0, 0]) children();
module cam_unplace() rotate([cam_tilt, 0, 0]) translate([0, 0, -cam_drop]) children();

module cam_cradle_frame(beam_top = -4) difference() {
    x0 = cam_xa - fit - ant_slack - cam_end;
    xa = cam_xa - fit - ant_slack;   // pocket end
    zb = cam_W + fit + ledge;
    ant_side_l = fit + ant_slack + ant_l - ant_shoulder_gap;   // tab tip to just short of the shoulders
    union() {
        // beam over the top edge; the PCB's top edge stops against it
        translate([x0, -cam_bk, beam_top]) cube([usb_x1 - x0, cam_bk + cam_T, -fit - beam_top]);
        // antenna end: wall, blocks either side of the tab, back pad under it, lip over its tip
        translate([x0, -cam_bk, beam_top]) cube([cam_end, cam_bk + ant_t + fit + lip_t, zb - beam_top]);
        translate([xa, -cam_bk, -fit]) cube([ant_side_l, cam_bk + ant_t + fit + lip_t, ant_z0 - ant_side_clear]);
        translate([xa, -cam_bk, ant_z1 + fit + ant_side_clear]) cube([ant_side_l, cam_bk + ant_t + fit + lip_t, zb - ant_z1 - fit - ant_side_clear]);
        translate([xa, -cam_bk, 0]) cube([ant_l + ant_slack, cam_bk, cam_W]);
        translate([xa, ant_t + fit, 0]) cube([lip_over + ant_slack + fit, lip_t, cam_W]);
        // USB end: back block, pads under the bare corners, ledge under the bottom edge
        translate([usb_x0, -cam_bk, beam_top]) cube([usb_x1 - usb_x0, cam_bk - usb_relief, zb - beam_top]);
        for (z = [0, cam_W - esp32_corner]) translate([usb_x0, -usb_relief, z]) cube([usb_x1 - usb_x0, usb_relief, esp32_corner]);
        translate([usb_x0, -cam_bk, cam_W + fit]) cube([usb_x1 - usb_x0, cam_bk + cam_T, ledge]);
    }
    // pilot holes for the M2.5 screws, from the PCB face down into the block
    for (h = cam_holes) translate([h[0], -cam_bk + 1.5, h[1]]) rotate([-90, 0, 0]) cylinder(d = m25_tap_d, h = cam_bk + cam_T, $fn = 24);
}

cam_flange_t = 6;
cam_fl_back  = cam_to_hang([0, -cam_bk, -(cam_drop + cam_bk * sin(cam_tilt)) / cos(cam_tilt)])[1];
cam_fl_front = cam_to_hang([0, cam_T, -(cam_drop - cam_T * sin(cam_tilt)) / cos(cam_tilt)])[1] + 3;
cam_fl_x     = [cam_xa - fit - ant_slack - cam_end - 11, cam_xu + 10];
cam_fl_bolts = [for (x = [cam_fl_x[0] + 5.5, cam_fl_x[1] - 5.5]) [x, (cam_fl_back + cam_fl_front) / 2 + 1.5]];

// The whole cradle, in the PCB frame: frame, beam run up to a flange on the board.
module cam_cradle_body() intersection() {
    union() {
        cam_cradle_frame(-60);
        cam_unplace() difference() {
            translate([cam_fl_x[0], cam_fl_back - 5, 0]) cube([cam_fl_x[1] - cam_fl_x[0], cam_fl_front - cam_fl_back + 5, cam_flange_t]);
            for (b = cam_fl_bolts) translate([b[0], b[1], 0]) board_bolt(cam_flange_t);
        }
    }
    translate([-200, -cam_bk, -200]) cube(400);   // flat back
    cam_unplace() translate([-200, -200, 0]) cube(400);   // nothing above the board underside
}
module cam_cradle() cam_place() cam_cradle_body();
echo(str("cam_cradle: 2x M3x", m3_len(cam_flange_t), " countersunk + nut; ESP32 held by 2x M2.5x", cam_screw_len, " self-tapping"));

// Just the frame: both end clamps, the ledge and the top beam, to check the fit
// before printing the flange. Prints on its back like the full cradle.
module cam_fit_test() cam_cradle_frame();

// ---------------------------------------------------------------- battery, can

module bank_strap() {
    sl = 15;
    bw = bank[1] + 2 * fit;
    bh = bank[2] + fit;
    difference() {
        rotate([90, 0, 90]) linear_extrude(sl, center = true) {
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0]) {
                translate([bw / 2, 0]) square([wall, bh + wall]);
                translate([bw / 2, 0]) square([wall + 14, 4]);
            }
            translate([-bw / 2 - wall, bh]) square([bw + 2 * wall, wall]);
        }
        for (s = [-1, 1]) translate([0, s * (bw / 2 + wall + 8), 0]) screw_hole();
    }
}

// One slotted tab for all eight, built around M4 holes already drilled in the
// board. Wall at local x 0..tab_wall_t; face A (x=0) has a short toe, face B
// (x=tab_wall_t) has the plate with one long slot that starts under a gap in
// the wall. Front/rear: face A against the can, toe under it, slot outside.
// Sides: flipped 180, face B against the can, plate and slot under it, toe
// outside. Either way the can sits on 8 mm of plastic at every tab. The M4
// head and washer sit in a channel below the plate top.
tab_t      = 8;                                  // base plate; the can sits on it
tab_chan_d = 4.5;                                // head channel depth: M4 button/pan head + washer
tab_chan_w = 10.5;                               // M4 washer (9mm) + room
tab_toe    = 8;                                  // face-A toe: under the can front/rear, outside it on the sides
tab_toe_w  = 20;
tab_wall_t = strap_w > 0 ? 13 : 6;
pillar_w   = (tab_w - tab_gap) / 2;
pillar_mid = tab_gap / 2 + pillar_w / 2;
// bolt centre, measured from face B, at the measured can size
side_s = (can_w / 2 + can_clear) - tab_hole_side_x;                   // under the can
end_s  = tab_hole_end_y - (can_dp / 2 + can_clear) - tab_wall_t;      // outside the wall
tab_s  = [min(side_s, end_s) - tab_travel_in, max(side_s, end_s) + tab_travel_in];   // slot range from face B
tab_slot_x = [tab_wall_t + tab_s[0], tab_wall_t + tab_s[1]];                                    // ...in local x

// Googly eye: a housing with a stem hole in its face, and a pupil whose stem
// goes through it and gets a washer pressed on behind. Housing frame: z=0 is the
// face (print it face-down), the open back screws to the stalk.
eye_r        = eye_d / 2;
eye_stem_r   = 2.5;
eye_hole_r   = eye_stem_r + eye_travel;
eye_washer_r = eye_hole_r + 2;
eye_cav_r    = eye_washer_r + eye_travel + 0.5;
eye_face_t   = 2;
eye_washer_t = 2.5;
eye_depth    = eye_face_t + 0.3 + eye_washer_t + 1.2;
eye_stem_l   = eye_face_t + 0.6 + eye_washer_t;      // 0.6 end play keeps it loose
eye_rim_mid  = (eye_cav_r + eye_r) / 2;
eye_screw_dz = 6;                                    // screws at +-this on the stalk
eye_screw_dy = sqrt(eye_rim_mid ^ 2 - eye_screw_dz ^ 2);
// Stalk: a plate on the wall pillar nearer the robot's centerline, set forward
// of the wall so a flaring can doesn't touch it. The eye hangs off its inner edge.
stalk_x0  = 3;
stalk_t   = 4;
eye_cy    = pillar_mid + eye_screw_dy;
eye_z     = tab_wall_h + eye_r + 3;
stalk_top = eye_z + eye_screw_dz + 6;

module eye() {
    difference() {
        cylinder(r = eye_r, h = eye_depth);
        translate([0, 0, eye_face_t]) cylinder(r = eye_cav_r, h = eye_depth);
        translate([0, 0, -1]) cylinder(r = eye_hole_r, h = eye_face_t + 2);
        // pilots for the stalk screws; four, so either eye fits either stalk
        for (x = [-1, 1], y = [-1, 1]) translate([x * eye_screw_dz, y * eye_screw_dy, 1.5])
            cylinder(d = m3_tap_d, h = eye_depth);
    }
}

// Pupil (disc down) and its washer, side by side. Print black. Press the washer
// flush onto the stem end from behind the housing; a drop of CA if it's loose.
module eye_pupil() {
    cylinder(d = eye_pupil_d, h = 2);
    cylinder(r = eye_stem_r, h = 2 + eye_stem_l);
    translate([eye_pupil_d / 2 + eye_washer_r + 4, 0, 0]) difference() {
        cylinder(r = eye_washer_r, h = eye_washer_t);
        translate([0, 0, -1]) cylinder(r = eye_stem_r - 0.1, h = eye_washer_t + 2);
    }
}

// eye: 0 = none, +1/-1 = eye stalk on the +y/-y side
module can_tab(eye = 0) {
    tip = tab_slot_x[1] + 7;
    difference() {
        union() {
            linear_extrude(tab_t) {
                hull() {
                    translate([0, -tab_w / 2]) square([tab_wall_t, tab_w]);
                    translate([tip - 7, 0]) circle(r = 7);
                }
                hull() for (y = [-1, 1]) translate([-tab_toe + 4, y * (tab_toe_w / 2 - 4)]) circle(r = 4);
                translate([-tab_toe + 4, -tab_toe_w / 2]) square([tab_toe, tab_toe_w]);
            }
            for (s = [-1, 1]) mirror([0, s < 0 ? 1 : 0, 0])
                translate([0, tab_gap / 2, 0]) cube([tab_wall_t, pillar_w, tab_wall_h]);
            if (eye != 0) mirror([0, eye < 0 ? 1 : 0, 0])
                translate([stalk_x0, tab_gap / 2, tab_wall_h - 1]) cube([stalk_t, pillar_w, stalk_top - tab_wall_h + 1]);
        }
        hull() for (x = tab_slot_x) translate([x, 0, -1]) cylinder(d = tab_bolt_d, h = tab_t + 2);
        hull() for (x = tab_slot_x) translate([x, 0, tab_t - tab_chan_d]) cylinder(d = tab_chan_w, h = tab_chan_d + 1);
        if (strap_w > 0)   // tunnel along y, behind the can-facing skin
            translate([5, -tab_w, (tab_wall_h - strap_w) / 2 + 4]) cube([3.5, 2 * tab_w, strap_w]);
        if (eye != 0) mirror([0, eye < 0 ? 1 : 0, 0])
            for (z = [-1, 1]) translate([0, pillar_mid, eye_z + z * eye_screw_dz]) rotate([0, 90, 0])
                cylinder(d = m3_clear_d, h = 30);
    }
}
echo(str("can_tab: M4x", [for (l = [12, 16, 20, 25]) if (l >= tab_t - tab_chan_d + board_t + 3.2 + 0.8 + 1) l][0],
    " button/pan head + washer in the channel, nut + washer under the board"));

// Eye, pupil and washer where they sit on a tab (same frame), pupil sagged down.
module tab_eye(eye) {
    mirror([0, eye < 0 ? 1 : 0, 0]) translate([stalk_x0 + stalk_t + eye_depth, eye_cy, eye_z]) rotate([0, -90, 0]) {
        tint(c_face) eye();
        tint(c_pupil) translate([-eye_travel, 0, -2.3]) {
            cylinder(d = eye_pupil_d, h = 2);
            cylinder(r = eye_stem_r, h = 2 + eye_stem_l);
            translate([0, 0, 2 + eye_face_t + 0.6]) cylinder(r = eye_washer_r, h = eye_washer_t);
        }
    }
}

// [x, y, angle, eye] for each tab on the board top: the tab's local origin (face A)
// and the direction of its local +x. Front/rear point away from the can; the
// side tabs are flipped, pointing at it, with face B on the can.
// Eyes lean toward the centerline: the front-right tab's local +y is world -x.
// (rect can only: the round layout has no drilled holes to match)
tab_list = let (x = can_w / 2 + can_clear + tab_wall_t, y = can_dp / 2 + can_clear)
      concat(
        [for (ty = side_tab_y, s = [-1, 1]) [s * x, ty, s > 0 ? 180 : 0, 0]],
        [for (s = [-1, 1]) [s * front_tab_x, y, 90, eyes ? s : 0]],
        [for (s = [-1, 1]) [s * rear_tab_x, -y, 270, 0]]);

function rot2(v, a) = [v[0] * cos(a) - v[1] * sin(a), v[0] * sin(a) + v[1] * cos(a)];
// the drilled holes: fixed, the tabs slide over them
tab_bolts = concat([for (ty = side_tab_y, s = [-1, 1]) [s * tab_hole_side_x, ty]],
                   [for (s = [-1, 1]) [s * front_tab_x, tab_hole_end_y]],
                   [for (s = [-1, 1]) [s * rear_tab_x, -tab_hole_end_y]]);
// farthest corner of each placed tab from the board centre (slot tip, toe corners, wall corners)
function tab_far(t) = max([for (p = [[tab_slot_x[1] + 7, 0], [tab_slot_x[1], 7], [tab_slot_x[1], -7],
                                     [-tab_toe, tab_toe_w / 2 - 4], [-tab_toe, -tab_toe_w / 2 + 4],
                                     [tab_wall_t, tab_w / 2], [tab_wall_t, -tab_w / 2], [0, tab_w / 2], [0, -tab_w / 2]])
                             norm([t[0], t[1]] + rot2(p, t[2]))]);
max_tip_r = max([for (t = tab_list) tab_far(t)]);
max_bolt_r = max([for (b = tab_bolts) norm(b)]);
echo(str("can tabs: 8 x can_tab on the drilled M4 holes, sides flipped; slot ", tab_s[0], " to ", tab_s[1],
    " mm from the wall; can at least ", can_w - 2 * tab_travel_in, " x ", can_dp - 2 * tab_travel_in,
    " mm; tabs reach ", round(max_tip_r), " of ", board_r, " mm radius"));
if (max_tip_r > board_r + 1) echo("WARNING: a can tab hangs off the board edge at the measured can size");
if (tab_slot_x[0] - tab_bolt_d / 2 < 0) echo("WARNING: the slot runs out past face A");

eye_gap = 2 * (front_tab_x - eye_cy - eye_r);
if (eyes) echo(str("eyes: ", eye_d, " mm, ", round(eye_z + board_t), " mm up; pupil wobbles ", eye_travel,
    " mm", can_shape == "rect" ? str("; ", round(eye_gap), " mm between them") : ""));
if (eyes && can_shape == "rect" && eye_gap < 2) echo("WARNING: the eyes overlap — raise front_tab_x");
if (eye_pupil_d / 2 < eye_hole_r + eye_travel) echo("WARNING: pupil too small, the stem hole shows — raise eye_pupil_d");
if (eye_r - eye_cav_r < 5) echo("WARNING: eye rim too thin for the M3s — raise eye_d or lower eye_travel");

// Swivel caster: the fork must clear the pivot nut, and stay on the board as it swings.
caster_swing_r = norm([caster_trail + caster_tr, caster_fw / 2]);
nut_clear = (caster_plate_bot - 12) - (caster_tr + caster_lift + sqrt(max(0, caster_tr ^ 2 - caster_trail ^ 2)));
echo(str("caster: mount ", caster_mount_h, " mm tall, swings to ", round(norm([0, caster_y]) + caster_swing_r),
    " of ", board_r, " mm radius; M8 nut clears the wheel by ", round(nut_clear), " mm"));
if (nut_clear < 2) echo("WARNING: caster wheel hits the pivot nut — raise caster_trail");
if (caster_mount_h < 8) echo("WARNING: caster too tall for ride height — shrink caster_wheel_d");

// Handle hole: distance from a point to the slot's edge (negative = inside it).
handle_half = handle_w / 2 - handle_h / 2;   // round-end centers at +-this
function handle_dist(p) = norm([max(abs(p[0]) - handle_half, 0), p[1] - handle_cy]) - handle_h / 2;
handle_hits = concat(
    [for (b = tab_bolts) if (handle_dist(b) < 4.5 + 1) "a can tab bolt"],
    [for (c = [[-32, caster_y - 17], [32, caster_y - 17], [0, caster_y - 17]])
        if (handle_dist(c) < handle_keepout) "the caster mount"]);
handle_near_y = handle_cy + handle_h / 2;   // slot edge nearest the board center
can_dp_max = 2 * (-handle_near_y - can_clear);
echo(str("handle: ", handle_w, "x", handle_h, " mm slot at the back; can depth up to ", floor(can_dp_max),
    " mm before the can covers it; ", round(caster_mount_h + board_t), " mm finger room above the caster"));
if (len(handle_hits) > 0) echo(str("WARNING: handle hole hits ", handle_hits));
if (can_shape == "rect" && can_dp > can_dp_max) echo("WARNING: a can this deep covers the handle hole");

// ---------------------------------------------------------------- stand-ins for bought parts

module ghost_motor() {   // shaft points +x, axis on x
    tint("silver") rotate([0, -90, 0]) {
        translate([0, 0, 0]) cylinder(d = gearbox_d, h = gearbox_l);
        translate([0, 0, gearbox_l]) cylinder(d = motor_d, h = motor_l + motor_tail_l);
    }
    tint("dimgray") translate([0, shaft_offset, 0]) rotate([0, 90, 0]) cylinder(d = shaft_d, h = shaft_l);
}

module ghost_pcb(size, h, c) {
    tint(c) translate([-size[0] / 2, -size[1] / 2, 3 + standoff_h]) cube([size[0], size[1], 1.6]);
    tint("black", 0.6) translate([-size[0] / 4, -size[1] / 4, 4.6 + standoff_h]) cube([size[0] / 2, size[1] / 2, h - 1.6]);
}

module ghost_bearing() {   // 608, same frame as the bushing
    tint("silver") difference() {
        cylinder(d = brg_od, h = brg_t);
        translate([0, 0, -1]) cylinder(d = 8, h = brg_t + 2);
    }
}


// ---------------------------------------------------------------- power holders
// All three bolt through the board with 2x M3 countersunk + nut (board_bolt).

// Snap rail: wall along x at y 0..wall with an inward (-y) lip at z0+gap, 45 deg lead-in on top.
module snap_wall(len, wall, z0, gap, lip) {
    translate([-len / 2, 0, 0]) cube([len, wall, z0 + gap + lip + 0.8]);
    translate([-len / 2, 0, z0 + gap]) rotate([90, 0, 90]) linear_extrude(len)
        polygon([[0, 0], [-lip, 0], [0, lip]]);
}

// Tray: walls on the two long sides with lips, ends open, bolt ears at the ends.
module snap_clip(inner, z0, gap, lip, len, wall) {
    pl = len + 2 * 10;
    pw = inner + 2 * wall;
    difference() {
        union() {
            translate([-pl / 2, -pw / 2, 0]) cube([pl, pw, holder_t]);
            for (s = [-1, 1]) mirror([0, s < 0 ? 1 : 0, 0])
                translate([0, inner / 2, 0]) snap_wall(len, wall, z0, gap, lip);
            children();
        }
        for (s = [-1, 1]) translate([s * (pl / 2 - 5), 0, 0]) board_bolt(holder_t);
    }
}

// PD trigger: PCB rests on 1 mm ledges pd_under above the plate, lips snap over its edges.
module pd_trigger_mount() {
    w = pd_trig[1] + 2 * snap_clr;
    l = pd_trig[0] * 0.6;
    snap_clip(w, holder_t + pd_under, pd_trig[2] + 0.2, 0.6, l, 1.6)
        for (s = [-1, 1]) translate([-l / 2, s > 0 ? w / 2 - 1 : -w / 2, 0]) cube([l, 1.01, holder_t + pd_under]);
}

// Fuse holder body drops between the walls onto the plate, lips hold its top edges.
module fuse_clip() snap_clip(fuse_holder[1] + 2 * snap_clr, holder_t, fuse_holder[2] + snap_clr, 1, 20, 2);

// Switch panel, in board frame: flange (z 0..holder_t) on the board, wall at x 0..sw_wall
// hanging down, rocker through it along +x (outward). Printed wall-down.
sw_wall   = 3;
sw_w      = switch_d + 12;
sw_h      = holder_t + switch_d + 10;
sw_flange = 16;
sw_hole_z = holder_t + 3 + switch_d / 2;
module tdrop_z(d, h) linear_extrude(h, center = true) hull() {   // point toward -x: up when printed
    circle(d = d, $fn = 32);
    translate([-d / 2 * sqrt(2), 0]) square(0.01, center = true);
}
module switch_mount() difference() {
    union() {
        translate([-sw_flange, -sw_w / 2, 0]) cube([sw_flange + sw_wall, sw_w, holder_t]);
        translate([0, -sw_w / 2, 0]) cube([sw_wall, sw_w, sw_h]);
        for (s = [-1, 1]) translate([0, s * (sw_w / 2 - 1.5) + 1.5, 0]) rotate([90, 0, 0])
            linear_extrude(3) polygon([[sw_wall, 0], [-sw_flange, 0], [-sw_flange, holder_t], [0, sw_h * 0.7]]);
    }
    translate([-1, 0, sw_hole_z]) rotate([0, 90, 0]) cylinder(d = switch_d + 0.2, h = 10, $fn = 96);
    // wall thinned to switch_panel around the hole, from the inside face
    translate([sw_wall - switch_panel - 20, 0, sw_hole_z]) rotate([0, 90, 0]) cylinder(d = switch_d + 6, h = 20, $fn = 96);
    for (s = [-1, 1]) translate([-sw_flange / 2, s * (sw_w / 2 - 7), 0]) {
        tdrop_z(m3_clear_d, 50);
        translate([0, 0, holder_t - m3_nut_t - 0.6]) cylinder(d = (m3_nut_af + m3_nut_fit) / cos(30), h = 10, $fn = 6);
    }
}

// ---------------------------------------------------------------- assembly

cradle_x = gearbox_face_x - gearbox_l - motor_l / 2;
cam_lens = cam_to_hang([0, cam_T + esp32_lens_proud, cam_W / 2]);   // lens tip, cradle-relative
cam_y    = board_r - cam_from_edge - cam_lens[1];

cam_view = atan((cam_lens[2]) / cam_from_edge);
if (cam_view < cam_tilt + cam_vfov / 2)
    echo(str("WARNING: the board edge is in the camera view (edge at ", round(cam_view), " deg up, view reaches ",
             cam_tilt + cam_vfov / 2, ") — raise cam_drop or lower cam_from_edge"));
for (p = [[cam_xu, cam_T, cam_W + fit + ledge],
          [cam_xa - fit - ant_slack - cam_end, ant_t + fit + lip_t, cam_W + fit + ledge]])
    let (h = cam_to_hang(p)) if (norm([h[0], cam_y + h[1]]) > board_r)
        echo(str("WARNING: the camera cradle pokes past the board rim at x=", p[0], " — raise cam_from_edge"));
echo(str("camera: lens ", round(cam_lens[2]), " mm under the board, ", cam_from_edge, " mm behind the edge"));

// assembly(only = name) shows one placed part; these are its names, in assembly order.
// Ghosts stand in for bought parts; tools/clash_check.py treats them as keep-outs only.
function lr(s) = s < 0 ? "_l" : "_r";
function sel(n) = is_undef($only) || $only == "" || $only == n;
assembly_ghosts = ["motor_l", "motor_r", "bearing", "m8_pivot", "m4_axle", "l298n", "lm2596", "bank", "camera", "can"];
assembly_items = concat(["board"],
    [for (s = [-1, 1], n = ["motor_bracket", "motor_cradle", "wheel", "tire"]) str(n, lr(s))],
    ["caster_mount"], [for (i = [0:len(skid_pos) - 1]) if (skid_gap > 0) str("skid_", i)],
    ["l298n_mount", "lm2596_mount", "cam_cradle", "bank_strap_0", "bank_strap_1", "pd_trigger_mount", "fuse_clip", "switch_mount"],
    [for (i = [0:len(tab_list) - 1]) str("can_tab_", i)],
    [for (i = [0:len(tab_list) - 1]) if (tab_list[i][3] != 0) str("tab_eye_", i)],
    ["caster_fork", "caster_wheel"], caster_tire_groove > 0 ? ["caster_tire"] : [],
    [for (g = assembly_ghosts) if (g != "can" || show_can) g]);

module under_parts() {
    for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
        if (sel(str("motor_bracket", lr(s)))) hang(gearbox_face_x, drive_y) motor_bracket();
        if (sel(str("motor_cradle", lr(s)))) hang(cradle_x, drive_y) motor_cradle();
    }
    if (sel("caster_mount")) hang(0, caster_y) caster_mount();
    if (skid_gap > 0) for (i = [0:len(skid_pos) - 1]) if (sel(str("skid_", i))) hang(skid_pos[i][0], skid_pos[i][1]) skid();
    if (sel("l298n_mount")) hang(l298n_pos[0], l298n_pos[1]) l298n_mount();
    if (sel("lm2596_mount")) hang(lm2596_pos[0], lm2596_pos[1]) lm2596_mount();
    if (sel("cam_cradle")) hang(0, cam_y) cam_cradle();
    for (i = [0, 1]) if (sel(str("bank_strap_", i))) hang([-bank[0] / 2 + 20, bank[0] / 2 - 20][i], bank_y) bank_strap();
    if (sel("pd_trigger_mount")) hang(pd_trig_pos[0], pd_trig_pos[1]) pd_trigger_mount();
    if (sel("fuse_clip")) hang(fuse_pos[0], fuse_pos[1]) fuse_clip();
    if (sel("switch_mount")) hang(switch_r * cos(switch_a), switch_r * sin(switch_a), switch_a) translate([-sw_wall, 0, 0]) switch_mount();
}

module top_parts() {
    for (i = [0:len(tab_list) - 1]) if (sel(str("can_tab_", i))) let(t = tab_list[i])
        translate([t[0], t[1], ride_h + board_t]) rotate([0, 0, t[2]]) can_tab(t[3]);
}

module ghost_can() {
    taper = 1.12;
    module footprint(o = 0) {
        if (can_shape == "round") circle(d = can_base_d - o, $fn = 96);
        else offset(r = can_corner_r) square([can_w - 2 * can_corner_r - o, can_dp - 2 * can_corner_r - o], center = true);
    }
    translate([0, 0, ride_h + board_t + tab_t]) difference() {   // rests on the tab plates
        linear_extrude(can_h, scale = taper) footprint();
        translate([0, 0, 3]) linear_extrude(can_h, scale = taper) footprint(6);
    }
}

// assembly colors, one per part group
c_frame = "orange";                // board-mounted printed parts
c_board = "burlywood";
c_drive = "dimgray";               // motors, wheels, caster
c_tire  = "black";
c_elec  = "seagreen";              // PCBs, battery, camera
c_face  = "white";
c_pupil = "black";
c_can   = [0.6, 0.75, 0.9, 0.25];  // see-through ghost

module assembly(only = "") {
    $only = only;
    e = is_undef($explode) ? 0 : $explode;   // install view: caster pulled apart
    if (sel("board")) tint(c_board) translate([0, 0, ride_h]) linear_extrude(board_t) board_2d();
    tint(c_frame) under_parts();
    tint(c_frame) top_parts();

    for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
        if (sel(str("motor", lr(s)))) translate([gearbox_face_x, drive_y, wheel_tr]) tint(c_drive) ghost_motor();
        tint(c_drive) translate([wheel_cx - wheel_w / 2, drive_y, wheel_tr]) rotate([0, 90, 0]) {
            if (sel(str("wheel", lr(s)))) wheel();
            if (sel(str("tire", lr(s)))) tint(c_tire) translate([0, 0, groove_edge + tire_fit_w / 2]) scale([tire_k, tire_k, 1]) tire();
        }
    }
    // caster, trailing backward as it would driving forward
    translate([0, caster_y, caster_plate_bot + caster_plate_t]) {
        if (sel("caster_fork")) tint(c_frame) caster_fork();
        if (sel("bearing")) translate([0, 0, -brg_t + 18 * e]) tint(c_drive) ghost_bearing();
        if (sel("m8_pivot")) translate([0, 0, -caster_plate_t - 4 + 45 * e]) tint("silver") cylinder(d = 8, h = caster_plate_t + caster_mount_h + 2, $fn = 24);
        tint(c_drive) translate([-caster_wheel_w / 2 - caster_gap, -caster_trail, caster_axle_zl - 35 * e]) rotate([0, 90, 0]) {
            if (sel("m4_axle")) tint("silver") translate([0, 0, caster_gap + caster_wheel_w / 2 - 20 - 45 * e]) cylinder(d = 4, h = 40, $fn = 16);
            if (sel("caster_wheel")) caster_wheel();
            if (caster_tire_groove > 0 && sel("caster_tire")) tint(c_tire) translate([0, 0, 30 * e + caster_gap - 0.3 + (caster_wheel_w - caster_tire_w) / 2]) scale([caster_tire_k, caster_tire_k, 1]) caster_tire();
        }
    }
    if (sel("l298n")) hang(l298n_pos[0], l298n_pos[1]) ghost_pcb(l298n, l298n_h, c_elec);
    if (sel("lm2596")) hang(lm2596_pos[0], lm2596_pos[1]) ghost_pcb(lm2596, lm2596_h, c_elec);
    if (sel("bank")) tint(c_elec) translate([-bank[0] / 2, bank_y - bank[1] / 2, ride_h - bank[2]]) cube(bank);
    if (sel("camera")) hang(0, cam_y) cam_place() {
        tint(c_elec) translate([cam_xa + ant_l, 0, 0]) cube([cam_L - ant_l, cam_T, cam_W]);
        tint(c_elec) translate([cam_xa, 0, ant_z0]) cube([ant_l, ant_t, ant_w]);
        tint("black") translate([0, cam_T, cam_W / 2]) rotate([-90, 0, 0]) cylinder(d = 8, h = esp32_lens_proud);
    }
    for (i = [0:len(tab_list) - 1]) let(t = tab_list[i]) if (t[3] != 0 && sel(str("tab_eye_", i)))
        translate([t[0], t[1], ride_h + board_t]) rotate([0, 0, t[2]]) tab_eye(t[3]);
    if (show_can && sel("can")) tint(c_can) ghost_can();
}

// Install steps, in build order: the placed parts (assembly_items) each one adds.
install_steps = [
    ["wheels", ["motor_l", "motor_r", "wheel_l", "wheel_r", "tire_l", "tire_r"]],
    ["motor_mounts", ["motor_bracket_l", "motor_bracket_r", "motor_cradle_l", "motor_cradle_r"]],
    ["caster", ["caster_mount", "m8_pivot", "caster_fork", "bearing", "caster_wheel", "caster_tire", "m4_axle"]],
    ["skids", [for (i = [0:len(skid_pos) - 1]) str("skid_", i)]],
    ["electronics", ["l298n_mount", "l298n", "lm2596_mount", "lm2596", "pd_trigger_mount", "fuse_clip", "switch_mount"]],
    ["bank_strap", ["bank_strap_0", "bank_strap_1", "bank"]],
    ["camera", ["cam_cradle", "camera"]],
    ["can", concat([for (i = [0:len(tab_list) - 1]) str("can_tab_", i)], ["can"])],
    ["eyes", [for (i = [0:len(tab_list) - 1]) if (tab_list[i][3] != 0) str("tab_eye_", i)]],   // shelved: render with eyes = true
];
function install_parts(step) = [for (s = install_steps) if (s[0] == step) s[1]][0];

// The finished robot in grey with one step's parts in color; the caster step is exploded.
module install_view(step) {
    hi = install_parts(step);
    assert(!is_undef(hi), str("unknown install step ", step));
    for (n = assembly_items) let(g = len([for (h = hi) if (h == n) 1]) == 0)
        if (install_grey || !g) let($grey = g, $explode = step == "caster" ? 1 : 0) assembly(n);
}

module handle_2d() hull() for (s = [-1, 1]) translate([s * handle_half, handle_cy]) circle(d = handle_h);

module board_2d() difference() {
    circle(r = board_r, $fn = 128);
    handle_2d();
}

// 1:1 drilling template: footprint of every part at the board face, holes included.
module drill_template() {
    difference() {
        circle(r = board_r, $fn = 180);
        circle(r = board_r - 0.6, $fn = 180);
    }
    difference() {   // handle outline: line it up with the real hole
        handle_2d();
        offset(delta = -0.6) handle_2d();
    }
    for (a = [0, 90]) rotate(a) square([20, 0.5], center = true);
    projection(cut = true) translate([0, 0, -(ride_h - 0.5)]) under_parts();
    // can tab bolts: drill through, target rings so they stand out
    for (b = tab_bolts) translate(b) difference() {
        circle(d = 12);
        circle(d = 11);
    }
    for (b = tab_bolts) translate(b) circle(d = tab_bolt_d);
}

// ---------------------------------------------------------------- print orientation

print_parts = ["motor_bracket", "motor_cradle", "wheel", "tire", "wheel_coupon", "caster_mount", "caster_fork",
               "caster_wheel", "caster_tire", "caster_bushing", "skid", "l298n_mount",
               "lm2596_mount", "cam_cradle", "cam_fit_test", "bank_strap", "pd_trigger_mount", "fuse_clip", "switch_mount", "can_tab", "eye_tab", "eye", "eye_pupil", "shaft_fit_test", "gb_fit_test"];


// ---------------------------------------------------------------- fit tests
// Print these first: they check the wheel hub on the real shaft and the bracket
// holes on the real gearbox before the big parts.

// Hub ring: the wheel's D bore, set screw and nut trap, nothing else.
fit_hub_h = 2 * hub_set_z;
module shaft_fit_test() {
    nut_w = m3_nut_af + m3_nut_fit;
    difference() {
        cylinder(r = hub_r, h = fit_hub_h);
        translate([0, 0, -1]) d_bore(fit_hub_h + 2);
        translate([0, 0, hub_set_z]) rotate([-90, 0, 0]) cylinder(d = m3_clear_d, h = hub_r + 1, $fn = 24);
        translate([-nut_w / 2, hub_nut_y0, -1]) cube([nut_w, hub_nut_y1 - hub_nut_y0, hub_set_z + nut_w / 2 + 1]);
    }
}
echo(str("shaft_fit_test: OD ", 2 * hub_r, " x ", fit_hub_h, " mm tall"));

// Gearbox plate: the bracket's boss cutout and 6 slotted M3 holes, 3mm thick.
gb_fit_t = 3;
module gb_fit_test() {
    difference() {
        cylinder(r = mbr_plate_r, h = gb_fit_t);
        translate([0, 0, -1]) cylinder(d = gb_boss_d + 1, h = gb_fit_t + 2);
        for (a = [0:60:359]) rotate([0, 0, a]) translate([0, 0, -1])
            hull() for (r = gb_pcd_range / 2) translate([r, 0, 0]) cylinder(d = m3_clear_d, h = gb_fit_t + 2, $fn = 24);
        translate([mbr_plate_r - 1.5, -1, gb_fit_t - 0.6]) cube([2, 2, 1]);   // 12 o'clock mark
    }
}

chamfered_parts = ["motor_bracket", "motor_cradle", "caster_mount", "skid", "l298n_mount",
    "lm2596_mount", "bank_strap", "can_tab", "eye_tab"];
module print_part(p) {
    if (len([for (c = chamfered_parts) if (c == p) 1]) > 0) bottom_chamfer() print_raw(p);
    else print_raw(p);
}

module print_raw(p) {
    if (p == "motor_bracket") translate([0, 0, mbr_t]) rotate([0, 90, 0]) motor_bracket();   // plate face down
    else if (p == "motor_cradle") translate([0, 0, 6]) rotate([0, 90, 0]) motor_cradle();
    else if (p == "wheel") wheel();
    else if (p == "tire") translate([0, 0, tire_w]) mirror([0, 0, 1]) tire();   // flat face down
    else if (p == "wheel_coupon") wheel_coupon();
    else if (p == "caster_mount") caster_mount();                          // flange down
    else if (p == "caster_fork") rotate([180, 0, 0]) caster_fork();       // plate down, legs up
    else if (p == "caster_wheel") caster_wheel();
    else if (p == "caster_tire") caster_tire();
    else if (p == "caster_bushing") caster_bushing();
    else if (p == "skid") skid();
    else if (p == "l298n_mount") l298n_mount();
    else if (p == "lm2596_mount") lm2596_mount();
    else if (p == "cam_cradle") translate([0, 0, cam_bk]) rotate([90, 0, 0]) cam_cradle_body();    // back down
    else if (p == "cam_fit_test") translate([0, 0, cam_bk]) rotate([90, 0, 0]) cam_fit_test();
    else if (p == "bank_strap") translate([0, 0, 7.5]) rotate([0, 90, 0]) bank_strap();
    else if (p == "pd_trigger_mount") pd_trigger_mount();
    else if (p == "fuse_clip") fuse_clip();
    else if (p == "switch_mount") translate([0, 0, sw_wall]) rotate([0, 90, 0]) switch_mount();   // wall down
    else if (p == "can_tab") can_tab();
    else if (p == "eye_tab") can_tab(1);
    else if (p == "eye") eye();                                           // face down
    else if (p == "eye_pupil") eye_pupil();
    else if (p == "shaft_fit_test") shaft_fit_test();
    else if (p == "gb_fit_test") gb_fit_test();
}

// Every part in print orientation on a 3-wide grid, labelled — for pictures, not printing.
module parts_sheet() {
    pitch = 140;
    for (i = [0:len(print_parts) - 1]) translate([(i % 3) * pitch, -floor(i / 3) * pitch, 0]) {
        color("orange") print_part(print_parts[i]);
        color("black") translate([0, -48, 0]) linear_extrude(1)
            text(print_parts[i], size = 7, halign = "center");
    }
}

if (part == "assembly") {
    echo(assembly_items = assembly_items);
    echo(install_names = [for (s = install_steps) s[0]]);
    if (install_view != "") install_view(install_view); else assembly(only);
}
else if (part == "parts_sheet") parts_sheet();
else if (part == "drill_template") drill_template();
else print_part(part);
