"""Shared Blender 5 procedural kit helpers for the DMC Gothic rebuild.

Every helper is plain bpy/bmesh-free mesh construction with explicit smooth
normals and baked BEVEL modifiers. No deprecated APIs (no use_auto_smooth).
"""
import bpy
import math
import os


def material(name, color, rough=0.72, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


def smooth(o):
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def bevel(o, width=0.06, segments=2):
    m = o.modifiers.new("AAA_Bevel", "BEVEL")
    m.width = width
    m.segments = segments
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)
    return smooth(o)


def box(name, loc, size, mat, bw=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = size
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(mat)
    return bevel(o, bw) if bw > 0 else o


def cyl(name, loc, radius, depth, mat, seg=20, bw=0.05):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=radius, depth=depth, location=loc)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    return bevel(o, bw) if bw > 0 else smooth(o)


def cone(name, loc, r1, r2, depth, mat, seg=20, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r1, radius2=r2, depth=depth, location=loc)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = rot
    o.data.materials.append(mat)
    return smooth(o)


def mesh_obj(name, verts, faces, mat):
    me = bpy.data.meshes.new(name + "_mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return smooth(o)


def gable_roof(name, cx, cy, z0, w, d, h, mat, overhang=0.45):
    hw, hd = w * 0.5 + overhang, d * 0.5 + overhang
    v = [(cx - hw, cy - hd, z0), (cx + hw, cy - hd, z0), (cx + hw, cy + hd, z0), (cx - hw, cy + hd, z0),
         (cx - hw, cy, z0 + h), (cx + hw, cy, z0 + h)]
    f = [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4), (0, 3, 2, 1)]
    return bevel(mesh_obj(name, v, f, mat), 0.09, 2)


def mansard(name, cx, cy, z0, w, d, h, mat):
    rings = [(1.00, 0.0), (0.95, 0.18), (0.84, 0.46), (0.68, 0.74), (0.52, 0.92)]
    verts = []
    for s, f in rings:
        hw, hd = w * 0.5 * s, d * 0.5 * s
        z = z0 + h * f
        verts += [(cx - hw, cy - hd, z), (cx + hw, cy - hd, z), (cx + hw, cy + hd, z), (cx - hw, cy + hd, z)]
    faces = []
    for i in range(len(rings) - 1):
        a, b = i * 4, (i + 1) * 4
        for k in range(4):
            faces.append((a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k))
    faces.append(tuple(range(len(rings) * 4 - 4, len(rings) * 4)))
    return bevel(mesh_obj(name, verts, faces, mat), 0.055, 2)


def arch_curve(name, cx, cy, z, span, rise, radius, mat, y_off=0.0):
    """Real pointed Gothic arch rib traced from two circular arcs."""
    pts = []
    n = 10
    for i in range(n + 1):
        t = i / float(n)
        x = -span * 0.5 + span * 0.5 * t
        zz = z + rise * math.sqrt(max(0.0, 1.0 - ((x + span * 0.5) / max(0.001, span)) ** 2))
        pts.append((cx + x, zz))
    for i in range(1, n + 1):
        t = i / float(n)
        x = span * 0.5 * t
        zz = z + rise * math.sqrt(max(0.0, 1.0 - ((x - span * 0.5) / max(0.001, span)) ** 2))
        pts.append((cx + x, zz))
    cu = bpy.data.curves.new(name + "_c", "CURVE")
    cu.dimensions = "3D"
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for p, (x, zz) in zip(sp.points, pts):
        p.co = (x, cy + y_off, zz, 1.0)
    cu.bevel_depth = radius
    cu.bevel_resolution = 2
    o = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    return smooth(o)


def lancet(name, cx, cy, z, w, h, depth, mat_trim, mat_glass, sill=True):
    """Deeply recessed pointed window: set-back glass, arch ribs, mullion, tracery, sill."""
    box(name + "_Glass", (cx, cy + depth, z + h * 0.5), (w * 0.94, 0.12, h * 0.98), mat_glass, 0.02)
    arch_curve(name + "_Arch", cx, cy, z + h * 0.52, w * 1.12, h * 0.62, 0.13, mat_trim)
    box(name + "_RevealL", (cx - w * 0.56, cy + depth * 0.5, z + h * 0.5), (0.20, depth, h * 0.9), mat_trim, 0.05)
    box(name + "_RevealR", (cx + w * 0.56, cy + depth * 0.5, z + h * 0.5), (0.20, depth, h * 0.9), mat_trim, 0.05)
    box(name + "_Mullion", (cx, cy + depth * 0.72, z + h * 0.5), (0.13, 0.22, h * 0.92), mat_trim, 0.035)
    arch_curve(name + "_Tracery", cx, cy + depth * 0.55, z + h * 0.55, w * 0.52, h * 0.30, 0.055, mat_trim)
    if sill:
        box(name + "_Sill", (cx, cy - 0.12, z - 0.06), (w * 1.28, 0.38, 0.18), mat_trim, 0.05)


def balcony(name, cx, cy, z, w, mat_stone, mat_iron):
    box(name + "_Slab", (cx, cy, z), (w, 0.70, 0.14), mat_stone, 0.045)
    for i in range(7):
        x = cx - w * 0.46 + i * w * 0.153
        cyl(name + "_Rail" + str(i), (x, cy - 0.28, z + 0.48), 0.035, 0.88, mat_iron, 8, 0.02)
    box(name + "_Top", (cx, cy - 0.28, z + 0.92), (w * 0.96, 0.08, 0.08), mat_iron, 0.025)
    for i in range(4):
        x = cx - w * 0.39 + i * w * 0.26
        arch_curve(name + "_Scroll" + str(i), x, cy - 0.28, z + 0.16, 0.22, 0.22, 0.022, mat_iron)


def buttress(name, cx, cy, z, h, mat):
    box(name + "_Pier", (cx, cy, z + h * 0.5), (0.78, 1.25, h), mat, 0.10)
    box(name + "_Step", (cx, cy, z + h * 0.30), (1.0, 1.5, 0.42), mat, 0.08)
    cone(name + "_Pinnacle", (cx, cy, z + h + 0.55), 0.44, 0.0, 1.1, mat, 8)


def dormer(name, cx, cy, z, mat_stone, mat_roof, mat_glass, w=1.0, h=1.5):
    box(name + "_Body", (cx, cy, z + h * 0.45), (w, 0.72, h * 0.9), mat_stone, 0.07)
    gable_roof(name + "_Cap", cx, cy + 0.12, z + h * 0.92, w * 1.1, 0.95, 0.62, mat_roof, 0.12)
    lancet(name + "_Win", cx, cy - 0.44, z + 0.28, w * 0.52, h * 0.62, 0.16, mat_stone, mat_glass, False)


def rose_window(name, cx, cy, z, radius, mat_trim, mat_glass):
    """Radial carved tracery + stained-glass disc."""
    cyl(name + "_Glass", (cx, cy + 0.28, z), radius * 0.94, 0.14, mat_glass, 32, 0.02)
    cyl(name + "_Rim", (cx, cy, z), radius * 1.04, 0.30, mat_trim, 40, 0.06)
    for i in range(12):
        a = math.pi * 2 * i / 12.0
        x = cx + math.cos(a) * radius * 0.52
        zz = z + math.sin(a) * radius * 0.52
        box(name + "_Spoke" + str(i), (x, cy + 0.04, zz), (0.09, 0.28, radius * 0.95), mat_trim, 0.025, (0, 0, a + math.pi * 0.5))
    for k, rr in enumerate((0.34, 0.66, 0.92)):
        cu = bpy.data.curves.new(name + "_Ring" + str(k), "CURVE")
        cu.dimensions = "3D"
        sp = cu.splines.new("POLY")
        sp.points.add(31)
        for i, p in enumerate(sp.points):
            a = math.pi * 2 * i / 32.0
            p.co = (cx + math.cos(a) * radius * rr, cy + 0.06, z + math.sin(a) * radius * rr, 1)
        cu.bevel_depth = 0.07
        cu.bevel_resolution = 2
        o = bpy.data.objects.new(name + "_Ring" + str(k), cu)
        bpy.context.collection.objects.link(o)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.convert(target="MESH")
        o.data.materials.append(mat_trim)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def join_by_material():
    groups = {}
    for o in bpy.data.objects:
        if o.type == "MESH" and o.data.materials and o.data.materials[0]:
            groups.setdefault(o.data.materials[0].name, []).append(o)
    for key, objs in groups.items():
        if len(objs) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()
        objs[0].name = "Kit_" + key


def build_export(name, fn, out_dir, subdiv=0):
    clear()
    fn()
    join_by_material()
    if subdiv > 0:
        for o in list(bpy.data.objects):
            if o.type == "MESH":
                m = o.modifiers.new("AAA_Subdiv", "SUBSURF")
                m.levels = subdiv
                m.render_levels = subdiv
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, name + ".blend"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, name + ".glb"), export_format="GLB",
                             export_yup=True, export_apply=True, export_cameras=False,
                             export_lights=False, export_materials="EXPORT")
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("AAA_BUILD", name, "TRIS", tris)
    return tris
