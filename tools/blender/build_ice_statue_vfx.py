"""Build stylized 3D Glacial Ice Decoy VFX assets for Tượng Băng Thế Thân (mage_martial_2_04 & 2_12).

Outputs (into assets/vfx/custom/):
  - ice_decoy_statue.glb : Sculpted faceted frozen-mage effigy on a crystalline frost plinth
                           with angular wizard hat, cloak folds, crossed arms holding a crystal orb,
                           icicle collar, and deep sapphire -> glacier cyan -> frost-white vertex colors.
  - ice_decoy_trail.glb  : Tapered jagged glacier-ice ribbon (8m length along -Z) with sculpted
                           asymmetric frost ridges & edge crystals (replaces flat BoxMesh plank).
  - ice_decoy_shard.glb  : Faceted crystalline shatter shard with sapphire-to-frost gradient.

Run headless:
  blender --background --python tools/blender/build_ice_statue_vfx.py
"""
import math
import os
import random
import bpy
import bmesh
from mathutils import Matrix, Vector

OUT_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vfx", "custom")
)
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def lerp_col(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return (
        c1[0] + (c2[0] - c1[0]) * t,
        c1[1] + (c2[1] - c1[1]) * t,
        c1[2] + (c2[2] - c1[2]) * t,
        1.0,
    )


# Rich glacial palette tuned for bright daylight (deep sapphire shadow -> crisp ice cyan -> frost tip)
COL_ABYSS = (0.04, 0.16, 0.44)
COL_SAPPHIRE = (0.10, 0.38, 0.76)
COL_GLACIER = (0.24, 0.72, 0.96)
COL_CYAN = (0.54, 0.92, 1.00)
COL_FROST = (0.90, 0.99, 1.00)


def ice_gradient(u):
    """Map u in [0..1] across deep glacier sapphire -> bright cyan -> crisp frost tip."""
    u = max(0.0, min(1.0, u))
    if u < 0.34:
        return lerp_col(COL_ABYSS, COL_SAPPHIRE, u / 0.34)
    if u < 0.70:
        return lerp_col(COL_SAPPHIRE, COL_GLACIER, (u - 0.34) / 0.36)
    if u < 0.91:
        return lerp_col(COL_GLACIER, COL_CYAN, (u - 0.70) / 0.21)
    return lerp_col(COL_CYAN, COL_FROST, (u - 0.91) / 0.09)


def add_prism(bm, rings, cap_bottom=True, cap_top=True, twist=0.0):
    """Add a faceted lofted solid from rings: list of (z, rx, ry, segs, rot_offset, cx, cy)."""
    ring_verts = []
    for idx, (z, rx, ry, segs, rot_off, cx, cy) in enumerate(rings):
        verts = []
        for s in range(segs):
            ang = rot_off + twist * idx + (2.0 * math.pi * s) / segs
            x = cx + math.cos(ang) * rx
            y = cy + math.sin(ang) * ry
            verts.append(bm.verts.new((x, y, z)))
        ring_verts.append(verts)

    for r in range(len(ring_verts) - 1):
        a = ring_verts[r]
        b = ring_verts[r + 1]
        n = len(a)
        for s in range(n):
            ns = (s + 1) % n
            try:
                bm.faces.new((a[s], a[ns], b[ns], b[s]))
            except ValueError:
                pass

    if cap_bottom and len(ring_verts[0]) >= 3:
        try:
            bm.faces.new(list(reversed(ring_verts[0])))
        except ValueError:
            pass
    if cap_top and len(ring_verts[-1]) >= 3:
        try:
            bm.faces.new(ring_verts[-1])
        except ValueError:
            pass
    return ring_verts


def add_crystal_spike(bm, base_pos, direction, length, radius, sides=5, taper=0.14):
    """Add a sharp faceted hexagonal/pentagonal glacial ice crystal spire."""
    d = direction.normalized()
    ref = Vector((1, 0, 0)) if abs(d.z) > 0.92 else Vector((0, 0, 1))
    u = ref.cross(d).normalized()
    v = d.cross(u).normalized()

    p0 = base_pos
    p1 = base_pos + d * (length * 0.68)
    tip = base_pos + d * length

    v_bot = []
    v_mid = []
    for i in range(sides):
        ang = (2.0 * math.pi * i) / sides
        ca, sa = math.cos(ang), math.sin(ang)
        r_var = 0.85 + 0.28 * ((i % 2) * 1.0)
        v_bot.append(bm.verts.new(p0 + (u * ca + v * sa) * (radius * r_var)))
        v_mid.append(bm.verts.new(p1 + (u * ca + v * sa) * (radius * r_var * (1.0 - taper))))
    v_tip = bm.verts.new(tip)

    for i in range(sides):
        ni = (i + 1) % sides
        try:
            bm.faces.new((v_bot[i], v_bot[ni], v_mid[ni], v_mid[i]))
            bm.faces.new((v_mid[i], v_mid[ni], v_tip))
        except ValueError:
            pass
    try:
        bm.faces.new(list(reversed(v_bot)))
    except ValueError:
        pass


def add_octa_gem(bm, center, rx, ry, rz):
    """Add a crisp faceted diamond/crystal orb."""
    top = bm.verts.new(center + Vector((0, 0, rz)))
    bot = bm.verts.new(center + Vector((0, 0, -rz)))
    ring = []
    for i in range(6):
        ang = (2.0 * math.pi * i) / 6.0
        ring.append(bm.verts.new(center + Vector((math.cos(ang) * rx, math.sin(ang) * ry, 0.0))))
    for i in range(6):
        ni = (i + 1) % 6
        bm.faces.new((ring[i], ring[ni], top))
        bm.faces.new((ring[ni], ring[i], bot))


def finalize_and_export(bm, name, filename, color_fn):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    # Keep sharp faceted crystal normals (flat shading!)
    for poly in mesh.polygons:
        poly.use_smooth = False

    col_attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for poly in mesh.polygons:
        n = poly.normal
        for loop_idx in poly.loop_indices:
            v = mesh.vertices[mesh.loops[loop_idx].vertex_index].co
            col_attr.data[loop_idx].color = color_fn(v, n)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    # Material with vertex color base (Godot overrides with frost_crystal_vfx.gdshader)
    mat = bpy.data.materials.new(name + "_Mat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    vc = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    mat.node_tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    obj.data.materials.append(mat)

    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_normals=True,
        export_yup=True,
    )
    print(f"[build_ice_statue_vfx] exported {filename} ({len(mesh.polygons)} polys)")


# =====================================================================
# 1. SCULPTED FROZEN MAGE DECOY STATUE (ice_decoy_statue.glb)
#    Blender Z-up: +Y exports to Godot -Z (FORWARD!), -Y exports to Godot +Z (BACK!)
# =====================================================================
def build_ice_decoy_statue():
    clear_scene()
    bm = bmesh.new()

    # A. Stepped Hexagonal Glacial Pedestal (z = 0.0 -> 0.28)
    add_prism(bm, [
        (0.00, 0.90, 0.90, 6, 0.0, 0.0, 0.0),
        (0.14, 0.80, 0.80, 6, 0.0, 0.0, 0.0),
        (0.26, 0.64, 0.64, 6, math.pi / 6.0, 0.0, 0.0),
    ])

    # B. 6 Outward Glacial Crystal Buttresses around the plinth
    for i in range(6):
        ang = (2.0 * math.pi * i) / 6.0 + 0.18
        ca, sa = math.cos(ang), math.sin(ang)
        base = Vector((ca * 0.52, sa * 0.52, 0.04))
        length = 0.82 if i % 2 == 0 else 0.58
        dir_v = Vector((ca * 0.44, sa * 0.44, 0.88))
        add_crystal_spike(bm, base, dir_v, length, 0.17 if i % 2 == 0 else 0.12, sides=5)

    # C. Sculpted Mage Robe & Cloak (z = 0.20 -> 1.18) with faceted angular hem
    add_prism(bm, [
        (0.20, 0.60, 0.54, 8, math.pi / 8.0, 0.0, -0.04),
        (0.56, 0.48, 0.44, 8, math.pi / 8.0, 0.0, -0.02),
        (0.94, 0.36, 0.32, 8, math.pi / 8.0, 0.0, 0.00),
        (1.18, 0.48, 0.36, 8, math.pi / 8.0, 0.0, 0.02),
    ])

    # D. Jagged Glacial Mantle / Shoulder Pauldrons & Forward Arms
    for side in (-1.0, 1.0):
        # Broad crystalline shoulder mantle (gives heroic top-down silhouette)
        add_crystal_spike(
            bm,
            Vector((side * 0.36, -0.04, 1.08)),
            Vector((side * 0.70, -0.16, 0.68)),
            0.58, 0.17, sides=5,
        )
        # Sleeve & forearm reaching FORWARD (+Y in Blender -> -Z in Godot) toward crystal orb
        add_crystal_spike(
            bm,
            Vector((side * 0.40, 0.02, 1.06)),
            Vector((-side * 0.36, 0.80, -0.30)),
            0.54, 0.14, sides=6, taper=0.22,
        )

    # Rear crystalline cape crest (-Y back in Blender -> +Z back in Godot)
    for i, (dx, dz, ln) in enumerate([(-0.24, 0.96, 0.72), (0.0, 1.04, 0.92), (0.24, 0.96, 0.72)]):
        add_crystal_spike(
            bm,
            Vector((dx, -0.26, dz)),
            Vector((dx * 0.7, -0.54, 0.82)),
            ln, 0.13 if i != 1 else 0.16, sides=5,
        )

    # E. Chibi Head & Iconic Broad Crooked Wizard Hat (z = 1.18 -> 2.52)
    add_prism(bm, [
        (1.18, 0.25, 0.25, 8, 0.0, 0.0, 0.02),
        (1.38, 0.35, 0.33, 8, 0.0, 0.0, 0.02),
        (1.58, 0.31, 0.29, 8, 0.0, 0.0, 0.02),
        (1.68, 0.16, 0.16, 8, 0.0, 0.0, 0.02),
    ])

    # Wide crystalline Wizard Hat Brim & tall curved spire (crooked tip leans back -Y)
    add_prism(bm, [
        (1.56, 0.88, 0.84, 8, math.pi / 8.0, 0.0, 0.00),
        (1.66, 0.92, 0.88, 8, math.pi / 8.0, 0.0, 0.00),
        (1.74, 0.46, 0.44, 8, math.pi / 8.0, 0.0, -0.02),
        (2.00, 0.30, 0.30, 8, math.pi / 8.0, 0.0, -0.08),
        (2.26, 0.16, 0.16, 8, math.pi / 8.0, 0.05, -0.18),
        (2.52, 0.03, 0.03, 8, math.pi / 8.0, 0.12, -0.30),
    ])

    # F. Hovering Glowing Frost Core Orb held in front of chest (+Y forward -> -Z in Godot)
    add_octa_gem(bm, Vector((0.0, 0.46, 0.98)), 0.20, 0.20, 0.28)

    # G. Floating orbiting crystal accents flanking the hat/shoulders
    for side in (-1.0, 1.0):
        add_octa_gem(bm, Vector((side * 0.74, 0.12, 1.40)), 0.09, 0.09, 0.20)

    def statue_color(v, n):
        # Deep sapphire shadow at plinth & lower robe -> vivid glacier cyan -> crisp frost orb & tip
        u_h = max(0.0, min(1.0, v.z / 2.48))
        # Glowing crystal orb held in front
        if (v - Vector((0.0, 0.46, 0.98))).length < 0.32:
            return lerp_col(COL_CYAN, COL_FROST, 0.82)
        # Iconic dark sapphire crystalline hat band right above the brim (z = 1.66..1.80) so wizard hat reads instantly!
        if 1.66 < v.z < 1.82 and math.hypot(v.x, v.y) < 0.52:
            return lerp_col(COL_ABYSS, COL_SAPPHIRE, 0.25)
        # Keep pedestal base and lower robe deep sapphire for strong figure-ground contrast
        if v.z < 0.34:
            return lerp_col(COL_ABYSS, COL_SAPPHIRE, 0.40 + max(0.0, n.z) * 0.32)
        up_bias = max(0.0, n.z) * 0.22
        side_rim = (1.0 - abs(n.y)) * 0.08
        return ice_gradient(u_h * 0.76 + up_bias + side_rim)

    finalize_and_export(bm, "IceDecoyStatue", "ice_decoy_statue.glb", statue_color)


# =====================================================================
# 2. SCULPTED ORGANIC GLACIER ICE TRAIL (ice_decoy_trail.glb)
#    Length = 8.0m along +Y in Blender (= -Z FORWARD in Godot!), 0..+8m
# =====================================================================
def build_ice_decoy_trail():
    clear_scene()
    bm = bmesh.new()
    rng = random.Random(20429)

    # Interlocking jagged faceted glacier ice slabs (instead of a smooth rectangular ribbon!)
    length = 8.0
    slab_specs = [
        # (u_center, x_off, half_len, half_w, height, yaw_deg)
        (0.08,  0.00, 0.82, 0.96, 0.10,  4.0),
        (0.20,  0.14, 0.88, 0.84, 0.11, -9.0),
        (0.33, -0.16, 0.92, 0.80, 0.10, 11.0),
        (0.47,  0.12, 0.90, 0.74, 0.09, -7.0),
        (0.61, -0.14, 0.86, 0.66, 0.09,  9.0),
        (0.75,  0.08, 0.80, 0.54, 0.08, -6.0),
        (0.89, -0.04, 0.72, 0.38, 0.07,  4.0),
    ]
    for u, x_off, hl, hw, h, yaw_deg in slab_specs:
        cy = u * length
        yaw = math.radians(yaw_deg)
        ca, sa = math.cos(yaw), math.sin(yaw)
        # 6-sided jagged irregular crystal plate per slab (beveled diamond/hex shard)
        pts = [
            (0.0,       hl * 1.15),
            (hw * 0.92, hl * 0.38),
            (hw * 0.78, -hl * 0.58),
            (0.0,      -hl * 1.05),
            (-hw * 0.86, -hl * 0.44),
            (-hw * 0.96, hl * 0.46),
        ]
        bot_v = []
        top_v = []
        for px, py in pts:
            rx = px * ca - py * sa + x_off
            ry = px * sa + py * ca + cy
            bot_v.append(bm.verts.new((rx, ry, 0.01)))
            top_v.append(bm.verts.new((rx * 0.78 + x_off * 0.22, ry * 0.82 + cy * 0.18, h)))
        center_top = bm.verts.new((x_off, cy, h * 1.38))
        n_pts = len(pts)
        for i in range(n_pts):
            ni = (i + 1) % n_pts
            bm.faces.new((bot_v[i], bot_v[ni], top_v[ni], top_v[i]))
            bm.faces.new((top_v[i], top_v[ni], center_top))

    # 6 Bold asymmetrical glacial crystal spire clusters erupting along the jagged edges
    clusters = [
        (0.14,  1.0, 0.84, 0.72, 0.16),
        (0.28, -1.0, 0.86, 0.84, 0.17),
        (0.45,  1.0, 0.76, 0.74, 0.15),
        (0.60, -1.0, 0.68, 0.64, 0.14),
        (0.76,  1.0, 0.56, 0.56, 0.12),
        (0.90, -1.0, 0.42, 0.48, 0.11),
    ]
    for u, side, x_off, ln, rad in clusters:
        y = u * length
        x = side * x_off
        add_crystal_spike(
            bm,
            Vector((x, y, 0.01)),
            Vector((side * 0.44, 0.36, 0.82)),
            ln, rad, sides=5,
        )
        add_crystal_spike(
            bm,
            Vector((x - side * 0.18, y - 0.24, 0.01)),
            Vector((side * 0.66, -0.10, 0.74)),
            ln * 0.60, rad * 0.72, sides=5,
        )

    def trail_color(v, n):
        # Rich deep sapphire ice slabs with bright cyan-frost bevel crests & crystal tips
        h_u = min(1.0, v.z / 0.76)
        if v.z < 0.12:
            return lerp_col(COL_ABYSS, COL_SAPPHIRE, 0.28 + max(0.0, n.z) * 0.42)
        if v.z < 0.20:
            return lerp_col(COL_SAPPHIRE, COL_GLACIER, 0.55)
        return ice_gradient(0.28 + h_u * 0.72)

    finalize_and_export(bm, "IceDecoyTrail", "ice_decoy_trail.glb", trail_color)


# =====================================================================
# 3. SCULPTED SHATTER ICE SHARD (ice_decoy_shard.glb)
# =====================================================================
def build_ice_decoy_shard():
    clear_scene()
    bm = bmesh.new()
    # Asymmetric sharp faceted glacial crystal shard centered near origin
    top = bm.verts.new((0.02, 0.01, 0.38))
    bot = bm.verts.new((-0.02, -0.01, -0.26))
    mid_ring = []
    radii = [0.16, 0.11, 0.18, 0.13, 0.15]
    for i in range(5):
        ang = (2.0 * math.pi * i) / 5.0
        r = radii[i]
        mid_ring.append(bm.verts.new((math.cos(ang) * r, math.sin(ang) * r, 0.04 + (i % 2) * 0.04)))
    for i in range(5):
        ni = (i + 1) % 5
        bm.faces.new((mid_ring[i], mid_ring[ni], top))
        bm.faces.new((mid_ring[ni], mid_ring[i], bot))

    def shard_color(v, n):
        u = max(0.0, min(1.0, (v.z + 0.26) / 0.64))
        return ice_gradient(0.22 + u * 0.78)

    finalize_and_export(bm, "IceDecoyShard", "ice_decoy_shard.glb", shard_color)


if __name__ == "__main__":
    build_ice_decoy_statue()
    build_ice_decoy_trail()
    build_ice_decoy_shard()
    print("[build_ice_statue_vfx] DONE")
