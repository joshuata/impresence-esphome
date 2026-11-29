#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Build the OrcaSlicer project 3MF from print-ready meshes, one plate per group.

    uv run make_3mf.py <out.3mf> <project_settings.config> <plate>:<name>:<mesh.stl> [...]

<plate> is 1, 2, ...; each STL (ASCII, as OpenSCAD writes it) must already be
in print orientation. Parts on a plate are laid out in a row, GAP apart, and
centred on the bed.

<project_settings.config> holds the print settings (printer, filament,
process) and gives the bed size; it is OrcaSlicer's Metadata/project_settings
.config. To change a setting, edit the project in OrcaSlicer, save it, and run
`mise run enclosure-settings` to copy the settings back into the source file.
The 3MF is written with fixed zip timestamps, so it only changes when its
contents do.
"""
import json
import re
import sys
import zipfile

GAP = 10            # mm between parts on a plate
# OrcaSlicer only reads the file as its own project (and its CLI only slices it)
# with this tag; it is the version the settings were last saved with.
ORCA_VERSION = "2.4.2"
PLATE_GAP = 0.2     # Bambu/Orca lay plates out 1.2 bed widths apart
CONTENT_TYPES = ('<?xml version="1.0" encoding="UTF-8"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\n'
                 ' <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\n'
                 ' <Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>\n'
                 ' <Default Extension="png" ContentType="image/png"/>\n'
                 ' <Default Extension="gcode" ContentType="text/x.gcode"/>\n</Types>')
ROOT_RELS = ('<?xml version="1.0" encoding="UTF-8"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n'
             ' <Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>\n'
             '</Relationships>')
NS = ('xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02" '
      'xmlns:BambuStudio="http://schemas.bambulab.com/package/2021" '
      'xmlns:p="http://schemas.microsoft.com/3dmanufacturing/production/2015/06" requiredextensions="p"')


def read_stl(path):
    coords = re.findall(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)", open(path).read())
    index, verts, tris = {}, [], []
    for i in range(0, len(coords), 3):
        tri = []
        for c in coords[i:i + 3]:
            key = tuple(round(float(v), 5) for v in c)
            if key not in index:
                index[key] = len(verts)
                verts.append(key)
            tri.append(index[key])
        if len(set(tri)) == 3:
            tris.append(tri)
    lo = [min(v[k] for v in verts) for k in range(3)]
    hi = [max(v[k] for v in verts) for k in range(3)]
    centre = [(a + b) / 2 for a, b in zip(lo, hi)]
    verts = [tuple(v[k] - centre[k] for k in range(3)) for v in verts]
    return verts, tris, [b - a for a, b in zip(lo, hi)]


def object_model(oid, verts, tris):
    v = "".join('     <vertex x="%.6g" y="%.6g" z="%.6g"/>\n' % p for p in verts)
    t = "".join('     <triangle v1="%d" v2="%d" v3="%d"/>\n' % tuple(p) for p in tris)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<model unit="millimeter" xml:lang="en-US" %s>\n'
            ' <metadata name="BambuStudio:3mfVersion">1</metadata>\n <resources>\n'
            '  <object id="%d" p:UUID="%08x-81cb-4c03-9d28-80fed5dfa1dc" type="model">\n'
            '   <mesh>\n    <vertices>\n%s    </vertices>\n    <triangles>\n%s    </triangles>\n   </mesh>\n'
            '  </object>\n </resources>\n <build/>\n</model>\n') % (NS, oid, oid, v, t)


def main(project, settings_path, specs):
    files = {"[Content_Types].xml": CONTENT_TYPES.encode(), "_rels/.rels": ROOT_RELS.encode()}
    files["Metadata/project_settings.config"] = open(settings_path, "rb").read()
    settings = json.loads(files["Metadata/project_settings.config"])
    area = [tuple(map(float, p.split("x"))) for p in settings["printable_area"]]
    bed_w = max(p[0] for p in area) - min(p[0] for p in area)
    bed_d = max(p[1] for p in area) - min(p[1] for p in area)

    plates = {}
    for spec in specs:
        plate, name, stl = spec.split(":", 2)
        plates.setdefault(int(plate), []).append((name, stl))
    n_plates = max(plates)
    cols = 1
    while cols * cols < n_plates:
        cols += 1

    resources, build, rels, objects, plate_xml = [], [], [], [], []
    oid = 0
    for plate in range(1, n_plates + 1):
        parts = [(name, *read_stl(stl)) for name, stl in plates.get(plate, [])]
        row, col = divmod(plate - 1, cols)
        ox = col * bed_w * (1 + PLATE_GAP)
        oy = -row * bed_d * (1 + PLATE_GAP)
        total = sum(size[0] for *_, size in parts) + GAP * (len(parts) - 1)
        x = (bed_w - total) / 2
        instances = []
        for name, verts, tris, size in parts:
            if size[0] > bed_w or size[1] > bed_d:
                sys.exit("%s does not fit the %gx%g bed" % (name, bed_w, bed_d))
            mesh_id, obj_id = oid + 1, oid + 2
            oid += 2
            path = "3D/Objects/%s.model" % name
            files[path] = object_model(mesh_id, verts, tris).encode()
            cx, cy, cz = x + size[0] / 2, bed_d / 2, size[2] / 2
            x += size[0] + GAP
            resources.append(
                '  <object id="%d" p:UUID="%08x-61cb-4c03-9d28-80fed5dfa1dc" type="model">\n'
                '   <components>\n    <component p:path="/%s" objectid="%d" p:UUID="%08x-b206-40ff-9872-83e8017abed1" '
                'transform="1 0 0 0 1 0 0 0 1 0 0 %.6g"/>\n'
                '   </components>\n  </object>\n' % (obj_id, obj_id, path, mesh_id, mesh_id, cz))
            build.append('  <item objectid="%d" p:UUID="%08x-b1ec-4553-aec9-835e5b724bb4" '
                         'transform="1 0 0 0 1 0 0 0 1 %.6g %.6g 0" printable="1"/>\n'
                         % (obj_id, obj_id, ox + cx, oy + cy))
            rels.append(' <Relationship Target="/%s" Id="rel-%d" '
                        'Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>\n' % (path, mesh_id))
            objects.append(
                '  <object id="%d">\n    <metadata key="name" value="%s"/>\n    <metadata key="extruder" value="1"/>\n'
                '    <part id="%d" subtype="normal_part">\n      <metadata key="name" value="%s"/>\n'
                '      <metadata key="matrix" value="1 0 0 0 0 1 0 0 0 0 1 %.6g 0 0 0 1"/>\n    </part>\n  </object>\n'
                % (obj_id, name, mesh_id, name, cz))
            instances.append('    <model_instance>\n      <metadata key="object_id" value="%d"/>\n'
                             '      <metadata key="instance_id" value="0"/>\n'
                             '      <metadata key="identify_id" value="%d"/>\n    </model_instance>\n'
                             % (obj_id, 100 + obj_id))
            print("plate %d: %s, %d triangles, %.1f x %.1f x %.1f mm" % (plate, name, len(tris), *size))
        plate_xml.append('  <plate>\n    <metadata key="plater_id" value="%d"/>\n    <metadata key="plater_name" value=""/>\n'
                         '    <metadata key="locked" value="false"/>\n%s  </plate>\n' % (plate, "".join(instances)))

    files["3D/3dmodel.model"] = ('<?xml version="1.0" encoding="UTF-8"?>\n<model unit="millimeter" xml:lang="en-US" %s>\n'
                                 ' <metadata name="Application">BambuStudio-02.06.00.51</metadata>\n'
                                 ' <metadata name="OrcaSlicer">%s</metadata>\n'
                                 ' <metadata name="BambuStudio:3mfVersion">1</metadata>\n'
                                 ' <resources>\n%s </resources>\n <build p:UUID="2c7c17d8-22b5-4d84-8835-1976022ea369">\n%s </build>\n</model>\n'
                                 % (NS, ORCA_VERSION, "".join(resources), "".join(build))).encode()
    files["3D/_rels/3dmodel.model.rels"] = ('<?xml version="1.0" encoding="UTF-8"?>\n<Relationships '
                                            'xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n'
                                            '%s</Relationships>' % "".join(rels)).encode()
    files["Metadata/model_settings.config"] = ('<?xml version="1.0" encoding="UTF-8"?>\n<config>\n%s%s  <assemble>\n'
                                               '  </assemble>\n</config>\n' % ("".join(objects), "".join(plate_xml))).encode()
    files["Metadata/filament_sequence.json"] = json.dumps(
        {"plate_%d" % p: {"nozzle_sequence": [], "optimal_assignment": [], "sequence": []}
         for p in range(1, n_plates + 1)}, separators=(",", ":")).encode()

    with zipfile.ZipFile(project, "w", zipfile.ZIP_DEFLATED) as out:
        for n in sorted(files, key=lambda n: (n != "[Content_Types].xml", n)):
            info = zipfile.ZipInfo(n, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(info, files[n])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
