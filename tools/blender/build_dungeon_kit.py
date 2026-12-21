"""
Build 15 stylized 3D modular dungeon architecture & biome hero prop GLBs in Blender 5.3.1:
  Architecture (4m grid, Godot Y-up, Blender Z-up -> glTF converts Z-up to Y-up automatically):
    1. dng_floor_stone.glb         - 4x4m beveled stylized flagstone mosaic tile
    2. dng_floor_focal.glb         - 4x4m octagonal rune medallion centerpiece slab (glowing ring)
    3. dng_wall_segment.glb        - 4x3.8m battered dungeon wall w/ recessed gothic arch niche
    4. dng_wall_pillar.glb         - 4x3.8m fortified wall w/ fluted buttress pilaster & rune crystal
    5. dng_wall_archway.glb        - 4x3.8m sculpted doorway arch (3.35m clear span) w/ keystone
    6. dng_column_grand.glb        - Octagonal stylized dungeon column (h=3.8m) w/ glowing rune band
    7. dng_brazier.glb             - Forged-iron tripod brazier bowl w/ glowing ember core
    8. dng_gate_portcullis.glb     - 3.35x2.9m forged iron spiked portcullis w/ glowing rune seal
    9. dng_boss_throne_arch.glb    - 12x5.4m monumental Boss Sanctuary back-wall arch & obelisks
   10. dng_world_portal.glb        - 4.8x4.6m overworld monumental dungeon entrance arch
  Biome Hero Props (signature visual identity per dungeon):
   11. dng_prop_coral_anchor.glb      - Ship anchor & bioluminescent coral (Coast / Isles)
   12. dng_prop_mushroom_cluster.glb  - Giant glowing mushrooms on mossy stone (Mushroom / Swamp)
   13. dng_prop_ice_crystal.glb       - Faceted glacial ice crystal cluster (Snow / Lighthouse)
   14. dng_prop_star_obelisk.glb      - Ancient gilded celestial obelisk w/ prism (Peak / Temple)
   15. dng_prop_lava_vent.glb         - Jagged volcanic obsidian caldera w/ magma core (Highland)

Vertex Color Alpha Convention (matches prototype/shaders/toon.gdshader):
  a = 1.0 -> standard stylized 3-band toon surface (stone/metal/wood)
  a = 0.5 -> self-illuminated emissive rune / ember / crystal / mushroom glow!

Run:
  blender --background --factory-startup --python tools/blender/build_dungeon_kit.py
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "custom", "dungeons")
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(col, alpha=1.0):
    return (col[0] ** 2.2, col[1] ** 2.2, col[2] ** 2.2, alpha)


def set_vcol(bm, layer, face, col, alpha=1.0):
    rgba = lin(col, alpha)
    for loop in face.loops:
        loop[layer] = rgba


def add_box(bm, vcol_layer, center, size, col, rot_euler=(0.0, 0.0, 0.0), alpha=1.0, top_boost=1.08, bot_dim=0.86):
    uv_layer = bm.loops.layers.uv.verify()
    mat = Matrix.Translation(Vector(center)) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    for f in bm.faces:
        if all(v in verts for v in f.verts):
            nz = f.normal.z
            mult = top_boost if nz > 0.5 else (bot_dim if nz < -0.5 else 1.0)
            c = (min(1.0, col[0] * mult), min(1.0, col[1] * mult), min(1.0, col[2] * mult))
            set_vcol(bm, vcol_layer, f, c, alpha)
            for idx, loop in enumerate(f.loops):
                loop[uv_layer].uv = ((idx in (1, 2)) * 1.0, (idx >= 2) * 1.0)


def add_beveled_slab(bm, vcol_layer, center, size, bevel, col, alpha=1.0):
    """Box with tapered top rim for crisp stylized stone/slab highlight catch."""
    cx, cy, cz = center
    sx, sy, sz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    bx, by = max(0.01, sx - bevel), max(0.01, sy - bevel)
    rings = [
        [Vector((cx - sx, cy - sy, cz - sz)), Vector((cx + sx, cy - sy, cz - sz)),
         Vector((cx + sx, cy + sy, cz - sz)), Vector((cx - sx, cy + sy, cz - sz))],
        [Vector((cx - sx, cy - sy, cz + sz - bevel)), Vector((cx + sx, cy - sy, cz + sz - bevel)),
         Vector((cx + sx, cy + sy, cz + sz - bevel)), Vector((cx - sx, cy + sy, cz + sz - bevel))],
        [Vector((cx - bx, cy - by, cz + sz)), Vector((cx + bx, cy - by, cz + sz)),
         Vector((cx + bx, cy + by, cz + sz)), Vector((cx - bx, cy + by, cz + sz))],
    ]
    c_bot = (col[0] * 0.80, col[1] * 0.80, col[2] * 0.82)
    c_mid = col
    c_top = (min(1.0, col[0] * 1.08), min(1.0, col[1] * 1.08), min(1.0, col[2] * 1.06))
    add_loft(bm, vcol_layer, rings, [c_bot, c_mid, c_top], cap_start=True, cap_end=True, alphas=[alpha, alpha, alpha])


def add_loft(bm, vcol_layer, rings, colors, cap_start=True, cap_end=True, alphas=None):
    uv_layer = bm.loops.layers.uv.verify()
    n_rings = len(rings)
    n_seg = len(rings[0])
    if alphas is None:
        alphas = [1.0] * n_rings
    ring_verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    for r in range(n_rings - 1):
        v0 = r / max(1, n_rings - 1)
        v1 = (r + 1) / max(1, n_rings - 1)
        c0 = lin(colors[r], alphas[r])
        c1 = lin(colors[r + 1], alphas[r + 1])
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            vs = [ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]]
            try:
                f = bm.faces.new(vs)
            except ValueError:
                continue
            u0, u1 = s / n_seg, (s + 1) / n_seg
            for loop, uv, c in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], [c0, c0, c1, c1]):
                loop[uv_layer].uv = uv
                loop[vcol_layer] = c
    if cap_start and n_seg >= 3:
        try:
            f = bm.faces.new(list(reversed(ring_verts[0])))
            set_vcol(bm, vcol_layer, f, colors[0], alphas[0])
        except ValueError:
            pass
    if cap_end and n_seg >= 3:
        try:
            f = bm.faces.new(ring_verts[-1])
            set_vcol(bm, vcol_layer, f, colors[-1], alphas[-1])
        except ValueError:
            pass


def add_cyl_loft(bm, vcol_layer, center_xy, specs, n_seg=8, rot_off=0.0):
    """specs: list of (z, radius, col, alpha)"""
    cx, cy = center_xy
    rings, cols, alphas = [], [], []
    for z, r, col, alpha in specs:
        rings.append([
            Vector((cx + math.cos(rot_off + i * math.tau / n_seg) * r,
                    cy + math.sin(rot_off + i * math.tau / n_seg) * r, z))
            for i in range(n_seg)
        ])
        cols.append(col)
        alphas.append(alpha)
    add_loft(bm, vcol_layer, rings, cols, cap_start=True, cap_end=True, alphas=alphas)


def finalize_and_export(name, bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    if "Col" in mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]
        mesh.color_attributes.render_color_index = mesh.color_attributes.find("Col")
    mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))

    mat = bpy.data.materials.new(name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.82
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mesh.materials.append(mat)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_texcoords=True,
        export_normals=True,
    )
    print(f"[DNG] {name:30s} | tris={tris:4d} verts={len(mesh.vertices):4d} -> {out_path}")


# ------------------------------------------------------------------------------
# 1. FLOOR STONE (4x4m beveled stylized flagstone mosaic)
# ------------------------------------------------------------------------------
def build_floor_stone():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Recessed dark mortar bed (4x4m, top at z=-0.02)
    add_box(bm, vcol, (0, 0, -0.14), (4.0, 4.0, 0.24), (0.44, 0.42, 0.45))

    # 6 hand-laid asymmetric beveled flagstones (top at z=+0.05..+0.07)
    slabs = [
        ((-1.02, -1.02, 0.00), (1.84, 1.82, 0.11), (0.88, 0.86, 0.84)),
        (( 0.98, -1.25, 0.00), (1.88, 1.34, 0.10), (0.78, 0.77, 0.76)),
        (( 0.98,  0.12, 0.00), (1.86, 1.16, 0.12), (0.92, 0.90, 0.87)),
        ((-1.25,  0.96, 0.00), (1.36, 1.86, 0.10), (0.82, 0.81, 0.80)),
        (( 0.08,  1.26, 0.00), (1.14, 1.30, 0.11), (0.76, 0.75, 0.74)),
        (( 1.32,  1.28, 0.00), (1.18, 1.24, 0.10), (0.86, 0.84, 0.82)),
    ]
    for pos, sz, col in slabs:
        add_beveled_slab(bm, vcol, pos, sz, 0.06, col)

    finalize_and_export("dng_floor_stone", bm)


# ------------------------------------------------------------------------------
# 2. FLOOR FOCAL (4x4m octagonal medallion centerpiece w/ glowing rune ring)
# ------------------------------------------------------------------------------
def build_floor_focal():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Outer frame slab
    add_box(bm, vcol, (0, 0, -0.10), (4.0, 4.0, 0.20), (0.58, 0.56, 0.56))
    # 4 corner beveled tiles
    for sx in (-1.38, 1.38):
        for sy in (-1.38, 1.38):
            add_beveled_slab(bm, vcol, (sx, sy, 0.01), (1.14, 1.14, 0.10), 0.05, (0.82, 0.80, 0.78))

    # Octagonal raised stone ring border
    add_cyl_loft(bm, vcol, (0, 0), [
        (-0.02, 1.62, (0.64, 0.62, 0.60), 1.0),
        ( 0.06, 1.56, (0.90, 0.86, 0.80), 1.0),
        ( 0.08, 1.30, (0.94, 0.90, 0.84), 1.0),
        ( 0.03, 1.24, (0.50, 0.48, 0.50), 1.0),
    ], n_seg=8, rot_off=math.pi / 8.0)

    # Glowing inner rune ring (a=0.5 -> emissive in toon.gdshader!)
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.02, 1.20, (0.96, 0.96, 0.96), 0.5),
        (0.06, 1.06, (1.00, 1.00, 1.00), 0.5),
        (0.06, 0.88, (0.96, 0.96, 0.96), 0.5),
        (0.02, 0.82, (0.52, 0.50, 0.52), 1.0),
    ], n_seg=8, rot_off=math.pi / 8.0)

    # Center carved emblem stone
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.01, 0.78, (0.74, 0.72, 0.70), 1.0),
        (0.07, 0.66, (0.88, 0.86, 0.82), 1.0),
        (0.09, 0.30, (1.00, 1.00, 1.00), 0.5),
    ], n_seg=8, rot_off=math.pi / 8.0)

    finalize_and_export("dng_floor_focal", bm)


# ------------------------------------------------------------------------------
# 3. WALL SEGMENT (4m wide x 3.8m tall, centered at X=0, Y=0, base Z=0)
# ------------------------------------------------------------------------------
def build_wall_segment():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Heavy battered plinth base (z=0..0.72)
    add_beveled_slab(bm, vcol, (0, 0, 0.36), (4.0, 0.86, 0.72), 0.08, (0.64, 0.62, 0.62))
    # Main recessed wall core (z=0.68..3.35)
    add_box(bm, vcol, (0, 0, 2.02), (3.96, 0.58, 2.68), (0.78, 0.76, 0.74))
    # Twin framing vertical stone piers flanking recessed gothic niche
    for sx in (-1.62, 1.62):
        add_beveled_slab(bm, vcol, (sx, 0, 2.05), (0.74, 0.80, 2.66), 0.06, (0.88, 0.85, 0.82))
    # Stepped gothic niche lintel & decorative stone masonry blocks
    add_beveled_slab(bm, vcol, (0, 0.04, 3.05), (2.60, 0.74, 0.44), 0.05, (0.84, 0.82, 0.80))
    add_beveled_slab(bm, vcol, (-0.55, 0.06, 1.65), (0.95, 0.66, 0.48), 0.04, (0.84, 0.82, 0.78))
    add_beveled_slab(bm, vcol, ( 0.62, 0.06, 2.25), (0.88, 0.66, 0.46), 0.04, (0.86, 0.83, 0.80))
    # Heavy overhanging cornice crown (z=3.35..3.82)
    add_beveled_slab(bm, vcol, (0, 0, 3.58), (4.04, 0.94, 0.46), 0.08, (0.92, 0.89, 0.85))

    finalize_and_export("dng_wall_segment", bm)


# ------------------------------------------------------------------------------
# 4. WALL PILLAR (4m wide x 3.85m tall, heavy central buttress + glowing rune)
# ------------------------------------------------------------------------------
def build_wall_pillar():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Plinth + backing wall + cornice
    add_beveled_slab(bm, vcol, (0, 0, 0.36), (4.0, 0.86, 0.72), 0.08, (0.64, 0.62, 0.62))
    add_box(bm, vcol, (0, 0, 2.02), (3.96, 0.60, 2.68), (0.76, 0.74, 0.72))
    add_beveled_slab(bm, vcol, (0, 0, 3.58), (4.04, 0.94, 0.46), 0.08, (0.90, 0.88, 0.84))

    # Central protruding octagonal buttress pilaster
    add_beveled_slab(bm, vcol, (0, 0.08, 0.55), (1.18, 1.18, 1.05), 0.08, (0.74, 0.72, 0.70))
    add_beveled_slab(bm, vcol, (0, 0.06, 2.15), (0.94, 1.04, 2.35), 0.06, (0.88, 0.86, 0.82))
    add_beveled_slab(bm, vcol, (0, 0.08, 3.52), (1.22, 1.24, 0.58), 0.08, (0.94, 0.91, 0.86))

    # Glowing carved rune crystal inset on front & back of pilaster (a=0.5)
    for sy in (-0.54, 0.64):
        add_box(bm, vcol, (0, sy, 2.35), (0.28, 0.10, 0.68), (1.0, 1.0, 1.0), (0, 0, 0), alpha=0.5)

    finalize_and_export("dng_wall_pillar", bm)


# ------------------------------------------------------------------------------
# 5. WALL ARCHWAY (4m wide x 3.9m tall, 3.35m clear span for doors)
# ------------------------------------------------------------------------------
def build_wall_archway():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Twin carved doorway jambs at x = +-1.88 (leaves clear inner opening of 3.36m!)
    for sgn in (-1.0, 1.0):
        x = sgn * 1.92
        add_beveled_slab(bm, vcol, (x, 0, 0.35), (0.58, 1.08, 0.70), 0.06, (0.64, 0.62, 0.62))
        add_beveled_slab(bm, vcol, (x, 0, 1.85), (0.48, 0.96, 2.35), 0.05, (0.84, 0.82, 0.78))
        add_beveled_slab(bm, vcol, (x, 0, 3.12), (0.66, 1.12, 0.38), 0.06, (0.92, 0.89, 0.84))

    # Stepped arch header lintel spanning z=3.20..3.92
    add_beveled_slab(bm, vcol, (0, 0, 3.48), (4.40, 1.06, 0.56), 0.08, (0.88, 0.85, 0.80))
    add_beveled_slab(bm, vcol, (0, 0, 3.84), (3.40, 1.14, 0.34), 0.06, (0.94, 0.90, 0.84))

    # Trapezoidal carved keystone + glowing rune gem (a=0.5)
    add_beveled_slab(bm, vcol, (0, 0, 3.55), (0.72, 1.24, 0.76), 0.07, (0.96, 0.92, 0.86))
    for sy in (-0.64, 0.64):
        add_box(bm, vcol, (0, sy, 3.55), (0.28, 0.10, 0.34), (1.0, 1.0, 1.0), (0, math.pi * 0.25, 0), alpha=0.5)

    finalize_and_export("dng_wall_archway", bm)


# ------------------------------------------------------------------------------
# 6. COLUMN GRAND (octagonal fluted column, h=3.8m)
# ------------------------------------------------------------------------------
def build_column_grand():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 0.68, (0.58, 0.56, 0.56), 1.0),
        (0.32, 0.64, (0.72, 0.70, 0.68), 1.0),
        (0.50, 0.46, (0.82, 0.80, 0.78), 1.0),
        (1.65, 0.42, (0.86, 0.84, 0.80), 1.0),
        (1.75, 0.48, (1.00, 1.00, 1.00), 0.5),  # glowing rune collar
        (1.92, 0.48, (1.00, 1.00, 1.00), 0.5),
        (2.02, 0.42, (0.86, 0.84, 0.80), 1.0),
        (3.22, 0.46, (0.88, 0.85, 0.82), 1.0),
        (3.45, 0.66, (0.94, 0.90, 0.85), 1.0),
        (3.78, 0.70, (0.96, 0.92, 0.86), 1.0),
    ], n_seg=8, rot_off=math.pi / 8.0)

    finalize_and_export("dng_column_grand", bm)


# ------------------------------------------------------------------------------
# 7. BRAZIER (forged-iron tripod brazier bowl w/ glowing embers a=0.5)
# ------------------------------------------------------------------------------
def build_brazier():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Stepped iron base & flared fire basin
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 0.48, (0.20, 0.20, 0.24), 1.0),
        (0.16, 0.42, (0.28, 0.28, 0.32), 1.0),
        (0.24, 0.22, (0.22, 0.22, 0.26), 1.0),
        (1.05, 0.18, (0.26, 0.26, 0.30), 1.0),
        (1.18, 0.46, (0.34, 0.32, 0.36), 1.0),
        (1.42, 0.56, (0.42, 0.40, 0.44), 1.0),
        (1.48, 0.50, (0.30, 0.28, 0.32), 1.0),
        (1.36, 0.40, (0.22, 0.18, 0.18), 1.0),
    ], n_seg=8)

    # 4 forged iron corner claw prongs around bowl
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        add_box(bm, vcol, (math.cos(ang) * 0.52, math.sin(ang) * 0.52, 1.48), (0.10, 0.10, 0.34), (0.36, 0.34, 0.38), (0, 0, ang))

    # Glowing faceted coal / magic flame core (a=0.5 -> bright dungeon-tinted glow!)
    add_cyl_loft(bm, vcol, (0, 0), [
        (1.34, 0.38, (0.92, 0.92, 0.92), 0.5),
        (1.56, 0.32, (1.00, 1.00, 1.00), 0.5),
        (1.78, 0.04, (1.00, 1.00, 1.00), 0.5),
    ], n_seg=6)

    finalize_and_export("dng_brazier", bm)


# ------------------------------------------------------------------------------
# 8. GATE PORTCULLIS (3.35m wide x 2.9m tall spiked forged iron gate + rune lock)
# ------------------------------------------------------------------------------
def build_gate_portcullis():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # 7 spiked vertical iron bars
    for i in range(7):
        x = -1.50 + i * 0.50
        add_box(bm, vcol, (x, 0, 1.48), (0.11, 0.14, 2.76), (0.26, 0.26, 0.30))
        # Bottom spike tip
        add_cyl_loft(bm, vcol, (x, 0), [
            (0.00, 0.01, (0.48, 0.46, 0.50), 1.0),
            (0.16, 0.08, (0.30, 0.30, 0.34), 1.0),
        ], n_seg=4)

    # 3 heavy riveted horizontal crossbeams
    for z in (0.42, 1.48, 2.66):
        add_beveled_slab(bm, vcol, (0, 0, z), (3.32, 0.22, 0.20), 0.03, (0.34, 0.32, 0.36))

    # Central glowing diamond rune lock emblem (a=0.5)
    add_box(bm, vcol, (0, 0, 1.48), (0.58, 0.26, 0.58), (0.22, 0.22, 0.26), (0, math.pi * 0.25, 0))
    add_box(bm, vcol, (0, 0, 1.48), (0.34, 0.30, 0.34), (1.0, 1.0, 1.0), (0, math.pi * 0.25, 0), alpha=0.5)

    finalize_and_export("dng_gate_portcullis", bm)


# ------------------------------------------------------------------------------
# 9. BOSS THRONE ARCH (12m wide x 5.4m tall monumental Boss Arena focal back-wall)
# ------------------------------------------------------------------------------
def build_boss_throne_arch():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Stepped altar dais platform (width 9m, depth 2.6m, h=0.45m)
    add_beveled_slab(bm, vcol, (0, 0.55, 0.16), (9.4, 2.8, 0.32), 0.08, (0.64, 0.62, 0.60))
    add_beveled_slab(bm, vcol, (0, 0.35, 0.40), (7.6, 2.0, 0.24), 0.07, (0.78, 0.76, 0.72))

    # Twin giant carved obelisk pylons at x = +-4.2
    for sgn in (-1.0, 1.0):
        x = sgn * 4.1
        add_beveled_slab(bm, vcol, (x, 0, 0.65), (1.9, 1.9, 1.30), 0.10, (0.66, 0.64, 0.62))
        add_beveled_slab(bm, vcol, (x, 0, 2.75), (1.45, 1.45, 3.00), 0.08, (0.84, 0.81, 0.78))
        add_cyl_loft(bm, vcol, (x, 0), [
            (4.20, 0.92, (0.90, 0.87, 0.82), 1.0),
            (4.70, 0.72, (0.94, 0.90, 0.84), 1.0),
            (5.45, 0.05, (1.00, 1.00, 1.00), 0.5),
        ], n_seg=4, rot_off=math.pi * 0.25)
        # Vertical glowing rune strips on front of each pylon
        add_box(bm, vcol, (x, 0.76, 2.70), (0.24, 0.10, 2.15), (1.0, 1.0, 1.0), alpha=0.5)

    # Grand monumental overhanging arch lintel + horned crown
    add_beveled_slab(bm, vcol, (0, 0, 4.18), (9.8, 1.48, 0.84), 0.10, (0.86, 0.83, 0.78))
    add_beveled_slab(bm, vcol, (0, 0.12, 4.80), (6.6, 1.56, 0.54), 0.08, (0.92, 0.88, 0.82))

    # Monumental glowing boss crest emblem centered above throne (a=0.5)
    add_box(bm, vcol, (0, 0.20, 4.55), (1.35, 1.68, 1.35), (0.36, 0.34, 0.38), (0, math.pi * 0.25, 0))
    add_box(bm, vcol, (0, 0.32, 4.55), (0.82, 1.62, 0.82), (1.0, 1.0, 1.0), (0, math.pi * 0.25, 0), alpha=0.5)

    finalize_and_export("dng_boss_throne_arch", bm)


# ------------------------------------------------------------------------------
# 10. WORLD PORTAL (overworld monumental dungeon entrance arch, 4.8x4.6m)
# ------------------------------------------------------------------------------
def build_world_portal():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Stepped stone entrance threshold
    add_beveled_slab(bm, vcol, (0, 0.25, 0.14), (5.2, 2.4, 0.28), 0.07, (0.64, 0.62, 0.60))

    # Twin carved monolith pillars flanking 2.5m portal opening
    for sgn in (-1.0, 1.0):
        x = sgn * 1.85
        add_beveled_slab(bm, vcol, (x, 0, 0.60), (1.28, 1.36, 0.90), 0.08, (0.68, 0.66, 0.64))
        add_beveled_slab(bm, vcol, (x, 0, 2.25), (0.98, 1.08, 2.55), 0.06, (0.86, 0.83, 0.78))
        add_beveled_slab(bm, vcol, (x, 0, 3.62), (1.26, 1.32, 0.42), 0.07, (0.92, 0.89, 0.84))
        add_box(bm, vcol, (x, 0.56, 2.20), (0.20, 0.08, 1.65), (1.0, 1.0, 1.0), alpha=0.5)

    # Stepped horned portal crown + glowing keystone
    add_beveled_slab(bm, vcol, (0, 0, 3.92), (5.0, 1.28, 0.66), 0.08, (0.88, 0.85, 0.80))
    add_beveled_slab(bm, vcol, (0, 0, 4.38), (3.1, 1.18, 0.42), 0.06, (0.94, 0.90, 0.85))
    add_box(bm, vcol, (0, 0.14, 4.10), (0.66, 1.32, 0.66), (1.0, 1.0, 1.0), (0, math.pi * 0.25, 0), alpha=0.5)

    finalize_and_export("dng_world_portal", bm)


# ------------------------------------------------------------------------------
# 11. PROP: CORAL & SHIP ANCHOR (Coast Grotto / Isles Fortress)
# ------------------------------------------------------------------------------
def build_prop_coral_anchor():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Sea-worn coastal rock mound
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 1.10, (0.20, 0.26, 0.30), 1.0),
        (0.32, 0.92, (0.26, 0.34, 0.38), 1.0),
        (0.55, 0.56, (0.30, 0.40, 0.44), 1.0),
    ], n_seg=7)

    # Giant rusted iron ship anchor leaning dramatically out of rock
    add_box(bm, vcol, (0.0, 0.0, 1.35), (0.18, 0.18, 2.15), (0.32, 0.26, 0.24), (0.16, -0.22, 0.2))
    add_box(bm, vcol, (-0.28, 0.15, 2.02), (1.15, 0.18, 0.18), (0.38, 0.30, 0.24), (0.16, -0.22, 0.2))
    # Anchor curved flukes
    for sgn in (-1.0, 1.0):
        add_box(bm, vcol, (sgn * 0.42 + 0.16, -0.10, 0.62), (0.78, 0.16, 0.22), (0.30, 0.24, 0.24), (0.1, sgn * 0.55, 0.2))

    # Glowing bioluminescent teal & coral branches (a=0.5 on glowing tips!)
    coral_specs = [
        ((-0.52,  0.34), 0.95, (0.16, 0.72, 0.76), (0.38, 1.00, 0.96)),
        (( 0.58,  0.22), 1.15, (0.84, 0.34, 0.46), (1.00, 0.62, 0.70)),
        (( 0.18, -0.52), 0.85, (0.18, 0.68, 0.74), (0.44, 1.00, 0.94)),
        ((-0.36, -0.44), 0.72, (0.86, 0.42, 0.34), (1.00, 0.72, 0.52)),
    ]
    for (cx, cy), h, c_base, c_tip in coral_specs:
        add_cyl_loft(bm, vcol, (cx, cy), [
            (0.18, 0.16, c_base, 1.0),
            (0.18 + h * 0.55, 0.14, c_base, 1.0),
            (0.18 + h, 0.22, c_tip, 0.5),
            (0.18 + h + 0.16, 0.04, c_tip, 0.5),
        ], n_seg=6)

    finalize_and_export("dng_prop_coral_anchor", bm)


# ------------------------------------------------------------------------------
# 12. PROP: GIANT GLOWING MUSHROOM CLUSTER (Mushroom Cave / Swamp Crypt)
# ------------------------------------------------------------------------------
def build_prop_mushroom_cluster():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Mossy rock bed
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 1.18, (0.18, 0.28, 0.20), 1.0),
        (0.30, 0.96, (0.24, 0.38, 0.26), 1.0),
        (0.46, 0.62, (0.28, 0.44, 0.30), 1.0),
    ], n_seg=7)

    # 3 giant stylized bioluminescent mushrooms (tall violet, medium cyan, small lime)
    shrooms = [
        (( 0.00,  0.00), 2.15, 0.92, (0.46, 0.20, 0.74), (0.76, 0.46, 1.00)),
        ((-0.68,  0.34), 1.38, 0.62, (0.14, 0.62, 0.78), (0.42, 0.96, 1.00)),
        (( 0.64, -0.28), 1.12, 0.52, (0.34, 0.72, 0.28), (0.68, 1.00, 0.46)),
    ]
    for (cx, cy), h, cap_r, cap_dark, cap_glow in shrooms:
        # Pale curved stalk
        add_cyl_loft(bm, vcol, (cx, cy), [
            (0.24, cap_r * 0.28, (0.68, 0.66, 0.60), 1.0),
            (0.24 + h * 0.45, cap_r * 0.20, (0.82, 0.80, 0.74), 1.0),
            (0.24 + h * 0.82, cap_r * 0.24, (0.88, 0.86, 0.80), 1.0),
        ], n_seg=7)
        # Flared glowing umbrella cap (a=0.5 on under-gills & top spots!)
        cz = 0.24 + h * 0.78
        add_cyl_loft(bm, vcol, (cx, cy), [
            (cz, cap_r * 0.25, cap_glow, 0.5),
            (cz + 0.08, cap_r, cap_glow, 0.5),
            (cz + cap_r * 0.42, cap_r * 0.78, cap_dark, 1.0),
            (cz + cap_r * 0.66, cap_r * 0.34, cap_glow, 0.5),
            (cz + cap_r * 0.74, 0.04, cap_glow, 0.5),
        ], n_seg=8)

    finalize_and_export("dng_prop_mushroom_cluster", bm)


# ------------------------------------------------------------------------------
# 13. PROP: GLACIAL ICE CRYSTAL CLUSTER (Snow Cave / Lighthouse)
# ------------------------------------------------------------------------------
def build_prop_ice_crystal():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Frosted stone base
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 1.05, (0.32, 0.44, 0.56), 1.0),
        (0.30, 0.86, (0.48, 0.64, 0.78), 1.0),
        (0.46, 0.54, (0.68, 0.84, 0.94), 1.0),
    ], n_seg=7)

    # 5 faceted glacial crystal shards jutting outward at dynamic angles
    shards = [
        (( 0.00,  0.00, 0.25), 2.45, 0.34, (0.04,  0.03, 0.0)),
        ((-0.46,  0.22, 0.20), 1.65, 0.26, (-0.18, -0.32, 0.4)),
        (( 0.48,  0.18, 0.20), 1.78, 0.27, ( 0.16,  0.34, 1.1)),
        (( 0.14, -0.44, 0.20), 1.42, 0.24, (-0.34,  0.14, 2.0)),
        ((-0.26, -0.36, 0.18), 1.18, 0.22, ( 0.30, -0.24, 2.8)),
    ]
    for (cx, cy, cz), h, r, rot in shards:
        mat = Matrix.Translation(Vector((cx, cy, cz))) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
        rings = [
            [mat @ Vector((math.cos(a) * r, math.sin(a) * r, 0.0)) for a in [i * math.tau / 6 for i in range(6)]],
            [mat @ Vector((math.cos(a) * r * 0.84, math.sin(a) * r * 0.84, h * 0.66)) for a in [i * math.tau / 6 for i in range(6)]],
            [mat @ Vector((0.0, 0.0, h)) for _ in range(6)],
        ]
        add_loft(bm, vcol, rings,
                 [(0.22, 0.56, 0.86), (0.50, 0.88, 1.00), (0.88, 0.98, 1.00)],
                 alphas=[1.0, 0.5, 0.5])

    finalize_and_export("dng_prop_ice_crystal", bm)


# ------------------------------------------------------------------------------
# 14. PROP: CELESTIAL STAR OBELISK (Peak Vault / Temple Catacomb)
# ------------------------------------------------------------------------------
def build_prop_star_obelisk():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Stepped marble-gold pedestal + tapered obelisk shaft
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 0.96, (0.34, 0.32, 0.38), 1.0),
        (0.30, 0.86, (0.48, 0.44, 0.50), 1.0),
        (0.42, 0.72, (0.88, 0.70, 0.28), 1.0),
        (0.56, 0.52, (0.42, 0.40, 0.48), 1.0),
        (2.45, 0.34, (0.54, 0.50, 0.58), 1.0),
        (2.60, 0.44, (0.94, 0.76, 0.32), 1.0),
        (2.74, 0.28, (0.96, 0.82, 0.38), 1.0),
    ], n_seg=4, rot_off=math.pi * 0.25)

    # Floating glowing star octahedron crystal above obelisk (z=2.92..3.76, a=0.5!)
    add_cyl_loft(bm, vcol, (0, 0), [
        (2.90, 0.02, (1.00, 0.82, 0.34), 0.5),
        (3.32, 0.34, (1.00, 0.94, 0.62), 0.5),
        (3.78, 0.02, (1.00, 1.00, 0.88), 0.5),
    ], n_seg=4, rot_off=math.pi * 0.25)

    # Surrounding golden celestial halo ring at z=3.32
    n_seg = 12
    r_in, r_out = 0.52, 0.66
    t_rings, t_cols, t_alphas = [], [], []
    for i in range(n_seg + 1):
        ang = (i % n_seg) * math.tau / n_seg
        ca, sa = math.cos(ang), math.sin(ang)
        rm = 0.5 * (r_in + r_out)
        t_rings.append([
            Vector((ca * r_out, sa * r_out, 3.32)),
            Vector((ca * rm, sa * rm, 3.38)),
            Vector((ca * r_in, sa * r_in, 3.32)),
            Vector((ca * rm, sa * rm, 3.26)),
        ])
        t_cols.append((0.96, 0.78, 0.30))
        t_alphas.append(0.5 if i % 2 == 0 else 1.0)
    add_loft(bm, vcol, t_rings, t_cols, cap_start=False, cap_end=False, alphas=t_alphas)

    finalize_and_export("dng_prop_star_obelisk", bm)


# ------------------------------------------------------------------------------
# 15. PROP: VOLCANIC LAVA VENT (Highland Dragon Lair)
# ------------------------------------------------------------------------------
def build_prop_lava_vent():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Volcanic obsidian caldera crater + glowing molten magma core (a=0.5)
    add_cyl_loft(bm, vcol, (0, 0), [
        (0.00, 1.18, (0.16, 0.14, 0.16), 1.0),
        (0.45, 0.94, (0.24, 0.18, 0.18), 1.0),
        (0.86, 0.68, (0.32, 0.20, 0.18), 1.0),
        (0.76, 0.54, (0.96, 0.34, 0.10), 0.5),
        (0.94, 0.24, (1.00, 0.68, 0.18), 0.5),
        (1.06, 0.04, (1.00, 0.90, 0.44), 0.5),
    ], n_seg=7)

    # 4 jagged obsidian-and-lava dragon fangs rising around caldera
    for i in range(4):
        ang = i * math.pi * 0.5 + 0.35
        cx, cy = math.cos(ang) * 0.72, math.sin(ang) * 0.72
        h = 1.85 + (i % 2) * 0.55
        rot = (-math.sin(ang) * 0.24, math.cos(ang) * 0.24, ang)
        mat = Matrix.Translation(Vector((cx, cy, 0.10))) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
        rings = [
            [mat @ Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, 0.0)) for a in [k * math.tau / 5 for k in range(5)]],
            [mat @ Vector((math.cos(a) * 0.20, math.sin(a) * 0.20, h * 0.65)) for a in [k * math.tau / 5 for k in range(5)]],
            [mat @ Vector((0.0, 0.0, h)) for _ in range(5)],
        ]
        add_loft(bm, vcol, rings,
                 [(0.18, 0.14, 0.16), (0.34, 0.16, 0.14), (1.00, 0.44, 0.12)],
                 alphas=[1.0, 1.0, 0.5])

    finalize_and_export("dng_prop_lava_vent", bm)


if __name__ == "__main__":
    build_floor_stone()
    build_floor_focal()
    build_wall_segment()
    build_wall_pillar()
    build_wall_archway()
    build_column_grand()
    build_brazier()
    build_gate_portcullis()
    build_boss_throne_arch()
    build_world_portal()
    build_prop_coral_anchor()
    build_prop_mushroom_cluster()
    build_prop_ice_crystal()
    build_prop_star_obelisk()
    build_prop_lava_vent()
    print("[DNG] ALL 15 STYLIZED 3D DUNGEON ARCHITECTURE & BIOME PROP GLBS EXPORTED!")
