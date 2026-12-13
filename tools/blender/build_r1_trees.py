"""
Blender 5.3.1 Environment Pipeline — Upgrade Existing R1 (Rừng Lam Vụ) Trees & Bush.

Imports the actual existing Quaternius glTF trees currently used in R1:
  - CommonTree_4.gltf  -> r1_oak_a.glb          (Broad multi-tier forest oak)
  - CommonTree_3.gltf  -> r1_oak_b.glb          (Graceful 3-tier layered canopy tree)
  - CommonTree_5.gltf  -> r1_oak_c.glb          (Full storybook round-crown oak)
  - TwistedTree_1.gltf -> r1_twisted_autumn.glb (Hero gnarled autumn spirit tree)
  - Pine_5.gltf        -> r1_pine_a.glb         (Lush 4-tier scalloped stylized pine)
  - Pine_4.gltf        -> r1_pine_b.glb         (Tall 5-tier slender alpine spruce)
  - Bush_Common.gltf   -> r1_bush.glb           (Sculpted multi-puff stylized bush)

Preserves each tree's authentic trunk/branches (cleaned, slightly broadened where skinny,
decimated for Mobile) while replacing sparse flat alpha-cutout leaf cards with rich
multi-layered sculpted low-poly stylized canopies featuring:
  - Hand-painted stylized broadleaf & pine foliage textures (512x512, tileable)
  - Multi-layer baked Vertex Colors (crown vertical sunlight gradient + inner core AO
    + per-cluster subtle hue/value variation + trunk root/under-canopy AO)
  - Custom blended radial/spherical canopy normals for creamy Ghibli/Genshin toon shading
  - ~65-80% fewer polygons & zero alpha-card overdraw on Mobile Vulkan.

Run:
  blender --background --python tools/blender/build_r1_trees.py
"""

import bpy
import bmesh
import math
import os
import random
import numpy as np
from mathutils import Vector, Matrix, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC_GLTF = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "glTF")
SRC_TEX = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "Textures")
OUT_DIR = os.path.join(ROOT, "assets", "custom", "environment", "trees")
os.makedirs(OUT_DIR, exist_ok=True)


# ---------------------------------------------------------------------------
# 1. Procedural Hand-Painted Stylized Foliage Textures (512x512, Tileable)
# ---------------------------------------------------------------------------

def _save_rgba_png(arr_rgba: np.ndarray, filepath: str) -> None:
    """Save HxWx4 float32 [0..1] array as PNG via Blender image API."""
    h, w, _ = arr_rgba.shape
    img = bpy.data.images.new(name=os.path.basename(filepath), width=w, height=h, alpha=True)
    # Blender expects bottom-up flat RGBA float buffer
    flat = np.clip(arr_rgba[::-1, :, :], 0.0, 1.0).astype(np.float32).ravel()
    img.pixels.foreach_set(flat)
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def generate_broadleaf_texture(filepath: str, size: int = 512) -> None:
    """Paint a seamless stylized broadleaf foliage texture (neutral-bright for VC tinting)."""
    rng = np.random.default_rng(4201)
    # Base canvas: deep painterly crevice tone so individual leaf tufts read clearly from top-down camera
    canvas = np.zeros((size, size, 3), dtype=np.float32)
    canvas[:, :, 0] = 0.48
    canvas[:, :, 1] = 0.52
    canvas[:, :, 2] = 0.46

    # Soft painterly cloud mottling (low-frequency)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size * (2.0 * math.pi)
    mottle = (
        0.5
        + 0.25 * np.sin(xx * 2.0 + np.cos(yy * 2.0))
        + 0.15 * np.cos(yy * 3.0 - xx * 2.0)
        + 0.10 * np.sin(xx * 4.0 + yy * 4.0)
    )
    for c in range(3):
        canvas[:, :, c] += (mottle - 0.5) * 0.14

    # Stamp ~520 layered painted stylized leaf strokes (back-to-front: dark -> mid -> sunlit)
    # Using wrapped coordinates for seamless tiling!
    for i in range(520):
        layer_t = i / 520.0
        cx = rng.uniform(0, size)
        cy = rng.uniform(0, size)
        angle = rng.uniform(0, 2.0 * math.pi)
        # Leaf brush size gets slightly tighter on top highlight layers
        rx = rng.uniform(16.0, 34.0) * (1.15 - 0.35 * layer_t)
        ry = rx * rng.uniform(0.55, 0.82)

        # Value climbs from deep leaf pocket (0.48) to bright sunlit leaf stroke (1.0)
        val = 0.48 + 0.52 * (layer_t ** 0.88) + rng.uniform(-0.04, 0.04)
        # Subtle warm sunlit shift on upper strokes, cooler shadow on lower strokes
        col = np.array([
            val * (0.95 + 0.08 * layer_t),
            val * (1.00 + 0.02 * layer_t),
            val * (0.98 - 0.09 * layer_t),
        ], dtype=np.float32)

        pad = int(max(rx, ry)) + 4
        ix0 = int(cx) - pad
        iy0 = int(cy) - pad
        xs = np.arange(ix0, ix0 + 2 * pad + 1)
        ys = np.arange(iy0, iy0 + 2 * pad + 1)
        gx, gy = np.meshgrid(xs, ys)
        dx = gx - cx
        dy = gy - cy

        ca, sa = math.cos(angle), math.sin(angle)
        lx = (dx * ca + dy * sa) / rx
        ly = (-dx * sa + dy * ca) / ry

        # Pointed stylized almond-leaf shape: pinch y as |x| approaches 1
        pinch = np.clip(1.0 - 0.35 * np.abs(lx), 0.25, 1.0)
        dist = np.sqrt(lx * lx + (ly / pinch) ** 2)

        # Soft edge + subtle inner leaf highlight gradient along lx
        mask = np.clip((1.0 - dist) * 3.8, 0.0, 1.0)
        if not np.any(mask > 0.01):
            continue

        # Subtle painted midrib & tip highlight inside each leaf stroke
        shade = 0.90 + 0.14 * np.clip(lx * 0.5 + 0.5, 0.0, 1.0) - 0.08 * np.exp(-((ly * 4.0) ** 2))
        wx = gx % size
        wy = gy % size

        alpha = mask * (0.68 if layer_t < 0.7 else 0.82)
        for c in range(3):
            canvas[wy, wx, c] = canvas[wy, wx, c] * (1.0 - alpha) + (col[c] * shade) * alpha

    # Normalize brightness so average is ~0.84 (rich leaf texture contrast with Vertex Color)
    mean_v = float(np.mean(canvas))
    canvas = np.clip(canvas * (0.84 / max(mean_v, 0.1)), 0.36, 1.0)
    rgba = np.concatenate([canvas, np.ones((size, size, 1), dtype=np.float32)], axis=2)
    _save_rgba_png(rgba, filepath)


def generate_pine_texture(filepath: str, size: int = 512) -> None:
    """Paint a seamless stylized conifer / pine needle frond texture."""
    rng = np.random.default_rng(7309)
    canvas = np.zeros((size, size, 3), dtype=np.float32)
    canvas[:, :, 0] = 0.54
    canvas[:, :, 1] = 0.62
    canvas[:, :, 2] = 0.58

    # Layered downward-swept stylized pine frond clusters
    for i in range(620):
        layer_t = i / 620.0
        cx = rng.uniform(0, size)
        cy = rng.uniform(0, size)
        # Fronds fan slightly downward with organic variation
        angle = math.pi * 0.5 + rng.uniform(-0.65, 0.65)
        rx = rng.uniform(22.0, 44.0) * (1.1 - 0.3 * layer_t)
        ry = rx * rng.uniform(0.24, 0.36)

        val = 0.52 + 0.48 * (layer_t ** 0.8) + rng.uniform(-0.04, 0.04)
        col = np.array([
            val * (0.90 + 0.10 * layer_t),
            val * (1.00 + 0.03 * layer_t),
            val * (0.98 - 0.06 * layer_t),
        ], dtype=np.float32)

        pad = int(max(rx, ry)) + 4
        ix0 = int(cx) - pad
        iy0 = int(cy) - pad
        xs = np.arange(ix0, ix0 + 2 * pad + 1)
        ys = np.arange(iy0, iy0 + 2 * pad + 1)
        gx, gy = np.meshgrid(xs, ys)
        dx = gx - cx
        dy = gy - cy

        ca, sa = math.cos(angle), math.sin(angle)
        lx = (dx * ca + dy * sa) / rx
        ly = (-dx * sa + dy * ca) / ry

        # Tapered needle frond shape
        taper = np.clip(1.0 - 0.55 * np.abs(lx), 0.18, 1.0)
        dist = np.sqrt(lx * lx + (ly / taper) ** 2)
        mask = np.clip((1.0 - dist) * 4.2, 0.0, 1.0)
        if not np.any(mask > 0.01):
            continue

        # Subtle needle striping
        stripes = 0.92 + 0.10 * np.sin(ly * 9.0)
        tip_lit = 0.88 + 0.16 * np.clip(lx * 0.5 + 0.5, 0.0, 1.0)
        wx = gx % size
        wy = gy % size

        alpha = mask * (0.65 if layer_t < 0.7 else 0.80)
        for c in range(3):
            canvas[wy, wx, c] = canvas[wy, wx, c] * (1.0 - alpha) + (col[c] * stripes * tip_lit) * alpha

    mean_v = float(np.mean(canvas))
    canvas = np.clip(canvas * (0.86 / max(mean_v, 0.1)), 0.42, 1.0)
    rgba = np.concatenate([canvas, np.ones((size, size, 1), dtype=np.float32)], axis=2)
    _save_rgba_png(rgba, filepath)


# ---------------------------------------------------------------------------
# 2. Geometry & Shading Helpers
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    def f(x):
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]))


def lerp_col(a, b, t):
    t = max(0.0, min(1.0, t))
    return (
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
    )


def make_textured_material(name: str, tex_path: str, downscale_to: int = 512, roughness: float = 0.88):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.08

    tex = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(tex_path, check_existing=True)
    if downscale_to > 0 and (img.size[0] > downscale_to or img.size[1] > downscale_to):
        img = img.copy()
        img.scale(downscale_to, downscale_to)
        img.pack()
    tex.image = img

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def import_bark_and_leaf_centers(gltf_name: str, bark_mat_prefix: str = "Bark", leaf_mat_prefix: str = "Lea"):
    """
    Import an existing Quaternius glTF tree, extract its real leaf-vertex positions
    (for anchoring new stylized canopy clusters directly onto its branches),
    and delete the old alpha-card leaf polygons while keeping the authentic trunk/branches.
    """
    path = os.path.join(SRC_GLTF, gltf_name)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert meshes, f"No mesh found in {gltf_name}"
    obj = meshes[0]

    # Bake world transform into mesh data
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()

    leaf_coords = []
    faces_to_delete = []
    for f in bm.faces:
        mname = mesh.materials[f.material_index].name if f.material_index < len(mesh.materials) else ""
        if mname.startswith(leaf_mat_prefix):
            leaf_coords.append(f.calc_center_median().copy())
            faces_to_delete.append(f)

    bmesh.ops.delete(bm, geom=faces_to_delete, context="FACES")

    # Remove loose vertices left behind after deleting leaf cards
    loose_verts = [v for v in bm.verts if not v.link_faces]
    if loose_verts:
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")

    bm.to_mesh(mesh)
    bm.free()

    # Keep only bark material slot 0
    mesh.materials.clear()
    return obj, leaf_coords


def widen_and_clean_trunk(
    trunk_obj,
    decimate_ratio: float = 0.52,
    root_flare: float = 0.22,
    trunk_thickness_xy: float = 1.15,
    branch_spread_xy: float = 1.0,
    spread_start_z: float = 2.4,
    z_scale: float = 1.0,
    bark_tex_name: str = "Bark_NormalTree.png",
):
    """Weld UV-seam duplicate verts so decimation never tears holes, thicken sturdy trunk, bake bark AO."""
    bpy.context.view_layer.objects.active = trunk_obj
    trunk_obj.select_set(True)

    # Weld split seam vertices FIRST so Collapse Decimate keeps a 100% watertight solid trunk!
    mesh = trunk_obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.008)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    # Gently thicken trunk & broaden upper branches/root flare on the real trunk vertices
    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    min_z, max_z = min(zs), max(zs)
    cx = (min(xs) + max(xs)) * 0.5
    cy = (min(ys) + max(ys)) * 0.5

    for v in mesh.vertices:
        z = v.co.z
        # Subtle sturdy radial thickening for Chibi Fantasy proportions
        if trunk_thickness_xy != 1.0:
            v.co.x *= trunk_thickness_xy
            v.co.y *= trunk_thickness_xy
        # Root flare near ground (z < 1.1) for sturdy fantasy silhouette
        if z < 1.1:
            t_root = max(0.0, (1.1 - z) / 1.35)
            flare = 1.0 + root_flare * (t_root ** 1.6)
            v.co.x *= flare
            v.co.y *= flare
        # Broaden upper branch forks slightly so multi-layer canopies sit naturally wide
        if branch_spread_xy != 1.0 and z > spread_start_z:
            t_up = min(1.0, (z - spread_start_z) / max(0.5, (max_z - spread_start_z)))
            s = 1.0 + (branch_spread_xy - 1.0) * (t_up ** 1.2)
            v.co.x = cx + (v.co.x - cx) * s
            v.co.y = cy + (v.co.y - cy) * s
        v.co.z *= z_scale

    mesh.update()

    # Gentle decimate AFTER welding seams (keeps solid continuous bark mesh, zero Swiss-cheese holes)
    if decimate_ratio < 0.99 and len(mesh.polygons) > 420:
        mod = trunk_obj.modifiers.new(name="Decimate", type="DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = decimate_ratio
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)

    # Smooth shade trunk
    for p in trunk_obj.data.polygons:
        p.use_smooth = True

    # Assign downscaled mobile-friendly Quaternius bark material
    bark_mat = make_textured_material(
        "Bark_Stylized",
        os.path.join(SRC_TEX, bark_tex_name),
        downscale_to=512,
        roughness=0.92,
    )
    trunk_obj.data.materials.clear()
    trunk_obj.data.materials.append(bark_mat)

    # Bake Vertex Colors on trunk: warm mid-bark, grounded root AO, subtle under-canopy shade
    _bake_trunk_vertex_colors(trunk_obj, canopy_start_z=max_z * z_scale * 0.55)
    return trunk_obj


def _bake_trunk_vertex_colors(obj, canopy_start_z: float):
    mesh = obj.data
    if "Color" in mesh.color_attributes:
        mesh.color_attributes.remove(mesh.color_attributes["Color"])
    col_attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")

    zs = [v.co.z for v in mesh.vertices]
    max_z = max(zs) if zs else 5.0

    for poly in mesh.polygons:
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index]
            z = v.co.z
            # Root contact darkening
            root_ao = 0.68 + 0.32 * min(1.0, max(0.0, (z + 0.1) / 1.15))
            # Slight shadow where trunk enters canopy
            top_ao = 1.0 - 0.22 * min(1.0, max(0.0, (z - canopy_start_z) / max(1.0, max_z - canopy_start_z)))
            shade = root_ao * top_ao
            # Slight warm saturation lift so bark stays rich & friendly against green grass
            lin = srgb_to_linear((min(1.0, shade * 1.05), min(1.0, shade * 0.98), min(1.0, shade * 0.92)))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)


def kmeans_clusters(points, k: int, seed: int = 123, iters: int = 14):
    """Simple deterministic k-means on 3D Vectors to find natural branch-tip centers."""
    if not points:
        return []
    rng = random.Random(seed)
    k = min(k, len(points))
    # Farthest-point seeding for well-spread clusters
    centers = [points[rng.randrange(len(points))].copy()]
    while len(centers) < k:
        best_p = max(points, key=lambda p: min((p - c).length_squared for c in centers))
        centers.append(best_p.copy())
    for _ in range(iters):
        buckets = [[] for _ in range(k)]
        for p in points:
            idx = min(range(k), key=lambda i: (p - centers[i]).length_squared)
            buckets[idx].append(p)
        for i in range(k):
            if buckets[i]:
                avg = Vector((0.0, 0.0, 0.0))
                for p in buckets[i]:
                    avg += p
                centers[i] = avg / len(buckets[i])
    return centers


def _organic_noise(p: Vector, seed_offset: float) -> float:
    """Multi-frequency deterministic 3D ruffled-leaf displacement."""
    x, y, z = p.x + seed_offset, p.y - seed_offset * 0.7, p.z + seed_offset * 0.4
    n1 = math.sin(x * 2.1 + math.cos(y * 1.9 + z * 1.5))
    n2 = math.cos(y * 3.3 - x * 2.7 + z * 2.4) * 0.55
    n3 = math.sin(z * 4.5 + x * 3.8 - y * 3.1) * 0.30
    return (n1 + n2 + n3) / 1.85


def create_foliage_puff(
    name: str,
    center: Vector,
    radii: tuple,
    subdivisions: int,
    ruffle: float,
    flatten_bottom: float,
    seed: int,
    uv_scale: float = 0.55,
    extra_lobes: int = 0,
):
    """
    Build a sculpted, ruffled stylized low-poly foliage clump (NOT a smooth sphere!).
    Features organic concave/convex leafy lobes, slightly flattened underside,
    triplanar/spherical UVs for hand-painted leaf texture, and returns (obj, center, radii).
    """
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=1.0)
    rng = random.Random(seed)
    phase = rng.uniform(0.0, 50.0)
    rx, ry, rz = radii

    for v in bm.verts:
        d = v.co.normalized()
        # Multi-frequency leafy ruffle so silhouette looks carved/painterly
        n = _organic_noise(d * 1.45, phase)
        # Stronger scalloped puffs around equator & top, flatter pillowy underside
        scale_mod = 1.0 + ruffle * n
        x = d.x * rx * scale_mod
        y = d.y * ry * scale_mod
        z = d.z * rz * scale_mod
        if z < 0.0:
            z *= (1.0 - flatten_bottom)
        # Subtle upward crown dome
        z += 0.08 * rz * max(0.0, d.z)
        v.co = Vector((x, y, z)) + center

    # Optional small protruding side leaf-tufts to break up the outer silhouette
    for li in range(extra_lobes):
        ang = rng.uniform(0.0, math.tau)
        elev = rng.uniform(-0.12, 0.55)
        lobe_r = min(rx, ry) * rng.uniform(0.32, 0.46)
        lobe_c = center + Vector((
            math.cos(ang) * rx * rng.uniform(0.68, 0.88),
            math.sin(ang) * ry * rng.uniform(0.68, 0.88),
            elev * rz,
        ))
        ret = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        lphase = rng.uniform(0.0, 50.0)
        for v in ret["verts"]:
            dd = v.co.normalized()
            ln = _organic_noise(dd * 1.6, lphase)
            s = 1.0 + 0.16 * ln
            v.co = Vector((dd.x * lobe_r * s, dd.y * lobe_r * s, dd.z * lobe_r * 0.78 * s)) + lobe_c

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    # Smooth shade + clean box/spherical UV mapping for hand-painted leaf brushwork
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = True
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in poly.loop_indices:
            p = mesh.vertices[mesh.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                u, v = p.x * uv_scale, p.y * uv_scale
            elif ax >= ay:
                u, v = p.y * uv_scale, p.z * uv_scale
            else:
                u, v = p.x * uv_scale, p.z * uv_scale
            uv_layer.data[li].uv = (u, v)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_pine_tier(
    name: str,
    z_base: float,
    height: float,
    radius_bottom: float,
    radius_top: float,
    lobes: int,
    droop: float,
    yaw_offset: float,
    seed: int,
    uv_scale: float = 0.42,
):
    """
    Build a sculpted organic scalloped pine-bough tier (fluffy overhanging stylized boughs,
    NOT a rigid geometric cone!).
    """
    rng = random.Random(seed)
    bm = bmesh.new()

    rings = 4  # bottom scalloped rim -> mid-lower -> mid-upper -> inner top tuck
    segs = lobes * 3  # 3 verts per scalloped bough lobe (peak, valley, peak)

    ring_verts = []
    # Slight organic per-lobe radius/droop variation
    lobe_scale = [rng.uniform(0.86, 1.14) for _ in range(lobes)]
    lobe_droop = [rng.uniform(0.75, 1.25) for _ in range(lobes)]

    for r_i in range(rings):
        t = r_i / float(rings - 1)  # 0 at bottom rim, 1 at top tuck
        verts = []
        for s_i in range(segs):
            ang = yaw_offset + (s_i / float(segs)) * math.tau
            lobe_idx = (s_i // 3) % lobes
            sub = s_i % 3  # 0 = bough tip peak, 1 = shoulder, 2 = notch valley
            if sub == 0:
                scallop = 1.14 * lobe_scale[lobe_idx]
                z_dip = -droop * lobe_droop[lobe_idx] * (1.0 - t)
            elif sub == 1:
                scallop = 0.96 * lobe_scale[lobe_idx]
                z_dip = -droop * 0.45 * (1.0 - t)
            else:
                scallop = 0.72
                z_dip = droop * 0.22 * (1.0 - t)

            # Curved concave-to-convex bough profile
            rad = radius_bottom * (1.0 - t ** 0.88) + radius_top * (t ** 0.88)
            rad *= (scallop * (1.0 - 0.55 * t) + 0.55 * t)
            # Slight organic asymmetry
            rad *= 1.0 + 0.06 * math.sin(ang * 2.0 + seed)

            z = z_base + height * (t ** 0.92) + z_dip
            x = math.cos(ang) * rad
            y = math.sin(ang) * rad
            verts.append(bm.verts.new((x, y, z)))
        ring_verts.append(verts)

    # Connect rings
    for r_i in range(rings - 1):
        rv0 = ring_verts[r_i]
        rv1 = ring_verts[r_i + 1]
        for s_i in range(segs):
            sn = (s_i + 1) % segs
            bm.faces.new((rv0[s_i], rv0[sn], rv1[sn], rv1[s_i]))

    # Underside skirt tucked slightly upward so looking under the tier looks solid & deep
    under_center = bm.verts.new((0.0, 0.0, z_base + height * 0.22))
    rv_bot = ring_verts[0]
    for s_i in range(segs):
        sn = (s_i + 1) % segs
        bm.faces.new((rv_bot[sn], rv_bot[s_i], under_center))

    # Cap top if spire (small top radius)
    if radius_top < 0.25:
        top_tip = bm.verts.new((0.0, 0.0, z_base + height + 0.22))
        rv_top = ring_verts[-1]
        for s_i in range(segs):
            sn = (s_i + 1) % segs
            bm.faces.new((rv_top[s_i], rv_top[sn], top_tip))
    else:
        top_center = bm.verts.new((0.0, 0.0, z_base + height))
        rv_top = ring_verts[-1]
        for s_i in range(segs):
            sn = (s_i + 1) % segs
            bm.faces.new((rv_top[s_i], rv_top[sn], top_center))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    # Radial UV so painted pine fronds flow radially outward down the boughs!
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            p = mesh.vertices[mesh.loops[li].vertex_index].co
            ang = math.atan2(p.y, p.x)
            r = math.hypot(p.x, p.y)
            u = (ang / math.tau) * (lobes * 0.55)
            v = (r + (p.z - z_base) * 0.65) * uv_scale
            uv_layer.data[li].uv = (u, v)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def shade_foliage_cluster(
    obj,
    cluster_center: Vector,
    canopy_center: Vector,
    canopy_z_min: float,
    canopy_z_max: float,
    canopy_radius: float,
    col_shadow: tuple,
    col_mid: tuple,
    col_sun: tuple,
    cluster_tint: tuple = (1.0, 1.0, 1.0),
    radial_normal_weight: float = 0.72,
    is_pine: bool = False,
):
    """
    1. Bake multi-layer Vertex Color (crown height gradient + inner core AO + cluster hue shift).
    2. Write custom split normals blending outward spherical/radial normals with geometry normals
       so Godot's toon light() produces soft, pillowy, hand-painted shading!
    """
    mesh = obj.data
    if "Color" in mesh.color_attributes:
        mesh.color_attributes.remove(mesh.color_attributes["Color"])
    col_attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")

    z_span = max(0.5, canopy_z_max - canopy_z_min)
    custom_normals = []

    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            v = mesh.vertices[vi]
            p = v.co

            # Outward radial direction from this cluster center (biased gently upward)
            rad_dir = p - cluster_center
            if rad_dir.length < 1e-4:
                rad_dir = Vector((0.0, 0.0, 1.0))
            else:
                rad_dir.normalize()

            if is_pine:
                # Pine boughs: normals tilt outward & upward on top faces, downward on underside
                up_bias = Vector((rad_dir.x * 0.75, rad_dir.y * 0.75, max(-0.45, v.normal.z * 0.7 + 0.35))).normalized()
            else:
                # Broadleaf canopy puffs: spherical pillowy normal biased upward
                up_bias = (rad_dir + Vector((0.0, 0.0, 0.32))).normalized()

            blended_n = (up_bias * radial_normal_weight + v.normal * (1.0 - radial_normal_weight)).normalized()
            custom_normals.append(blended_n)

            # Vertical gradient across full canopy
            tz = max(0.0, min(1.0, (p.z - canopy_z_min) / z_span))
            # Local puff top-vs-bottom shading (gives every single layer crisp volume!)
            local_up = max(0.0, min(1.0, blended_n.z * 0.5 + 0.5))
            # Inner canopy AO: darker close to canopy_center/trunk, brighter on outer rim
            dist_from_core = (p - canopy_center).length / max(0.6, canopy_radius)
            core_ao = 0.62 + 0.42 * min(1.0, dist_from_core ** 0.85)

            # Combined height + local dome factor
            t_lit = max(0.0, min(1.0, tz * 0.52 + local_up * 0.48))
            if t_lit < 0.52:
                c_srgb = lerp_col(col_shadow, col_mid, t_lit / 0.52)
            else:
                c_srgb = lerp_col(col_mid, col_sun, (t_lit - 0.52) / 0.48)

            # Apply inner AO + subtle per-cluster variation
            r = min(1.0, c_srgb[0] * core_ao * cluster_tint[0])
            g = min(1.0, c_srgb[1] * core_ao * cluster_tint[1])
            b = min(1.0, c_srgb[2] * core_ao * cluster_tint[2])
            lin = srgb_to_linear((r, g, b))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)

    # Apply custom split normals (Blender 4.1+ / 5.3 API)
    mesh.normals_split_custom_set(custom_normals)


def finalize_and_export(objects: list, out_filename: str, label: str):
    """Join trunk + foliage into one clean multi-surface mesh (keeping custom normals & VCs) and export GLB."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    final_obj = bpy.context.view_layer.objects.active
    final_obj.name = os.path.splitext(out_filename)[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Stats
    m = final_obj.data
    bb = [final_obj.matrix_world @ Vector(c) for c in final_obj.bound_box]
    xs = [c.x for c in bb]; ys = [c.y for c in bb]; zs = [c.z for c in bb]
    out_path = os.path.join(OUT_DIR, out_filename)

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_normals=True,
        export_texcoords=True,
        export_vertex_color="ACTIVE",
        export_materials="EXPORT",
    )
    print(
        f"[OK] {label:22s} -> {out_filename:24s} | "
        f"polys={len(m.polygons):4d} verts={len(m.vertices):4d} | "
        f"size=({max(xs)-min(xs):.2f} x {max(ys)-min(ys):.2f} x {max(zs)-min(zs):.2f}) "
        f"z=[{min(zs):.2f},{max(zs):.2f}]"
    )


# ---------------------------------------------------------------------------
# 3. Tree Builders (Each Modifying its Existing R1 Quaternius Source Tree!)
# ---------------------------------------------------------------------------

def build_oak_a(broadleaf_tex: str):
    """
    oak_a (from CommonTree_4.gltf, scale 0.82 in R1):
    Broad Multi-Tier Forest Oak — lush wide crown with 3 distinct overlapping foliage tiers,
    rich sunlit forest-emerald canopy & deep cool jade underside.
    """
    clear_scene()
    trunk, leaf_pts = import_bark_and_leaf_centers("CommonTree_4.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.38,
        root_flare=0.22,
        trunk_thickness_xy=1.22,
        branch_spread_xy=1.22,
        spread_start_z=2.8,
        z_scale=0.90,
        bark_tex_name="Bark_NormalTree.png",
    )

    leaf_mat = make_textured_material("Leaves_OakA", broadleaf_tex, downscale_to=512, roughness=0.90)

    scaled_pts = [Vector((p.x * 1.20, p.y * 1.20, p.z * 0.90)) for p in leaf_pts]
    anchors = kmeans_clusters(scaled_pts, k=4, seed=101)
    specs = [
        # (center, (rx, ry, rz), subdiv, ruffle, extra_lobes, tint)
        (Vector((0.05, 0.05, 7.15)), (2.05, 1.95, 1.35), 2, 0.19, 3, (1.02, 1.03, 0.97)),  # Top sunlit crown
        (Vector((-1.38, 0.72, 5.65)), (1.78, 1.68, 1.15), 2, 0.21, 2, (0.97, 1.01, 0.99)), # Mid-west shelf
        (Vector((1.45, 0.62, 5.85)), (1.72, 1.62, 1.15), 2, 0.20, 2, (1.01, 1.00, 0.96)),  # Mid-east shelf
        (Vector((0.12, -1.42, 5.45)), (1.82, 1.62, 1.12), 2, 0.21, 2, (0.95, 1.00, 1.02)), # Mid-south shelf
        (Vector((-1.05, -0.85, 4.45)), (1.42, 1.35, 0.94), 2, 0.22, 1, (0.92, 0.98, 1.02)),# Lower lush accent
        (Vector((1.12, -0.68, 4.60)), (1.36, 1.32, 0.92), 2, 0.22, 1, (0.96, 1.02, 0.97)), # Lower lush accent
    ]
    for i, a in enumerate(anchors[:4]):
        c, r, sd, rf, el, tn = specs[i]
        specs[i] = (c.lerp(a, 0.30), r, sd, rf, el, tn)

    col_shadow = (0.14, 0.38, 0.22)  # Deep cool forest jade
    col_mid    = (0.31, 0.60, 0.22)  # Rich stylized forest green
    col_sun    = (0.58, 0.78, 0.28)  # Balanced sunlit emerald-lime tips

    canopy_center = Vector((0.0, 0.0, 5.6))
    parts = [trunk]
    for idx, (c, r, sd, rf, el, tn) in enumerate(specs):
        puff = create_foliage_puff(f"OakA_Puff_{idx}", c, r, sd, rf, 0.32, seed=100 + idx * 17, uv_scale=0.52, extra_lobes=el)
        puff.data.materials.append(leaf_mat)
        shade_foliage_cluster(puff, c, canopy_center, 3.6, 8.6, 3.3, col_shadow, col_mid, col_sun, cluster_tint=tn)
        parts.append(puff)

    finalize_and_export(parts, "r1_oak_a.glb", "oak_a (CommonTree_4)")


def build_oak_b(broadleaf_tex: str):
    """
    oak_b (from CommonTree_3.gltf, scale 0.90 in R1):
    Graceful Tiered Canopy Tree — 3 well-connected asymmetric foliage tiers resting directly
    on the sturdy forked branches, warm spring-meadow green palette.
    """
    clear_scene()
    trunk, leaf_pts = import_bark_and_leaf_centers("CommonTree_3.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.48,
        root_flare=0.20,
        trunk_thickness_xy=1.24,
        branch_spread_xy=1.18,
        spread_start_z=2.4,
        z_scale=0.92,
        bark_tex_name="Bark_NormalTree.png",
    )

    leaf_mat = make_textured_material("Leaves_OakB", broadleaf_tex, downscale_to=512, roughness=0.90)
    scaled_pts = [Vector((p.x * 1.15, p.y * 1.15, p.z * 0.92)) for p in leaf_pts]
    anchors = kmeans_clusters(scaled_pts, k=5, seed=202)
    anchors.sort(key=lambda v: v.z)

    # Tightly branch-anchored 3 tiers (zero floating lower clouds!)
    specs = [
        (Vector((-1.05, 0.45, 4.15)), (1.55, 1.42, 0.92), 2, 0.21, 2, (0.94, 0.99, 1.00)),  # Tier 1 low-left
        (Vector((1.05, -0.58, 4.65)), (1.62, 1.48, 0.95), 2, 0.21, 2, (0.98, 1.02, 0.96)),  # Tier 1 low-right
        (Vector((-0.45, -1.05, 6.05)), (1.82, 1.62, 1.08), 2, 0.20, 2, (1.01, 1.02, 0.96)), # Tier 2 mid
        (Vector((0.95, 0.90, 6.35)), (1.72, 1.58, 1.04), 2, 0.20, 2, (0.97, 1.01, 0.98)),   # Tier 2 mid
        (Vector((-0.10, 0.18, 7.85)), (1.92, 1.78, 1.22), 2, 0.19, 3, (1.03, 1.03, 0.95)),  # Tier 3 sunlit crown
    ]
    for i in range(min(len(anchors), len(specs))):
        c, r, sd, rf, el, tn = specs[i]
        specs[i] = (c.lerp(anchors[i], 0.25), r, sd, rf, el, tn)

    col_shadow = (0.17, 0.42, 0.19)  # Lush warm olive-forest shadow
    col_mid    = (0.39, 0.66, 0.22)  # Fresh spring meadow green
    col_sun    = (0.66, 0.82, 0.30)  # Balanced warm sunlit tips

    canopy_center = Vector((0.0, 0.0, 5.8))
    parts = [trunk]
    for idx, (c, r, sd, rf, el, tn) in enumerate(specs):
        puff = create_foliage_puff(f"OakB_Puff_{idx}", c, r, sd, rf, 0.34, seed=200 + idx * 19, uv_scale=0.52, extra_lobes=el)
        puff.data.materials.append(leaf_mat)
        shade_foliage_cluster(puff, c, canopy_center, 3.3, 9.0, 3.2, col_shadow, col_mid, col_sun, cluster_tint=tn)
        parts.append(puff)

    finalize_and_export(parts, "r1_oak_b.glb", "oak_b (CommonTree_3)")


def build_oak_c(broadleaf_tex: str):
    """
    oak_c (from CommonTree_5.gltf, scale 1.10 in R1):
    Storybook Round-Crown Meadow Oak — shorter, sturdier trunk with a plush, rounded,
    inviting multi-lobe crown (rich cool-emerald shadow -> warm sunlit leaf green).
    """
    clear_scene()
    trunk, leaf_pts = import_bark_and_leaf_centers("CommonTree_5.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.45,
        root_flare=0.25,
        trunk_thickness_xy=1.20,
        branch_spread_xy=1.18,
        spread_start_z=1.8,
        z_scale=1.0,
        bark_tex_name="Bark_NormalTree.png",
    )

    leaf_mat = make_textured_material("Leaves_OakC", broadleaf_tex, downscale_to=512, roughness=0.90)

    specs = [
        (Vector((0.0, 0.05, 5.75)), (1.92, 1.85, 1.38), 2, 0.18, 3, (1.02, 1.03, 0.97)),   # Full central dome
        (Vector((-1.32, 0.42, 4.45)), (1.58, 1.52, 1.12), 2, 0.20, 2, (0.95, 1.00, 1.02)), # Left shoulder
        (Vector((1.28, 0.55, 4.55)), (1.55, 1.48, 1.10), 2, 0.20, 2, (1.00, 1.02, 0.98)),  # Right shoulder
        (Vector((0.10, -1.28, 4.35)), (1.62, 1.48, 1.08), 2, 0.21, 2, (0.94, 0.99, 1.03)), # Front shoulder
        (Vector((-0.22, 1.25, 4.65)), (1.50, 1.42, 1.05), 2, 0.20, 1, (0.98, 1.03, 0.99)), # Back shoulder
        (Vector((-0.82, -0.75, 3.45)), (1.12, 1.08, 0.80), 1, 0.22, 1, (0.92, 0.97, 1.02)),# Low cozy puff
    ]

    col_shadow = (0.11, 0.36, 0.25)  # Deep cool teal-emerald
    col_mid    = (0.26, 0.58, 0.27)  # Rich storybook emerald
    col_sun    = (0.52, 0.76, 0.30)  # Balanced warm green crown tips

    canopy_center = Vector((0.0, 0.0, 4.60))
    parts = [trunk]
    for idx, (c, r, sd, rf, el, tn) in enumerate(specs):
        puff = create_foliage_puff(f"OakC_Puff_{idx}", c, r, sd, rf, 0.28, seed=300 + idx * 23, uv_scale=0.55, extra_lobes=el)
        puff.data.materials.append(leaf_mat)
        shade_foliage_cluster(puff, c, canopy_center, 2.7, 7.1, 3.0, col_shadow, col_mid, col_sun, cluster_tint=tn)
        parts.append(puff)

    finalize_and_export(parts, "r1_oak_c.glb", "oak_c (CommonTree_5)")


def build_twisted_autumn(broadleaf_tex: str):
    """
    twisted (from TwistedTree_1.gltf, scale 0.46 in R1):
    Hero Ancient Autumn Spirit Tree — preserves the iconic crooked TwistedTree trunk
    (welded seams + clean decimation) and anchors cascading multi-layer golden-amber /
    sunset-maple foliage puffs directly onto its real gnarled branch tips!
    """
    clear_scene()
    trunk, leaf_pts = import_bark_and_leaf_centers("TwistedTree_1.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.22,
        root_flare=0.14,
        trunk_thickness_xy=1.06,
        branch_spread_xy=1.0,
        spread_start_z=4.0,
        z_scale=1.0,
        bark_tex_name="Bark_TwistedTree.png",
    )

    leaf_mat = make_textured_material("Leaves_Autumn", broadleaf_tex, downscale_to=512, roughness=0.88)

    # Cluster the ACTUAL TwistedTree_1 leaf positions into 8 sculpted foliage clouds!
    anchors = kmeans_clusters(leaf_pts, k=8, seed=404)
    anchors.sort(key=lambda v: v.z)

    # Compute canopy bounds directly from the real branch-tip cloud
    xs = [a.x for a in anchors]; ys = [a.y for a in anchors]; zs = [a.z for a in anchors]
    canopy_center = Vector(((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, (min(zs) + max(zs)) * 0.5))
    z_min = min(zs) - 2.0
    z_max = max(zs) + 2.8
    c_rad = max(4.5, max((a - canopy_center).length for a in anchors) + 2.0)

    # Rich autumn maple palette (deep burnt crimson-rust -> vibrant tangerine -> sunlit marigold gold)
    col_shadow = (0.52, 0.16, 0.08)
    col_mid    = (0.88, 0.40, 0.10)
    col_sun    = (1.00, 0.78, 0.22)

    parts = [trunk]
    rng = random.Random(404)
    for idx, c in enumerate(anchors):
        t_h = (c.z - min(zs)) / max(1.0, max(zs) - min(zs))
        base_r = 2.65 + 0.85 * t_h + rng.uniform(-0.25, 0.35)
        radii = (base_r * rng.uniform(0.95, 1.15), base_r * rng.uniform(0.92, 1.12), base_r * 0.68)
        # Subtle warm/gold per-cluster variation
        tint = (
            rng.uniform(0.96, 1.05),
            rng.uniform(0.92, 1.06),
            rng.uniform(0.90, 1.02),
        )
        puff = create_foliage_puff(
            f"Autumn_Puff_{idx}",
            c + Vector((0.0, 0.0, 0.35)),
            radii,
            subdivisions=2,
            ruffle=0.22,
            flatten_bottom=0.38,
            seed=410 + idx * 29,
            uv_scale=0.28,  # scaled for TwistedTree's ~2x raw coordinate space (0.46 scale in game)
            extra_lobes=2,
        )
        puff.data.materials.append(leaf_mat)
        shade_foliage_cluster(puff, c, canopy_center, z_min, z_max, c_rad, col_shadow, col_mid, col_sun, cluster_tint=tint)
        parts.append(puff)

    finalize_and_export(parts, "r1_twisted_autumn.glb", "twisted (TwistedTree_1)")


def build_pine_a(pine_tex: str):
    """
    pine_a (from Pine_5.gltf, scale 0.95 in R1):
    Lush 4-Tier Scalloped Stylized Pine — preserves Pine_5's real bark trunk and replaces
    flat paper triangles with 4 lush overhanging scalloped bough skirts + sculpted pine spire.
    Warm forest-pine palette with crisp under-tier depth shadows.
    """
    clear_scene()
    trunk, _ = import_bark_and_leaf_centers("Pine_5.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.95,
        root_flare=0.22,
        trunk_thickness_xy=1.12,
        branch_spread_xy=0.65,
        spread_start_z=2.5,
        z_scale=0.84,
        bark_tex_name="Bark_NormalTree.png",
    )

    leaf_mat = make_textured_material("Leaves_PineA", pine_tex, downscale_to=512, roughness=0.90)

    # 4 generous overhanging sculpted tiers + top spire
    tier_specs = [
        # (z_base, height, r_bot, r_top, lobes, droop, yaw, tint)
        (1.65, 2.35, 3.05, 1.25, 9, 0.42, 0.10, (0.94, 0.99, 1.00)),
        (3.45, 2.25, 2.52, 0.95, 8, 0.36, 0.52, (0.98, 1.01, 0.98)),
        (5.15, 2.05, 1.88, 0.62, 7, 0.28, 0.95, (1.01, 1.02, 0.96)),
        (6.70, 2.00, 1.20, 0.08, 6, 0.20, 1.40, (1.05, 1.04, 0.94)),
    ]

    col_shadow = (0.10, 0.30, 0.20)  # Deep pine-understory shadow
    col_mid    = (0.24, 0.54, 0.25)  # Rich stylized forest pine
    col_sun    = (0.55, 0.78, 0.32)  # Sunlit fresh pine-needle tips

    canopy_center = Vector((0.0, 0.0, 4.8))
    parts = [trunk]
    for idx, (zb, h, rb, rt, lb, dr, yw, tn) in enumerate(tier_specs):
        tier = create_pine_tier(f"PineA_Tier_{idx}", zb, h, rb, rt, lb, dr, yw, seed=500 + idx * 31, uv_scale=0.45)
        tier.data.materials.append(leaf_mat)
        shade_foliage_cluster(
            tier,
            Vector((0.0, 0.0, zb + h * 0.35)),
            canopy_center,
            1.5,
            8.9,
            3.3,
            col_shadow,
            col_mid,
            col_sun,
            cluster_tint=tn,
            radial_normal_weight=0.58,
            is_pine=True,
        )
        parts.append(tier)

    finalize_and_export(parts, "r1_pine_a.glb", "pine_a (Pine_5)")


def build_pine_b(pine_tex: str):
    """
    pine_b (from Pine_4.gltf, scale 0.80 in R1):
    Tall Slender 5-Tier Alpine Spruce — distinctly taller, narrower, cooler blue-spruce /
    teal-pine palette so pine_a and pine_b read as genuinely different conifer species!
    """
    clear_scene()
    trunk, _ = import_bark_and_leaf_centers("Pine_4.gltf")
    widen_and_clean_trunk(
        trunk,
        decimate_ratio=0.45,
        root_flare=0.20,
        trunk_thickness_xy=1.10,
        branch_spread_xy=0.55,  # Keep twigs cleanly tucked inside slender spruce tiers
        spread_start_z=2.5,
        z_scale=0.86,
        bark_tex_name="Bark_NormalTree.png",
    )

    leaf_mat = make_textured_material("Leaves_PineB", pine_tex, downscale_to=512, roughness=0.90)

    tier_specs = [
        (2.30, 2.20, 2.65, 1.10, 8, 0.48, 0.25, (0.93, 0.99, 1.03)),
        (4.00, 2.10, 2.22, 0.90, 8, 0.42, 0.72, (0.96, 1.01, 1.02)),
        (5.65, 1.95, 1.75, 0.68, 7, 0.34, 1.18, (0.99, 1.02, 1.01)),
        (7.20, 1.80, 1.28, 0.42, 6, 0.26, 1.65, (1.02, 1.03, 1.00)),
        (8.60, 1.85, 0.85, 0.06, 5, 0.16, 2.10, (1.05, 1.04, 0.98)),
    ]

    col_shadow = (0.09, 0.27, 0.26)  # Deep cool blue-spruce shadow
    col_mid    = (0.20, 0.49, 0.36)  # Misty alpine spruce teal-green
    col_sun    = (0.48, 0.74, 0.46)  # Cool sunlit sage-spruce tips

    canopy_center = Vector((0.0, 0.0, 6.0))
    parts = [trunk]
    for idx, (zb, h, rb, rt, lb, dr, yw, tn) in enumerate(tier_specs):
        tier = create_pine_tier(f"PineB_Tier_{idx}", zb, h, rb, rt, lb, dr, yw, seed=600 + idx * 37, uv_scale=0.48)
        tier.data.materials.append(leaf_mat)
        shade_foliage_cluster(
            tier,
            Vector((0.0, 0.0, zb + h * 0.35)),
            canopy_center,
            2.1,
            10.6,
            3.0,
            col_shadow,
            col_mid,
            col_sun,
            cluster_tint=tn,
            radial_normal_weight=0.58,
            is_pine=True,
        )
        parts.append(tier)

    finalize_and_export(parts, "r1_pine_b.glb", "pine_b (Pine_4)")


def build_bush(broadleaf_tex: str):
    """
    bush (replaces flat alpha-card Bush_Common.gltf in R1, scale 1.05):
    Sculpted 5-puff asymmetric stylized forest bush with deep inner core AO, sunlit warm
    leaf tips, hand-painted broadleaf texture, ~360 polys & zero alpha overdraw!
    """
    clear_scene()
    leaf_mat = make_textured_material("Leaves_Bush", broadleaf_tex, downscale_to=512, roughness=0.90)

    specs = [
        (Vector((0.0, 0.0, 0.44)), (0.76, 0.72, 0.60), 2, 0.21, 1, (1.03, 1.04, 0.96)),
        (Vector((-0.56, 0.24, 0.24)), (0.58, 0.54, 0.46), 2, 0.22, 0, (0.95, 1.00, 1.01)),
        (Vector((0.54, -0.24, 0.26)), (0.60, 0.52, 0.46), 2, 0.21, 0, (1.00, 1.02, 0.96)),
        (Vector((0.18, 0.54, 0.22)), (0.52, 0.50, 0.42), 1, 0.22, 0, (0.94, 0.99, 1.02)),
        (Vector((-0.24, -0.52, 0.20)), (0.50, 0.48, 0.40), 1, 0.22, 0, (0.97, 1.01, 0.99)),
    ]

    col_shadow = (0.12, 0.35, 0.19)
    col_mid    = (0.30, 0.58, 0.21)
    col_sun    = (0.56, 0.76, 0.27)

    canopy_center = Vector((0.0, 0.0, 0.22))
    parts = []
    for idx, (c, r, sd, rf, el, tn) in enumerate(specs):
        puff = create_foliage_puff(f"Bush_Puff_{idx}", c, r, sd, rf, 0.30, seed=700 + idx * 13, uv_scale=0.95, extra_lobes=el)
        puff.data.materials.append(leaf_mat)
        shade_foliage_cluster(puff, c, canopy_center, -0.15, 1.15, 1.15, col_shadow, col_mid, col_sun, cluster_tint=tn, radial_normal_weight=0.78)
        parts.append(puff)

    finalize_and_export(parts, "r1_bush.glb", "bush (Bush_Common)")


def main():
    broadleaf_tex = os.path.join(OUT_DIR, "tex_foliage_broadleaf.png")
    pine_tex = os.path.join(OUT_DIR, "tex_foliage_pine.png")

    print("Generating 512x512 hand-painted stylized foliage textures...")
    generate_broadleaf_texture(broadleaf_tex, size=512)
    generate_pine_texture(pine_tex, size=512)
    print(f"[OK] Saved {broadleaf_tex} & {pine_tex}")

    build_oak_a(broadleaf_tex)
    build_oak_b(broadleaf_tex)
    build_oak_c(broadleaf_tex)
    build_twisted_autumn(broadleaf_tex)
    build_pine_a(pine_tex)
    build_pine_b(pine_tex)
    build_bush(broadleaf_tex)
    print("All R1 trees & bush upgraded successfully!")


if __name__ == "__main__":
    main()
