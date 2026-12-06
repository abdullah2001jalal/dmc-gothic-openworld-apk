"""Stage 2: sculptural AAA Gothic architecture + street props.

Run: blender.exe --background --python blender_scripts/build_aaa_architecture.py
Writes .glb/.blend into assets/models/architecture_aaa/.
ZERO raw cube buildings: every asset is sculpted with bevels, real recessed
pointed arches, pitched/mansard roofs, dormers, turrets, spires and tracery.
"""
import bpy
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
from aaa_kit_lib import *  # noqa: E402,F401

OUT = os.path.abspath(os.path.join("assets", "models", "architecture_aaa"))
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

MW = material("M_WallStucco", (0.76, 0.71, 0.63))
MC = material("M_CarvedLimestone", (0.82, 0.77, 0.68))
MR = material("M_SlateRoof", (0.16, 0.20, 0.27))
MD = material("M_DarkTimber", (0.20, 0.13, 0.09))
MI = material("M_WroughtIron", (0.10, 0.11, 0.13), 0.32, 0.82)
MG = material("M_LeadedGlass", (0.06, 0.11, 0.16), 0.08, 0.15)
MA = material("M_AgedCopper", (0.36, 0.43, 0.38), 0.35, 0.78)
MS = material("M_StainedGlass", (0.52, 0.13, 0.12), 0.12, 0.18)
MT = material("M_TreeFoliage", (0.18, 0.34, 0.17), 0.85)
MFW = material("M_FountainWater", (0.16, 0.42, 0.48), 0.12, 0.25)


# ------------------------------------------------------------------ 1 CATHEDRAL
def grand_cathedral():
    box("Nave", (0, 2, 9), (17, 22, 18), MW, 0.22)
    box("Nave_Plinth", (0, 2, 0.65), (18, 23, 1.3), MC, 0.12)
    box("Nave_Cornice", (0, 2, 17.6), (18, 23, 0.5), MC, 0.09)
    gable_roof("NaveRoof", 0, 2, 18, 17.5, 22.5, 7.5, MR, 0.5)
    for s in (-1, 1):
        tx = s * 6.6
        box("Tower_" + str(s), (tx, -9.5, 14), (5.4, 5.4, 28), MC, 0.20)
        box("Tower_Belt" + str(s), (tx, -9.5, 21.5), (5.7, 5.7, 0.55), MC, 0.08)
        for k in (-1, 1):
            arch_curve("Belfry_" + str(s) + "_" + str(k), tx + k * 1.3, -12.3, 22.6, 1.9, 2.6, 0.12, MC)
            box("BelfryGlass_" + str(s) + "_" + str(k), (tx + k * 1.3, -12.1, 24), (1.5, 0.12, 2.6), MG, 0.02)
        cone("Spire_" + str(s), (tx, -9.5, 34), 3.4, 0.0, 12, MR, 12)
        cyl("Finial_" + str(s), (tx, -9.5, 40.5), 0.14, 1.6, MI, 8)
        for k in range(4):
            cone("Pinnacle_%d_%d" % (s, k),
                 (tx + (1 if k % 2 else -1) * 2.5, -9.5 + (1 if k > 1 else -1) * 2.5, 29),
                 0.45, 0.0, 2.4, MC, 8)
    rose_window("Rose", 0, -9.35, 14.5, 3.25, MC, MS)
    for i in (-1, 0, 1):
        lancet("PortalWin_%d" % i, i * 2.6, -11.2, 1.4, 2.0, 4.6, 0.55, MC, MG)
        arch_curve("PortalArch_%d" % i, i * 2.6, -11.6, 1.3, 2.4, 3.4, 0.16, MC)
    box("OakDoors", (0, -11.5, 3.0), (7.4, 0.30, 6.0), MD, 0.10)
    for i in range(4):
        buttress("Buttress_L" + str(i), -9.0, -5 + i * 5.5, 1.0, 13, MC)
        buttress("Buttress_R" + str(i), 9.0, -5 + i * 5.5, 1.0, 13, MC)
    for i in range(5):
        lancet("Clerestory_L" + str(i), -8.6, -3 + i * 3.0, 9.5, 1.6, 4.0, 0.42, MC, MG)
        lancet("Clerestory_R" + str(i), 8.6, -3 + i * 3.0, 9.5, 1.6, 4.0, 0.42, MC, MG)
    box("TranseptL", (-11, 2, 8), (5, 12, 12), MW, 0.18)
    box("TranseptR", (11, 2, 8), (5, 12, 12), MW, 0.18)
    gable_roof("TranseptRoofL", -11, 2, 14, 5.5, 12.5, 4, MR, 0.4)
    gable_roof("TranseptRoofR", 11, 2, 14, 5.5, 12.5, 4, MR, 0.4)


# ------------------------------------------------------------------ 2 GABLED HOUSE
def townhouse_gabled():
    box("House", (0, 0, 5.6), (11, 12, 11.2), MW, 0.20)
    box("Plinth", (0, 0, 0.55), (11.5, 12.5, 1.1), MC, 0.10)
    box("Cornice", (0, 0, 10.9), (11.6, 12.6, 0.42), MC, 0.07)
    gable_roof("GableRoof", 0, 0, 11.2, 11.3, 12.3, 5.6, MR, 0.55)
    box("Chimney", (3.3, 1.5, 15.6), (1.1, 1.1, 4.2), MC, 0.09)
    box("ChimneyCap", (3.3, 1.5, 17.8), (1.4, 1.4, 0.35), MC, 0.06)
    for i in (-1, 0, 1):
        lancet("Ground_%d" % i, i * 3.2, -6.1, 1.2, 1.9, 3.7, 0.52, MC, MG)
    for i in (-1, 1):
        lancet("Upper_%d" % i, i * 2.9, -6.1, 5.3, 2.2, 4.4, 0.55, MC, MG)
        balcony("Balcony_%d" % i, i * 2.9, -6.6, 5.1, 2.9, MC, MI)
    dormer("Dormer", 0, -3.6, 12.5, MC, MR, MG, 1.5, 2.0)
    for i in range(5):
        cone("EaveCorbel%d" % i, (-4.4 + i * 2.2, -6.35, 10.7), 0.22, 0.0, 0.5, MC, 8)


# ------------------------------------------------------------------ 3 MANSARD HOUSE
def townhouse_mansard():
    box("House", (0, 0, 6.4), (13, 12, 12.8), MW, 0.22)
    box("Plinth", (0, 0, 0.6), (13.5, 12.5, 1.2), MC, 0.10)
    box("Cornice", (0, 0, 12.5), (13.7, 12.7, 0.55), MC, 0.08)
    mansard("Mansard", 0, 0, 12.8, 13.3, 12.3, 5.0, MR)
    for i in (-1, 0, 1):
        dormer("Dormer_%d" % i, i * 3.7, -4.8, 14.0, MC, MR, MG, 1.3, 1.9)
    for i in range(18):
        cone("RoofCrest_%d" % i, (-6.6 + i * 0.78, -2.4, 18.0), 0.14, 0.0, 0.7, MI, 6)
    box("CrestRail", (0, -2.4, 17.65), (13.6, 0.12, 0.12), MI, 0.03)
    for i in (-1, 0, 1):
        lancet("Shop_%d" % i, i * 3.9, -6.2, 0.9, 2.4, 3.4, 0.55, MC, MG)
    for i in (-1, 0, 1):
        lancet("French_%d" % i, i * 3.9, -6.2, 5.2, 2.1, 4.8, 0.60, MC, MG)
        box("Keystone_%d" % i, (i * 3.9, -6.45, 10.4), (0.52, 0.3, 0.62), MC, 0.06)
        balcony("Balcony_%d" % i, i * 3.9, -6.7, 5.0, 2.8, MC, MI)


# ------------------------------------------------------------------ 4 TURRET MANOR
def corner_turret_manor():
    box("Manor", (0, 0, 6.2), (14, 14, 12.4), MW, 0.24)
    box("Plinth", (0, 0, 0.6), (14.5, 14.5, 1.2), MC, 0.10)
    box("Cornice", (0, 0, 12.1), (14.6, 14.6, 0.5), MC, 0.08)
    gable_roof("ManorRoof", 0, 0, 12.4, 14.4, 14.4, 5.6, MR, 0.5)
    tx, ty = 6.4, 6.4
    for i in range(3):
        cyl("TurretCorbel_%d" % i, (tx, ty, 8.0 + i * 1.1), 2.9 - i * 0.18, 0.42, MC, 24, 0.07)
    cyl("Turret", (tx, ty, 14.0), 2.6, 12.5, MC, 24, 0.11)
    for i in range(6):
        a = math.pi * 2 * i / 6.0
        lancet("TurretWin_%d" % i, tx + math.cos(a) * 2.6, ty + math.sin(a) * 2.6, 11.5, 0.9, 2.2, 0.35, MC, MG, False)
    cone("TurretSpire", (tx, ty, 23.5), 2.9, 0.0, 9.5, MR, 24)
    cyl("Finial", (tx, ty, 28.6), 0.13, 1.6, MI, 8)
    for i in range(4):
        cone("SpirePinnacle%d" % i, (tx + math.cos(i * 1.57) * 2.3, ty + math.sin(i * 1.57) * 2.3, 19.4), 0.3, 0, 1.6, MC, 8)
    for i in (-1, 1):
        lancet("Bay_%d" % i, i * 3.4, -7.2, 3.6, 2.3, 4.1, 0.55, MC, MG)
        lancet("Upper_%d" % i, i * 3.4, -7.2, 8.1, 2.1, 3.5, 0.55, MC, MG)
    box("BayRoof", (0, -7.6, 11.5), (11, 1.2, 0.4), MR, 0.08)
    dormer("DormerL", -3.2, -3.5, 13.4, MC, MR, MG, 1.3, 1.9)
    dormer("DormerR", 3.2, 5.0, 13.4, MC, MR, MG, 1.3, 1.9)


# ------------------------------------------------------------------ 5 ARCADE WING
def gothic_arcade_wing():
    box("Gallery", (0, 2.0, 4.4), (18, 6, 8.8), MW, 0.20)
    box("Plinth", (0, 2.0, 0.5), (18.5, 6.5, 1.0), MC, 0.10)
    box("Balustrade", (0, 2.0, 9.05), (18.5, 6.4, 0.55), MC, 0.08)
    gable_roof("ArcadeRoof", 0, 2.0, 9.35, 18.4, 6.4, 3.4, MR, 0.45)
    for i in range(5):
        x = -7.0 + i * 3.5
        cyl("Column_%d" % i, (x, -1.2, 2.7), 0.42, 5.4, MC, 16, 0.07)
        cyl("Capital_%d" % i, (x, -1.2, 5.45), 0.58, 0.42, MC, 16, 0.06)
        arch_curve("VaultArch_%d" % i, x, -1.2, 5.2, 3.2, 2.7, 0.17, MC)
        arch_curve("VaultInner_%d" % i, x, -1.15, 5.0, 2.7, 2.2, 0.09, MC)
        lancet("UpperWin_%d" % i, x, -1.05, 6.4, 1.5, 2.0, 0.32, MC, MG, False)
    for i in range(9):
        cone("Baluster_%d" % i, (-8.2 + i * 2.05, -1.05, 9.5), 0.20, 0.0, 0.75, MC, 8)
    for s in (-1, 1):
        buttress("EndButtress_%d" % s, s * 8.7, -1.2, 0.8, 8.6, MC)


# ------------------------------------------------------------------ 6 BRIDGE GATE
def bridge_arch_gate():
    for s in (-1, 1):
        box("Pier_%d" % s, (s * 7.2, 0, 8.1), (3.2, 7, 16.2), MC, 0.20)
        box("PierBase_%d" % s, (s * 7.2, 0, 0.7), (3.8, 7.6, 1.4), MC, 0.10)
        cone("ButtressCap_%d" % s, (s * 8.6, -3.2, 16.8), 0.5, 0, 2.2, MC, 8)
        lancet("PierWin_%d" % s, s * 7.2, -3.6, 6.5, 1.4, 3.4, 0.42, MC, MG)
    box("Spandrel", (0, 0, 13.0), (15.0, 6.4, 5.6), MW, 0.18)
    box("TopCornice", (0, 0, 16.0), (17.0, 7.0, 0.6), MC, 0.08)
    arch_curve("GateArchOuter", 0, -3.45, 0.9, 12.2, 7.6, 0.34, MC)
    arch_curve("GateArchInner", 0, -3.25, 0.9, 11.2, 6.9, 0.18, MC)
    arch_curve("GateArchVault", 0, 3.25, 0.9, 11.2, 6.9, 0.18, MC)
    for i in range(9):
        x = -6.4 + i * 1.6
        box("VaultRib%d" % i, (x, 0, 12.4), (0.26, 6.6, 3.0), MC, 0.05, (0, 0, -x * 0.035))
    rose_window("Heraldry", 0, -3.45, 13.2, 1.9, MC, MS)
    for i in range(8):
        cone("Crest_%d" % i, (-7.5 + i * 2.15, -3.0, 16.7), 0.24, 0, 1.3, MI, 8)
    box("CrestRail", (0, -3.0, 16.35), (15.5, 0.12, 0.12), MI, 0.03)


# ------------------------------------------------------------------ 7 FOUNTAIN
def plaza_fountain():
    cyl("BaseStep", (0, 0, 0.3), 5.0, 0.6, MC, 32, 0.12)
    cyl("Basin", (0, 0, 1.05), 4.25, 1.35, MC, 32, 0.16)
    cyl("BasinRim", (0, 0, 1.78), 4.45, 0.28, MC, 32, 0.08)
    cyl("WaterDisc", (0, 0, 1.74), 4.0, 0.06, MFW, 40, 0.0)
    cyl("Pedestal", (0, 0, 3.1), 1.55, 2.7, MC, 16, 0.12)
    for i in range(4):
        a = math.pi * 2 * i / 4.0
        x, y = math.cos(a) * 1.6, math.sin(a) * 1.6
        box("GargoyleNiche%d" % i, (x, y, 3.3), (0.55, 0.35, 1.0), MI, 0.05, (0, 0, a))
        cone("Spout%d" % i, (x * 1.2, y * 1.2, 3.0), 0.18, 0.0, 0.7, MC, 8, (0, 0, a))
    cyl("Bowl1", (0, 0, 4.6), 2.25, 0.55, MC, 32, 0.10)
    cyl("Bowl1Water", (0, 0, 4.9), 2.05, 0.05, MFW, 32, 0.0)
    cyl("Stem", (0, 0, 5.5), 0.65, 1.4, MC, 16, 0.06)
    cyl("Bowl2", (0, 0, 6.2), 1.35, 0.42, MC, 24, 0.08)
    cyl("Bowl2Water", (0, 0, 6.43), 1.2, 0.04, MFW, 24, 0.0)
    cone("Finial", (0, 0, 6.9), 0.55, 0.0, 1.4, MA, 16)
    for i in range(8):
        a = math.pi * 2 * i / 8.0
        cone("RimPinnacle%d" % i, (math.cos(a) * 4.15, math.sin(a) * 4.15, 2.1), 0.26, 0, 0.8, MC, 8)


# ------------------------------------------------------------------ 8 PROPS
def foliage_cluster(name, cx, cy, cz, radius, seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=radius, location=(cx, cy, cz))
    o = bpy.context.object
    o.name = name
    for i, v in enumerate(o.data.vertices):
        n = 1.0 + 0.22 * math.sin(i * 12.9898 + seed) * math.cos(i * 4.1414 + seed * 2.0)
        v.co *= n
        v.co.z *= 0.72
    o.data.materials.append(MT)
    return smooth(o)


def streetlamp():
    cyl("LampBase", (0, 0, 0.35), 0.32, 0.7, MC, 12, 0.05)
    cyl("LampPost", (0, 0, 2.8), 0.10, 4.3, MI, 12, 0.035)
    arch_curve("LampArm", 0, 0, 4.9, 0.9, 0.55, 0.055, MI)
    box("Lantern", (0.6, 0, 5.35), (0.52, 0.52, 0.72), MG, 0.04)
    box("LanternCap", (0.6, 0, 5.78), (0.66, 0.66, 0.16), MI, 0.03)
    cone("LanternSpire", (0.6, 0, 6.05), 0.32, 0, 0.5, MI, 8)


def bench():
    box("Seat", (0, 0, 0.62), (2.0, 0.62, 0.14), MD, 0.05)
    box("Back", (0, 0.30, 1.05), (2.0, 0.13, 0.85), MD, 0.05)
    for s in (-1, 1):
        cyl("Leg%d" % s, (s * 0.82, 0, 0.32), 0.10, 0.62, MC, 10, 0.04)


def tree_planter():
    cyl("Planter", (0, 0, 0.55), 1.0, 1.1, MC, 16, 0.08)
    cyl("Soil", (0, 0, 1.10), 0.9, 0.08, MD, 16, 0.0)
    cyl("Trunk", (0, 0, 2.4), 0.22, 2.7, MD, 10, 0.05)
    for i in range(7):
        a = math.pi * 2 * i / 7.0
        r = 1.05 + (i % 3) * 0.22
        foliage_cluster("Foliage%d" % i, math.cos(a) * r * 0.55, math.sin(a) * r * 0.55,
                        3.9 + (i % 3) * 0.38, 0.95 + (i % 2) * 0.18, i * 3.1)
    foliage_cluster("CanopyTop", 0, 0, 5.2, 0.85, 9.7)


def banner():
    box("Bracket", (0.6, 0, 4.0), (1.4, 0.12, 0.12), MI, 0.03)
    box("Cloth", (0, 0, 2.6), (1.25, 0.10, 2.7), MS, 0.02)
    box("Trim", (0, -0.07, 2.6), (1.4, 0.06, 2.9), MI, 0.02)
    cone("Finial", (1.25, 0, 4.0), 0.16, 0, 0.5, MI, 8)


def fence():
    for i in range(5):
        x = -2.0 + i
        box("FencePost%d" % i, (x, 0, 0.7), (0.14, 0.14, 1.4), MI, 0.03)
        cone("FenceTip%d" % i, (x, 0, 1.5), 0.11, 0, 0.3, MI, 6)
    box("FenceRailTop", (0, 0, 1.2), (4.3, 0.08, 0.08), MI, 0.02)
    box("FenceRailBot", (0, 0, 0.42), (4.3, 0.08, 0.08), MI, 0.02)


HEROES = [
    ("aaa_grand_cathedral", grand_cathedral, 1),
    ("aaa_townhouse_gabled", townhouse_gabled, 0),
    ("aaa_townhouse_mansard", townhouse_mansard, 0),
    ("aaa_corner_turret_manor", corner_turret_manor, 0),
    ("aaa_gothic_arcade_wing", gothic_arcade_wing, 0),
    ("aaa_bridge_arch_gate", bridge_arch_gate, 0),
    ("aaa_plaza_fountain_hero", plaza_fountain, 0),
]
for nm, fn, sub in HEROES:
    build_export(nm, fn, OUT, sub)

for nm, fn in [("aaa_prop_streetlamp", streetlamp), ("aaa_prop_bench", bench),
               ("aaa_prop_tree_planter", tree_planter), ("aaa_prop_banner", banner),
               ("aaa_prop_fence", fence)]:
    build_export(nm, fn, OUT, 1)

print("ARCHITECTURE_DONE")
