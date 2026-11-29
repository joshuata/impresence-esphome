// presence-skeleton: master layout for the radar + PCB prototype.
//
// Every case, PCB, mount and antenna dimension lives here. Other files
// `include <skeleton.scad>` and derive from these values; never redefine them.
// hardware/README.md lists every parameter with its current value: update it
// in the same commit when a value changes.
//
// Customizer: the sections below are the values a builder may want to tune
// for their printer and parts (they show in OpenSCAD's Customizer and on
// MakerWorld). Everything under [Hidden] is fixed by the PCB and the
// component datasheets.
//
// Coordinates (mm): origin at the radar centre on the PCB front face.
// x to the right and y up, looking at the front of the device (the side that
// faces the room); z toward the room. The PCB front is z = 0.
//
// Migrated from the Fusion design `presence-skeleton` (v2) and the component
// models `ld2460 Board` (v4), `xiao-esp32s3` (v2), `adafruit-scd40` (v1) and
// `adafruit-veml7700` (v1). Source notes are kept next to each value.

/* [Fit and printer] */
// General clearance between printed parts and parts; tune for your printer
tol_clearance = 0.2; // [0:0.05:0.6]
// Wall thickness
case_wall = 2; // [1.2:0.1:4]
// Outer corner radius (keep above case_wall)
case_corner_r = 3; // [2:0.5:8]
// PCB edge to inner wall
case_margin = 1; // [0.3:0.1:3]

/* [Radar window] */
// Wall in front of the radar (24 GHz community reports; verify by range test)
case_radome_t = 1.4; // [0.8:0.1:3]
// Radar antenna face to the inside of the front wall (1-3 mm)
case_radome_gap = 2; // [0.5:0.1:4]

/* [Parts you buy] */
// Height of the 2.0 mm female sockets the radar plugs into
pcb_socket_h = 4.3; // [3:0.1:8]
// Through-hole pin tails below the PCB (XIAO on headers)
pcb_pin_protrusion = 3.5; // [1:0.1:6]
// Heat-set insert hole diameter (use your supplier's value)
insert_hole_d = 3.6; // [3:0.05:4.5]
// Heat-set insert hole depth
insert_hole_h = 4; // [3:0.1:6]
// Boss diameter around each insert
insert_boss_d = 6.5; // [5:0.1:9]

/* [USB cable] */
// Cable bay below the PCB; fits a right-angle USB-C plug
case_bay_h = 12.5; // [8:0.5:25]
// Straight USB-C plug body width (measure your cable)
usb_plug_w = 12; // [8:0.1:16]
// Straight USB-C plug body thickness (measure your cable)
usb_plug_h = 6.5; // [4:0.1:10]
// Cable diameter
usb_cable_d = 4; // [2.5:0.1:6]

/* [Wall mount] */
// Screw head diameter (#8 pan head, ASME B18.6.3 nominal; measure yours)
mount_head_d = 7.9; // [5:0.1:11]
// Screw head height (#8 pan head nominal; measure yours)
mount_head_h = 2.8; // [1.5:0.1:4]
// Screw shank diameter
mount_shank_d = 4.2; // [2.5:0.1:6]
// Keyhole centre-to-centre, vertical
mount_keyhole_spacing = 40; // [20:1:60]
// Slot length above each entry hole
mount_slot_len = 8; // [5:0.5:12]
// Roof over each keyhole head pocket
mount_hood_roof = 1; // [0.6:0.1:2]

/* [Hidden] */
// ------------------------------------------------------------ components --
// HLK-LD2460 radar module
ld2460_length = 49.5;         // HLK-LD2460 Manual V1.1 Fig.1; measured
ld2460_width = 32;            // HLK-LD2460 Manual V1.1 Fig.1; measured
ld2460_thickness = 1.2;       // measured
ld2460_corner_r = 1.5;        // estimated from Manual V1.1 Fig.1
ld2460_pin_pitch = 2;         // Manual V1.1 Fig.1
ld2460_pin_w = 0.5;           // square pin; 2.0 mm header standard (verify)
ld2460_pin_row_offset = 3;    // short edge to outer pin row centre; measured
ld2460_j1_col_offset = 12.22; // long edge to first J1 (2x4) pin column; Manual V1.1 Fig.1
ld2460_j1_cols = 4;
ld2460_jp103_col_offset = 13.69; // long edge to first JP103 (2x2) pin column; Manual V1.1 Fig.1
ld2460_jp103_cols = 2;
ld2460_hdr_rows = 2;
ld2460_hdr_margin_x = 0.9;    // header body past outer pin centre, along columns; measured
ld2460_hdr_margin_y = 1;      // header body past outer pin centre, along rows; measured
ld2460_hdr_body_h = 2.5;      // header plastic above the board; measured
ld2460_pin_h = 6.5;           // pin tip above the board; measured
ld2460_keepout_hdr_side = 1.45; // tallest part on the header side; measured
ld2460_keepout_ant_side = 0.8;  // tallest part on the antenna side; measured

// Seeed XIAO ESP32-S3 (all from Seeed XIAO-ESP32S3 v2 STEP, measured)
xiao_length = 20.955;         // along the USB axis
xiao_width = 17.78;
xiao_thickness = 1.25;
xiao_pin_pitch = 2.54;
xiao_pins_per_side = 7;
xiao_row_spacing = 15.24;
xiao_pin1_offset = 2.794;     // non-USB edge to nearest pin
xiao_drill = 0.75;
xiao_usb_w = 8.96;
xiao_usb_len = 7.32;
xiao_usb_overhang = 1.537;    // USB-C past the board edge
xiao_usb_recess = 1;          // USB-C bottom below the board top (mid-mount)
xiao_usb_h = 3.22;            // USB-C top above the board top
xiao_keepout_top = 2.01;      // tallest top-side part (RF shield)
xiao_ufl_from_edge = 1.72;    // non-USB edge to U.FL centre
xiao_ufl_from_centre = 4.73;  // centreline to U.FL, toward +x when USB points down

// Adafruit SCD-40 breakout (Adafruit_CAD_Parts 5187 STEP, MIT; Adafruit fab print)
scd40_bo_length = 25.4;
scd40_bo_width = 22.86;
scd40_bo_thickness = 1.57;
scd40_bo_corner_r = 2.54;
scd40_bo_hole_d = 3;
scd40_bo_hole_dx = 20.32;
scd40_bo_hole_dy = 17.78;
scd40_size = 10.1;            // SCD4x package; Sensirion SCD4x datasheet v1.5
scd40_h = 6.309;              // SCD4x height above the breakout
scd40_offset_y = 0.762;       // SCD4x centre offset from board centre, away from the header
scd40_jst_len = 4.95;
scd40_jst_w = 6;
scd40_jst_h = 2.96;
scd40_jst_edge = 0.065;

// Adafruit VEML7700 breakout (Adafruit_CAD_Parts 5378 STEP, MIT; Adafruit fab print)
veml_bo_length = 25.4;
veml_bo_width = 17.78;
veml_bo_thickness = 1.57;
veml_bo_corner_r = 2.54;
veml_bo_hole_d = 2.5;
veml_bo_hole_dx = 20.32;
veml_bo_hole_dy = 12.7;
veml_len = 6.9;               // sensor body (datasheet 6.8)
veml_depth = 3.1;             // (datasheet 3.0)
veml_h = 2.5;                 // (datasheet 2.35)
veml_edge_inset = 0.129;      // sensor body to the far long edge
veml_jst_len = 4.95;
veml_jst_w = 6;
veml_jst_h = 2.96;
veml_jst_edge = 0.192;

// ---------------------------------------------------------------- layout --
// Fixed by the KiCad PCB (hardware/kicad); change only together with it.
pcb_thickness = 1.6;          // standard
pcb_margin = 2;               // PCB beyond the radar outline
pcb_hole_inset = 3;           // PCB edge to mounting-hole centre
pcb_xiao_drill = 1;           // XIAO pad drill on the main PCB (hardware/kicad/presence.pretty)
layout_gap_radar_xiao = 3;    // radar outline to the top of the XIAO
xiao_side_offset = 10;        // XIAO centre toward +x; room for a right-angle plug on the left
screw_clear_d = 2.7;          // M2.5 clearance in the PCB (ISO 273 medium)

// ----------------------------------------- hinge (unused by case v1) --
hinge_pin_d = 1.75;
hinge_knuckles = 5;
hinge_clearance = 0.3;

// ------------------------------------------------- Wi-Fi/BLE antenna --
ant_len = 37.5;               // XIAO FPC antenna; measured
ant_w = 17.5;
ant_t = 0.25;
ant_cable_len = 60;           // U.FL cable; measured

usb_cable_bend_r = 10;        // USB cable minimum bend radius

// --------------------------------------------------- derived (don't edit) --
z_antenna_face = pcb_socket_h + ld2460_hdr_body_h + ld2460_thickness;
case_front_inner = z_antenna_face + case_radome_gap;
// Keyhole hood (head pocket + roof) standing on the back wall's inner face.
mount_hood_h = mount_head_h + tol_clearance + mount_hood_roof;
mount_hood_half_w = mount_head_d / 2 + tol_clearance + case_wall;
// Space behind the PCB: the largest of pin clearance over the back wall (the
// keyhole hoods are kept clear of the pins, see case_centre_x), insert depth,
// and the depth the side-wall antenna needs.
pcb_back_clear = max(pcb_pin_protrusion + tol_clearance,
                     insert_hole_h,
                     ant_w + 2 * tol_clearance - case_front_inner - pcb_thickness);
case_back_inner = pcb_thickness + pcb_back_clear;
case_inner_depth = case_front_inner + case_back_inner;
pcb_half_w = ld2460_length / 2 + pcb_margin;
pcb_top = ld2460_width / 2 + pcb_margin;
pcb_bottom = ld2460_width / 2 + layout_gap_radar_xiao + xiao_length; // = XIAO USB edge
// The case is wider than the PCB on the left: its vertical centreline (where
// the keyholes sit) moves left until the keyhole hoods clear the XIAO's left
// pin column, so header tails behind the PCB never land on a hood. The right
// wall keeps case_margin to the PCB (antenna side).
xiao_pin_x_left = xiao_side_offset - xiao_row_spacing / 2;
case_centre_x = min(0, xiao_pin_x_left - pcb_xiao_drill / 2 - tol_clearance - mount_hood_half_w);
case_inner_right = pcb_half_w + case_margin;
case_inner_half_w = case_inner_right - case_centre_x;
case_inner_top = pcb_top + case_margin;
case_inner_bottom = pcb_bottom + case_bay_h;
case_outer_half_w = case_inner_half_w + case_wall;
case_back_z = case_back_inner + case_wall;    // back outer face is z = -case_back_z
case_front_z = case_front_inner + case_radome_t;
case_centre_y = (case_inner_top - case_inner_bottom) / 2;

pcb_holes = [for (sx = [-1, 1], y = [pcb_top - pcb_hole_inset, -pcb_bottom + pcb_hole_inset])
             [sx * (pcb_half_w - pcb_hole_inset), y]];
xiao_centre = [xiao_side_offset, -(ld2460_width / 2 + layout_gap_radar_xiao + xiao_length / 2)];
// USB-C receptacle (XIAO flush on the PCB front, USB pointing down)
usb_z0 = xiao_thickness - xiao_usb_recess;
usb_z1 = xiao_thickness + xiao_usb_h;
usb_zc = (usb_z0 + usb_z1) / 2;
// Keyhole entry-hole centres; each slot runs mount_slot_len upward.
keyholes = [for (i = [-1, 1]) [case_centre_x, case_centre_y + i * mount_keyhole_spacing / 2]];

// Wi-Fi antenna: flat on the right inner wall at the bottom of the case, its
// lower end just clear of the inner corner radius, so the cable runs up to the
// XIAO without doubling back on the antenna joint.
ant_y_bottom = -case_inner_bottom + (case_corner_r - case_wall) + tol_clearance;
ant_y_top = ant_y_bottom + ant_len;
ant_z_c = (case_front_inner - case_back_inner) / 2;
xiao_ufl = [xiao_side_offset + xiao_ufl_from_centre,
            -(ld2460_width / 2 + layout_gap_radar_xiao + xiao_ufl_from_edge)];
// Estimate: from the antenna centre along the wall to the U.FL height, then across.
ant_path_len = abs((ant_y_bottom + ant_y_top) / 2 - xiao_ufl.y)
    + sqrt(pow(case_inner_right - xiao_ufl.x, 2) + pow(ant_z_c - xiao_thickness, 2));
ant_path_slack = ant_cable_len - ant_path_len;
assert(ant_path_slack >= 0, "antenna cable too short for the route");
