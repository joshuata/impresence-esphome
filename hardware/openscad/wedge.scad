// Corner wedge: holds the case in a vertical room corner, facing out along
// the corner's bisector.
//
// The two back faces stick to the walls with double-sided tape (no screws).
// The front carries two printed studs shaped like #8 pan-head screws, at the
// keyhole spacing, so the case hangs on it exactly as it hangs on wall screws
// (see "Wall mount" in hardware/README.md).
//
// Render with -D 'part="wedge"' (or "assembly", "print"). `mise run
// enclosure` builds hardware/enclosure/presence-wedge.stl and the flattened
// single file presence-wedge.scad for MakerWorld (mw_plate_1 is the wedge in
// print orientation, mw_assembly_view the preview).
//
// Wedge frame: the corner line is the y axis (y up, bottom face at y = 0), z
// points out of the corner along the bisector and x across it. The front face
// is the plane the case's back rests on.

include <skeleton.scad>
use <parts.scad>

/* [View] */
// What to show in OpenSCAD (MakerWorld uses its plate instead)
part = "assembly"; // [assembly, wedge, print]

/* [Wedge] */
// Angle between the two walls (90 for a normal room corner)
wedge_corner_angle = 90; // [75:1:120]
// Downward tilt of the sensor; set the same mounting angle in the radar config
wedge_tilt = 0; // [0:1:30]
// Front face margin around the case
wedge_margin = 2; // [0:0.5:10]
// Flat across the corner line, to clear caulk or a rounded plaster corner
wedge_corner_relief = 4; // [0:0.5:12]
// Flat on each front edge, instead of a knife edge where the front meets a wall
wedge_edge_flat = 1.5; // [0.5:0.5:5]

/* [Hidden] */
eps = 0.01;
$fa = 4;
$fs = 0.2;

case_w = 2 * case_outer_half_w;
case_h = case_inner_top + case_inner_bottom + 2 * case_wall;
case_bottom_y = -(case_inner_bottom + case_wall);
k = 1 / tan(wedge_corner_angle / 2);          // wall: z = k * |x|
face_half_w = case_w / 2 + wedge_margin;       // front face half width (at the bottom)
wedge_d = k * (face_half_w + wedge_edge_flat); // corner line to front face, at the bottom
face_len = case_h + 2 * wedge_margin;          // front face, along its slope
wedge_h = face_len * cos(wedge_tilt);
wedge_top_d = wedge_d + wedge_h * tan(wedge_tilt);
// Stud: shank through the case's back wall and head in its keyhole pocket,
// each with tol_clearance of play.
stud_shank_len = case_wall + tol_clearance;
stud_head_h = mount_head_h - tol_clearance;
// Stud positions along the front face, from its bottom edge. The case hangs
// with each stud at the top of its keyhole slot.
stud_s = [for (kh = keyholes) wedge_margin + kh.y + mount_slot_len - case_bottom_y];

// ---------------------------------------------------------------- body --
module wedge_body() {
    zmax = wedge_top_d + 1;                    // just past the front face's top edge
    big = 4 * (zmax + face_len);
    xe = face_half_w;                          // front edges, cut flat
    difference() {
        // between the walls, in front of the corner relief
        translate([0, wedge_h, 0]) rotate([90, 0, 0]) linear_extrude(wedge_h)
            intersection() {
                polygon([[0, 0], [zmax / k, zmax], [-zmax / k, zmax]]);
                translate([-xe, wedge_corner_relief]) square([2 * xe, zmax]);
            }
        // front face, tilted down by wedge_tilt about its bottom edge
        translate([0, 0, wedge_d]) rotate([wedge_tilt, 0, 0])
            translate([-big / 2, -big / 2, 0]) cube(big);
    }
}

// Front-face frame: origin at the bottom centre of the front face, y up the
// face, z out of it.
module on_face() {
    translate([0, 0, wedge_d]) rotate([wedge_tilt, 0, 0]) children();
}

module studs() {
    on_face() for (s = stud_s) translate([0, s, -1]) {
        cylinder(d = mount_shank_d, h = stud_shank_len + 1 + eps);
        translate([0, 0, stud_shank_len + 1]) cylinder(d = mount_head_d, h = stud_head_h);
    }
}

module wedge() {
    wedge_body();
    studs();
}

// ----------------------------------------------------------------- views --
// Print orientation: on its right-hand back face (smooth bed side), studs
// pointing up at half the corner angle, so nothing needs support.
module mw_plate_1() {
    phi = 90 - wedge_corner_angle / 2;
    x_max = face_half_w * cos(phi) + wedge_top_d * sin(phi);
    translate([-x_max / 2, -wedge_h / 2, 0]) rotate([0, phi, 0]) wedge();
}

// The wedge where it sits behind the hung case, in skeleton coordinates.
module wedge_in_place() {
    translate([case_centre_x, case_bottom_y - wedge_margin, -case_back_z])
        rotate([-wedge_tilt, 0, 0]) translate([0, 0, -wedge_d]) wedge();
}

module mw_assembly_view() {
    color("lightgray") case_envelope();
    color("tan") wedge_in_place();
}

if (part == "wedge") wedge();
else if (part == "print") mw_plate_1();
else mw_assembly_view();
