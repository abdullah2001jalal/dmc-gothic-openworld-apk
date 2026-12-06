"""Builds the Empusa and Proto Angelo demon variants (rigged + animated).

blender.exe --background --python blender_scripts/build_demon_variants.py
Outputs: assets/models/characters/demon_empusa.glb, demon_proto_angelo.glb
Same 30-bone humanoid rig contract as the Hell Caina so the Godot AI/animations
retarget directly.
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
bpy.ops.wm.read_factory_settings(use_empty=True)


def make_bones(hs):
    def V(x, y, z):
        return (x * hs, y * hs, z * hs)
    B = {
        "Root": (V(0, 0, 0), V(0, 0, 0.12), None, False),
        "Pelvis": (V(0, 0, 1.10), V(0, 0, 1.20), "Root", True),
        "Spine": (V(0, 0, 1.20), V(0, 0, 1.38), "Pelvis", True),
        "Chest": (V(0, 0, 1.38), V(0, 0, 1.62), "Spine", True),
        "Neck": (V(0, 0, 1.62), V(0, 0, 1.72), "Chest", True),
        "Head": (V(0, 0, 1.72), V(0, 0, 2.02), "Neck", True),
    }
    for side in ("L", "R"):
        s = 1.0 if side == "L" else -1.0
        B.update({
            "Shoulder." + side: (V(s * 0.22, 0, 1.58), V(s * 0.40, 0, 1.60), "Chest", True),
            "UpperArm." + side: (V(s * 0.40, 0, 1.60), V(s * 0.44, 0, 1.32), "Shoulder." + side, True),
            "Forearm." + side: (V(s * 0.44, 0, 1.32), V(s * 0.47, 0, 1.06), "UpperArm." + side, True),
            "Hand." + side: (V(s * 0.47, 0, 1.06), V(s * 0.48, 0, 0.96), "Forearm." + side, True),
            "Thigh." + side: (V(s * 0.15, 0, 1.08), V(s * 0.16, 0, 0.60), "Pelvis", True),
            "Shin." + side: (V(s * 0.16, 0, 0.60), V(s * 0.17, 0, 0.16), "Thigh." + side, True),
            "Foot." + side: (V(s * 0.17, 0, 0.16), V(s * 0.17, 0.14, 0.08), "Shin." + side, True),
            "Toe." + side: (V(s * 0.17, 0.14, 0.08), V(s * 0.17, 0.28, 0.06), "Foot." + side, True),
        })
    for part in ("L", "M", "R"):
        off = {"L": -0.20, "M": 0.0, "R": 0.20}[part]
        nm = {"L": "Cape.L", "M": "Cape.Back", "R": "Cape.R"}[part]
        B[nm] = (V(off, -0.14, 1.55), V(off, -0.26, 1.10), "Chest", True)
        B[nm + ".001"] = (V(off, -0.26, 1.10), V(off, -0.34, 0.55), nm, True)
    B["WeaponSocket.R"] = (V(0.49, 0, 1.00), V(0.55, 0.08, 0.92), "Hand.R", False)
    B["WeaponSocket.L"] = (V(-0.49, 0, 1.00), V(-0.55, 0.08, 0.92), "Hand.L", False)
    return B


CAPE = {"L": "Cape.L", "M": "Cape.Back", "R": "Cape.R"}
CAPE_ORDER = {"L": 0.0, "M": 1.2, "R": 2.4}


def poser_demon(arm, t, frame, action):
    tau = math.tau
    pelvis = arm.pose.bones["Pelvis"]
    chest = arm.pose.bones["Chest"]
    if action == "Idle":
        bob, lean = math.sin(t * tau) * 0.015, 0.05 + math.sin(t * tau) * 0.02
    elif action == "Walk":
        bob, lean = math.sin(t * tau * 2.0) * 0.03, 0.06
    elif action == "Run":
        bob, lean = math.sin(t * tau * 2.0) * 0.05, 0.20
    elif action == "Attack":
        strike = max(0.0, math.sin((t - 0.35) * math.pi / 0.65)) if t > 0.35 else 0.0
        bob, lean = -0.04 + strike * 0.06, -0.25 + strike * 0.55
    elif action == "HitReact":
        bob, lean = -0.05, -0.30 * math.sin(t * math.pi)
    elif action == "Death":
        k = min(1.0, t * 1.5)
        bob, lean = -0.85 * k, 1.15 * k
    else:
        bob, lean = 0.0, 0.0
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


def build(name, hs, mats, body_fn):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    arm_obj = make_armature("DemonRig", make_bones(hs))
    skinned = []
    body_fn(hs, mats, skinned, arm_obj)
    skinned = merge_skinned(skinned, lambda o: (o.data.materials[0].name.replace("Empusa_", "").replace("Proto_", "").split("_")[0] if o.data.materials and o.data.materials[0] else "Misc"), "Demon")
    assert_weights(skinned, arm_obj)
    key_actions(arm_obj, [(n, f, lambda a, t, i, n=n: poser_demon(a, t, i, n)) for n, f in SPECS])
    bpy.context.scene.frame_start = 0
    bpy.context.scene.frame_end = 48
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, name + ".blend"))
    export_glb(os.path.join(OUT_DIR, name + ".glb"), OUT_DIR)


# ------------------------------------------------------------------ Empusa
def empusa_body(hs, mats, skinned, arm):
    shell, carapace, glow, blade = mats
    bind(uv_sphere("Thorax", (0, -0.02, 1.42 * hs), (0.20 * hs, 0.16 * hs, 0.24 * hs), shell, 20, 14), arm, "Chest", skinned)
    bind(uv_sphere("Abdomen", (0, -0.42 * hs, 1.12 * hs), (0.28 * hs, 0.40 * hs, 0.26 * hs), shell, 20, 14), arm, "Spine", skinned)
    bind(uv_sphere("HeadShell", (0, 0.10 * hs, 1.88 * hs), (0.12 * hs, 0.13 * hs, 0.11 * hs), carapace, 16, 10), arm, "Head", skinned)
    bind(uv_sphere("Eye.L", (0.05 * hs, 0.20 * hs, 1.90 * hs), (0.025 * hs, 0.012 * hs, 0.018 * hs), glow, 10, 6), arm, "Head", skinned)
    bind(uv_sphere("Eye.R", (-0.05 * hs, 0.20 * hs, 1.90 * hs), (0.025 * hs, 0.012 * hs, 0.018 * hs), glow, 10, 6), arm, "Head", skinned)
    for s in (1, -1):
        bind(cone("Antenna_%d" % s, (s * 0.06 * hs, 0.18 * hs, 2.00 * hs), 0.012 * hs, 0.002, 0.30 * hs, carapace, 6,
                  rot=(math.radians(60), 0, s * 0.35)), arm, "Head", skinned)
        bind(cone("Mandible_%d" % s, (s * 0.05 * hs, 0.20 * hs, 1.78 * hs), 0.02 * hs, 0.0, 0.14 * hs, blade, 6,
                  rot=(math.radians(100), 0, 0)), arm, "Head", skinned)
    for side, s in (("L", 1), ("R", -1)):
        bind(cone("ArmUpper_%s" % side, (s * 0.36 * hs, 0, 1.50 * hs), 0.055 * hs, 0.04 * hs, 0.30 * hs, shell, 10), arm, "UpperArm." + side, skinned)
        bind(cone("ArmFore_%s" % side, (s * 0.44 * hs, 0.02 * hs, 1.22 * hs), 0.045 * hs, 0.03 * hs, 0.28 * hs, shell, 10), arm, "Forearm." + side, skinned)
        bind(cone("Scythe1_%s" % side, (s * 0.50 * hs, 0.10 * hs, 1.05 * hs), 0.055 * hs, 0.0, 0.55 * hs, blade, 6,
                  rot=(math.radians(70), 0, s * 0.2)), arm, "Hand." + side, skinned)
        bind(cone("Scythe2_%s" % side, (s * 0.52 * hs, -0.05 * hs, 1.00 * hs), 0.04 * hs, 0.0, 0.42 * hs, blade, 6,
                  rot=(math.radians(110), 0, s * 0.3)), arm, "Hand." + side, skinned)
        bind(cone("Thigh_%s" % side, (s * 0.16 * hs, 0, 0.82 * hs), 0.09 * hs, 0.06 * hs, 0.46 * hs, shell, 12), arm, "Thigh." + side, skinned)
        bind(cone("Shin_%s" % side, (s * 0.17 * hs, -0.03 * hs, 0.38 * hs), 0.06 * hs, 0.04 * hs, 0.44 * hs, shell, 12), arm, "Shin." + side, skinned)
        bind(cone("ClawFoot_%s" % side, (s * 0.17 * hs, 0.12 * hs, 0.06 * hs), 0.05 * hs, 0.0, 0.22 * hs, blade, 6,
                  rot=(math.radians(80), 0, 0)), arm, "Foot." + side, skinned)
        bind(uv_sphere("Wing_%s" % side, (s * 0.18 * hs, -0.25 * hs, 1.35 * hs), (0.16 * hs, 0.05 * hs, 0.22 * hs), carapace, 12, 8), arm, CAPE[side], skinned)


# ------------------------------------------------------------------ Proto Angelo
def proto_body(hs, mats, skinned, arm):
    armor, bronze, visor, steel = mats
    bind(uv_sphere("ChestCore", (0, 0, 1.50 * hs), (0.30 * hs, 0.20 * hs, 0.30 * hs), armor, 20, 14), arm, "Chest", skinned)
    bind(uv_sphere("ChestPlate", (0, 0.13 * hs, 1.52 * hs), (0.26 * hs, 0.10 * hs, 0.24 * hs), bronze, 18, 12), arm, "Chest", skinned)
    bind(uv_sphere("Helm", (0, 0.02 * hs, 1.90 * hs), (0.16 * hs, 0.17 * hs, 0.17 * hs), armor, 18, 12), arm, "Head", skinned)
    bind(box("VisorSlit", (0, 0.16 * hs, 1.90 * hs), (0.13 * hs, 0.02 * hs, 0.025 * hs), visor, 0.01), arm, "Head", skinned)
    for s in (1, -1):
        bind(cone("HelmHorn_%d" % s, (s * 0.10 * hs, 0.0, 2.04 * hs), 0.05 * hs, 0.0, 0.30 * hs, bronze, 8,
                  rot=(0, s * 0.55, 0)), arm, "Head", skinned)
        bind(uv_sphere("PauldronBig_%d" % s, (s * 0.42 * hs, 0, 1.66 * hs), (0.20 * hs, 0.18 * hs, 0.16 * hs), armor, 16, 10), arm, "Shoulder." + ("L" if s > 0 else "R"), skinned)
        bind(cone("PauldronSpike_%d" % s, (s * 0.50 * hs, 0, 1.82 * hs), 0.07 * hs, 0.0, 0.34 * hs, bronze, 8,
                  rot=(0, s * 0.4, 0)), arm, "Shoulder." + ("L" if s > 0 else "R"), skinned)
    for side, s in (("L", 1), ("R", -1)):
        bind(cone("UpperArm_%s" % side, (s * 0.43 * hs, 0, 1.44 * hs), 0.09 * hs, 0.07 * hs, 0.32 * hs, armor, 12), arm, "UpperArm." + side, skinned)
        bind(cone("Forearm_%s" % side, (s * 0.47 * hs, 0, 1.16 * hs), 0.08 * hs, 0.06 * hs, 0.30 * hs, armor, 12), arm, "Forearm." + side, skinned)
        bind(uv_sphere("Gauntlet_%s" % side, (s * 0.49 * hs, 0.01 * hs, 1.00 * hs), (0.07 * hs, 0.08 * hs, 0.09 * hs), bronze, 14, 10), arm, "Hand." + side, skinned)
        bind(cone("Thigh_%s" % side, (s * 0.17 * hs, 0, 0.82 * hs), 0.12 * hs, 0.09 * hs, 0.50 * hs, armor, 14), arm, "Thigh." + side, skinned)
        bind(cone("Shin_%s" % side, (s * 0.18 * hs, 0, 0.36 * hs), 0.10 * hs, 0.07 * hs, 0.46 * hs, armor, 14), arm, "Shin." + side, skinned)
        bind(box("Sabaton_%s" % side, (s * 0.18 * hs, 0.08 * hs, 0.08 * hs), (0.12 * hs, 0.22 * hs, 0.09 * hs), armor, 0.02), arm, "Foot." + side, skinned)
        bind(box("CapePlate_%s" % side, (s * 0.22 * hs, -0.22 * hs, 1.25 * hs), (0.16 * hs, 0.04 * hs, 0.34 * hs), armor, 0.015), arm, CAPE[side], skinned)
    bind(cyl("CapeSpine", (0, -0.28 * hs, 1.20 * hs), 0.03 * hs, 0.90 * hs, armor, 8, 0.01), arm, CAPE["M"], skinned)
    bind(cyl("GreatswordShaft", (0.52 * hs, 0.16 * hs, 1.10 * hs), 0.035 * hs, 1.4 * hs, steel, 8, 0.01), arm, "WeaponSocket.R", skinned)
    bind(box("GreatswordBlade", (0.52 * hs, 0.34 * hs, 1.55 * hs), (0.05 * hs, 0.75 * hs, 0.025 * hs), steel, 0.008), arm, "WeaponSocket.R", skinned)
    bind(box("GreatswordGuard", (0.52 * hs, 0.16 * hs, 1.36 * hs), (0.22 * hs, 0.03 * hs, 0.05 * hs), bronze, 0.01), arm, "WeaponSocket.R", skinned)
    bind(box("TowerShield", (-0.55 * hs, 0.10 * hs, 1.20 * hs), (0.03 * hs, 0.30 * hs, 0.55 * hs), armor, 0.02), arm, "WeaponSocket.L", skinned)
    bind(box("ShieldCross", (-0.58 * hs, 0.10 * hs, 1.20 * hs), (0.01 * hs, 0.10 * hs, 0.40 * hs), bronze, 0.008), arm, "WeaponSocket.L", skinned)


M_EMPUSA = (make_pbr("Empusa_Chitin_Shell", (0.18, 0.12, 0.22), 0.42, 0.35),
            make_pbr("Empusa_Carapace_Plate", (0.30, 0.22, 0.14), 0.38, 0.55),
            make_pbr("Empusa_Amber_Eyes", (0.9, 0.45, 0.08), 0.15, 0.1, emission=(1.0, 0.45, 0.05), emission_strength=3.0),
            make_pbr("Empusa_Bone_Blade", (0.62, 0.58, 0.48), 0.34, 0.2))
M_PROTO = (make_pbr("Proto_Black_Iron", (0.06, 0.06, 0.08), 0.35, 0.8),
           make_pbr("Proto_Antique_Bronze", (0.42, 0.28, 0.12), 0.32, 0.85),
           make_pbr("Proto_Crimson_Visor", (0.7, 0.06, 0.08), 0.15, 0.2, emission=(1.0, 0.08, 0.05), emission_strength=3.5),
           make_pbr("Proto_Greatsword_Steel", (0.52, 0.54, 0.58), 0.25, 0.95))

build("demon_empusa", 1.85 / 2.05, M_EMPUSA, empusa_body)
build("demon_proto_angelo", 2.35 / 2.05, M_PROTO, proto_body)
print("DEMON_VARIANTS_DONE")
