// Trash Can Robot — every dimension lives here (mm).
// Tags: [MEASURED] = checked on the real part, [DEFAULT] = online spec or a
// guess. Remeasure the [DEFAULT]s, edit, run ./render.sh.

// ---------- Print finish ----------
edge_chamfer = 0.6;   // bed-edge chamfer on printed parts: hides elephant's foot, softens edges; 0 = off

// ---------- Chassis: round cutting board ----------
board_d      = 357;   // [MEASURED]
board_t      = 7;     // [MEASURED] HDPE: too thin for wood screws, parts bolt through
// The board's handle hole (a slot with round ends), turned to the back.
handle_w     = 90;    // [DEFAULT] slot length, end to end
handle_h     = 25;    // [DEFAULT] slot width
handle_from_edge = 15; // [DEFAULT] board edge to the slot's outer side
handle_keepout = 8;   // nothing bolts to the board within this of the slot

// ---------- Trash can (sits on top) ----------
can_shape    = "rect"; // "rect" (square-ish) or "round"
can_w        = 300;   // [MEASURED ~30cm] rect: base width, left-right
can_dp       = 230;   // [MEASURED ~23cm] rect: base depth, front-back
can_corner_r = 25;    // [DEFAULT] rect: corner rounding (preview only)
can_base_d   = 280;   // [DEFAULT] round: base diameter
can_h        = 400;   // [DEFAULT] preview only
can_clear    = 1.5;   // gap between can and tab wall at mid-slide

// ---------- Can tabs: 2 per side, one slot each, M4 bolt + nut through the board ----------
// Wall outside the can, plate reaching in under the can's edge (a 30cm can leaves
// no board outside it for the bolts). The bolt head sits in a channel in the plate,
// so the can rests on the plate, not the head. A single bolt lets a tab pivot; the
// wall pressed flat against the can is what stops it. If one still twists, add a
// toothed washer under it.
tab_travel_in  = 6;   // per side: the can may be this much smaller than can_w/can_dp (bigger is limited by the board edge)
// M4 holes already drilled in the board (Dec 2 template). The tabs are built
// around these, so don't move them: change the tabs instead.
tab_hole_side_x = 146.75;  // left/right pairs at +-this x, side_tab_y
tab_hole_end_y  = 146.75;  // front pair at +-front_tab_x, rear pair at +-rear_tab_x
tab_w        = 36;    // wall width
tab_gap      = 12;    // eye stalk sits beside the centerline by half this
tab_wall_h   = 40;    // wall height; taller = more tip resistance
tab_bolt_d   = 4.5;   // M4 clearance
strap_w      = 0;     // belt tunnel for a 25mm velcro strap around the can, 0 = none
// rect can: where each pair sits along its side (the rear pair is set by the handle)
side_tab_y   = [-15, -60]; // left/right pairs, behind the motor mounts (y 5-75)
front_tab_x  = 72;    // front pair, this far either side of center; carries the eyes

// ---------- Googly eyes, on stalks off the front tabs ----------
// Housing prints face-down in white, pupil + washer in black. The pupil's stem
// goes through the housing face and the washer presses on behind: M3x8 x2 per
// eye through the stalk into the housing rim.
eyes         = false;  // shelved 2026-09-28: sideways camera, face comes back later if at all
eye_d        = 45;
eye_pupil_d  = 25;    // covers the stem hole wherever the pupil sits
eye_travel   = 5;     // how far the pupil wobbles off center

// ---------- Drive motors: Greartisan 12V 100RPM (37mm gearbox) ----------
gearbox_d    = 37;    // [DEFAULT] spec
gearbox_l    = 24.5;  // [DEFAULT] spec
motor_d      = 36.2;  // [DEFAULT] spec
motor_l      = 33.3;  // [DEFAULT] spec
motor_tail_l = 6;     // [DEFAULT] brush cap / terminals behind the can
shaft_d      = 6;     // [DEFAULT] spec, D-shaft
shaft_flat   = 5.5;   // [DEFAULT] across the D flat
shaft_l      = 14;    // [DEFAULT] spec
shaft_offset = 0;     // [MEASURED] centric (photo)
// Gearbox face: 6x M3 threaded holes, 60 deg apart, one at 12 o'clock. Face is flush [MEASURED].
gb_holes_pcd = 28;    // [MEASURED ~28, tape] opposite hole to opposite hole; slots cover gb_pcd_range
gb_pcd_range = [27, 32];  // slotted so a 28 or a 31 PCD gearbox both fit
gb_thread    = 4;     // [LISTING] M3x6 with their ~2mm steel bracket = ~4mm into the gearbox; deeper can hit the gears
gb_boss_d    = 12;    // [PHOTO] raised ring around the shaft

// ---------- Wheels (printed by default) ----------
wheel_d      = 80;    // [DEFAULT]
wheel_w      = 20;
tire_groove  = 4;     // 2mm deep groove (diameter loss) for the TPU tire or an O-ring; 0 = none
groove_edge  = 2;     // rim lip below the groove / below its 45° flank
wheel_spokes = 6;     // spoke count (6 curved full-width spokes; >=5 keeps the rim stiff)
spoke_w_hub  = 4.4;     // curved full-width spoke: width at the hub
spoke_w_rim  = 3.4;     // ... and at the rim
spoke_sweep  = 20;    // degrees each spoke curves from hub to rim
spoke_fillet = 2;     // fillet where spokes meet hub and rim (>=2)
lip_undercut = 1;     // dovetail: lower groove lip rises this much outward, so the tire bead can't ride over it
bead_h       = 0.8;   // ridge in the middle of the tire seat (45° flanks), bites into the TPU band
hub_insert   = false; // true: M3 heat-set insert (radial) instead of the nut trap
insert_d     = 4.0;   // hole for a short M3 heat-set insert (4.6-5 mm knurl OD; check yours)
insert_l     = 5;     // insert length + 1
rim_t        = 4;     // radial rim wall under the groove (>=4)
tire_stretch = 0.02;  // TPU tire ID this much under the groove diameter
tire_t       = 3;     // tire radial thickness
tire_bead_clr = 0.2;  // tire's inside notch this much wider than the seat bead, each flank
tire_fit_w   = 0.4;   // tire narrower than the groove, total
edge_margin  = 6;     // wheel outer face inset from the board edge

// ---------- Drive layout ----------
// One rear caster, so the drive axle sits ahead of the can's center: the can's
// weight then lands inside the wheel-wheel-caster triangle.
drive_y      = 40;    // drive axle, forward of board center

// ---------- Swivel caster (printed, rear) ----------
// M8 pivot bolt through a 608 skate bearing, or the printed caster_bushing
// (same size) until you have one. Wheel spins on an M4 bolt.
caster_y       = -108; // pivot position; clear of the handle so fingers fit
caster_wheel_d = 50;
caster_wheel_w = 16;
caster_trail   = 22;   // axle trails the pivot, so the wheel self-aligns
caster_axle_d  = 4.4;  // M4 clearance, wheel spins on the bolt
pivot_bolt_d   = 8.4;  // M8 clearance = 608 bore
brg_od         = 22;   // 608 bearing / bushing
brg_t          = 7;
caster_lift    = 0.4;  // caster sits this much high so the drive wheels keep traction

// ---------- Front skids: stop the can tipping forward on hard braking ----------
skid_gap     = 8;     // floor clearance; 0 = no skids
skid_pos     = [[110, 118], [-110, 118]];

// ---------- Electronics ----------
l298n        = [43, 43]; // [LISTING] generic red L298N board
l298n_holes  = [36.6, 36.6]; // [LISTING] M3 (3.0 holes), center to center
l298n_h      = 28.6;     // [LISTING] incl. heatsink
lm2596       = [43, 21]; // [LISTING] B0D7ZWVSFW, standard blue LM2596S module
lm2596_holes = [30, 16]; // [STANDARD, verify] two 3mm holes, diagonal corners (6.5 in from the ends, 2.5 from the sides)
lm2596_h     = 14;       // [LISTING]
esp32        = [67.6, 28.1, 1.6]; // [LISTING 67.6 x 28.1; tape said 66 x 27, both too small] FORIOT ESP32-S3-CAM PCB (L incl. antenna, W, T); T is nominal
esp32_lens   = 17;              // [MEASURED] lens center from the antenna-end edge, centered across the width
esp32_lens_proud = 8;           // [PHOTO] lens front, in front of the PCB face
esp32_tab    = [5.5, 19.3, 2.6]; // [PHOTO] antenna tab past the header shoulders: length, width (19.3 scaled off the fit photo; 18 bound), thickness incl. module
esp32_usb_clear = 10;           // [MEASURED] header-free strip on the back at the USB end
esp32_corner = 4;               // [MEASURED] bare corners beside the USB ports, where the mounting holes are
esp32_hole   = [2.4, 1.8, 3];   // [FIT: 2.5 too close, 1.6 slightly too far] hole center from the USB edge, from the long edge (24.5mm apart); dia [MEASURED ~3]
// Mounted sideways, USB end to the right, so both USB-C ports plug in from the side.
cam_tilt     = 25;       // degrees upward. Baked into training data — don't change after collecting demos
cam_vfov     = 55;       // [GUESS] vertical field of view, portrait (sensor long axis vertical)
cam_drop     = 10;       // PCB top edge below the board underside
cam_from_edge = 9;       // lens tip behind the board edge: the board must stay out of the view, the cradle inside the rim

// ---------- Power bank ----------
bank         = [104, 70, 29]; // [LISTING] INIU P512 "smallest" 20000mAh (B0FX7T4H7D) — L, W, H
bank_y       = 45;

// ---------- Power holders ----------
pd_trig      = [25, 12, 1.6]; // [DEFAULT] USB-C PD trigger board: L, W, PCB thickness (USB-C end overhangs the clip)
pd_under     = 2;     // room under the PCB for solder joints
fuse_holder  = [38, 16, 11];  // [DEFAULT] inline blade (ATC) fuse holder body: L, W, H
switch_d     = 20;    // [LISTING] 20 mm round snap-in rocker (KCD1 style), panel hole
switch_panel = 2;     // panel thickness at the hole; snap-in rockers grip 1-2 mm
holder_t     = 5;     // base plate of the clips; M3 nut trap in it
snap_clr     = 0.3;   // per side, part in its clip

// ---------- Board positions (underside, board center = origin, +y = front) ----------
l298n_pos    = [0, -35];
lm2596_pos   = [-75, -70];  // holes already drilled
pd_trig_pos  = [80, -15];   // next to the bank's right end, behind the right motor
fuse_pos     = [80, -40];   // right after the trigger
switch_a     = -50;         // board-edge angle of the switch: rear right, between the side and rear can tabs
switch_r     = 168;         // panel outer face this far from center; rocker sticks out under the edge

// ---------- Fasteners / print ----------
wood_screw_d = 3.8;   // clearance for #6 / 3.5mm screws into the board
m3_tap_d     = 2.8;   // M3 self-tapping into plastic
m3_clear_d   = 3.4;
m3_nut_af    = 5.5;   // M3 nut across flats
m25_tap_d    = 2.2;   // M2.5 self-tapping into plastic
m3_nut_t     = 2.4;
m3_nut_fit   = 0.6;   // nut trap clearance across flats (PLA shrinks holes; 0.3 was tight)
standoff_h   = 5;
wall         = 3;
fit          = 0.3;   // clearance added to press/slide fits
$fn          = 64;

// ---------- Derived (don't edit) ----------
board_r      = board_d / 2;
wheel_r      = wheel_d / 2;
// Axle sits far enough below the board that the wheel clears it: no slots to cut.
axle_below   = wheel_r + 4;
wheel_cx     = board_r - edge_margin - wheel_w / 2;
mbr_t        = 4;                                // motor bracket face plate, between gearbox and wheel
wheel_gap    = 1;                                // plate to wheel hub
gearbox_face_x = wheel_cx - wheel_w / 2 - wheel_gap - mbr_t;  // gearbox face (shaft end)
shaft_in_wheel = shaft_l - mbr_t - wheel_gap;   // how much shaft the wheel hub gets
// Wheel hub set screw: M3 grub onto the D flat, nut trapped in a slot open to the
// hub's bed face (z=0, the shaft side). Screw sits mid-way along the engaged shaft.
hub_set_z    = min(shaft_in_wheel, wheel_w) / 2;
hub_nut_gap  = 1.5;   // plastic between the D flat and the nut
hub_nut_y0   = shaft_flat - shaft_d / 2 + fit / 2 + hub_nut_gap;  // nut inner face, from axis
hub_nut_y1   = hub_nut_y0 + m3_nut_t + 0.4;                       // nut outer face (slot 0.4 loose)
hub_wall_min = 4;     // plastic outside the nut trap / around the set screw (>=4)
groove_d     = wheel_d - tire_groove;
tire_id      = groove_d * (1 - tire_stretch);
tire_od      = tire_id + 2 * tire_t;
// Tire on the wheel: stretched radially by groove_d / tire_id (keeps its section, ~0.1 mm
// over a thinning band). The axle sits at this rolling radius.
tire_k       = tire_groove > 0 ? groove_d / tire_id : 1;
wheel_tr     = tire_groove > 0 ? tire_k * tire_od / 2 : wheel_r;
ride_h       = wheel_tr + axle_below;           // floor to board underside
tire_w       = wheel_w - 2 * groove_edge - tire_groove / 2 - tire_fit_w;  // flat part of the seat
hub_r        = max(9, ceil(hub_nut_y1 + hub_wall_min));            // 11 with defaults
motor_total_l  = gearbox_l + motor_l + motor_tail_l;
handle_cy    = -(board_r - handle_from_edge - handle_h / 2);
caster_wr    = caster_wheel_d / 2;                            // PLA wheel rim
caster_tire_groove = tire_groove;  // groove depth on the caster wheel; 0 = no groove, full-width solid PLA tread (no tire)
caster_groove_w  = caster_wheel_w - 4;                          // groove spans the wheel less a 2mm edge each side
caster_tire_id   = (caster_wheel_d - caster_tire_groove) * (1 - tire_stretch);
caster_tire_w    = caster_groove_w - tire_fit_w;
caster_tire_k    = caster_tire_groove > 0 ? (caster_wheel_d - caster_tire_groove) / caster_tire_id : 1;  // stretch onto the groove
caster_od        = caster_tire_groove > 0 ? caster_tire_k * (caster_tire_id + 2 * tire_t) : caster_wheel_d; // with tire on
caster_tr        = caster_od / 2;                               // rolling radius
caster_plate_t   = brg_t + 1.5;                                  // fork top plate, bearing pocket + lip
caster_plate_bot = caster_od + caster_lift + 3;                 // 3mm over the wheel
caster_mount_h   = ride_h - caster_plate_bot - caster_plate_t - 1; // 1mm collar gap
rear_tab_x   = handle_w / 2 + handle_keepout + tab_w / 2;   // rear pair flanks the handle hole
