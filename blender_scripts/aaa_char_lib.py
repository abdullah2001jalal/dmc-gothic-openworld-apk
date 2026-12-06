"""Shared character-rig helpers (Blender 5) for Dante and the Gothic Demon."""
import bpy
import math
import random
import sys
import os

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
from aaa_kit_lib import box, cone, cyl, smooth, material  # noqa: F401,E402


def make_image(name, base, grain=0.05, stripes=0.0, seed=0, size=256):
    rng = random.Random(seed)
    img = bpy.data.images.new(name=name, width=size, height=size, alpha=False, float_buffer=False)
    px = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            n = rng.uniform(-grain, grain)
            s = math.sin((x + y * 0.35) * 0.11) * stripes if stripes else 0.0
            for c in range(3):
                px[(y * size + x) * 4 + c] = max(0.0, min(1.0, base[c] + n + s))
            px[(y * size + x) * 4 + 3] = 1.0
    img.pixels.foreach_set(px)
    img.pack()
    return img


def make_pbr(name, color, rough, metallic=0.0, img=None, emission=None, emission_strength=0.0):
    mat = material(name, color, rough, metallic)
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    if img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def uv_sphere(name, loc, scale, mat, seg=20, rings=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    return smooth(o)


def make_armature(name, bones):
    """bones: {name: (head, tail, parent, deform)}"""
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for bname, (head, tail, parent, deform) in bones.items():
        b = data.edit_bones.new(bname)
        b.head = head
        b.tail = tail
        b.use_deform = deform
    for bname, (head, tail, parent, deform) in bones.items():
        if parent:
            data.edit_bones[bname].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in obj.pose.bones:
        pb.rotation_mode = "XYZ"
    return obj


def bind(obj, arm_obj, bone_name, skinned):
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    mod = obj.modifiers.new("Skin", "ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj
    skinned.append(obj)
    return obj


def bind_blend(obj, arm_obj, z_pairs, skinned):
    """z_pairs: [(bone_name, center_z, falloff)] - smooth cross-joint weights."""
    for bone_name, _, _ in z_pairs:
        obj.vertex_groups.new(name=bone_name)
    for v in obj.data.vertices:
        ws = [math.exp(-((v.co.z - c) / s) ** 2) for _, c, s in z_pairs]
        tot = sum(ws)
        if tot <= 0.0:
            ws = [1.0] + [0.0] * (len(ws) - 1)
            tot = 1.0
        for (bone_name, _, _), w in zip(z_pairs, ws):
            obj.vertex_groups[bone_name].add([v.index], max(0.0001, w / tot), "REPLACE")
    mod = obj.modifiers.new("Skin", "ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj
    skinned.append(obj)
    return obj


def merge_skinned(skinned, group_key, prefix):
    groups = {}
    for o in skinned:
        groups.setdefault(group_key(o), []).append(o)
    merged = []
    for key, objs in groups.items():
        if len(objs) == 1:
            objs[0].name = prefix + "_" + key
            merged.append(objs[0])
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()
        joined = bpy.context.object
        joined.name = prefix + "_" + key
        merged.append(joined)
    for o in merged:
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    return merged


def assert_weights(skinned, arm_obj):
    bad = 0
    bone_names = set(arm_obj.data.bones.keys())
    for o in skinned:
        for v in o.data.vertices:
            valid = [g for g in v.groups if o.vertex_groups[g.group].name in bone_names]
            if not valid or sum(g.weight for g in valid) < 0.99:
                bad += 1
        if not [m for m in o.modifiers if m.type == "ARMATURE" and m.object == arm_obj and m.use_vertex_groups]:
            bad += 1
    print("WEIGHT_BAD=", bad, "SKINNED=", len(skinned), "BONES=", len(arm_obj.data.bones))
    if bad != 0:
        raise RuntimeError("UNWEIGHTED_VERTICES=%d - refusing to export" % bad)


def key_actions(arm_obj, specs):
    """specs: [(name, frames, poser(arm_obj, t, frame))]"""
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    scene = bpy.context.scene
    for name, frames, poser in specs:
        action = bpy.data.actions.new(name)
        arm_obj.animation_data.action = action
        for i in range(frames + 1):
            t = i / float(frames)
            scene.frame_set(i)
            poser(arm_obj, t, i)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        strip.name = name
        strip.frame_end = frames
        arm_obj.animation_data.action = None


def export_glb(path, root_dir):
    os.makedirs(root_dir, exist_ok=True)
    for o in list(bpy.data.objects):
        if o.type in ("CAMERA", "LIGHT"):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_yup=True,
        export_cameras=False, export_lights=False, export_animations=True,
        export_nla_strips=True, export_def_bones=False, export_skins=True,
        export_texcoords=True, export_normals=True, export_materials="EXPORT",
        export_force_sampling=True)
    print("EXPORT_DONE=", os.path.exists(path), os.path.getsize(path) if os.path.exists(path) else 0)
