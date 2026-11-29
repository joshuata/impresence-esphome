# Corner wedge mount

**Outcome (2026-11-29):** done. `hardware/openscad/wedge.scad`, exported as `hardware/enclosure/presence-wedge.stl` and `presence-wedge.scad` (MakerWorld) by `mise run enclosure`. Not test-printed.

## Goal

A wedge that holds the case in a vertical room corner, facing out along the bisector. Decisions (user): two-wall vertical corner; tilt as a parameter, default 0°; tape only, no screws.

## Steps

- [x] Solid wedge between two walls (`wedge_corner_angle`), corner relief, flat front edges, optional downward tilt
- [x] Printed #8-head studs at the keyhole spacing, positioned so the case hangs at the top of its slots; 0.2 mm play in shank and head
- [x] Print orientation on a back face: studs at 45°, no faces steeper than 45° (checked on the mesh)
- [x] Collision check of the studs against the real case base (empty; a 0.5 mm-short negative control collides)
- [x] Export: STL in print orientation, flattened MakerWorld file with a Wedge Customizer group
- [x] 3MF writer made deterministic (fixed zip timestamps)
- [x] Wedge at 0° and 30° added to the 3MF as plates 2 and 3; 3MF now built from meshes + `orca/project_settings.config` (`make_3mf.py`); all three plates slice in the OrcaSlicer CLI
- [x] Every output built by a mise task with sources/outputs (`enclosure`, `enclosure-settings`, `pcb:footprints`, `pcb:board`, `pcb:fab`, `build`); export script ported to Python (uv, PEP 723); footprint UUIDs made deterministic

## Open questions

- Back-face recesses for tape were dropped: one face prints on the bed, where a recess would be a large bridge.
- Stud strength (PLA, layers at 45° to the stud axis) is untested; the loaded case is estimated well under 100 g (not weighed).
