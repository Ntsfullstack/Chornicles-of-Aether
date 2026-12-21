"""
Stylized 3D Legendary Weapons & Shields Kit Builder for Chronicles of Aether (Blender 5.3.1).
Exports 16 bespoke hero weapons & shields as single-surface vertex-colored GLBs into
assets/custom/weapons/<id>.glb:
  - 7 Signature UR Boss Weapons: grove_staff, tide_trident, mire_fang, sun_staff,
    ember_blade, eclipse_wand, ignaros_greatsword
  - 1 Highland Boss Tier-8 Weapon: highland_volcanic_hammer
  - 4 Shields: round_shield, square_shield, spiked_shield, tower_shield
  - 4 Classic Story/Dungeon Weapons: dagger_traveler, axe_terracotta, sword_mistblue, sword_ancient

Coordinate convention (Blender -> Godot Y-up):
  Grip center = (0, 0, 0)
  Weapon length = +Z (Godot +Y)
  Blade flat face / shield front = -Y (Godot +Z)
  Cutting edge (if asymmetric) = +X (Godot +X)
  Vertex color alpha = 1.0 (forged metal/wood/leather) | 0.5 (glowing runes/magma/gems)
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

OUT_DIR = Path(r"c:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether\assets\custom\weapons")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def hex_rgba(hex_str: str, glow: bool = False):
    h = hex_str.lstrip("#")
    r = (int(h[0:2], 16) / 255.0) ** 2.2
    g = (int(h[2:4], 16) / 255.0) ** 2.2
    b = (int(h[4:6], 16) / 255.0) ** 2.2
    a = 0.5 if glow else 1.0
    return (r, g, b, a)


def get_base_mat():
    name = "Weapon_VCol_Mat"
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.42
    return mat


def paint_and_link(name: str, bm: bmesh.types.BMesh, color_hex: str, glow: bool = False,
                   smooth: bool = True, pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    col_layer = bm.loops.layers.color.new("Col")
    rgba = hex_rgba(color_hex, glow)
    for face in bm.faces:
        face.smooth = smooth
        for loop in face.loops:
            loop[uv_layer].uv = (0.5, 0.5)
            loop[col_layer] = rgba
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    # Explicitly activate color attribute for glTF COLOR_0 export in Blender 5.3.1!
    if mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes[0]
        mesh.color_attributes.render_color_index = 0
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(get_base_mat())
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.scale = Vector(scale)
    return obj


def export_weapon(filename: str):
    """Joins all weapon parts into 1 single-surface mesh preserving (0,0,0) grip origin!"""
    meshes = [o for o in bpy.context.collection.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = filename
    if joined.data.color_attributes:
        joined.data.color_attributes.active_color = joined.data.color_attributes[0]
        joined.data.color_attributes.render_color_index = 0
    # Ensure single material slot (guarantees surface_count == 1 in Godot!)
    joined.data.materials.clear()
    joined.data.materials.append(get_base_mat())

    out_path = str(OUT_DIR / f"{filename}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_attributes=True,
        export_materials="EXPORT",
    )
    print(f"[WEAPON] {filename:26s} -> {len(joined.data.polygons):4d} polys")


# ---------------------------------------------------------------------------
# Sculpting Helpers (All Vertex-Colored!)
# ---------------------------------------------------------------------------

def loft_rings(rings, cap_bot=True, cap_top=True):
    bm = bmesh.new()
    n = len(rings[0])
    vr = [[bm.verts.new(p) for p in ring] for ring in rings]
    for r in range(len(vr) - 1):
        for i in range(n):
            ni = (i + 1) % n
            bm.faces.new((vr[r][i], vr[r][ni], vr[r + 1][ni], vr[r + 1][i]))
    if cap_bot:
        bm.faces.new(list(reversed(vr[0])))
    if cap_top:
        bm.faces.new(vr[-1])
    return bm


def add_cyl(name, r1, r2, h, segs, col, glow=False, pos=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
    return paint_and_link(name, bm, col, glow, smooth, pos, rot)


def add_box(name, size, col, glow=False, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    return paint_and_link(name, bm, col, glow, False, pos, rot)


def add_gem(name, radius, height, sides, col, glow=True, pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    top = bm.verts.new((0, 0, height * 0.5))
    bot = bm.verts.new((0, 0, -height * 0.5))
    u, m, l = [], [], []
    for i in range(sides):
        a = (i / sides) * math.tau
        a2 = ((i + 0.5) / sides) * math.tau
        u.append(bm.verts.new((math.cos(a) * radius * 0.65, math.sin(a) * radius * 0.65, height * 0.25)))
        m.append(bm.verts.new((math.cos(a2) * radius, math.sin(a2) * radius, 0.0)))
        l.append(bm.verts.new((math.cos(a) * radius * 0.60, math.sin(a) * radius * 0.60, -height * 0.25)))
    for i in range(sides):
        ni = (i + 1) % sides
        bm.faces.new((top, u[i], u[ni]))
        bm.faces.new((u[i], m[i], u[ni]))
        bm.faces.new((u[ni], m[i], m[ni]))
        bm.faces.new((m[i], l[ni], m[ni]))
        bm.faces.new((m[i], l[i], l[ni]))
        bm.faces.new((bot, l[ni], l[i]))
    return paint_and_link(name, bm, col, glow, False, pos, rot, scale)


def add_torus(name, major_r, minor_r, col, glow=False, major_seg=24, minor_seg=10,
              pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    rings = []
    for i in range(major_seg):
        th = (i / major_seg) * math.tau
        c = Vector((math.cos(th) * major_r, math.sin(th) * major_r, 0.0))
        rad = Vector((math.cos(th), math.sin(th), 0.0))
        ring = []
        for j in range(minor_seg):
            ph = (j / minor_seg) * math.tau
            ring.append(c + rad * (math.cos(ph) * minor_r) + Vector((0, 0, math.sin(ph) * minor_r)))
        rings.append(ring)
    bm = bmesh.new()
    vr = [[bm.verts.new(p) for p in ring] for ring in rings]
    for i in range(major_seg):
        ni = (i + 1) % major_seg
        for j in range(minor_seg):
            nj = (j + 1) % minor_seg
            bm.faces.new((vr[i][j], vr[ni][j], vr[ni][nj], vr[i][nj]))
    return paint_and_link(name, bm, col, glow, True, pos, rot, scale)


def add_horn(name, base_r, length, cx, cy, col, glow=False, pos=(0, 0, 0), rot=(0, 0, 0), segs=7, sides=7):
    rings = []
    for i in range(segs + 1):
        t = i / segs
        r = max(0.002, base_r * ((1.0 - t) ** 0.85))
        px = cx * (t ** 1.7)
        py = cy * (t ** 1.7)
        pz = length * t
        rings.append([Vector((px + math.cos(j / sides * math.tau) * r, py + math.sin(j / sides * math.tau) * r, pz)) for j in range(sides)])
    return paint_and_link(name, loft_rings(rings, True, True), col, glow, True, pos, rot)


def add_blade(name, profile, col, glow=False, pos=(0, 0, 0), rot=(0, 0, 0)):
    """
    profile: list of (z, half_width_x, half_thick_y, x_offset) from base to tip.
    Creates a sharp diamond-section stylized sword/dagger blade!
    """
    bm = bmesh.new()
    rings = []
    for z, hw, ht, xo in profile:
        if hw <= 0.003:
            v = bm.verts.new((xo, 0.0, z))
            rings.append([v, v, v, v])
        else:
            # 4-point diamond cross-section: +X edge, -Y front spine, -X edge, +Y back spine
            rings.append([
                bm.verts.new((xo + hw, 0.0, z)),
                bm.verts.new((xo, -ht, z)),
                bm.verts.new((xo - hw, 0.0, z)),
                bm.verts.new((xo, ht, z)),
            ])
    for r in range(len(rings) - 1):
        r0, r1 = rings[r], rings[r + 1]
        is_tip = (r1[0] == r1[1])
        is_base = (r0[0] == r0[1])
        for i in range(4):
            ni = (i + 1) % 4
            if is_tip:
                bm.faces.new((r0[i], r0[ni], r1[0]))
            elif is_base:
                bm.faces.new((r0[0], r1[ni], r1[i]))
            else:
                bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
    if rings[0][0] != rings[0][1]:
        bm.faces.new((rings[0][3], rings[0][2], rings[0][1], rings[0][0]))
    return paint_and_link(name, bm, col, glow, False, pos, rot)


def add_star(name, outer_r, inner_r, thick, points, col, glow=False, pos=(0, 0, 0), rot=(0, 0, 0)):
    bm = bmesh.new()
    fc = bm.verts.new((0, -thick * 0.65, 0))
    bc = bm.verts.new((0, thick * 0.65, 0))
    rf, rb = [], []
    n = points * 2
    for i in range(n):
        a = (i / n) * math.tau + math.pi * 0.5
        r = outer_r if i % 2 == 0 else inner_r
        x, z = math.cos(a) * r, math.sin(a) * r
        rf.append(bm.verts.new((x, -thick * 0.25, z)))
        rb.append(bm.verts.new((x, thick * 0.25, z)))
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((fc, rf[i], rf[ni]))
        bm.faces.new((bc, rb[ni], rb[i]))
        bm.faces.new((rf[i], rb[i], rb[ni], rf[ni]))
    return paint_and_link(name, bm, col, glow, False, pos, rot)


def add_grip(length, r, col_wrap, col_metal, z_center=0.0, rings_n=4):
    """Sculpted leather-wrapped weapon grip centered at z_center + pommel."""
    add_cyl("GripCore", r, r * 1.04, length, 10, col_wrap, pos=(0, 0, z_center))
    for k in range(rings_n):
        t = (k + 0.5) / rings_n - 0.5
        add_torus(f"GripBand_{k}", r * 1.02, r * 0.26, col_metal if k in (0, rings_n - 1) else col_wrap,
                  major_seg=12, minor_seg=6, pos=(0, 0, z_center + t * length * 0.78))
    add_gem("Pommel", r * 1.75, r * 2.2, 6, col_metal, glow=False, pos=(0, 0, z_center - length * 0.56))


# ===========================================================================
# 1. SEVEN SIGNATURE UR REGIONAL BOSS WEAPONS
# ===========================================================================

def build_signature_weapons():
    # 1. grove_staff (Trượng Ngọc Rừng Sâu — gnarled heartwood boughs cradling glowing emerald crystal!)
    clear_scene()
    c_wood = "#6E4628"
    c_bark = "#4D311C"
    c_leaf = "#52C44E"
    c_gold = "#E2B44A"
    c_gem = "#64FF9A"
    # Gently twisted staff shaft centered with grip at z = 0 (z in -0.82 .. +1.05)
    shaft_rings = []
    segs = 10
    for i in range(15):
        t = i / 14.0
        z = -0.82 + t * 1.88
        r = 0.044 + 0.018 * (t ** 2) - 0.008 * math.sin(t * math.pi)
        wx = 0.025 * math.sin(t * math.pi * 2.0) * (t ** 1.2)
        wy = 0.018 * math.cos(t * math.pi * 2.0) * (t ** 1.2)
        shaft_rings.append([Vector((wx + math.cos(j / segs * math.tau) * r, wy + math.sin(j / segs * math.tau) * r, z)) for j in range(segs)])
    paint_and_link("StaffShaft", loft_rings(shaft_rings, True, True), c_wood, False, True)
    add_grip(0.42, 0.052, c_bark, c_gold, z_center=0.0, rings_n=4)
    # 3 curving living wooden branches embracing the glowing forest emerald at z = 1.28
    for i in range(3):
        a = (i / 3.0) * math.tau
        add_horn(f"Bough_{i}", 0.052, 0.56, math.cos(a) * 0.22, math.sin(a) * 0.22, c_wood,
                 pos=(math.cos(a) * 0.04, math.sin(a) * 0.04, 1.00), rot=(0, 0, 0), segs=7, sides=7)
        add_horn(f"Twig_{i}", 0.032, 0.28, -math.cos(a) * 0.12, -math.sin(a) * 0.12, c_leaf,
                 pos=(math.cos(a) * 0.20, math.sin(a) * 0.20, 1.30), segs=5, sides=6)
    add_gem("GroveCrystal", 0.145, 0.34, 6, c_gem, glow=True, pos=(0, 0, 1.28))
    add_torus("GroveCollar", 0.095, 0.028, c_gold, pos=(0, 0, 1.02))
    export_weapon("grove_staff")

    # 2. tide_trident (Đinh Ba Sấm Triều — regal sea-king 3-pronged golden & aqua trident!)
    clear_scene()
    c_gold = "#E8BA4C"
    c_steel = "#6FA2BE"
    c_navy = "#264B6E"
    c_aqua = "#4CF2FF"
    add_cyl("TridentShaft", 0.038, 0.044, 1.82, 10, c_navy, pos=(0, 0, 0.10))
    add_grip(0.42, 0.050, "#1E3A54", c_gold, z_center=0.0, rings_n=4)
    add_gem("ButtSpike", 0.06, 0.20, 6, c_gold, glow=False, pos=(0, 0, -0.84))
    # Crossbar & sweeping wave-fins at z = 1.00
    add_box("Crossbar", (0.48, 0.09, 0.09), c_gold, pos=(0, 0, 1.00), bevel=0.018)
    add_gem("TridentHeart", 0.095, 0.16, 6, c_aqua, glow=True, pos=(0, 0, 1.00))
    # Center main spearhead (z: 1.02 -> 1.62)
    add_blade("CenterProng", [
        (1.02, 0.075, 0.042, 0.0), (1.18, 0.115, 0.048, 0.0), (1.42, 0.068, 0.032, 0.0), (1.64, 0.0, 0.0, 0.0)
    ], c_steel)
    add_blade("CenterGlow", [
        (1.06, 0.036, 0.052, 0.0), (1.22, 0.048, 0.056, 0.0), (1.48, 0.0, 0.0, 0.0)
    ], c_aqua, glow=True)
    # Left & Right curved barbed outer prongs
    for sgn in (-1.0, 1.0):
        add_blade(f"SideProng_{sgn}", [
            (1.00, 0.055, 0.034, sgn * 0.22),
            (1.18, 0.072, 0.036, sgn * 0.26),
            (1.36, 0.052, 0.026, sgn * 0.22),
            (1.50, 0.0, 0.0, sgn * 0.17),
        ], c_gold)
    export_weapon("tide_trident")

    # 3. mire_fang (Nanh Độc Đầm Lầy — fierce curved obsidian & toxic-venom serrated fang dagger!)
    clear_scene()
    c_obs = "#2E3832"
    c_bronze = "#9C7A46"
    c_bone = "#DDD5BE"
    c_venom = "#62FF72"
    add_grip(0.28, 0.044, "#3A2C22", c_bronze, z_center=0.0, rings_n=3)
    # Curved fang crossguard
    add_box("FangGuard", (0.28, 0.085, 0.065), c_bronze, pos=(0, 0, 0.16), bevel=0.014)
    add_gem("FangGem", 0.055, 0.09, 6, c_venom, glow=True, pos=(0, 0, 0.16))
    # Curved serrated fang blade leaning slightly toward +X (cutting edge = +X!)
    add_blade("FangBlade", [
        (0.18, 0.088, 0.036, 0.01),
        (0.36, 0.115, 0.038, 0.04),
        (0.56, 0.095, 0.032, 0.08),
        (0.74, 0.058, 0.022, 0.11),
        (0.92, 0.0, 0.0, 0.07),
    ], c_obs)
    # Glowing venom-soaked inner vein & cutting edge
    add_blade("VenomEdge", [
        (0.24, 0.042, 0.044, 0.04),
        (0.46, 0.052, 0.044, 0.08),
        (0.72, 0.028, 0.028, 0.12),
        (0.86, 0.0, 0.0, 0.08),
    ], c_venom, glow=True)
    export_weapon("mire_fang")

    # 4. sun_staff (Trượng Mặt Trời Tinh Tú — indigo & burnished gold solar scepter with sapphire-amber star gem!)
    clear_scene()
    c_gold = "#F0BE42"
    c_indigo = "#2A3C74"
    c_sun = "#FFCC4A"
    c_star = "#7AE0FF"
    add_cyl("SunShaft", 0.040, 0.048, 1.84, 12, c_indigo, pos=(0, 0, 0.10))
    add_grip(0.42, 0.054, "#243058", c_gold, z_center=0.0, rings_n=4)
    add_torus("SunCollar1", 0.085, 0.028, c_gold, pos=(0, 0, 0.98))
    add_torus("SunCollar2", 0.11, 0.024, c_gold, pos=(0, 0, 1.05))
    # Grand Golden Sunburst Halo Ring at z = 1.34 (rich gold + glowing core, ZERO white blowout!)
    add_torus("SolarRing", 0.25, 0.042, c_gold, pos=(0, 0, 1.34), rot=(math.pi * 0.5, 0, 0))
    for i in range(8):
        a = (i / 8.0) * math.tau
        ray_len = 0.18 if i % 2 == 0 else 0.11
        add_horn(f"SunRay_{i}", 0.036, ray_len, 0.0, 0.0, c_gold,
                 pos=(math.cos(a) * 0.25, 0, 1.34 + math.sin(a) * 0.25),
                 rot=(0, -a + math.pi * 0.5, 0), segs=4, sides=5)
    add_star("SunCoreStar", 0.16, 0.068, 0.055, 8, c_sun, glow=True, pos=(0, 0, 1.34))
    add_gem("SunCenterGem", 0.085, 0.14, 8, c_star, glow=True, pos=(0, 0, 1.34))
    export_weapon("sun_staff")

    # 5. ember_blade (Kiếm Lửa San Hô — broad crimson-coral & gold flame greatsword!)
    clear_scene()
    c_gold = "#E8B03E"
    c_coral = "#C93832"
    c_dark = "#3A2226"
    c_lava = "#FF7828"
    add_grip(0.46, 0.050, c_dark, c_gold, z_center=-0.04, rings_n=4)
    # Winged flame crossguard
    add_box("EmberGuard", (0.58, 0.10, 0.10), c_gold, pos=(0, 0, 0.22), bevel=0.02)
    for sgn in (-1.0, 1.0):
        add_horn(f"GuardFlame_{sgn}", 0.052, 0.22, sgn * 0.10, 0.0, c_coral,
                 pos=(sgn * 0.25, 0, 0.22), rot=(0, sgn * 0.55, 0), segs=5, sides=6)
    add_gem("EmberGuardGem", 0.08, 0.14, 6, c_lava, glow=True, pos=(0, 0, 0.22))
    # Broad flamberge / flame-sculpted greatsword blade (z: 0.26 -> 1.88)
    add_blade("EmberBladeBody", [
        (0.26, 0.14, 0.048, 0.0),
        (0.55, 0.18, 0.052, 0.0),
        (0.85, 0.145, 0.048, 0.0),
        (1.18, 0.195, 0.048, 0.0),
        (1.52, 0.135, 0.038, 0.0),
        (1.88, 0.0, 0.0, 0.0),
    ], c_coral)
    add_blade("EmberCoreFlame", [
        (0.32, 0.062, 0.058, 0.0),
        (0.92, 0.072, 0.058, 0.0),
        (1.42, 0.052, 0.048, 0.0),
        (1.74, 0.0, 0.0, 0.0),
    ], c_lava, glow=True)
    export_weapon("ember_blade")

    # 6. eclipse_wand (Đũa Nhật Thực — imperial violet-gold crescent moon & sun wand!)
    clear_scene()
    c_violet = "#3C2666"
    c_gold = "#F2C448"
    c_silver = "#D4E2FA"
    c_gem = "#D674FF"
    add_cyl("WandShaft", 0.034, 0.044, 0.88, 10, c_violet, pos=(0, 0, 0.24))
    add_grip(0.30, 0.046, "#281A44", c_gold, z_center=0.0, rings_n=3)
    add_torus("WandCollar", 0.08, 0.025, c_gold, pos=(0, 0, 0.68))
    # Sculpted crescent moon & starburst head (z = 0.92)
    add_torus("CrescentFrame", 0.20, 0.036, c_gold, pos=(0, 0, 0.92), rot=(math.pi * 0.5, 0, 0))
    for sgn in (-1.0, 1.0):
        add_horn(f"MoonHorn_{sgn}", 0.038, 0.22, -sgn * 0.06, 0.0, c_silver,
                 pos=(sgn * 0.18, 0, 0.96), rot=(0, sgn * 0.35, 0), segs=6, sides=6)
    add_gem("EclipseOrb", 0.115, 0.22, 8, c_gem, glow=True, pos=(0, 0, 0.92))
    add_gem("EclipseSpire", 0.065, 0.18, 6, c_gem, glow=True, pos=(0, 0, 1.22))
    export_weapon("eclipse_wand")

    # 7. ignaros_greatsword (Đại Kiếm Ignaros — MASSIVE blackened-obsidian & molten-gold dragon greatsword!)
    clear_scene()
    c_obs = "#42344A"
    c_steel = "#72647C"
    c_gold = "#F2B83E"
    c_magma = "#FF6C22"
    add_grip(0.50, 0.054, "#2E2232", c_gold, z_center=-0.05, rings_n=4)
    # Colossal horned dragon-wing crossguard
    add_box("IgnGuardCore", (0.64, 0.13, 0.13), c_obs, pos=(0, 0, 0.24), bevel=0.022)
    for sgn in (-1.0, 1.0):
        add_horn(f"DragonWingGuard_{sgn}", 0.068, 0.36, sgn * 0.16, 0.0, c_gold,
                 pos=(sgn * 0.24, 0, 0.24), rot=(0, sgn * 0.72, 0), segs=6, sides=7)
        add_horn(f"DragonBarb_{sgn}", 0.042, 0.22, sgn * 0.08, 0.0, c_obs,
                 pos=(sgn * 0.18, 0, 0.34), rot=(0, sgn * 0.38, 0), segs=5, sides=6)
    add_gem("IgnHeart", 0.10, 0.17, 6, c_magma, glow=True, pos=(0, 0, 0.24))
    # MASSIVE Broad Obsidian Dragon Greatsword Blade (z: 0.28 -> 1.94, width 0.44m!)
    add_blade("IgnBladeMain", [
        (0.28, 0.18, 0.055, 0.0),
        (0.58, 0.22, 0.058, 0.0),
        (1.02, 0.20, 0.054, 0.0),
        (1.42, 0.23, 0.050, 0.0),
        (1.66, 0.16, 0.040, 0.0),
        (1.94, 0.0, 0.0, 0.0),
    ], c_steel)
    add_blade("IgnBladeBody", [
        (0.30, 0.145, 0.062, 0.0),
        (1.38, 0.155, 0.058, 0.0),
        (1.78, 0.0, 0.0, 0.0),
    ], c_obs)
    add_blade("IgnMagmaCore", [
        (0.34, 0.082, 0.078, 0.0),
        (0.95, 0.095, 0.078, 0.0),
        (1.46, 0.074, 0.068, 0.0),
        (1.76, 0.0, 0.0, 0.0),
    ], c_magma, glow=True)
    export_weapon("ignaros_greatsword")

    # 8. highland_volcanic_hammer (Búa Lò Núi Lửa — colossal basalt & gold volcanic magma warhammer!)
    clear_scene()
    c_basalt = "#2D2528"
    c_iron = "#5A5258"
    c_gold = "#ECA838"
    c_lava = "#FF621C"
    add_cyl("HamShaft", 0.048, 0.056, 1.76, 10, "#382824", pos=(0, 0, 0.28))
    add_grip(0.50, 0.058, "#221818", c_gold, z_center=-0.04, rings_n=4)
    # Massive octagonal forged basalt warhammer head centered at z = 1.24 (span X: -0.44..+0.44)
    add_cyl("HamHeadCore", 0.24, 0.24, 0.72, 8, c_basalt, pos=(0, 0, 1.24), rot=(0, math.pi * 0.5, 0), smooth=False)
    for sgn in (-1.0, 1.0):
        add_cyl(f"HamCap_{sgn}", 0.26, 0.21, 0.14, 8, c_iron, pos=(sgn * 0.36, 0, 1.24), rot=(0, sgn * math.pi * 0.5, 0), smooth=False)
        add_torus(f"HamGoldBand_{sgn}", 0.245, 0.032, c_gold, major_seg=8, pos=(sgn * 0.22, 0, 1.24), rot=(0, math.pi * 0.5, 0))
        add_gem(f"HamLavaFace_{sgn}", 0.13, 0.10, 6, c_lava, glow=True, pos=(sgn * 0.44, 0, 1.24), rot=(0, math.pi * 0.5, 0))
    # Glowing molten furnace veins + top magma spike
    add_box("HamLavaBand", (0.46, 0.51, 0.10), c_lava, glow=True, pos=(0, 0, 1.24), bevel=0.015)
    add_gem("HamTopSpire", 0.11, 0.28, 6, c_gold, glow=False, pos=(0, 0, 1.56))
    export_weapon("highland_volcanic_hammer")


# ===========================================================================
# 2. FOUR HEROIC SHIELDS (Grip at (0,0,0), Shield Face on Blender -Y = Godot +Z!)
# ===========================================================================

def build_shields():
    # Helper: rear handle at (0, 0, 0) extending along Z so hand grasps cleanly!
    def add_shield_handle(col="#5C3E24"):
        add_cyl("RearGrip", 0.032, 0.032, 0.26, 8, col, pos=(0, 0, 0))
        for sz in (-0.11, 0.11):
            add_box(f"GripBracket_{sz}", (0.06, 0.12, 0.045), col, pos=(0, -0.05, sz))

    # 9. round_shield (Khiên tròn Lam Vụ — TRUE circular sculpted buckler with iron rim & emerald emblem!)
    clear_scene()
    add_shield_handle()
    add_cyl("RoundWood", 0.42, 0.39, 0.075, 20, "#6E4A2C", pos=(0, -0.14, 0), rot=(math.pi * 0.5, 0, 0), smooth=False)
    add_torus("RoundIronRim", 0.415, 0.048, "#8A9AB0", major_seg=24, pos=(0, -0.14, 0), rot=(math.pi * 0.5, 0, 0))
    add_cyl("RoundBoss", 0.14, 0.06, 0.09, 12, "#B8C8DC", pos=(0, -0.20, 0), rot=(math.pi * 0.5, 0, 0))
    add_star("RoundEmblem", 0.26, 0.12, 0.04, 4, "#54C458", pos=(0, -0.185, 0))
    add_gem("RoundGem", 0.065, 0.08, 6, "#74FFA8", glow=True, pos=(0, -0.24, 0))
    export_weapon("round_shield")

    # 10. square_shield (Khiên vuông Hagan — bronze-rimmed forged heater shield with golden cross!)
    clear_scene()
    add_shield_handle("#4E3422")
    add_box("SqPlate", (0.68, 0.075, 0.80), "#5A4232", pos=(0, -0.14, 0.02), bevel=0.025)
    # Beveled bronze frame bars
    for sx in (-0.34, 0.34):
        add_box(f"SqFrameV_{sx}", (0.07, 0.105, 0.84), "#D28E44", pos=(sx, -0.14, 0.02), bevel=0.014)
    for sz in (-0.38, 0.42):
        add_box(f"SqFrameH_{sz}", (0.74, 0.105, 0.07), "#D28E44", pos=(0, -0.14, sz), bevel=0.014)
    # Embossed golden heater cross + center gem
    add_box("SqCrossV", (0.10, 0.04, 0.66), "#E8B64C", pos=(0, -0.19, 0.02), bevel=0.01)
    add_box("SqCrossH", (0.54, 0.04, 0.10), "#E8B64C", pos=(0, -0.19, 0.08), bevel=0.01)
    add_gem("SqCore", 0.085, 0.12, 6, "#FFAE42", glow=True, pos=(0, -0.22, 0.08))
    export_weapon("square_shield")

    # 11. spiked_shield (Khiên gai Phản Kích — steel hexagonal kite shield with lethal central spike & cobalt runes!)
    clear_scene()
    add_shield_handle("#3A3842")
    add_cyl("SpikePlate", 0.46, 0.42, 0.08, 6, "#4A5A70", pos=(0, -0.14, 0), rot=(math.pi * 0.5, 0, 0), smooth=False)
    add_torus("SpikeRim", 0.45, 0.048, "#B4C6DA", major_seg=6, pos=(0, -0.14, 0), rot=(math.pi * 0.5, 0, 0))
    # Central forward counter-spike + 6 rim spikes
    add_horn("CenterSpike", 0.11, 0.28, 0, 0, "#DCE8F6", pos=(0, -0.18, 0), rot=(math.pi * 0.5, 0, 0), segs=5, sides=6)
    for i in range(6):
        a = (i / 6.0) * math.tau
        add_horn(f"RimSpike_{i}", 0.042, 0.16, 0, 0, "#B4C6DA",
                 pos=(math.cos(a) * 0.45, -0.14, math.sin(a) * 0.45),
                 rot=(0, -a + math.pi * 0.5, 0), segs=4, sides=5)
    add_torus("SpikeGlow", 0.24, 0.026, "#5CE4FF", glow=True, major_seg=6, pos=(0, -0.19, 0), rot=(math.pi * 0.5, 0, 0))
    export_weapon("spiked_shield")

    # 12. tower_shield (Khiên tháp Vệ Binh — towering obsidian & gold paladin bulwark! Note recipes.json scale=1.4)
    clear_scene()
    add_shield_handle("#2A2234")
    # Sized ~0.78m tall so at recipe scale 1.4 & hold_scale 0.55 it stands ~0.60m tall with center.z < 0.35m!
    add_box("TowPlate", (0.52, 0.068, 0.78), "#2E2440", pos=(0, -0.12, 0.0), bevel=0.022)
    for sx in (-0.26, 0.26):
        add_box(f"TowRimV_{sx}", (0.055, 0.092, 0.80), "#E8BC4A", pos=(sx, -0.12, 0.0), bevel=0.012)
    for sz in (-0.39, 0.39):
        add_box(f"TowRimH_{sz}", (0.58, 0.092, 0.055), "#E8BC4A", pos=(0, -0.12, sz), bevel=0.012)
    add_star("TowCrest", 0.22, 0.09, 0.045, 4, "#F2C854", pos=(0, -0.165, 0.04))
    add_gem("TowGem", 0.082, 0.14, 6, "#C86EFF", glow=True, pos=(0, -0.19, 0.04))
    export_weapon("tower_shield")


# ===========================================================================
# 3. FOUR CLASSIC STORY / DUNGEON WEAPONS (ItemDB DEFS)
# ===========================================================================

def build_story_weapons():
    # 13. dagger_traveler (Dao Găm Lữ Khách — crisp steel & leather ranger dagger)
    clear_scene()
    add_grip(0.26, 0.040, "#6E482C", "#D4A446", z_center=0.0, rings_n=3)
    add_box("TravGuard", (0.24, 0.07, 0.052), "#D4A446", pos=(0, 0, 0.15), bevel=0.012)
    add_blade("TravBlade", [
        (0.17, 0.072, 0.030, 0.0), (0.48, 0.062, 0.026, 0.0), (0.86, 0.0, 0.0, 0.0)
    ], "#C4D2E2")
    add_blade("TravFuller", [(0.22, 0.025, 0.034, 0.0), (0.62, 0.0, 0.0, 0.0)], "#7E94AE")
    export_weapon("dagger_traveler")

    # 14. axe_terracotta (Rìu Đất Nung — terracotta-copper bearded war axe, cutting blade on +X!)
    clear_scene()
    add_cyl("AxeShaft", 0.040, 0.044, 1.32, 10, "#5C3C24", pos=(0, 0, 0.34))
    add_grip(0.36, 0.048, "#462C1A", "#C87242", z_center=0.0, rings_n=3)
    add_box("AxeCollar", (0.14, 0.11, 0.24), "#7C4E38", pos=(0, 0, 0.86), bevel=0.016)
    # Bearded terracotta-copper axe blade facing +X!
    add_blade("AxeBlade", [
        (0.58, 0.04, 0.02, 0.28),
        (0.72, 0.16, 0.042, 0.20),
        (0.92, 0.18, 0.046, 0.18),
        (1.06, 0.04, 0.02, 0.28),
    ], "#C8683C")
    add_blade("AxeEdge", [
        (0.62, 0.045, 0.032, 0.34),
        (0.84, 0.055, 0.036, 0.36),
        (1.04, 0.035, 0.028, 0.34),
    ], "#F0A868")
    export_weapon("axe_terracotta")

    # 15. sword_mistblue (Kiếm Lam Vụ — tempered mist-blue forest blade with gold-leaf guard)
    clear_scene()
    add_grip(0.34, 0.042, "#385242", "#E0B44A", z_center=0.0, rings_n=3)
    add_box("MistGuard", (0.42, 0.08, 0.068), "#E0B44A", pos=(0, 0, 0.19), bevel=0.014)
    add_gem("MistGuardGem", 0.058, 0.095, 6, "#62E8FF", glow=True, pos=(0, 0, 0.19))
    add_blade("MistBlade", [
        (0.22, 0.095, 0.036, 0.0), (0.88, 0.088, 0.032, 0.0), (1.28, 0.055, 0.022, 0.0), (1.44, 0.0, 0.0, 0.0)
    ], "#7CC4E0")
    add_blade("MistCore", [(0.28, 0.036, 0.042, 0.0), (1.16, 0.0, 0.0, 0.0)], "#68F0FF", glow=True)
    export_weapon("sword_mistblue")

    # 16. sword_ancient (Kiếm Cổ Ngữ — legendary winged celestial sky-rune broadsword!)
    clear_scene()
    add_grip(0.38, 0.046, "#26365C", "#F4C84E", z_center=0.0, rings_n=4)
    add_box("AncGuard", (0.50, 0.095, 0.085), "#F4C84E", pos=(0, 0, 0.21), bevel=0.016)
    for sgn in (-1.0, 1.0):
        add_horn(f"AncWing_{sgn}", 0.044, 0.24, sgn * 0.10, 0.0, "#F4C84E",
                 pos=(sgn * 0.20, 0, 0.22), rot=(0, sgn * 0.65, 0), segs=5, sides=6)
    add_gem("AncGem", 0.075, 0.13, 8, "#72ECFF", glow=True, pos=(0, 0, 0.21))
    add_blade("AncBlade", [
        (0.24, 0.125, 0.044, 0.0), (0.98, 0.115, 0.040, 0.0), (1.42, 0.072, 0.028, 0.0), (1.62, 0.0, 0.0, 0.0)
    ], "#DCE8FA")
    add_blade("AncRune", [
        (0.30, 0.048, 0.052, 0.0), (1.06, 0.044, 0.048, 0.0), (1.42, 0.0, 0.0, 0.0)
    ], "#66E8FF", glow=True)
    export_weapon("sword_ancient")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_signature_weapons()
    build_shields()
    build_story_weapons()
    print("[SUCCESS] Built and exported all 16 stylized 3D legendary weapons & shields!")


if __name__ == "__main__":
    main()
