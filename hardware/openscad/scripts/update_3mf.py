"""Put freshly exported case meshes into the OrcaSlicer project 3MF.

    python3 update_3mf.py <project.3mf> <base.stl> <cover.stl>

The project in hardware/enclosure/ carries the print settings (edited in
OrcaSlicer and saved back). This script replaces only the two meshes and their
placement offsets, so those settings survive a rebuild. STL input is ASCII in
skeleton coordinates, as written by OpenSCAD. The base prints on its back as
modelled; the cover is turned radome-down (rotated 180 degrees about y).
"""
import re
import sys
import zipfile

GAP = 10  # mm between the parts on the plate

PARTS = {
    "base": ("3D/Objects/presence-enclosure-base.stl_1.model", False),
    "cover": ("3D/Objects/presence-enclosure-cover.stl_2.model", True),
}


def read_stl(path, flip):
    text = open(path).read()
    coords = re.findall(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)", text)
    index, verts, tris = {}, [], []
    for i in range(0, len(coords), 3):
        tri = []
        for c in coords[i:i + 3]:
            x, y, z = (float(v) for v in c)
            if flip:
                x, z = -x, -z
            key = (round(x, 5), round(y, 5), round(z, 5))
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
    return verts, tris, centre, hi[0] - lo[0], hi[2] - lo[2]


def mesh_xml(old, verts, tris):
    v = "".join('     <vertex x="%.6g" y="%.6g" z="%.6g"/>\n' % p for p in verts)
    t = "".join('     <triangle v1="%d" v2="%d" v3="%d"/>\n' % tuple(p) for p in tris)
    new = "<mesh>\n    <vertices>\n%s    </vertices>\n    <triangles>\n%s    </triangles>\n   </mesh>" % (v, t)
    return re.sub(r"<mesh>.*</mesh>", lambda _: new, old, flags=re.S)


def main(project, base_stl, cover_stl):
    src = zipfile.ZipFile(project)
    files = {n: src.read(n) for n in src.namelist()}
    order = src.namelist()
    src.close()

    model = files["3D/3dmodel.model"].decode()
    settings = files["Metadata/model_settings.config"].decode()
    widths = {}
    for name, stl in (("base", base_stl), ("cover", cover_stl)):
        path, flip = PARTS[name]
        verts, tris, centre, widths[name], height = read_stl(stl, flip)
        files[path] = mesh_xml(files[path].decode(), verts, tris).encode()
        # Component offset: keep the plate x, set y to the mesh centre and z to
        # half the height so the part rests on the bed.
        def comp(m):
            t = m.group(2).split()
            t[10], t[11] = "%.6g" % centre[1], "%.6g" % (height / 2)
            return m.group(1) + " ".join(t) + '"'
        model, n = re.subn(r'(p:path="/%s"[^>]*transform=")([^"]+)"' % re.escape(path), comp, model)
        assert n == 1, "no component for %s in 3dmodel.model" % name
        part_re = r'(<metadata key="name" value="presence-enclosure-%s\.stl"/>.*?</part>)' % name
        def part(m):
            s = m.group(1)
            s = re.sub(r'(key="matrix" value="(?:\S+ ){7})\S+((?: \S+){3}) \S+', lambda q: q.group(1) + "%.6g" % centre[1] + q.group(2) + " %.6g" % (height / 2), s)
            s = re.sub(r'(key="source_offset_y" value=")[^"]+', lambda q: q.group(1) + "%.6g" % centre[1], s)
            s = re.sub(r'(key="source_offset_z" value=")[^"]+', lambda q: q.group(1) + "%.6g" % (height / 2), s)
            return s
        settings, n = re.subn(part_re, part, settings, count=1, flags=re.S)
        assert n == 1, "no <part> for %s in model_settings.config" % name
        print("%s: %d vertices, %d triangles, height %.3f mm" % (name, len(verts), len(tris), height))
    # Lay the cover out GAP to the left of the base. Base plate centre =
    # item x + component x; the cover item is turned 180 degrees about z, so its
    # plate centre = item x - component x.
    items = dict(re.findall(r'<item objectid="(\d+)"[^>]*transform="(?:\S+ ){9}(\S+)', model))
    comps = dict(re.findall(r'<object id="(\d+)"[^>]*>\s*<components>\s*<component[^>]*transform="(?:\S+ ){9}(\S+)', model))
    base_x = float(items["2"]) + float(comps["2"])
    cover_x = base_x - (widths["base"] + widths["cover"]) / 2 - GAP
    cover_comp_x = "%.6g" % (float(items["4"]) - cover_x)
    model, n = re.subn(r'(p:path="/%s"[^>]*transform="(?:\S+ ){9})\S+' % re.escape(PARTS["cover"][0]),
                       lambda m: m.group(1) + cover_comp_x, model)
    assert n == 1
    settings, n = re.subn(r'(presence-enclosure-cover\.stl"/>.*?key="matrix" value="(?:\S+ ){3})\S+',
                          lambda m: m.group(1) + cover_comp_x, settings, count=1, flags=re.S)
    assert n == 1
    settings, n = re.subn(r'(presence-enclosure-cover\.stl"/>.*?key="source_offset_x" value=")[^"]+',
                          lambda m: m.group(1) + cover_comp_x, settings, count=1, flags=re.S)
    assert n == 1
    print("plate: base centre x %.2f, cover centre x %.2f" % (base_x, cover_x))
    files["3D/3dmodel.model"] = model.encode()
    files["Metadata/model_settings.config"] = settings.encode()

    # Fixed timestamps, so the file only changes when its contents do.
    with zipfile.ZipFile(project, "w", zipfile.ZIP_DEFLATED) as out:
        for n in order:
            info = zipfile.ZipInfo(n, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(info, files[n])


if __name__ == "__main__":
    main(*sys.argv[1:4])
