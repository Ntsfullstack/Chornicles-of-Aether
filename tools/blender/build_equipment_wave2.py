"""
Wave 2 Stylized 3D Equipment Builder for Chronicles of Aether (Blender 5.3.1).
Builds 14 remaining equipment & fragment GLB models in assets/custom/items/:
  - 8 Elemental & Silver Rings: ring_wood, ring_earth, ring_fire, ring_water,
    ring_light, ring_metal, ring_dark, ring_silver
  - 2 Remaining Accessories: lantern_star, candle_skull
  - 4 Equipment Fragment Drops: frag_plate, frag_jewel, frag_rune, frag_blade
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from build_equipment_kit import (
    OUT_DIR,
    add_bevel,
    build_loft_tube,
    build_ring_base,
    clear_scene,
    export_glb,
    make_beveled_torus,
    make_box,
    make_crescent,
    make_curved_plate,
    make_cyl,
    make_faceted_gem,
    make_leaf,
    make_mat,
    make_sphere,
    make_spike_horn,
    make_star_emblem,
    new_mesh_obj,
)


def build_elemental_rings():
    m_silver = make_mat("Elem_Silver", "#D0DCE8", 0.92, 0.18)
    m_silver_dk = make_mat("Elem_SilverDark", "#7E8E9E", 0.88, 0.28)
    m_gold = make_mat("Elem_Gold", "#F2C64E", 0.94, 0.18)

    # 1. ring_wood — Silver & emerald-leaf band + glowing forest emerald
    clear_scene()
    m_leaf = make_mat("RingWood_Leaf", "#4EBE4A", 0.12, 0.42)
    m_gem = make_mat("RingWood_Gem", "#6EFF98", 0.1, 0.12, "#4CF57E", 1.45)
    build_ring_base(m_silver, m_leaf, m_gem, prongs=4)
    for sgn in (-1.0, 1.0):
        make_leaf(f"WoodLeaf_{sgn}", 0.17, 0.09, 0.024, m_leaf,
                  pos=(sgn * 0.17, -0.02, 0.28), rot=(-0.2, sgn * 0.45, -sgn * 1.35))
    export_glb("ring_wood")

    # 2. ring_earth — Hammered silver & warm bronze band + hexagonal amber topaz
    clear_scene()
    m_bronze = make_mat("RingEarth_Bronze", "#B87A3C", 0.82, 0.34)
    m_gem = make_mat("RingEarth_Gem", "#FFBC48", 0.1, 0.14, "#FFA428", 1.35)
    build_ring_base(m_silver, m_bronze, m_gem, prongs=6)
    for sgn in (-1.0, 1.0):
        make_box(f"EarthPlate_{sgn}", (0.09, 0.11, 0.07), m_bronze,
                 pos=(sgn * 0.24, 0, 0.21), rot=(0, sgn * 0.65, 0), bevel=0.014)
    export_glb("ring_earth")

    # 3. ring_fire — Silver & crimson-gold flame prongs + blazing ruby
    clear_scene()
    m_flame = make_mat("RingFire_Flame", "#FF5628", 0.35, 0.25, "#FF4418", 0.65)
    m_gem = make_mat("RingFire_Gem", "#FF6832", 0.1, 0.12, "#FF4814", 1.75)
    build_ring_base(m_silver, m_gold, m_gem, prongs=4)
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"FireTongue_{sgn}", 0.034, 0.18, sgn * 0.06, 0.03, m_flame,
                        pos=(sgn * 0.15, 0, 0.30), rot=(0, sgn * 0.42, 0), segs=6, sides=6)
    export_glb("ring_fire")

    # 4. ring_water — Flowing silver wave band + ocean sapphire & pearl droplets
    clear_scene()
    m_aqua = make_mat("RingWater_Aqua", "#3CE2F8", 0.2, 0.18, "#28D6F8", 0.95)
    m_gem = make_mat("RingWater_Gem", "#4CB8FF", 0.1, 0.12, "#3298FF", 1.50)
    build_ring_base(m_silver, m_aqua, m_gem, prongs=4)
    for sgn in (-1.0, 1.0):
        make_sphere(f"WaterDrop_{sgn}", 0.052, m_aqua, pos=(sgn * 0.17, 0, 0.31))
    export_glb("ring_water")

    # 5. ring_light — Radiant silver & gold sunburst crown + starlight diamond
    clear_scene()
    m_gem = make_mat("RingLight_Gem", "#FFF8D4", 0.1, 0.10, "#FFEE98", 1.55)
    build_ring_base(m_silver, m_gold, m_gem, prongs=4)
    make_star_emblem("LightCrown", 0.145, 0.072, 0.035, 8, m_gold, pos=(0, -0.095, 0.36))
    export_glb("ring_light")

    # 6. ring_metal — Faceted forged-steel & silver geometric ring + steel-blue prism
    clear_scene()
    m_steel = make_mat("RingMetal_Steel", "#8EA4BC", 0.92, 0.22)
    m_gem = make_mat("RingMetal_Gem", "#A8E0FF", 0.25, 0.12, "#78CCFF", 1.35)
    build_ring_base(m_steel, m_silver, m_gem, prongs=4)
    for sgn in (-1.0, 1.0):
        make_box(f"MetalFacet_{sgn}", (0.08, 0.13, 0.085), m_silver,
                 pos=(sgn * 0.24, 0, 0.20), rot=(0, sgn * 0.7, 0), bevel=0.012)
    export_glb("ring_metal")

    # 7. ring_dark — Silver & obsidian crescent band + glowing void amethyst
    clear_scene()
    m_obs = make_mat("RingDark_Obs", "#2A1F3C", 0.78, 0.30)
    m_gem = make_mat("RingDark_Gem", "#C46BFF", 0.1, 0.12, "#B04EFF", 1.65)
    build_ring_base(m_silver_dk, m_obs, m_gem, prongs=4)
    make_crescent("DarkCrescent", 0.14, 0.036, m_silver, pos=(0.015, -0.02, 0.40), rot=(0, 0, 0.15))
    export_glb("ring_dark")

    # 8. ring_silver — Ornate engraved sterling silver signet ring with braided trim
    clear_scene()
    m_crest = make_mat("RingSilver_Crest", "#9AD8FF", 0.35, 0.16, "#78C4FF", 0.90)
    make_beveled_torus("SigBand", 0.28, 0.076, m_silver, major_seg=36, minor_seg=14,
                       rot=(math.pi * 0.5, 0, 0), taper_bottom=0.52, aspect_z=1.45)
    for sy in (-0.072, 0.072):
        make_beveled_torus(f"SigRail_{sy}", 0.285, 0.022, m_silver_dk,
                           pos=(0, sy, 0), rot=(math.pi * 0.5, 0, 0), taper_bottom=0.6)
    make_cyl("SignetPlate", 0.145, 0.155, 0.075, 8, m_silver, pos=(0, 0, 0.33), smooth=False)
    make_beveled_torus("SignetRim", 0.148, 0.024, m_gold, pos=(0, 0, 0.365))
    make_star_emblem("SignetStar", 0.105, 0.045, 0.032, 4, m_crest, pos=(0, 0, 0.38), rot=(math.pi * 0.5, 0, 0))
    export_glb("ring_silver")


def build_accessories_and_fragments():
    # 9. lantern_star (Đèn Lồng Tinh Tú — golden-indigo celestial star-lantern with glowing starlight core!)
    clear_scene()
    m_brass = make_mat("Lantern_Brass", "#E8B648", 0.90, 0.22)
    m_indigo = make_mat("Lantern_Indigo", "#2A3A62", 0.65, 0.35)
    m_star = make_mat("Lantern_Star", "#8CEEFF", 0.05, 0.10, "#6CE6FF", 2.00)
    m_gold_glow = make_mat("Lantern_Warm", "#FFE48A", 0.1, 0.15, "#FFD25A", 1.55)
    # Stepped octagonal base
    make_cyl("LBase1", 0.25, 0.22, 0.06, 8, m_indigo, pos=(0, 0, -0.34), smooth=False)
    make_cyl("LBase2", 0.21, 0.19, 0.05, 8, m_brass, pos=(0, 0, -0.285), smooth=False)
    # 4 ornate curved corner cage ribs
    for i in range(4):
        a = (i / 4.0) * math.tau + math.pi * 0.25
        px, py = math.cos(a) * 0.18, math.sin(a) * 0.18
        make_cyl(f"LPost_{i}", 0.024, 0.028, 0.40, 8, m_brass, pos=(px, py, -0.06))
    # Sculpted curved pagoda-style star roof + spire finial + carrying ring
    make_cyl("LRoof1", 0.29, 0.16, 0.13, 8, m_indigo, pos=(0, 0, 0.19), smooth=False)
    make_beveled_torus("LRoofRim", 0.26, 0.025, m_brass, major_seg=8, pos=(0, 0, 0.135))
    make_cyl("LRoofCap", 0.14, 0.05, 0.09, 8, m_brass, pos=(0, 0, 0.29), smooth=False)
    make_beveled_torus("LHandle", 0.085, 0.024, m_brass, pos=(0, 0, 0.41), rot=(math.pi * 0.5, 0, 0))
    # Glowing celestial star flame floating inside lantern cage!
    make_faceted_gem("StarCore", 0.11, 0.22, 6, m_star, pos=(0, 0, -0.06))
    make_star_emblem("StarHalo", 0.14, 0.055, 0.025, 4, m_gold_glow, pos=(0, 0, -0.06))
    export_glb("lantern_star")

    # 10. candle_skull (Nến Đầu Lâu — sculpted bronze-mounted bone skull with 3 glowing spectral-flame candles!)
    clear_scene()
    m_bone = make_mat("Skull_Bone", "#EAE0CC", 0.04, 0.46)
    m_eye = make_mat("Skull_Eye", "#1B1622", 0.0, 0.92)
    m_bronze = make_mat("Skull_Bronze", "#B6843C", 0.85, 0.28)
    m_wax = make_mat("Skull_Wax", "#F5ECE0", 0.02, 0.58)
    m_flame = make_mat("Skull_Flame", "#66FFDC", 0.05, 0.10, "#46FFCA", 2.10)
    # Bronze reliquary dish under skull
    make_cyl("SkullDish", 0.26, 0.29, 0.065, 14, m_bronze, pos=(0, 0, -0.32), smooth=False)
    # Sculpted cranium + cheekbones + jaw
    make_sphere("Cranium", 0.23, m_bone, pos=(0, 0.02, -0.08), scale=(1.02, 1.08, 0.96))
    make_box("Jaw", (0.24, 0.22, 0.14), m_bone, pos=(0, -0.06, -0.23), bevel=0.04)
    # Deep sculpted eye sockets + glowing tiny spectral sparks inside eyes
    for sgn in (-1.0, 1.0):
        make_sphere(f"EyeSocket_{sgn}", 0.068, m_eye, pos=(sgn * 0.095, -0.17, -0.09), scale=(1.0, 0.75, 1.05))
        make_sphere(f"EyeSpark_{sgn}", 0.024, m_flame, pos=(sgn * 0.095, -0.21, -0.09))
    # Nose cavity
    make_faceted_gem("NoseHole", 0.036, 0.068, 4, m_eye, pos=(0, -0.215, -0.175))
    # 3 staggered wax candles + glowing emerald-cyan spirit flames on crown!
    for idx, (cx, cy, cz, h, r) in enumerate([
        (0.0, 0.02, 0.19, 0.24, 0.052),
        (-0.095, -0.02, 0.15, 0.18, 0.044),
        (0.095, -0.01, 0.13, 0.15, 0.040),
    ]):
        make_cyl(f"Candle_{idx}", r * 1.08, r, h, 10, m_wax, pos=(cx, cy, cz))
        make_faceted_gem(f"Flame_{idx}", r * 0.85, 0.13, 6, m_flame, pos=(cx, cy, cz + h * 0.5 + 0.065))
    export_glb("candle_skull")

    # 11-14. 4 Equipment Fragment Models (frag_plate, frag_jewel, frag_rune, frag_blade)
    # Note: ItemDB tints fragments via model_tint (R/SR/SSR/UR), so use bright sculpted silver/white/gold base!
    m_frag_main = make_mat("Frag_Main", "#E4ECF6", 0.75, 0.28)
    m_frag_trim = make_mat("Frag_Trim", "#F8D87A", 0.90, 0.20)
    m_frag_glow = make_mat("Frag_Glow", "#E0F8FF", 0.1, 0.12, "#BCEEFF", 1.15)

    # 11. frag_plate (Forged armor plate shard with beveled gold rim & recessed rune gem)
    clear_scene()
    make_curved_plate("PlateShard", 0.56, 0.62, 0.075, 0.48, m_frag_main, taper_bot=0.68, pos=(0, 0, 0))
    make_curved_plate("PlateBorder", 0.60, 0.085, 0.095, 0.48, m_frag_trim, taper_bot=0.95, pos=(0, -0.01, 0.27))
    make_faceted_gem("PlateCore", 0.11, 0.20, 6, m_frag_glow, pos=(0, -0.065, 0.0))
    export_glb("frag_plate")

    # 12. frag_jewel (Cluster of 3 dramatic faceted magic crystal shards in golden prong collar)
    clear_scene()
    make_cyl("JewelCollar", 0.14, 0.18, 0.10, 8, m_frag_trim, pos=(0, 0, -0.26), smooth=False)
    make_faceted_gem("CrystalMain", 0.18, 0.58, 6, m_frag_glow, pos=(0, 0, 0.06))
    make_faceted_gem("CrystalL", 0.11, 0.36, 6, m_frag_main, pos=(-0.15, -0.02, -0.06), rot=(0, -0.35, 0))
    make_faceted_gem("CrystalR", 0.10, 0.32, 6, m_frag_main, pos=(0.15, 0.02, -0.09), rot=(0, 0.38, 0))
    export_glb("frag_jewel")

    # 13. frag_rune (Carved octagonal talisman runestone framed in gold with glowing star sigil)
    clear_scene()
    make_cyl("RuneTablet", 0.30, 0.26, 0.11, 8, m_frag_main, pos=(0, 0, 0), rot=(math.pi * 0.5, 0, 0), smooth=False)
    make_beveled_torus("RuneFrame", 0.29, 0.036, m_frag_trim, major_seg=8, pos=(0, 0, 0), rot=(math.pi * 0.5, 0, 0))
    make_star_emblem("RuneSigil", 0.19, 0.075, 0.06, 4, m_frag_glow, pos=(0, -0.055, 0))
    export_glb("frag_rune")

    # 14. frag_blade (Forged glowing greatsword blade fragment with golden fuller & crossguard stub)
    clear_scene()
    make_leaf("BladeShard", 0.72, 0.28, 0.065, m_frag_main, pos=(0, 0, -0.28), rot=(math.pi * 0.5, 0, 0), curl=0.0)
    make_leaf("BladeCore", 0.50, 0.11, 0.082, m_frag_glow, pos=(0, 0, -0.18), rot=(math.pi * 0.5, 0, 0), curl=0.0)
    make_box("GuardStub", (0.36, 0.09, 0.085), m_frag_trim, pos=(0, 0, -0.28), bevel=0.015)
    export_glb("frag_blade")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_elemental_rings()
    build_accessories_and_fragments()
    print("[SUCCESS] Built and exported all 14 Wave 2 equipment & fragment GLBs!")


if __name__ == "__main__":
    main()
