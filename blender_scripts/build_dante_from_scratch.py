"""Stage 3a: build, rig, weight and animate Dante from scratch.

blender.exe --background --python blender_scripts/build_dante_from_scratch.py
Output: assets/models/characters/dante_hunter.glb (13 NLA clips, 33 bones).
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
BLEND = os.path.join(OUT_DIR, "dante_hunter.blend")
GLB = os.path.join(OUT_DIR, "dante_hunter.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------------------------------------------------------- materials
MAT_LEATHER = make_pbr("Dante_Crimson_Leather", (0.30, 0.02, 0.035), 0.46, 0.05,
                       make_image("CrimsonWornLeather", (0.28, 0.018, 0.028), 0.05, 0.012, 1))
MAT_CLOTH = make_pbr("Dante_Dark_Tactical_Cloth", (0.045, 0.05, 0.065), 0.78, 0.0,
                     make_image("CharcoalWeave", (0.045, 0.05, 0.06), 0.035, 0.02, 2))
MAT_SKIN = make_pbr("Dante_Realistic_Skin", (0.66, 0.50, 0.42), 0.52, 0.0,
                    make_image("WarmPaleSkin", (0.66, 0.50, 0.42), 0.025, 0.0, 3))
MAT_HAIR = make_pbr("Dante_Silver_White_Hair", (0.78, 0.80, 0.86), 0.42, 0.05,
                    make_image("SilverStrands", (0.78, 0.80, 0.86), 0.06, 0.05, 4))
MAT_STEEL = make_pbr("Dante_Brushed_Steel", (0.55, 0.58, 0.63), 0.28, 0.92,
                     make_image("BrushedSteel", (0.55, 0.58, 0.63), 0.04, 0.02, 5))
MAT_IVORY = make_pbr("Dante_Ivory_Gunmetal", (0.72, 0.70, 0.64), 0.24, 0.88,
                     make_image("IvoryMetal", (0.72, 0.70, 0.64), 0.03, 0.01, 6))
MAT_EBONY = make_pbr("Dante_Ebony_Gunmetal", (0.035, 0.038, 0.045), 0.30, 0.86,
                     make_image("EbonyMetal", (0.035, 0.038, 0.045), 0.02, 0.01, 7))
MAT_EYE = make_pbr("Dante_Eye_Iris", (0.10, 0.16, 0.24), 0.25, 0.1, emission=(0.05, 0.10, 0.16), emission_strength=0.4)
MAT_PUPIL = make_pbr("Dante_Pupil", (0.005, 0.005, 0.008), 0.18, 0.0)
MAT_RUBY = make_pbr("Dante_Ruby_Gem", (0.55, 0.02, 0.04), 0.18, 0.2, emission=(0.9, 0.04, 0.06), emission_strength=2.0)
MAT_DARK = make_pbr("Dante_Dark_Leather", (0.035, 0.035, 0.04), 0.58, 0.1)

# ---------------------------------------------------------------- skeleton
BONES = {
    "Root": ((0.0, 0.0, 0.0), (0.0, 0.0, 0.12), None, False),
    "Pelvis": ((0.0, 0.0, 0.98), (0.0, 0.0, 1.08), "Root", True),
}
BONES.update({
    "Spine": ((0.0, 0.0, 1.08), (0.0, 0.0, 1.28), "Pelvis", True),
    "Spine1": ((0.0, 0.0, 1.28), (0.0, 0.0, 1.46), "Spine", True),
    "Chest": ((0.0, 0.0, 1.46), (0.0, 0.0, 1.60), "Spine1", True),
    "Neck": ((0.0, 0.0, 1.60), (0.0, 0.0, 1.69), "Chest", True),
    "Head": ((0.0, 0.0, 1.69), (0.0, 0.0, 1.87), "Neck", True),
})
for side in ("L", "R"):
    s = 1.0 if side == "L" else -1.0
    BONES.update({
        "Shoulder." + side: ((s * 0.20, 0.0, 1.54), (s * 0.34, 0.0, 1.55), "Chest", True),
        "UpperArm." + side: ((s * 0.34, 0.0, 1.55), (s * 0.36, 0.0, 1.27), "Shoulder." + side, True),
        "Forearm." + side: ((s * 0.36, 0.0, 1.27), (s * 0.38, 0.0, 1.00), "UpperArm." + side, True),
        "Hand." + side: ((s * 0.38, 0.0, 1.00), (s * 0.39, 0.0, 0.91), "Forearm." + side, True),
        "Thigh." + side: ((s * 0.12, 0.0, 0.96), (s * 0.13, 0.0, 0.53), "Pelvis", True),
        "Shin." + side: ((s * 0.13, 0.0, 0.53), (s * 0.14, 0.0, 0.12), "Thigh." + side, True),
        "Foot." + side: ((s * 0.14, 0.0, 0.12), (s * 0.14, 0.12, 0.06), "Shin." + side, True),
        "Toe." + side: ((s * 0.14, 0.12, 0.06), (s * 0.14, 0.24, 0.05), "Foot." + side, True),
    })
CT = {"L": "L", "M": "Back", "R": "R"}
for part in ("L", "M", "R"):
    off = {"L": -0.18, "M": 0.0, "R": 0.18}[part]
    BONES["CoatTail." + CT[part]] = ((off, -0.12, 1.12), (off, -0.22, 0.74), "Pelvis", True)
    BONES["CoatTail." + CT[part] + ".001"] = ((off, -0.22, 0.74), (off, -0.30, 0.38), "CoatTail." + CT[part], True)
BONES["WeaponSocket.R"] = ((0.39, 0.0, 0.95), (0.39, 0.06, 0.88), "Hand.R", False)
BONES["PistolSocket.R"] = ((0.39, 0.0, 0.95), (0.39, 0.10, 0.95), "Hand.R", False)
BONES["PistolSocket.L"] = ((-0.39, 0.0, 0.95), (-0.39, 0.10, 0.95), "Hand.L", False)

arm_obj = make_armature("DanteRig", BONES)
skinned = []

# ---------------------------------------------------------------- body
head = uv_sphere("Head_Cranium", (0.0, 0.0, 1.735), (0.115, 0.13, 0.135), MAT_SKIN, 22, 16)
jaw = uv_sphere("Head_Jaw", (0.0, 0.035, 1.665), (0.095, 0.095, 0.075), MAT_SKIN, 18, 12)
bind(head, arm_obj, "Head", skinned)
bind(jaw, arm_obj, "Head", skinned)
brow = box("Brow_Ridge", (0.0, 0.105, 1.775), (0.10, 0.025, 0.018), MAT_SKIN, 0.008)
nose = cone("Nose_Bridge", (0.0, 0.128, 1.74), 0.028, 0.014, 0.10, MAT_SKIN, 12, rot=(math.radians(75), 0, 0))
bind(brow, arm_obj, "Head", skinned)
bind(nose, arm_obj, "Head", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(uv_sphere("Cheek." + side, (s * 0.062, 0.095, 1.72), (0.035, 0.035, 0.038), MAT_SKIN, 14, 10), arm_obj, "Head", skinned)
    bind(uv_sphere("Ear." + side, (s * 0.118, 0.0, 1.735), (0.022, 0.038, 0.055), MAT_SKIN, 14, 10), arm_obj, "Head", skinned)
    bind(uv_sphere("Eyeball." + side, (s * 0.047, 0.108, 1.76), (0.032, 0.016, 0.030), MAT_EYE, 16, 12), arm_obj, "Head", skinned)
    bind(uv_sphere("Pupil." + side, (s * 0.047, 0.122, 1.76), (0.012, 0.006, 0.014), MAT_PUPIL, 12, 8), arm_obj, "Head", skinned)

bind(uv_sphere("Neck", (0.0, 0.0, 1.635), (0.055, 0.06, 0.075), MAT_SKIN, 16, 12), arm_obj, "Neck", skinned)
torso = uv_sphere("Torso_HighDensity", (0.0, 0.0, 1.42), (0.205, 0.125, 0.30), MAT_CLOTH, 26, 18)
bind_blend(torso, arm_obj, [("Pelvis", 1.02, 0.13), ("Spine", 1.19, 0.12), ("Spine1", 1.36, 0.12), ("Chest", 1.51, 0.14)], skinned)
bind(uv_sphere("Combat_Vest", (0.0, 0.035, 1.45), (0.19, 0.115, 0.24), MAT_CLOTH, 24, 16), arm_obj, "Chest", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(box("Harness_Strap." + side, (s * 0.075, 0.115, 1.43), (0.035, 0.018, 0.25), MAT_DARK, 0.008, rot=(0.0, 0.0, s * 0.22)), arm_obj, "Chest", skinned)
    bind(uv_sphere("Harness_Ring." + side, (s * 0.09, 0.128, 1.34), (0.018, 0.008, 0.018), MAT_STEEL, 12, 8), arm_obj, "Chest", skinned)
    bind(uv_sphere("Shoulder." + side, (s * 0.24, 0.0, 1.53), (0.115, 0.125, 0.115), MAT_LEATHER, 18, 12), arm_obj, "Shoulder." + side, skinned)
    bind(cone("UpperArm." + side, (s * 0.35, 0.0, 1.41), 0.072, 0.058, 0.28, MAT_LEATHER, 16), arm_obj, "UpperArm." + side, skinned)
    bind(cone("Forearm." + side, (s * 0.37, 0.0, 1.13), 0.058, 0.045, 0.27, MAT_LEATHER, 16), arm_obj, "Forearm." + side, skinned)
    bind(uv_sphere("Hand." + side, (s * 0.385, 0.0, 0.955), (0.048, 0.055, 0.065), MAT_SKIN, 16, 12), arm_obj, "Hand." + side, skinned)
    bind(box("Sleeve_Cuff." + side, (s * 0.375, 0.0, 1.015), (0.065, 0.065, 0.035), MAT_LEATHER, 0.01), arm_obj, "Forearm." + side, skinned)
    bind(box("Fingerless_Glove." + side, (s * 0.385, 0.025, 0.935), (0.052, 0.06, 0.045), MAT_DARK, 0.008), arm_obj, "Hand." + side, skinned)
    bind(cone("Thigh." + side, (s * 0.125, 0.0, 0.75), 0.100, 0.072, 0.44, MAT_CLOTH, 18), arm_obj, "Thigh." + side, skinned)
    bind(cone("Shin." + side, (s * 0.135, 0.0, 0.32), 0.072, 0.052, 0.42, MAT_CLOTH, 18), arm_obj, "Shin." + side, skinned)
    bind(box("Combat_Boot." + side, (s * 0.14, 0.07, 0.07), (0.105, 0.19, 0.075), MAT_DARK, 0.018), arm_obj, "Foot." + side, skinned)
    bind(box("Boot_Sole." + side, (s * 0.14, 0.07, 0.018), (0.115, 0.20, 0.018), MAT_DARK, 0.006), arm_obj, "Foot." + side, skinned)
    bind(box("Boot_Toe." + side, (s * 0.14, 0.20, 0.055), (0.10, 0.055, 0.045), MAT_DARK, 0.01), arm_obj, "Toe." + side, skinned)
    bind(box("Boot_Heel." + side, (s * 0.14, -0.045, 0.03), (0.10, 0.045, 0.035), MAT_DARK, 0.006), arm_obj, "Foot." + side, skinned)

# hair
for i in range(22):
    a = (i / 22.0) * math.pi * 2.0
    bind(cone("Silver_Lock_%02d" % i, (math.cos(a) * 0.10, math.sin(a) * 0.10 + 0.02, 1.785 + 0.05 * math.sin(a * 3.0)),
              0.018, 0.004, 0.22, MAT_HAIR, 10, rot=(math.radians(20 + i % 5 * 6), 0.0, math.radians(i * 17))), arm_obj, "Head", skinned)
for i in range(7):
    bind(cone("Front_Bang_%02d" % i, (-0.075 + i * 0.025, 0.115, 1.80 - abs(i - 3) * 0.008), 0.020, 0.003, 0.19, MAT_HAIR, 10,
              rot=(math.radians(68), 0.0, math.radians(-12 + i * 4))), arm_obj, "Head", skinned)

# trench coat
coat_body = uv_sphere("Trench_Coat_Body", (0.0, -0.015, 1.30), (0.225, 0.145, 0.35), MAT_LEATHER, 26, 18)
bind_blend(coat_body, arm_obj, [("Pelvis", 1.06, 0.15), ("Spine", 1.23, 0.14), ("Spine1", 1.40, 0.13), ("Chest", 1.56, 0.16)], skinned)
bind(box("High_Collar", (0.0, -0.055, 1.645), (0.145, 0.09, 0.10), MAT_LEATHER, 0.02), arm_obj, "Neck", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(box("Lapel." + side, (s * 0.09, 0.105, 1.52), (0.075, 0.02, 0.20), MAT_LEATHER, 0.012, rot=(0.0, 0.0, s * -0.25)), arm_obj, "Chest", skinned)
bind(box("Waist_Belt", (0.0, 0.03, 1.10), (0.235, 0.145, 0.035), MAT_DARK, 0.012), arm_obj, "Pelvis", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(box("Silver_Buckle." + side, (s * 0.11, 0.125, 1.10), (0.028, 0.012, 0.028), MAT_STEEL, 0.006), arm_obj, "Pelvis", skinned)
for part in ("L", "M", "R"):
    off = {"L": -0.18, "M": 0.0, "R": 0.18}[part]
    bind(box("CoatTail%s_1" % part, (off, -0.19, 0.92), (0.105, 0.035, 0.22), MAT_LEATHER, 0.012, rot=(math.radians(-12), 0, 0)), arm_obj, "CoatTail." + CT[part], skinned)
    bind(box("CoatTail%s_2" % part, (off, -0.27, 0.56), (0.105, 0.035, 0.24), MAT_LEATHER, 0.012, rot=(math.radians(-8), 0, 0)), arm_obj, "CoatTail." + CT[part] + ".001", skinned)
for side, s in (("L", 1), ("R", -1)):
    bind(box("Side_Vent." + side, (s * 0.205, -0.05, 0.75), (0.03, 0.10, 0.34), MAT_LEATHER, 0.01), arm_obj, "Pelvis", skinned)

# weapons
for o in (box("RebellionSword_Blade", (0.39, 0.16, 1.20), (0.035, 0.62, 0.018), MAT_STEEL, 0.006, rot=(math.radians(6), 0, 0)),
          box("RebellionSword_Guard", (0.39, 0.16, 0.94), (0.19, 0.022, 0.035), MAT_STEEL, 0.008),
          uv_sphere("RebellionSword_Skull", (0.39, 0.16, 0.95), (0.035, 0.032, 0.035), MAT_STEEL, 14, 10),
          cone("RebellionSword_Grip", (0.39, 0.16, 0.88), 0.022, 0.020, 0.14, MAT_DARK, 12),
          cone("RebellionSword_Pommel", (0.39, 0.16, 0.80), 0.032, 0.0, 0.07, MAT_STEEL, 12)):
    bind(o, arm_obj, "WeaponSocket.R", skinned)
for label, socket, mat in (("PistolRight", "PistolSocket.R", MAT_IVORY), ("PistolLeft", "PistolSocket.L", MAT_EBONY)):
    sgn = 1.0 if "Right" in label else -1.0
    for o in (box(label + "_Frame", (sgn * 0.39, 0.12, 0.95), (0.035, 0.13, 0.045), mat, 0.008),
              box(label + "_Barrel", (sgn * 0.39, 0.20, 0.955), (0.018, 0.10, 0.020), mat, 0.004),
              box(label + "_Grip", (sgn * 0.39, 0.07, 0.91), (0.022, 0.045, 0.035), MAT_DARK, 0.006, rot=(math.radians(-18), 0, 0)),
              uv_sphere(label + "_Gem", (sgn * 0.39, 0.12, 0.97), (0.014, 0.014, 0.014), MAT_RUBY, 12, 8)):
        bind(o, arm_obj, socket, skinned)

# ---------------------------------------------------------------- merge + weights
def group_key(o):
    name = o.data.materials[0].name if o.data.materials and o.data.materials[0] else ""
    for token, key in (("Leather", "Coat"), ("Cloth", "Cloth"), ("Skin", "Skin"), ("Hair", "Hair"),
                       ("Steel", "Steel"), ("Ivory", "PistolR"), ("Ebony", "PistolL"),
                       ("Eye", "Face"), ("Pupil", "Face"), ("Ruby", "Gems")):
        if token in name:
            return key
    return "Gear"

skinned = merge_skinned(skinned, group_key, "Dante")
assert_weights(skinned, arm_obj)

# ---------------------------------------------------------------- animations
CT_ORDER = {"L": 0.0, "M": 1.0, "R": 2.0}


def poser_dante(arm, t, frame, action):
    tau = math.tau
    if action == "Idle":
        bob = math.sin(t * tau) * 0.012
        sway = math.sin(t * tau * 0.5) * 0.03
    elif action == "Walk":
        bob = math.sin(t * tau * 2.0) * 0.025
        sway = math.sin(t * tau) * 0.06
    elif action == "Run":
        bob = math.sin(t * tau * 2.0) * 0.045
        sway = math.sin(t * tau) * 0.12
    elif action in ("Jump", "AirHike"):
        bob = math.sin(t * math.pi) * 0.16
        sway = 0.0
    elif action == "Fall":
        bob = -0.04
        sway = math.sin(t * tau) * 0.05
    elif action == "Dash":
        bob = -0.08
        sway = math.sin(t * math.pi) * 0.18
    elif action in ("Slash_1", "Slash_2", "Slash_3", "Aerial_Slash"):
        bob = math.sin(t * math.pi) * 0.035
        sway = math.sin(t * math.pi) * 0.55
    elif action == "Pistol_Fire":
        bob = 0.0
        sway = math.sin(t * tau) * 0.035
    elif action == "HitReact":
        bob = -0.05
        sway = math.sin(t * math.pi) * -0.16
    else:
        bob = 0.0
        sway = 0.0
    pelvis = arm.pose.bones["Pelvis"]
    pelvis.location = (0.0, 0.0, bob)
    pelvis.keyframe_insert(data_path="location", frame=frame)
    for side, s in (("L", 1), ("R", -1)):
        thigh = arm.pose.bones["Thigh." + side]
        shin = arm.pose.bones["Shin." + side]
        up_arm = arm.pose.bones["UpperArm." + side]
        fore = arm.pose.bones["Forearm." + side]
        if action in ("Walk", "Run"):
            phase = t * tau + (0.0 if s > 0 else math.pi)
            thigh.rotation_euler.x = math.sin(phase) * (0.628 if action == "Walk" else 1.012)
            shin.rotation_euler.x = max(0.0, -math.sin(phase)) * (0.838 if action == "Walk" else 1.361)
            up_arm.rotation_euler.x = -math.sin(phase) * (0.55 if action == "Walk" else 0.85)
            fore.rotation_euler.x = -0.25
        elif action in ("Jump", "AirHike", "Fall"):
            thigh.rotation_euler.x = -0.30 if action != "Fall" else 0.18
            shin.rotation_euler.x = 0.55 if action != "Fall" else 0.22
            up_arm.rotation_euler.x = -0.55
            fore.rotation_euler.x = -0.35
        elif action in ("Slash_1", "Slash_2", "Slash_3", "Aerial_Slash"):
            thigh.rotation_euler.x = -0.12
            shin.rotation_euler.x = 0.22
            up_arm.rotation_euler.z = sway * (1.0 if s > 0 else -0.6)
            up_arm.rotation_euler.x = -0.35
            fore.rotation_euler.x = -0.15
        elif action == "Dash":
            thigh.rotation_euler.x = -0.45
            shin.rotation_euler.x = 0.40
            up_arm.rotation_euler.x = -0.70
            fore.rotation_euler.x = -0.45
        elif action == "Pistol_Fire":
            thigh.rotation_euler.x = 0.0
            shin.rotation_euler.x = 0.0
            if s > 0:
                up_arm.rotation_euler.x = -1.25
                fore.rotation_euler.x = -0.05
        elif action == "HitReact":
            up_arm.rotation_euler.x = 0.35
            fore.rotation_euler.x = -0.8
            thigh.rotation_euler.x = 0.18
            shin.rotation_euler.x = 0.25
        for pb in (thigh, shin, up_arm, fore):
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    for part in ("L", "M", "R"):
        tail = arm.pose.bones["CoatTail." + CT[part]]
        tail.rotation_euler.x = math.sin(t * tau + CT_ORDER[part]) * 0.12 + (0.18 if action in ("Run", "Dash") else 0.0)
        tail.keyframe_insert(data_path="rotation_euler", frame=frame)
    chest = arm.pose.bones["Chest"]
    if action in ("Slash_1", "Slash_2", "Slash_3", "Aerial_Slash"):
        chest.rotation_euler.y = sway * 0.85
        chest.rotation_euler.x = -0.14
    elif action == "Run":
        chest.rotation_euler.y = 0.0
        chest.rotation_euler.x = math.radians(16.0)
    elif action == "HitReact":
        chest.rotation_euler.y = 0.0
        chest.rotation_euler.x = 0.30
    else:
        chest.rotation_euler.y = 0.0
        chest.rotation_euler.x = math.sin(t * tau) * 0.025
    chest.keyframe_insert(data_path="rotation_euler", frame=frame)


SPECS = [("Idle", 60), ("Walk", 32), ("Run", 22), ("Jump", 18), ("AirHike", 18), ("Fall", 20),
         ("Dash", 16), ("Slash_1", 20), ("Slash_2", 20), ("Slash_3", 26), ("Aerial_Slash", 20),
         ("Pistol_Fire", 16), ("HitReact", 16)]
key_actions(arm_obj, [(n, f, lambda a, t, i, n=n: poser_dante(a, t, i, n)) for n, f in SPECS])
scene.frame_start = 0
scene.frame_end = 60

bpy.ops.wm.save_as_mainfile(filepath=BLEND)
export_glb(GLB, OUT_DIR)
print("DANTE_DONE")
