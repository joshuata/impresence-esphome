// Wall wedge: holds the case on a flat wall, tilted down by wall_wedge_tilt
// so the sensor looks down into the room (30° to match the tilted corner
// wedge).
//
// The back face screws to the wall (two #8 pan-head screws, the same screws
// as the case's keyholes, in counterbored holes the case hides) or sticks on
// with double-sided tape. The front carries two printed studs shaped like #8
// pan-head screws, at the keyhole spacing, so the case hangs on it exactly as
// it hangs on wall screws (see "Wall mount" in hardware/README.md).
//
// Render with -D 'part="wedge"' (or "assembly", "print"). `mise run
// enclosure` builds hardware/enclosure/presence-wall-wedge.stl and the
// flattened single file presence-wall-wedge.scad for MakerWorld (mw_plate_1
// is the wedge in print orientation, mw_assembly_view the preview).
//
// Wedge frame: the wall is z = 0 (z out of the wall), y up with the bottom
// face at y = 0, x across. The front face is the plane the case's back rests
// on; it leans out of the wall toward the top.

include <skeleton.scad>
use <parts.scad>

/* [View] */
// What to show in OpenSCAD (MakerWorld uses its plate instead)
part = "assembly"; // [assembly, wedge, print]

/* [Wedge] */
// Downward tilt of the sensor; set the same mounting angle in the radar config
wall_wedge_tilt = 30; // [5:1:45]
// Front face margin around the case
wall_wedge_margin = 2; // [0:0.5:10]
// Wedge thickness at its bottom edge
wall_wedge_base = 5; // [3:0.5:15]
// Screw holes for fixing to the wall (off: tape only)
wall_wedge_screws = true;
// Horizontal distance between the two screw holes
wall_wedge_screw_spacing = 32; // [20:1:50]
// Wedge material left under each screw head
wall_wedge_screw_floor = 4; // [2:0.5:8]

/* [Hidden] */
eps = 0.01;
$fa = 4;
$fs = 0.2;

case_w = 2 * case_outer_half_w;
case_h = case_inner_top + case_inner_bottom + 2 * case_wall;
case_bottom_y = -(case_inner_bottom + case_wall);
face_half_w = case_w / 2 + wall_wedge_margin;  // front face half width
face_len = case_h + 2 * wall_wedge_margin;     // front face, along its slope
wedge_h = face_len * cos(wall_wedge_tilt);
wedge_top_d = wall_wedge_base + face_len * sin(wall_wedge_tilt);
// Stud: shank through the case's back wall and head in its keyhole pocket,
// each with tol_clearance of play.
stud_shank_len = case_wall + tol_clearance;
stud_head_h = mount_head_h - tol_clearance;
// Stud positions along the front face, from its bottom edge. The case hangs
// with each stud at the top of its keyhole slot.
stud_s = [for (kh = keyholes) wall_wedge_margin + kh.y + mount_slot_len - case_bottom_y];
// Wall screws: same #8 pan heads as the keyholes, at mid height between the
// studs, with the counterbore opening on the front face behind the case.
screw_y = (stud_s[0] + stud_s[1]) / 2 * cos(wall_wedge_tilt);
screw_hole_d = mount_shank_d + 2 * tol_clearance;
screw_cbore_d = mount_head_d + 4 * tol_clearance;

assert(wall_wedge_screw_spacing / 2 - screw_cbore_d / 2 > mount_head_d / 2 + 1,
       "screw counterbores run into the studs");
assert(wall_wedge_screw_spacing / 2 + screw_cbore_d / 2 < face_half_w - 1,
       "screw counterbores run off the wedge");

// ---------------------------------------------------------------- body --
module wedge_body() {
    // side profile (y, z), extruded across x
    rotate([90, 0, 90]) translate([0, 0, -face_half_w]) linear_extrude(2 * face_half_w)
        polygon([[0, 0], [0, wall_wedge_base], [wedge_h, wedge_top_d], [wedge_h, 0]]);
}

// Front-face frame: origin at the bottom centre of the front face, y up the
// face, z out of it.
module on_face() {
    translate([0, 0, wall_wedge_base]) rotate([wall_wedge_tilt, 0, 0]) children();
}

module studs() {
    on_face() for (s = stud_s) translate([0, s, -1]) {
        cylinder(d = mount_shank_d, h = stud_shank_len + 1 + eps);
        translate([0, 0, stud_shank_len + 1]) cylinder(d = mount_head_d, h = stud_head_h);
    }
}

// Screw holes square to the wall, counterbored from the front face down to
// wall_wedge_screw_floor.
module screw_holes() {
    for (sx = [-1, 1]) translate([sx * wall_wedge_screw_spacing / 2, screw_y, 0]) {
        translate([0, 0, -1]) cylinder(d = screw_hole_d, h = wall_wedge_screw_floor + 2);
        translate([0, 0, wall_wedge_screw_floor]) cylinder(d = screw_cbore_d, h = wedge_top_d);
    }
}

module wedge() {
    difference() {
        wedge_body();
        if (wall_wedge_screws) screw_holes();
    }
    studs();
}

// ----------------------------------------------------------------- views --
// Print orientation: on its left side face, so the side profile is on the
// bed, the studs lie in the layer plane (strongest) and point sideways, and
// the slope and screw holes need no support.
module mw_plate_1() {
    translate([wedge_top_d / 2, -wedge_h / 2, face_half_w]) rotate([0, -90, 0]) wedge();
}

// The wedge where it sits behind the hung case, in skeleton coordinates.
module wedge_in_place() {
    translate([case_centre_x, case_bottom_y - wall_wedge_margin, -case_back_z])
        rotate([-wall_wedge_tilt, 0, 0]) translate([0, 0, -wall_wedge_base]) wedge();
}

module mw_assembly_view() {
    color("lightgray") case_envelope();
    color("tan") wedge_in_place();
}

// part = "none" renders nothing: for files that include this one and call a
// single module.
if (part == "wedge") wedge();
else if (part == "print") mw_plate_1();
else if (part != "none") mw_assembly_view();
