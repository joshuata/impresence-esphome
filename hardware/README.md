# Hardware

The mechanical design is OpenSCAD source in `openscad/`; the main PCB is a KiCad project in `kicad/` (see `AGENTS.md`, Hardware).

| Path | Contents |
|------|----------|
| `openscad/` | OpenSCAD source: `skeleton.scad` (every shared dimension), `enclosure.scad` (case v1), `parts.scad` (reference models of the bought parts), `scripts/` (export) |
| `kicad/` | KiCad 10 project for the main PCB: schematic, board, project symbol/footprint library and build scripts |
| `pcb/` | Fabrication outputs for the main PCB: Gerber + drill zip, BOM, JLCPCB assembly files |
| `enclosure/` | Print outputs (built by `mise run enclosure`): OrcaSlicer project (3MF: case, corner wedge 0° and 30°, wall wedge), STLs in print orientation, and `presence-enclosure.scad` / `presence-wedge.scad` / `presence-wall-wedge.scad` (the sources flattened into one file each for MakerWorld) |

## Source files

| File | What it is |
|------|------------|
| `skeleton.scad` | Master layout: component dimensions (HLK-LD2460, XIAO ESP32-S3, Adafruit SCD-40 and VEML7700), PCB layout, case, fasteners, wall mount, antenna and USB cable values, and the derived values. Coordinates: origin at the radar centre on the PCB front, x right, y up, z toward the room |
| `enclosure.scad` | Case v1: base and press-fit cover, with its own parameters at the top. `part` selects `assembly` (case plus reference parts), `base`, `cover` or `print` |
| `wedge.scad` | Corner wedge: holds the case in a vertical room corner (see [Corner wedge](#corner-wedge)) |
| `wall_wedge.scad` | Wall wedge: holds the case on a flat wall, tilted 30° down (see [Wall wedge](#wall-wedge)) |
| `parts.scad` | Reference models of the radar, XIAO, main PCB (with header tails at `pcb_pin_protrusion`), Wi-Fi antenna and breakouts, for fit checks |

These were migrated from the Autodesk Fusion designs `presence-skeleton`, `presence-enclosure`, `ld2460 Board`, `xiao-esp32s3`, `adafruit-scd40` and `adafruit-veml7700`, which are no longer maintained. The last Fusion exports are in git history.

## Changing dimensions

Every dimension you're likely to change is a named variable, and the rest are derived from them. The ones a builder would tune (clearances, wall and radar-window thickness, socket height, inserts, USB plug, wall-mount screws, cover fit, cable exits) are Customizer parameters: open `enclosure.scad` in OpenSCAD and use **Window → Customizer**, or upload `enclosure/presence-enclosure.scad` to MakerWorld's Parametric Model Maker, which shows the same parameters and produces the base and cover as two plates. Values tied to the PCB or the component datasheets are hidden from the Customizer. Edit the value in `openscad/skeleton.scad` (shared values) or at the top of `openscad/enclosure.scad` (case-only values) and re-render; everything that depends on it follows. Open `enclosure.scad` in OpenSCAD to see the assembly. The KiCad PCB takes its outline, holes and part positions from the same values (in `kicad/scripts/build_board.py`), so update the script and rebuild the board after changing a layout parameter.

Values most people will want to check before printing are **bold**.

### Layout

| Parameter | Value | Description |
|-----------|-------|-------------|
| `pcb_thickness` | 1.6 mm | Main PCB thickness |
| **`pcb_socket_h`** | 4.3 mm | Height of the 2.0 mm female sockets the radar plugs into. Set to the part you buy |
| `pcb_margin` | 2 mm | PCB extends this far beyond the radar outline |
| `pcb_hole_inset` | 3 mm | PCB edge to mounting-hole centre |
| `pcb_pin_protrusion` | 3.5 mm | Through-hole pin tails below the PCB (XIAO on pin headers). Anything up to `pcb_back_clear` − `tol_clearance` (6.1 mm) clears the back wall |
| `pcb_xiao_drill` | 1.0 mm | XIAO pad drill on the main PCB (`kicad/presence.pretty`); sets how far the keyhole hoods stay from the XIAO pins |
| `layout_gap_radar_xiao` | 3 mm | Gap between the radar outline and the top of the XIAO |
| `xiao_side_offset` | 10 mm | XIAO shifted right (toward the antenna) to leave room on the left for a right-angle USB-C plug |

### Case

| Parameter | Value | Description |
|-----------|-------|-------------|
| `case_wall` | 2 mm | Wall thickness |
| `case_corner_r` | 3 mm | Outer corner radius |
| `case_margin` | 1 mm | Clearance from the PCB edge to the inner wall |
| **`case_radome_t`** | 1.4 mm | Wall thickness in front of the radar (community reports for 24 GHz; verify with a range test) |
| **`case_radome_gap`** | 2 mm | Radar antenna face to the inside of the front wall (1–3 mm) |
| **`case_bay_h`** | 12.5 mm | Cable bay below the PCB; sized for a right-angle USB-C plug |
| **`tol_clearance`** | 0.2 mm | General clearance between printed parts; tune for your printer |

### Fasteners

| Parameter | Value | Description |
|-----------|-------|-------------|
| `screw_clear_d` | 2.7 mm | M2.5 clearance hole in the PCB |
| **`insert_hole_d`** | 3.6 mm | Heat-set insert hole diameter. Inserts vary by brand; use your supplier's recommendation |
| **`insert_hole_h`** | 4 mm | Heat-set insert hole depth |
| `insert_boss_d` | 6.5 mm | Boss diameter around each insert |

### Wall mount (keyholes)

The back has two keyholes on the case's vertical centreline. The case is wider than the PCB on the left, so that centreline sits 4.47 mm left of the radar centre (`case_centre_x`) and the keyhole hoods inside stay clear of the XIAO's pins. Any accessory, such as a wedge or stand, that presents two #8 pan-head screw heads (or printed studs of the same shape) at this spacing can hold the case.

| Parameter | Value | Description |
|-----------|-------|-------------|
| **`mount_head_d`** | 7.9 mm | #8 pan-head diameter (ASME B18.6.3 nominal; measure yours) |
| **`mount_head_h`** | 2.8 mm | #8 pan-head height (nominal; measure yours) |
| `mount_shank_d` | 4.2 mm | #8 shank diameter |
| `mount_keyhole_spacing` | 40 mm | Keyhole centre-to-centre |
| `mount_slot_len` | 8 mm | Slot length above each entry hole |
| `mount_hood_roof` | 1 mm | Roof over each keyhole head pocket, inside the case |

### Hinge

Not used by case v1 (press-fit cover); kept for later variants.

| Parameter | Value | Description |
|-----------|-------|-------------|
| **`hinge_pin_d`** | 1.75 mm | Hinge pin: a piece of 1.75 mm filament or a metal pin |
| `hinge_knuckles` | 5 | Number of hinge knuckles |
| `hinge_clearance` | 0.3 mm | Knuckle and pin clearance |

### Wi-Fi / Bluetooth antenna

The XIAO's included flexible antenna sticks flat to the inside of the right-hand side wall, at the bottom: its lower end sits just above the inner corner of the cable bay, and it reaches up beside the XIAO. The U.FL cable runs up to the XIAO without doubling back on the antenna joint; spare cable stays in the bay.

| Parameter | Value | Description |
|-----------|-------|-------------|
| `ant_len` × `ant_w` × `ant_t` | 37.5 × 17.5 × 0.25 mm | Antenna size (measured) |
| `ant_cable_len` | 60 mm | U.FL cable length (measured) |
| `xiao_ufl_from_edge`, `xiao_ufl_from_centre` | 1.72, 4.73 mm | U.FL connector position on the XIAO (from Seeed's 3D model) |

### USB cable

| Parameter | Value | Description |
|-----------|-------|-------------|
| `usb_plug_w` × `usb_plug_h` | 12 × 6.5 mm | Straight USB-C plug body (measure your cable) |
| `usb_cable_d` | 4 mm | Cable diameter |
| `usb_cable_bend_r` | 10 mm | Minimum bend radius |

### Derived values (don't edit)

| Parameter | Value | Meaning |
|-----------|-------|---------|
| `z_antenna_face` | 8.0 mm | Radar antenna face above the PCB front |
| `case_front_inner` | 10.0 mm | Inside of the front wall above the PCB front |
| `mount_hood_h`, `mount_hood_half_w` | 4.0, 6.15 mm | Keyhole hood height above the back wall's inner face, and half width |
| `pcb_back_clear` | 6.3 mm | Space behind the PCB (standoff height): the largest of pin clearance over the back wall, insert depth and the depth the antenna needs |
| `case_centre_x` | −4.47 mm | Case centreline (and keyholes) relative to the radar centre: moved left until the hoods clear the XIAO's left pin column (`xiao_side_offset` − `xiao_row_spacing`/2 − `pcb_xiao_drill`/2 − `tol_clearance` − `mount_hood_half_w`), never right of 0 |
| `case_back_inner` | 7.9 mm | Inside of the back wall below the PCB front |
| `case_inner_depth` | 17.9 mm | Inside depth of the case |
| `case_inner_right`, `case_inner_half_w` | 27.75, 32.22 mm | Right inner wall from the radar centre (antenna side, `case_margin` from the PCB); inner half width |
| `case_inner_top`, `case_inner_bottom` | 19.0, 52.455 mm | Inner case extents above and below the radar centre |
| `ant_y_bottom`, `ant_y_top` | −51.255, −13.755 mm | Antenna ends: lower end `case_corner_r` − `case_wall` + `tol_clearance` above the bay floor |
| `ant_path_len` | 24.8 mm | Estimated antenna cable route (antenna centre to the U.FL) |
| `ant_path_slack` | 35.2 mm | Spare cable. **Must stay ≥ 0** (the skeleton asserts it) |

At these values the case is about 68.4 × 75.5 × 21.3 mm (W × H × D).

## Main PCB

KiCad project `kicad/presence-pcb.kicad_pro`; two layers, 53.5 × 57.955 mm, 1.6 mm. The outline, the four M2.5 holes, the radar sockets and the XIAO position come from `skeleton.scad` (radar centre = origin, PCB front facing the room). Every part is on the front; the back carries only through-hole pins and a GND pour.

### Rebuilding

```sh
mise run pcb:fab        # footprints -> board -> ERC + DRC + parity -> hardware/pcb/*
```

The chain is three mise tasks, each skipped when its inputs haven't changed (`mise run --force pcb:fab` rebuilds anyway; the flag goes before the task name):

| Task | Does | Output |
|------|------|--------|
| `pcb:footprints` | `scripts/gen_footprints.py` | `presence.pretty/*.kicad_mod` |
| `pcb:board` | exports the schematic netlist and runs `scripts/build_board.py` with KiCad's Python (placement, routing, pours, silkscreen). Set `KICAD_PYTHON` if KiCad isn't in `/Applications` | `presence-pcb.kicad_pcb` |
| `pcb:fab` | `scripts/export_fab.sh`: ERC, DRC and schematic parity, then Gerbers, BOM and JLCPCB files | `../pcb/*` |

`build_board.py` routes with its own small grid router and seeds KiCad's ID generator, so the board is byte-for-byte reproducible from the schematic without an autorouter. `export_fab.sh` strips the export timestamps from the Gerber and drill files (`scripts/pack_gerbers.py`), so the zip only changes when the board does.

`mise run build` builds the PCB and print outputs together. A pre-commit hook (hk, step `outputs`; install it once with `hk install`) runs `mise run check:outputs`, which rebuilds the staged tree in a temporary directory and refuses the commit if any generated file differs from what's staged. If it fails, run `mise run build` and stage the results.

### Wiring

Nets are named after XIAO pins. These match `firmware/boards/xiao-esp32s3.yaml`.

| Net | XIAO pin | Goes to |
|-----|----------|---------|
| `D8` | D8 (TX) | LD2460 J1 pin 8, Rx2 |
| `D9` | D9 (RX) | LD2460 J1 pin 7, Tx2 |
| `D4` | D4 (SDA) | Qwiic J3 pin 3, J4 pin 3 |
| `D5` | D5 (SCL) | Qwiic J3 pin 4, J4 pin 4 |
| `5V` | 5V (VBUS) | Radar filter, Qwiic LDO, hardwired input diode |
| `RADAR_5V` | – | LD2460 JP103 pin 1, after FB1 + 22 µF + 100 nF |
| `QWIIC_3V3` | – | Qwiic J3/J4 pin 2, from the AP2112K LDO U2 |
| `GND` | GND | LD2460 pins 2 and 6, Qwiic pin 1 |
| `D0` `D1` `D3` `D6` `D7` `D10` | spare | Test pads TP1–TP6 (through-hole, wire-solderable). D2 is left unconnected: GPIO3 is an S3 strapping pin |

LD2460 pin numbers follow manual V1.1, Fig. 3. The PCB faces the module's component side, so the socket footprints are mirrored relative to that photo: on the PCB, JP103 pin 1 (5 V) is the bottom pin of the column nearest the board edge, and J1 pin 5 is the bottom pin of the inner column. **Check the first board against a module before powering it.**

### Parts

`pcb/presence-pcb-bom.csv` lists every part. `pcb/presence-pcb-bom-jlcpcb.csv` and `pcb/presence-pcb-cpl-jlcpcb.csv` are for JLCPCB assembly: they include the SMD parts, the radar sockets and the Qwiic socket, and leave out the XIAO (hand-soldered) and the DNP parts. Check the part rotations in JLCPCB's placement preview before ordering.

- **XIAO (U1):** solder it flush (castellated edges onto the pads) or on pin headers. The footprint uses the 14 edge pins only; there is no copper on the front under the XIAO's bottom pads.
- **Radar sockets (J1, J2):** 2.0 mm female, 4.3 mm tall (`pcb_socket_h`). The radar plugs in with its antennas facing out.
- **Qwiic (J3):** JST SH BM04B-SRSS-TB, top entry (the cable plugs in from the front), body centre at (-22.8, -27.5) skeleton coordinates, 3.45 mm in from the left PCB edge. The header is 4.25 mm tall and the SHR-04V-S plug housing is 5 mm tall (JST SH catalogue eSH, pp. 2–3); JST gives no mated height, so measure a real cable before finalizing the cover. J4 is the same bus on 2.54 mm pads for a soldered cable or header. Both are fed 3.3 V by a dedicated AP2112K-3.3 LDO (U2), separate from the XIAO's 3V3.
- **I²C pull-ups (R1, R2, DNP):** the Adafruit breakouts have their own. Fit 4.7 kΩ only for a breakout without pull-ups.
- **Hardwired 5 V (J5, DNP):** 2-pin 2.54 mm pads at the bottom edge for bare 5 V wires, feeding VBUS through an SS34 Schottky (D1). The XIAO's 5V pin is wired straight to its USB VBUS (XIAO ESP32S3 schematic v1.4), so D1 stops USB from back-feeding the hardwired supply, but not the reverse: a hardwired supply more than about 0.3 V above USB VBUS would feed the USB host. Unplug the hardwired supply before connecting USB to a computer.
- **Antenna side:** no copper pour within 5.5 mm of the right edge, from the bottom edge up to 2 mm above the antenna's top end (y −39.955 to −11.755), next to the antenna low on the side wall.

## Case v1

A plain box in two printed parts:

- **Base:** back wall, four side walls, M2.5 heat-set insert bosses for the PCB, two keyholes with head pockets (mount interface above), and the antenna pocket at the bottom of the right inner wall.
- **Cover:** the flat radome (`case_radome_t`), with a lip that drops inside the base. The left and right lips are a press fit (`case_press_fit`) with a lead-in chamfer; the top and bottom lips only locate. The right lip starts above the antenna so it never presses on it. Pry the cover off at the seam.
- **Edges:** a small 45° chamfer (`case_edge_chamfer`) on the front and back outer edges; nothing else sticks out.
- **Cable exits:** four options, each switched on or off with a parameter (true/false).

| Exit | Parameter | Default | What it is |
|------|-----------|---------|------------|
| Bottom | `exit_bottom` | true | U-slot for a straight USB-C plug body (`usb_plug_w` × `usb_plug_h` + clearance) through the bottom wall, in line with the XIAO's USB-C. It runs from below the plug all the way to the top of the base, and the cover's bottom lip is notched to match, so a plugged-in cable drops in from the front |
| Left / right | `exit_left`, `exit_right` | false | U-slot for the cable (`usb_cable_d`) from the wall top, at the bay floor; the cover closes it. Strain-relief ribs pinch the cable by `exit_grip`. The right one can't be used with the antenna in that corner (the model refuses to build) |
| Back | `exit_back` | false | Hole for the cable (`usb_cable_d`) through the back wall into the wall cavity, with strain-relief ribs. Thread the far end through first |

Enclosure parameters (top of `openscad/enclosure.scad`):

| Parameter | Value | Description |
|-----------|-------|-------------|
| **`case_press_fit`** | 0.1 mm | Interference per side between the cover's side lips and the base walls. Tune for your printer; 0 = slip fit |
| `case_lip_h` | 2 mm | Cover lip height into the base |
| `case_lip_t` | 1.2 mm | Cover lip thickness |
| `case_edge_chamfer` | 0.8 mm | Chamfer on the front and back outer edges. Must stay below `case_radome_t` |
| `exit_grip` | 0.4 mm | How much the strain-relief ribs pinch the cable |
| `exit_bottom`, `exit_left`, `exit_right`, `exit_back` | true, false, false, false | Cable exit toggles (see above) |

### Printing

`enclosure/presence-enclosure.3mf` is an OrcaSlicer project with four plates, every part in print orientation:

| Plate | Parts | Est. time (A1) |
|-------|-------|----------------|
| 1 | Case: base on its back, cover radome-down | ~55 min |
| 2 | Corner wedge, 0° tilt (optional) | ~1 h |
| 3 | Corner wedge, 30° tilt (optional) | ~1.5 h |
| 4 | Wall wedge, 30° tilt (optional) | TBD |

Print plate 1, plus the wedge plate you want if you mount in a corner (plates 2, 3) or tilted on a flat wall (plate 4). Nothing needs supports: the keyhole pocket roofs are short bridges, the bottom exit is open at the top, the edge chamfers are 45°, the corner wedge studs point up at 45° (52° on the 30° wedge's stud heads) and the wall wedge stands on its side with its studs and screw holes horizontal. The STLs next to it are the same parts, also in print orientation. The embedded settings (from `openscad/orca/project_settings.config`):

| Setting | Value |
|---------|-------|
| Printer profile | Bambu Lab A1 0.4 nozzle (any 0.4 mm printer works; switch it in the slicer and keep the process) |
| Process | 0.20mm Standard @BBL A1 |
| Material | PolyTerra PLA. Other PLA or PETG also work; check radar range through the radome |
| Layer height | 0.2 mm (first layer 0.2 mm) |
| Walls | 2 |
| Top / bottom layers | 5 / 3 |
| Infill | 15 % grid |
| Supports | Off |
| Brim | Auto |

## Corner wedge

`wedge.scad` is an optional mount for a vertical room corner: a solid wedge whose two back faces sit against the walls, so the sensor looks out along the corner's bisector and covers the room diagonally.

- **Fixing to the walls:** double-sided foam tape (or adhesive strips) on the two flat back faces; no screws. Clean the walls first; the face that printed on the bed is the smoothest.
- **Holding the case:** two printed studs on the front, shaped like #8 pan-head screws at `mount_keyhole_spacing`, so the case hangs on its keyholes exactly as on wall screws. Lift the case off to reach the USB-C or the cover.
- **Size:** follows the case (front face = case outline + `wedge_margin`); at the current values about 72 × 79 mm, 38 mm deep.

| Parameter | Value | Description |
|-----------|-------|-------------|
| `wedge_corner_angle` | 90° | Angle between the two walls |
| **`wedge_tilt`** | 0° | Downward tilt of the sensor. Set the same mounting angle in the radar config |
| `wedge_margin` | 2 mm | Front face margin around the case |
| `wedge_corner_relief` | 4 mm | Flat across the corner line, to clear caulk or a rounded plaster corner |
| `wedge_edge_flat` | 1.5 mm | Flat on each front edge instead of a knife edge |

**Printing:** plates 2 (0° tilt) and 3 (30° tilt) of `enclosure/presence-enclosure.3mf`, or `enclosure/presence-wedge-0deg.stl` / `-30deg.stl`. Both lie on one back face, so the studs point up and nothing needs support. The wedge is solid in the model, so the slicer's infill sets its weight. For another angle, set `wedge_tilt` and render `wedge.scad` with `part = "print"`, or upload `enclosure/presence-wedge.scad` to MakerWorld; it has the same case parameters as `presence-enclosure.scad` plus the wedge ones, so keep them in step.

## Wall wedge

`wall_wedge.scad` is an optional mount for a flat wall that tilts the sensor down by `wall_wedge_tilt` (30°, the same as the tilted corner wedge), so it looks down into the room instead of straight out.

- **Fixing to the wall:** two #8 screws (the same screws as the case's keyholes) through counterbored holes square to the wall; the counterbores open on the front face, so the hung case hides them. Or turn `wall_wedge_screws` off and use double-sided foam tape on the flat back.
- **Holding the case:** the same two printed #8 pan-head studs as the corner wedge, at `mount_keyhole_spacing`. Lift the case off to reach the USB-C or the cover.
- **Size:** follows the case (front face = case outline + `wall_wedge_margin`); at the current values the back is 72 × 69 mm and the wedge is 5 mm thick at the bottom, 45 mm at the top.

| Parameter | Value | Description |
|-----------|-------|-------------|
| **`wall_wedge_tilt`** | 30° | Downward tilt of the sensor. Set the same mounting angle in the radar config |
| `wall_wedge_margin` | 2 mm | Front face margin around the case |
| `wall_wedge_base` | 5 mm | Wedge thickness at its bottom edge |
| `wall_wedge_screws` | true | Screw holes for fixing to the wall (off: tape only) |
| `wall_wedge_screw_spacing` | 32 mm | Horizontal distance between the two screw holes, at mid height between the studs |
| `wall_wedge_screw_floor` | 4 mm | Wedge material under each screw head; the counterbore takes the rest, so a 25 mm screw is plenty |

**Printing:** plate 4 of `enclosure/presence-enclosure.3mf`, or `enclosure/presence-wall-wedge.stl`. It stands on one side face, so the studs lie in the layer plane (they don't snap along a layer line) and nothing needs support. The wedge is solid in the model, so the slicer's infill sets its weight. For another angle, set `wall_wedge_tilt` and render `wall_wedge.scad` with `part = "print"`, or upload `enclosure/presence-wall-wedge.scad` to MakerWorld.

### Rebuilding the print files

```sh
mise run enclosure
```

This runs `openscad/scripts/export_enclosure.py` (with `uv`; mise installs it): it renders the case parts, both corner wedges and the wall wedge with OpenSCAD (snapshot build, Manifold backend) into STLs, builds the OrcaSlicer project from them and `openscad/orca/project_settings.config` (`scripts/make_3mf.py`), and flattens `enclosure.scad`, `wedge.scad` and `wall_wedge.scad` into `enclosure/presence-enclosure.scad`, `presence-wedge.scad` and `presence-wall-wedge.scad` for MakerWorld. Don't edit any of these outputs by hand.

To change a print setting: open the 3MF in OrcaSlicer, change it, save, then run `mise run enclosure-settings` to copy the settings into `openscad/orca/project_settings.config`, and `mise run enclosure` to rebuild. Commit the settings file with the 3MF.

### Assembly

1. Press M2.5 heat-set inserts into the four bosses.
2. Stick the antenna into its pocket at the bottom of the right wall and run the cable up to the XIAO's U.FL; tuck the spare cable into the bay.
3. Screw the PCB onto the inserts, plug in the cable and route it out of the enabled exit. With the bottom exit, drop the cable into the U-slot from the front.
4. Press the cover on.
