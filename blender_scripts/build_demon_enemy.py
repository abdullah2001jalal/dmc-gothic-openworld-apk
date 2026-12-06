"""Stage 3b: build, rig, weight and animate the Gothic Demon shadow knight.

blender.exe --background --python blender_scripts/build_demon_enemy.py
Output: assets/models/characters/gothic_demon.glb (DemonRig, 6 NLA clips).
"""
import bpy
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
from aaa_char_lib import *  # noqa: E402,F401

OUT_DIR = os.path.abspath(os.path.join("assets", "models", "characters"))
BLEND = os.path.join(OUT_DIR, "gothic_demon.blend")
GLB = os.path.join(OUT_DIR, "gothic_demon.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

MAT_OBSIDIAN = make_pbr("Demon_Obsidian_Plate", (0.045, 0.04, 0.055), 0.32, 0.55,
                       make_image("ObsidianPlate", (0.05, 0.045, 0.06), 0.03, 0.0, 11))
MAT_BRONZE = make_pbr("Demon_Bronze_Trim", (0.42, 0.26, 0.10), 0.34, 0.85,
                      make_image("BronzeTrim", (0.42, 0.26, 0.10), 0.04, 0.02, 12))
MAT_CAPE = make_pbr("Demon_Tattered_Cape", (0.075, 0.03, 0.045), 0.82, 0.0,
                    make_image("TatteredCape", (0.08, 0.032, 0.048), 0.04, 0.015, 13))
MAT_FLESH = make_pbr("Demon_Ashen_Hide", (0.20, 0.16, 0.15), 0.66, 0.0,
                     make_image("AshenHide", (0.20, 0.16, 0.15), 0.03, 0.0, 14))
MAT_VISOR = make_pbr("Demon_Amber_Visor", (0.85, 0.30, 0.06), 0.15, 0.1, emission=(1.0, 0.32, 0.05), emission_strength=4.0)
MAT_BONE = make_pbr("Demon_Bone_Steel", (0.68, 0.62, 0.52), 0.40, 0.25,
                    make_image("BoneSteel", (0.68, 0.62, 0.52), 0.04, 0.02, 15))
MAT_IRON = make_pbr("Demon_Black_Iron", (0.06, 0.06, 0.07), 0.38, 0.80,
                    make_image("BlackIron", (0.06, 0.06, 0.07), 0.02, 0.01, 16))

BONES = {
    "Root": ((0.0, 0.0, 0.0), (0.0, 0.0, 0.12), None, False),
    "Pelvis": ((0.0, 0.0, 1.10), (0.0, 0.0, 1.20), "Root", True),
    "Spine": ((0.0, 0.0, 1.20), (0.0, 0.0, 1.38), "Pelvis", True),
    "Chest": ((0.0, 0.0, 1.38), (0.0, 0.0, 1.62), "Spine", True),
    "Neck": ((0.0, 0.0, 1.62), (0.0, 0.0, 1.72), "Chest", True),
    "Head": ((0.0, 0.0, 1.72), (0.0, 0.0, 2.02), "Neck", True),
}
for side in ("L", "R"):
    s = 1.0 if side == "L" else -1.0
    BONES.update({
        "Shoulder." + side: ((s * 0.22, 0.0, 1.58), (s * 0.40, 0.0, 1.60), "Chest", True),
        "UpperArm." + side: ((s * 0.40, 0.0, 1.60), (s * 0.44, 0.0, 1.32), "Shoulder." + side, True),
        "Forearm." + side: ((s * 0.44, 0.0, 1.32), (s * 0.47, 0.0, 1.06), "UpperArm." + side, True),
        "Hand." + side: ((s * 0.47, 0.0, 1.06), (s * 0.48, 0.0, 0.96), "Forearm." + side, True),
        "Thigh." + side: ((s * 0.15, 0.0, 1.08), (s * 0.16, 0.0, 0.60), "Pelvis", True),
        "Shin." + side: ((s * 0.16, 0.0, 0.60), (s * 0.17, 0.0, 0.16), "Thigh." + side, True),
        "Foot." + side: ((s * 0.17, 0.0, 0.16), (s * 0.17, 0.14, 0.08), "Shin." + side, True),
        "Toe." + side: ((s * 0.17, 0.14, 0.08), (s * 0.17, 0.28, 0.06), "Foot." + side, True),
    })
CAPE = {"L": "Cape.L", "M": "Cape.Back", "R": "Cape.R"}
for part in ("L", "M", "R"):
    off = {"L": -0.20, "M": 0.0, "R": 0.20}[part]
    BONES[CAPE[part]] = ((off, -0.14, 1.55), (off, -0.26, 1.10), "Chest", True)
    BONES[CAPE[part] + ".001"] = ((off, -0.26, 1.10), (off, -0.34, 0.55), CAPE[part], True)
BONES["WeaponSocket.R"] = ((0.49, 0.0, 1.00), (0.55, 0.08, 0.92), "Hand.R", False)
BONES["WeaponSocket.L"] = ((-0.49, 0.0, 1.00), (-0.55, 0.08, 0.92), "Hand.L", False)

arm_obj = make_armature("DemonRig", BONES)
skinned = []

# ---------------------------------------------------------------- body
bind(uv_sphere("Skull", (0.0, 0.02, 1.86), (0.135, 0.155, 0.155), MAT_FLESH, 20, 14), arm_obj, "Head", skinned)
bind(uv_sphere("Jaw", (0.0, 0.09, 1.76), (0.10, 0.10, 0.075), MAT_FLESH, 16, 10), arm_obj, "Head", skinned)
bind(uv_sphere("Visor.L", (0.055, 0.145, 1.875), (0.030, 0.012, 0.016), MAT_VISOR, 12, 8), arm_obj, "Head", skinned)
bind(uv_sphere("Visor.R", (-0.055, 0.145, 1.875), (0.030, 0.012, 0.016), MAT_VISOR, 12, 8), arm_obj, "Head", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(cone("Horn_%s_0" % side, (s * 0.10, 0.0, 2.00), 0.045, 0.028, 0.22, MAT_BONE, 8, rot=(0, s * 0.5, 0)), arm_obj, "Head", skinned)
    bind(cone("Horn_%s_1" % side, (s * 0.155, -0.02, 2.16), 0.028, 0.004, 0.22, MAT_BONE, 8, rot=(0, s * 0.9, 0)), arm_obj, "Head", skinned)
    bind(cone("Pauldron_%s" % side, (s * 0.40, 0.0, 1.66), 0.20, 0.06, 0.20, MAT_OBSIDIAN, 10), arm_obj, "Shoulder." + side, skinned)
    bind(cone("PauldronSpike_%s" % side, (s * 0.47, 0.0, 1.82), 0.06, 0.0, 0.30, MAT_BRONZE, 8, rot=(0, s * 0.35, 0)), arm_obj, "Shoulder." + side, skinned)
    bind(cone("UpperArm_%s" % side, (s * 0.42, 0.0, 1.46), 0.075, 0.06, 0.30, MAT_OBSIDIAN, 12), arm_obj, "UpperArm." + side, skinned)
    bind(cone("Forearm_%s" % side, (s * 0.455, 0.0, 1.19), 0.062, 0.05, 0.28, MAT_OBSIDIAN, 12), arm_obj, "Forearm." + side, skinned)
    bind(uv_sphere("Claw_%s" % side, (s * 0.475, 0.01, 1.01), (0.05, 0.055, 0.07), MAT_FLESH, 14, 10), arm_obj, "Hand." + side, skinned)
    bind(cone("Thigh_%s" % side, (s * 0.155, 0.0, 0.84), 0.115, 0.085, 0.48, MAT_OBSIDIAN, 14), arm_obj, "Thigh." + side, skinned)
    bind(cone("Shin_%s" % side, (s * 0.165, 0.0, 0.38), 0.085, 0.06, 0.44, MAT_OBSIDIAN, 14), arm_obj, "Shin." + side, skinned)
    bind(box("Sabaton_%s" % side, (s * 0.17, 0.08, 0.08), (0.11, 0.20, 0.08), MAT_IRON, 0.02), arm_obj, "Foot." + side, skinned)
    bind(box("SabatonToe_%s" % side, (s * 0.17, 0.24, 0.06), (0.10, 0.06, 0.05), MAT_IRON, 0.012), arm_obj, "Toe." + side, skinned)

torso = uv_sphere("Torso_Armored", (0.0, 0.0, 1.45), (0.26, 0.16, 0.34), MAT_OBSIDIAN, 24, 16)
bind_blend(torso, arm_obj, [("Pelvis", 1.14, 0.14), ("Spine", 1.29, 0.12), ("Chest", 1.50, 0.16)], skinned)
bind(uv_sphere("ChestPlate", (0.0, 0.10, 1.50), (0.22, 0.09, 0.24), MAT_BRONZE, 20, 14), arm_obj, "Chest", skinned)
bind(cyl("CollarRing", (0.0, 0.0, 1.64), 0.16, 0.09, MAT_BRONZE, 16, 0.02), arm_obj, "Chest", skinned)
bind(box("Belt", (0.0, 0.04, 1.13), (0.26, 0.16, 0.05), MAT_IRON, 0.015), arm_obj, "Pelvis", skinned)
bind(uv_sphere("BuckleSkull", (0.0, 0.16, 1.13), (0.05, 0.03, 0.05), MAT_BONE, 12, 8), arm_obj, "Pelvis", skinned)

# tattered cape
for part in ("L", "M", "R"):
    off = {"L": -0.20, "M": 0.0, "R": 0.20}[part]
    bind(box("Cape%s_1" % part, (off, -0.22, 1.32), (0.13, 0.035, 0.24), MAT_CAPE, 0.012, rot=(math.radians(-10), 0, 0)), arm_obj, CAPE[part], skinned)
    bind(box("Cape%s_2" % part, (off, -0.30, 0.90), (0.11, 0.035, 0.26), MAT_CAPE, 0.012, rot=(math.radians(-7), 0, 0)), arm_obj, CAPE[part] + ".001", skinned)
for i in range(5):
    bind(cone("CapeSpike%d" % i, (-0.24 + i * 0.12, -0.34, 0.60), 0.05, 0.0, 0.22, MAT_BRONZE, 6), arm_obj, CAPE["M"] + ".001", skinned)

# scythe
bind(cyl("ScytheShaft", (0.53, 0.10, 1.10), 0.025, 1.6, MAT_BONE, 10, 0.01), arm_obj, "WeaponSocket.R", skinned)
bind(cone("ScytheBlade", (0.53, 0.30, 1.85), 0.10, 0.0, 0.85, MAT_BONE, 6, rot=(math.radians(115), 0, 0)), arm_obj, "WeaponSocket.R", skinned)
bind(cone("ScytheSpike", (0.53, -0.10, 0.34), 0.05, 0.0, 0.22, MAT_BRONZE, 6, rot=(math.pi, 0, 0)), arm_obj, "WeaponSocket.R", skinned)
bind(uv_sphere("ScytheSkull", (0.53, 0.10, 1.62), (0.06, 0.06, 0.06), MAT_BONE, 12, 8), arm_obj, "WeaponSocket.R", skinned)

# ---------------------------------------------------------------- merge
def group_key(o):
    name = o.data.materials[0].name if o.data.materials and o.data.materials[0] else ""
    for token, key in (("Obsidian", "Armor"), ("Bronze", "Trim"), ("Cape", "Cape"),
                       ("Hide", "Body"), ("Visor", "Visor"), ("Bone", "Weapon"), ("Iron", "Iron")):
        if token in name:
            return key
    return "Misc"

skinned = merge_skinned(skinned, group_key, "Demon")
assert_weights(skinned, arm_obj)

# ---------------------------------------------------------------- animations
CAPE_ORDER = {"L": 0.0, "M": 1.2, "R": 2.4}


def poser_demon(arm, t, frame, action):
    tau = math.tau
    pelvis = arm.pose.bones["Pelvis"]
    chest = arm.pose.bones["Chest"]
    if action == "Idle":
        bob = math.sin(t * tau) * 0.015
        lean = 0.05 + math.sin(t * tau) * 0.02
    elif action == "Walk":
        bob = math.sin(t * tau * 2.0) * 0.03
        lean = 0.06
    elif action == "Run":
        bob = math.sin(t * tau * 2.0) * 0.05
        lean = 0.20
    elif action == "Attack":
        strike = max(0.0, math.sin((t - 0.35) * math.pi / 0.65)) if t > 0.35 else 0.0
        bob = -0.04 + strike * 0.06
        lean = -0.25 + strike * 0.55
    elif action == "HitReact":
        bob = -0.05
        lean = -0.30 * math.sin(t * math.pi)
    elif action == "Death":
        bob = -0.85 * min(1.0, t * 1.5)
        lean = 1.15 * min(1.0, t * 1.5)
    else:
        bob = 0.0
        lean = 0.0
    pelvis.location = (0.0, 0.0, bob)
    pelvis.keyframe_insert(data_path="location", frame=frame)
    pelvis.rotation_euler.x = lean * 0.5
    pelvis.keyframe_insert(data_path="rotation_euler", frame=frame)
    for side, s in (("L", 1), ("R", -1)):
        thigh = arm.pose.bones["Thigh." + side]
        shin = arm.pose.bones["Shin." + side]
        up = arm.pose.bones["UpperArm." + side]
        fore = arm.pose.bones["Forearm." + side]
        if action in ("Walk", "Run"):
            phase = t * tau + (0.0 if s > 0 else math.pi)
            amp = 0.55 if action == "Walk" else 0.95
            thigh.rotation_euler.x = math.sin(phase) * amp
            shin.rotation_euler.x = max(0.0, -math.sin(phase)) * (amp * 1.35)
            up.rotation_euler.x = -math.sin(phase) * amp * 0.7
        elif action == "Attack":
            wind = min(1.0, t / 0.35)
            strike = max(0.0, math.sin((t - 0.35) * math.pi / 0.65)) if t > 0.35 else 0.0
            thigh.rotation_euler.x = -0.25 * wind
            shin.rotation_euler.x = 0.35 * wind
            if s > 0:
                up.rotation_euler.z = 1.4 * wind - strike * 2.6
                up.rotation_euler.x = -0.8 * wind - strike * 0.9
                fore.rotation_euler.x = -0.5 * wind - strike * 0.4
            else:
                up.rotation_euler.x = -0.3 * wind
        elif action == "HitReact":
            up.rotation_euler.x = 0.45
            thigh.rotation_euler.x = 0.22
            shin.rotation_euler.x = 0.35
        elif action == "Death":
            k = min(1.0, t * 1.5)
            thigh.rotation_euler.x = -1.15 * k
            shin.rotation_euler.x = 2.0 * k
            up.rotation_euler.x = 0.8 * k
            fore.rotation_euler.x = -0.5 * k
        for pb in (thigh, shin, up, fore):
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    for part in ("L", "M", "R"):
        cape = arm.pose.bones[CAPE[part]]
        cape.rotation_euler.x = math.sin(t * tau + CAPE_ORDER[part]) * 0.10 + (0.25 if action == "Run" else 0.0)
        cape.keyframe_insert(data_path="rotation_euler", frame=frame)
    chest.rotation_euler.x = lean
    chest.rotation_euler.y = 0.35 * math.sin(t * math.pi) if action == "Attack" else 0.0
    chest.keyframe_insert(data_path="rotation_euler", frame=frame)


SPECS = [("Idle", 48), ("Walk", 32), ("Run", 22), ("Attack", 28), ("HitReact", 14), ("Death", 30)]
key_actions(arm_obj, [(n, f, lambda a, t, i, n=n: poser_demon(a, t, i, n)) for n, f in SPECS])
scene.frame_start = 0
scene.frame_end = 48

bpy.ops.wm.save_as_mainfile(filepath=BLEND)
export_glb(GLB, OUT_DIR)
print("DEMON_DONE")
