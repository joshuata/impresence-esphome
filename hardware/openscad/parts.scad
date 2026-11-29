// Reference models of the bought parts, placed in skeleton coordinates.
// They are for fit checks and the assembly view only; nothing is printed from
// them. Dimensions come from skeleton.scad.

include <skeleton.scad>

module rounded_square(size, r, center = true) {
    offset(r) offset(-r) square(size, center = center);
}

// ------------------------------------------------------------ LD2460 radar --
// Radar plugged into the PCB sockets, antennas facing the room.
module ld2460_pin_centres() {
    // J1 (2x4) toward +x, JP103 (2x2) toward -x. Columns run along y.
    for (r = [0 : ld2460_hdr_rows - 1], k = [0 : ld2460_j1_cols - 1])
        translate([ld2460_length / 2 - ld2460_pin_row_offset - r * ld2460_pin_pitch,
                   ld2460_j1_col_offset + k * ld2460_pin_pitch - ld2460_width / 2]) children();
    for (r = [0 : ld2460_hdr_rows - 1], k = [0 : ld2460_jp103_cols - 1])
        translate([-(ld2460_length / 2 - ld2460_pin_row_offset - r * ld2460_pin_pitch),
                   ld2460_jp103_col_offset + k * ld2460_pin_pitch - ld2460_width / 2]) children();
}

module ld2460_header_bodies() {
    span_r = (ld2460_hdr_rows - 1) * ld2460_pin_pitch;
    for (h = [[1, ld2460_j1_col_offset, ld2460_j1_cols], [-1, ld2460_jp103_col_offset, ld2460_jp103_cols]]) {
        x_out = h[0] * (ld2460_length / 2 - ld2460_pin_row_offset);
        x_in = x_out - h[0] * span_r;
        y0 = h[1] - ld2460_width / 2;
        y1 = y0 + (h[2] - 1) * ld2460_pin_pitch;
        translate([min(x_in, x_out) - ld2460_hdr_margin_y, y0 - ld2460_hdr_margin_x])
            square([span_r + 2 * ld2460_hdr_margin_y, y1 - y0 + 2 * ld2460_hdr_margin_x]);
    }
}

module ld2460() {
    z_board = z_antenna_face - ld2460_thickness;
    color("darkgreen") translate([0, 0, z_board])
        linear_extrude(ld2460_thickness) rounded_square([ld2460_length, ld2460_width], ld2460_corner_r);
    color("dimgray") translate([0, 0, z_board - ld2460_hdr_body_h])
        linear_extrude(ld2460_hdr_body_h) ld2460_header_bodies();
    color("gold") translate([0, 0, z_board - ld2460_pin_h])
        linear_extrude(ld2460_pin_h) ld2460_pin_centres() square(ld2460_pin_w, center = true);
}

// ----------------------------------------------------------------- XIAO --
// Soldered flush on the PCB front, USB-C pointing down.
module xiao() {
    translate(xiao_centre) {
        color("royalblue") linear_extrude(xiao_thickness) square([xiao_width, xiao_length], center = true);
        color("silver") translate([0, 0, xiao_thickness])
            linear_extrude(xiao_keepout_top) square([xiao_width - 4, xiao_length - 6], center = true);
    }
    color("silver") translate([xiao_centre.x - xiao_usb_w / 2, -pcb_bottom - xiao_usb_overhang, usb_z0])
        cube([xiao_usb_w, xiao_usb_len, usb_z1 - usb_z0]);
}

// XIAO pin columns (x, y) on the main PCB.
function xiao_pins() = [for (s = [-1, 1], k = [0 : xiao_pins_per_side - 1])
    [xiao_centre.x + s * xiao_row_spacing / 2,
     xiao_centre.y + xiao_length / 2 - xiao_pin1_offset - k * xiao_pin_pitch]];

// ------------------------------------------------------------- main PCB --
module main_pcb(pin_tails = true) {
    color("forestgreen") translate([0, 0, -pcb_thickness]) linear_extrude(pcb_thickness) difference() {
        translate([-pcb_half_w, -pcb_bottom]) square([2 * pcb_half_w, pcb_bottom + pcb_top]);
        for (h = pcb_holes) translate(h) circle(d = screw_clear_d);
    }
    // Header tails below the PCB at the allowed protrusion (XIAO on headers).
    if (pin_tails) color("gold") for (p = xiao_pins())
        translate([p.x, p.y, -pcb_thickness - pcb_pin_protrusion])
            linear_extrude(pcb_pin_protrusion) square(0.64, center = true);
}

// ---------------------------------------------------- Wi-Fi/BLE antenna --
// Flat on the inside of the right wall, in its pocket.
module wifi_antenna() {
    color("orange") translate([case_inner_right, ant_y_bottom, ant_z_c - ant_w / 2])
        cube([ant_t, ant_len, ant_w]);
}

// --------------------------------------------- breakouts (later variants) --
// Each centred on its own origin, component side up (+z).
module scd40_breakout() {
    color("black") difference() {
        linear_extrude(scd40_bo_thickness) rounded_square([scd40_bo_length, scd40_bo_width], scd40_bo_corner_r);
        for (sx = [-1, 1], sy = [-1, 1]) translate([sx * scd40_bo_hole_dx / 2, sy * scd40_bo_hole_dy / 2, -1])
            cylinder(d = scd40_bo_hole_d, h = 5);
    }
    color("white") translate([0, scd40_offset_y, scd40_bo_thickness])
        linear_extrude(scd40_h) square(scd40_size, center = true);
    for (s = [-1, 1]) color("ivory")
        translate([s * (scd40_bo_length / 2 - scd40_jst_edge - scd40_jst_len / 2), 0, scd40_bo_thickness])
            linear_extrude(scd40_jst_h) square([scd40_jst_len, scd40_jst_w], center = true);
}

module veml7700_breakout() {
    color("black") difference() {
        linear_extrude(veml_bo_thickness) rounded_square([veml_bo_length, veml_bo_width], veml_bo_corner_r);
        for (sx = [-1, 1], sy = [-1, 1]) translate([sx * veml_bo_hole_dx / 2, sy * veml_bo_hole_dy / 2, -1])
            cylinder(d = veml_bo_hole_d, h = 5);
    }
    color("dimgray") translate([0, veml_bo_width / 2 - veml_edge_inset - veml_depth / 2, veml_bo_thickness])
        linear_extrude(veml_h) square([veml_len, veml_depth], center = true);
    for (s = [-1, 1]) color("ivory")
        translate([s * (veml_bo_length / 2 - veml_jst_edge - veml_jst_len / 2), 0, veml_bo_thickness])
            linear_extrude(veml_jst_h) square([veml_jst_len, veml_jst_w], center = true);
}

// ------------------------------------------------------- case envelope --
// Outside of the closed case (base + cover), for accessories such as the
// wedge. Edge chamfers are left out.
module case_envelope() {
    translate([0, 0, -case_back_z]) linear_extrude(case_back_z + case_front_z)
        translate([case_centre_x, (case_inner_top - case_inner_bottom) / 2])
            offset(r = case_corner_r) offset(delta = -case_corner_r)
                square([2 * case_outer_half_w, case_inner_top + case_inner_bottom + 2 * case_wall], center = true);
}
