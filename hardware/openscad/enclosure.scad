// Case v1: base and press-fit cover.
//
// Render one part with -D 'part="base"' (or "cover", "assembly", "print").
// `mise run enclosure` builds the print files in hardware/enclosure/,
// including presence-enclosure.scad: this file flattened into one file (no
// includes) for MakerWorld's Parametric Model Maker. mw_plate_1/2 are the
// MakerWorld plates; mw_assembly_view is its preview.
//
// Coordinates are skeleton coordinates (see skeleton.scad): the PCB front is
// z = 0, the base's back is at z = -case_back_z and the cover's radome at
// z = case_front_z. "print" lays both parts out in print orientation.
//
// Migrated from the Fusion design `presence-enclosure` (v3).

include <skeleton.scad>
use <parts.scad>

/* [View] */
// What to show in OpenSCAD (MakerWorld uses its plates instead)
part = "assembly"; // [assembly, base, cover, print]

/* [Cover fit] */
// Interference per side between the cover's side lips and the base walls; 0 = slip fit
case_press_fit = 0.1; // [0:0.05:0.4]
// Cover lip height into the base
case_lip_h = 2; // [1:0.1:4]
// Cover lip thickness
case_lip_t = 1.2; // [0.8:0.1:2]
// Chamfer on the front and back outer edges (keep below the radar window thickness)
case_edge_chamfer = 0.8; // [0:0.1:1.2]

/* [Cable exits] */
// U-slot for a straight USB-C plug through the bottom wall, open to the cover
exit_bottom = true;
// U-slot for the cable in the left wall at the bay floor
exit_left = false;
// Same, right wall (not with the antenna, which fills that corner)
exit_right = false;
// Hole through the back wall into the wall cavity
exit_back = false;
// How much the strain-relief ribs pinch the cable
exit_grip = 0.4; // [0:0.1:1]

/* [Hidden] */
// ------------------------------------------------------------- derived --
lip_lead_in = case_press_fit + tol_clearance;
exit_bottom_w = usb_plug_w + 2 * tol_clearance;
exit_bottom_r = (usb_plug_h + 2 * tol_clearance) / 2;   // rounded bottom of the U
exit_bottom_z0 = usb_zc - exit_bottom_r;
cable_r = usb_cable_d / 2 + tol_clearance;
side_exit_y = -(case_inner_bottom - cable_r);
back_exit = [xiao_side_offset, -(pcb_bottom + case_inner_bottom) / 2];
rib_w = 2 * tol_clearance + exit_grip;                  // rib centred on the slot edge

assert(!exit_right || side_exit_y + cable_r < ant_y_bottom - tol_clearance,
       "exit_right cuts through the antenna pocket");

eps = 0.01;
$fa = 4;
$fs = 0.2;

// ------------------------------------------------------------- helpers --
module outer_outline(inset = 0) {
    offset(r = -inset) offset(r = case_corner_r) offset(delta = -case_corner_r)
        translate([case_centre_x - case_outer_half_w, -case_inner_bottom - case_wall])
            square([2 * case_outer_half_w, case_inner_bottom + case_inner_top + 2 * case_wall]);
}

module inner_outline() {
    r = case_corner_r - case_wall;
    offset(r = r) offset(delta = -r)
        translate([case_centre_x - case_inner_half_w, -case_inner_bottom])
            square([2 * case_inner_half_w, case_inner_bottom + case_inner_top]);
}

// Prism of outer_outline from z0 to z1, 45-degree chamfer on the z0 end.
module chamfered_block(z0, z1, c) {
    hull() {
        translate([0, 0, z0]) linear_extrude(eps) outer_outline(c);
        translate([0, 0, z0 + c]) linear_extrude(z1 - z0 - c) outer_outline();
    }
}

module stadium(p, len, r) {
    hull() { translate(p) circle(r); translate(p + [0, len]) circle(r); }
}

// ---------------------------------------------------------------- base --
module keyhole_hoods() {
    for (k = keyholes) translate([0, 0, -case_back_inner])
        linear_extrude(mount_hood_h) stadium(k, mount_slot_len, mount_head_d / 2 + tol_clearance + case_wall);
}

module keyhole_cuts() {
    for (k = keyholes) {
        // head pocket behind the slot
        translate([0, 0, -case_back_inner - eps])
            linear_extrude(mount_head_h + tol_clearance + eps) stadium(k, mount_slot_len, mount_head_d / 2 + tol_clearance);
        // entry hole and slot through the back wall
        translate([0, 0, -case_back_z - 1]) linear_extrude(case_wall + 1 + eps) {
            translate(k) circle(d = mount_head_d + 2 * tol_clearance);
            stadium(k, mount_slot_len, mount_shank_d / 2 + tol_clearance);
        }
    }
}

module bosses() {
    for (h = pcb_holes) translate([h.x, h.y, -case_back_inner - eps])
        cylinder(d = insert_boss_d, h = pcb_back_clear + eps);
}

module insert_holes() {
    for (h = pcb_holes) translate([h.x, h.y, -pcb_thickness - insert_hole_h])
        cylinder(d = insert_hole_d, h = insert_hole_h + eps);
}

module antenna_pocket() {
    translate([case_inner_right - eps, ant_y_bottom - tol_clearance, -case_back_inner - eps])
        cube([ant_t + eps, ant_len + 2 * tol_clearance, case_inner_depth + 1]);
}

// Cylinder along y from y0 to y1 (y1 < y0), centred on (x, z).
module y_rod(x, z, r, y0, y1) {
    translate([x, y0, z]) rotate([90, 0, 0]) cylinder(r = r, h = y0 - y1);
}

module exit_bottom_cut() {
    // U-slot through the bottom wall, in line with the XIAO's USB-C, open to
    // the top of the base so the plugged-in cable drops in from the front.
    y0 = -case_inner_bottom + eps;
    y1 = -case_inner_bottom - case_wall - 1;
    hull() {
        for (s = [-1, 1])
            y_rod(xiao_side_offset + s * (exit_bottom_w / 2 - exit_bottom_r), exit_bottom_z0 + exit_bottom_r,
                  exit_bottom_r, y0, y1);
        translate([xiao_side_offset - exit_bottom_w / 2, y1, exit_bottom_z0 + exit_bottom_r])
            cube([exit_bottom_w, y0 - y1, case_front_inner + 1 - exit_bottom_z0 - exit_bottom_r]);
    }
}

module side_exit_cut(s) {
    // s = -1 left, 1 right. U-slot from the wall top down to the cable centre.
    x0 = s > 0 ? case_centre_x + case_inner_half_w - eps : case_centre_x - case_outer_half_w - 1;
    hull() for (z = [usb_zc, case_front_inner + 1])
        translate([x0, side_exit_y, z]) rotate([0, 90, 0]) cylinder(r = cable_r, h = case_wall + 1 + eps);
}

module side_exit_ribs(s) {
    for (e = [-1, 1]) translate([case_centre_x + s * (case_inner_half_w + case_wall / 2) - rib_w / 2, side_exit_y + e * cable_r - rib_w / 2, usb_zc])
        cube([rib_w, rib_w, case_front_inner - usb_zc]);
}

module back_exit_cut() {
    translate([back_exit.x, back_exit.y, -case_back_z - 1]) cylinder(r = cable_r, h = case_wall + 2);
}

module back_exit_ribs() {
    for (e = [-1, 1]) translate([back_exit.x + e * cable_r - rib_w / 2, back_exit.y - rib_w / 2, -case_back_z])
        cube([rib_w, rib_w, case_wall]);
}

module base() {
    union() {
        difference() {
            union() {
                difference() {
                    chamfered_block(-case_back_z, case_front_inner, case_edge_chamfer);
                    translate([0, 0, -case_back_inner]) linear_extrude(case_inner_depth + 1) inner_outline();
                }
                bosses();
                keyhole_hoods();
            }
            insert_holes();
            keyhole_cuts();
            antenna_pocket();
            if (exit_bottom) exit_bottom_cut();
            if (exit_left) side_exit_cut(-1);
            if (exit_right) side_exit_cut(1);
            if (exit_back) back_exit_cut();
        }
        if (exit_left) side_exit_ribs(-1);
        if (exit_right) side_exit_ribs(1);
        if (exit_back) back_exit_ribs();
    }
}

// --------------------------------------------------------------- cover --
// Side lip section in the x-z plane (s = -1 left, 1 right), lead-in chamfer on
// the outer bottom edge.
module side_lip(s, y0, y1) {
    xo = case_inner_half_w + case_press_fit;
    xi = xo - case_lip_t;
    z1 = case_front_inner;
    z0 = z1 - case_lip_h;
    translate([case_centre_x, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0)
        scale([s, 1]) polygon([[xi, z0], [xo - lip_lead_in, z0], [xo, z0 + lip_lead_in], [xo, z1 + eps], [xi, z1 + eps]]);
}

module cover() {
    x_lip = case_inner_half_w - case_corner_r;
    y_side0 = -(case_inner_bottom - case_corner_r);
    // plate, chamfered on the front edge
    translate([0, 0, case_front_z]) mirror([0, 0, 1])
        chamfered_block(0, case_radome_t, case_edge_chamfer);
    // top and bottom lips: locate only
    difference() {
        translate([0, 0, case_front_inner - case_lip_h]) linear_extrude(case_lip_h + eps) {
            translate([case_centre_x - x_lip, case_inner_top - tol_clearance - case_lip_t]) square([2 * x_lip, case_lip_t]);
            translate([case_centre_x - x_lip, -case_inner_bottom + tol_clearance]) square([2 * x_lip, case_lip_t]);
        }
        // keep the bottom exit open up to the radome
        if (exit_bottom) translate([xiao_side_offset - exit_bottom_w / 2, -case_inner_bottom - 1, 0])
            cube([exit_bottom_w, case_lip_t + 2, case_front_inner + 1]);
    }
    // side lips: press fit. The right one starts above the antenna so it
    // never presses on it.
    side_lip(-1, y_side0, case_inner_top - case_corner_r);
    side_lip(1, ant_y_top + tol_clearance, case_inner_top - case_corner_r);
}

// ----------------------------------------------------------------- views --
// MakerWorld plates: each part centred on the origin in print orientation
// (base on its back, cover radome-down).
module mw_plate_1() {
    translate([-case_centre_x, -case_centre_y, case_back_z]) base();
}

module mw_plate_2() {
    translate([case_centre_x, -case_centre_y, case_front_z]) rotate([0, 180, 0]) cover();
}

module mw_assembly_view() {
    color("lightgray") base();
    color("white", 0.35) cover();
    main_pcb();
    xiao();
    ld2460();
    wifi_antenna();
}

module print_layout() {
    mw_plate_1();
    translate([2 * case_outer_half_w + 10, 0, 0]) mw_plate_2();
}

// part = "none" renders nothing: for files that include this one and call a
// single module (the export script's per-plate renders).
if (part == "base") base();
else if (part == "cover") cover();
else if (part == "print") print_layout();
else if (part != "none") mw_assembly_view();
