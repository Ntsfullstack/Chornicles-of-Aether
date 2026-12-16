# Asset "polished stylized" cho làng Lam Vụ (R0), không dùng asset ngoài:
#   stone_well.glb : giếng đá - bệ đá vòng, thành giếng 3 hàng đá xếp so le + hàng đá đỉnh, mặt nước,
#                    2 cột gỗ + trục tời có tay quay, dây + gàu gỗ đai sắt, mái ngói gỗ 2 dốc.
# Dùng chung helper của make_river_assets.py / make_harbor_assets.py (bevel, AO bake -> vertex color).
# Trục: Blender +Y = Godot -Z. Gốc: tâm mặt đất.
#
# blender -b --factory-startup --python tools/blender/make_village_assets.py -- <out_dir>
import math
import os
import sys

from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_river_assets as kit  # noqa: E402
import make_harbor_assets as harbor  # noqa: E402

srgb, jitter, mix, smooth01 = kit.srgb, kit.jitter, kit.mix, kit.smooth01
box = kit.box
cyl, rod, ring, smooth = harbor.cyl, harbor.rod, harbor.ring, harbor.smooth
rng = kit.rng
out_dir = kit.out_dir


def stone_well():
    kit.reset()
    objs = []
    soft = []
    stone = srgb("#C9BCA2")
    stone_dark = srgb("#A89A82")
    wood = srgb("#7B5536")
    wood_dark = srgb("#5C3E28")
    shingle = srgb("#9C4A32")
    iron = srgb("#3D3F45")
    water = srgb("#2E5D6B")

    # Bệ: vòng đá lát thấp quanh chân giếng (các phiến hình thang).
    n = 14
    for i in range(n):
        a0 = 2 * math.pi * i / n + 0.03
        a1 = 2 * math.pi * (i + 1) / n - 0.03
        r0, r1 = 1.08, 1.5
        pts = []
        for z in (0.0, 0.14 + rng.uniform(-0.02, 0.02)):
            for r, a in ((r0, a0), (r1, a0), (r1, a1), (r0, a1)):
                pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
        objs.append(kit.hexa(pts, "Pave%d" % i, jitter(stone_dark, 0.05)))

    # Thành giếng: 3 hàng khối đá cong xếp so le + hàng đá đỉnh nhô ra.
    def course(z0, z1, r_in, r_out, count, offset, color, tag):
        for i in range(count):
            a0 = 2 * math.pi * (i + offset) / count + 0.025
            a1 = 2 * math.pi * (i + 1 + offset) / count - 0.025
            sag = rng.uniform(-0.02, 0.02)
            pts = []
            for z in (z0, z1 + sag):
                for r, a in ((r_in, a0), (r_out, a0), (r_out, a1), (r_in, a1)):
                    pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
            objs.append(kit.hexa(pts, "%s%d" % (tag, i), jitter(color, 0.06)))

    course(0.12, 0.38, 0.72, 1.06, 11, 0.0, stone, "C0_")
    course(0.38, 0.62, 0.72, 1.04, 11, 0.5, stone, "C1_")
    course(0.62, 0.84, 0.72, 1.05, 11, 0.0, stone, "C2_")
    course(0.84, 0.98, 0.66, 1.14, 9, 0.25, srgb("#D8CDB5"), "Cap")
    objs.append(cyl(0.0, 0.62, 0.74, 0.74, "Core", stone_dark, seg=20))
    soft.append(cyl(0.5, 0.56, 0.7, 0.7, "Water", water, seg=20))

    # Cột gỗ + xà ngang + trục tời, tay quay, dây và gàu.
    for s in (-1, 1):
        objs.append(box((s * 0.98, 0, 1.75), (0.2, 0.22, 2.0), "Post%d" % s, jitter(wood, 0.04)))
        objs.append(box((s * 0.98, 0.0, 0.92), (0.32, 0.34, 0.16), "Foot%d" % s, wood_dark))
        objs.append(box((s * 0.86, 0, 2.55), (0.34, 0.12, 0.12), "Brace%d" % s, wood_dark, pitch=0.0, yaw=0.0))
    objs.append(box((0, 0, 2.8), (2.3, 0.2, 0.18), "Beam", wood))
    soft.append(rod((-0.9, 0, 1.95), (0.9, 0, 1.95), 0.09, "Axle", wood_dark, seg=10))
    soft.append(rod((-0.5, 0, 1.95), (0.5, 0, 1.95), 0.17, "Drum", wood, seg=12))
    soft.append(rod((1.0, 0, 1.95), (1.22, 0, 1.95), 0.04, "Crank0", iron))
    soft.append(rod((1.22, 0, 1.95), (1.22, 0, 1.6), 0.035, "Crank1", iron))
    soft.append(rod((1.22, 0, 1.6), (1.4, 0, 1.6), 0.05, "Handle", wood_dark))
    soft.append(rod((0.1, -0.17, 1.95), (0.1, -0.17, 1.28), 0.025, "Rope", srgb("#B79B6E")))
    soft.append(cyl(0.98, 1.26, 0.15, 0.19, "Bucket", wood, seg=12, x=0.1, y=-0.17))
    soft.append(ring(1.04, 0.165, 0.018, "Hoop0", iron, seg=16, minor_seg=4, x=0.1, y=-0.17))
    soft.append(ring(1.2, 0.185, 0.018, "Hoop1", iron, seg=16, minor_seg=4, x=0.1, y=-0.17))

    # Mái 2 dốc (sống mái theo X): 4 hàng ván ngói mỗi dốc, hàng trên chồng lên hàng dưới.
    ridge_z = 3.45
    span = 1.05
    pitch = math.atan2(ridge_z - 2.72, span)
    for side in (-1, 1):
        for row in range(4):
            t = (row + 0.5) / 4.0
            y = side * span * (1.0 - t) * 1.12
            z = 2.72 + (ridge_z - 2.72) * t + 0.06
            for k in range(6):
                x = -1.3 + 0.52 * k + (0.13 if row % 2 else 0.0)
                if x > 1.3:
                    continue
                objs.append(box((x, y, z), (0.5, 0.36, 0.05), "Sh%d_%d_%d" % (side, row, k),
                    jitter(shingle, 0.07), pitch=side * -pitch, yaw=rng.uniform(-0.03, 0.03)))
        objs.append(box((0, side * 0.55, 3.08), (2.7, 0.08, 0.08), "Purlin%d" % side, wood_dark, pitch=side * -pitch))
    objs.append(box((0, 0, ridge_z + 0.08), (2.85, 0.16, 0.14), "Ridge", wood_dark))
    for s in (-1, 1):
        for side in (-1, 1):
            objs.append(box((s * 1.36, side * 0.5, 3.1), (0.07, 1.05, 0.1), "Barge%d%d" % (s, side), wood,
                pitch=side * pitch))

    kit.bevel_all(objs, 0.025, segments=1)
    smooth(soft)

    moss = srgb("#6E8A4A")

    def weather(co, nrm, c):
        if c[2] > c[0] * 0.9:  # nước / sắt giữ nguyên
            return c
        damp = 1.0 - smooth01(0.0, 0.5, co.z)
        c = mix(c, [x * 0.72 for x in c], damp * 0.6)
        if co.z < 1.0 and nrm.z > 0.2:
            m = smooth01(0.1, 0.5, noise.noise(co * 2.4))
            c = mix(c, moss, m * 0.55 * nrm.z)
        if co.z < 1.0:
            g = noise.noise(co * 5.0 + Vector((3.0, 1.0, 0.0)))
            c = [x * (0.93 + 0.07 * g) for x in c]
        return c

    kit.finish(objs + soft, out_dir + "/stone_well.glb", ao_strength=0.6, ground_z=0.0, weather=weather)


# ------------------------------------------------------------------ vách núi + đá rêu
# Khối đá = bao lồi (convex hull) của 3 vòng điểm siêu-elip (đáy, phình giữa, đỉnh thu vào),
# gộp mặt đồng phẳng -> mặt cắt phẳng to kiểu "stylized", vát cạnh 1 nấc.
# Mỗi khối đội 1 "mũ rêu" riêng: bao lồi trùm mép đỉnh, mép dưới rủ xuống so le thành vệt rêu.
STONE = srgb("#958B7D")
STONE_COOL = srgb("#80858A")
STONE_DARK = srgb("#6E685F")
MOSS = srgb("#679040")
MOSS_DARK = srgb("#4E7A30")


def _spow(v, p):
    return math.copysign(abs(v) ** p, v)


def _hull(points, name, color):
    import bmesh
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in points]
    res = bmesh.ops.convex_hull(bm, input=verts)
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk:
        bmesh.ops.delete(bm, geom=junk, context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(7.0), verts=bm.verts[:], edges=bm.edges[:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kit.obj_from_bmesh(bm, name, color)


def rock_chunk(rocks, caps, cx, cy, z0, z1, w, d, name, color=None, inset=0.14, lean=(0.0, 0.0),
        n=8, boxy=0.55, moss=True, drape=(0.12, 0.5)):
    """Thêm 1 khối đá (+ mũ rêu) vào danh sách rocks/caps. lean = lệch tâm đỉnh (x, y) theo mét."""
    h = z1 - z0
    color = color or jitter(mix(STONE, STONE_COOL, rng.random()), 0.07)
    phase = rng.uniform(0, math.tau)
    angles = [phase + math.tau * i / n + rng.uniform(-0.22, 0.22) for i in range(n)]
    radii = [rng.uniform(0.8, 1.0) for _ in range(n)]
    slope = (rng.uniform(-0.12, 0.12), rng.uniform(-0.05, 0.16))  # mặt đỉnh nghiêng nhẹ
    pts = []
    top = []
    for t, k, sh in ((0.0, 1.0, 0.0), (0.5, 1.03, 0.45), (1.0, 1.0 - inset, 1.0)):
        for a, r in zip(angles, radii):
            rr = r * k * rng.uniform(0.97, 1.03)
            p = Vector((cx + lean[0] * sh + w * 0.5 * rr * _spow(math.cos(a), boxy),
                        cy + lean[1] * sh + d * 0.5 * rr * _spow(math.sin(a), boxy),
                        z0 + h * t + (rng.uniform(-0.07, 0.07) * h if t > 0.0 else 0.0)))
            if t == 1.0:
                p.z += (p.x - cx) * slope[0] + (p.y - cy) * slope[1]
            pts.append(p)
            if t == 1.0:
                top.append(p)
    rocks.append(_hull(pts, name, color))
    if not moss:
        return
    centre = sum(top, Vector()) / len(top)
    cap_pts = []
    green = jitter(mix(MOSS, MOSS_DARK, rng.random() * 0.6), 0.05)
    for p in top:
        rel = p - centre
        out = Vector((rel.x * 1.1, rel.y * 1.1, 0.0))
        drop = rng.uniform(*drape)
        if rng.random() < 0.3:
            drop *= 1.7  # vệt rêu rủ dài
        cap_pts.append(centre + out + Vector((0, 0, rel.z - min(drop, h * 0.6))))
        cap_pts.append(centre + Vector((rel.x * 1.04, rel.y * 1.04, rel.z + 0.06)))
        cap_pts.append(centre + Vector((rel.x * 0.8, rel.y * 0.8, rel.z + 0.14)))
    cap_pts.append(centre + Vector((0, 0, 0.2)))
    caps.append(_hull(cap_pts, name + "_moss", green))


def _weather_rock(co, nrm, c):
    is_moss = c[1] > c[0] * 1.15
    g = noise.noise(co * 0.55 + Vector((7.0, 3.0, 1.0)))
    if is_moss:
        # Rêu sáng ở mặt trên đón nắng, sẫm hơn ở mép rủ.
        # Mép rủ (mặt đứng) sẫm, mặt trên sáng; loang mảng rêu non vàng / rêu già sẫm theo noise.
        up = max(nrm.z, 0.0)
        k = 0.55 + 0.33 * up * up + 0.14 * g
        young = smooth01(-0.1, 0.4, noise.noise(co * 1.6 + Vector((5.0, 2.0, 8.0))))
        c = mix(c, srgb("#A3B552"), young * 0.6 * up)
        return [x * k for x in c]
    # Đá: "tô bóng sẵn" kiểu stylized - mặt ngửa sáng, mặt đứng/úp tối, chân vách sẫm dần,
    # dải vân ngang (tầng đá), loang noise; chân đá ẩm sẫm + chút rêu xanh dưới chân.
    face = 0.84 + 0.2 * max(nrm.z, 0.0) - 0.16 * max(-nrm.z, 0.0)
    height = 0.74 + 0.3 * smooth01(0.0, 3.5, co.z)
    band = noise.noise(Vector((co.x * 0.15, co.y * 0.15, co.z * 2.2)))
    c = [x * face * height * (0.9 + 0.16 * band + 0.1 * g) for x in c]
    damp = 1.0 - smooth01(0.0, 0.7, co.z)
    c = mix(c, [x * 0.78 for x in c], damp * 0.7)
    if nrm.z > 0.35:
        m = smooth01(0.05, 0.45, noise.noise(co * 1.3))
        c = mix(c, MOSS_DARK, m * 0.7 * nrm.z)
    lichen = smooth01(0.35, 0.6, noise.noise(co * 2.1 + Vector((1.0, 9.0, 4.0))))
    return mix(c, srgb("#B8B49A"), lichen * 0.25)


def _finish_rocks(rocks, caps, path):
    kit.bevel_all(rocks, 0.06, segments=1, angle=25.0)
    kit.bevel_all(caps, 0.05, segments=1, angle=25.0)
    kit.finish(rocks + caps, path, ao_strength=0.62, ground_z=0.0, weather=_weather_rock)


def mossy_cliff(name, width, tiers, foot=4, seed=1):
    """Vách đá nhiều tầng, mặt trước quay về -Y (Godot +Z). tiers: (z0, z1, front_y, depth, blocks)."""
    kit.reset()
    rng.seed(seed)
    rocks, caps = [], []
    for ti, (z0, z1, fy, depth, blocks) in enumerate(tiers):
        cuts = sorted(rng.uniform(0.15, 0.85) for _ in range(blocks - 1))
        edges = [0.0] + cuts + [1.0]
        # Chia đều hơn: kéo các mốc cắt về lưới đều 50%.
        edges = [e * 0.5 + (i / blocks) * 0.5 for i, e in enumerate(edges)]
        for b in range(blocks):
            x0 = -width * 0.5 + edges[b] * width
            x1 = -width * 0.5 + edges[b + 1] * width
            bw = (x1 - x0) * 1.22
            stagger = rng.uniform(-0.35, 0.35)
            zt = z1 + rng.uniform(-0.5, 0.45)
            rock_chunk(rocks, caps, (x0 + x1) * 0.5, fy + depth * 0.5 + stagger, z0, zt, bw, depth,
                "%s_t%d_%d" % (name, ti, b), inset=rng.uniform(0.16, 0.3), n=7,
                lean=(rng.uniform(-0.3, 0.3), rng.uniform(0.05, 0.45)), boxy=rng.uniform(0.65, 0.85),
                drape=(0.3, 0.85) if ti == len(tiers) - 1 else (0.2, 0.55))
    fy0 = tiers[0][2]
    for i in range(foot):
        x = -width * 0.5 + width * (i + 0.5) / foot + rng.uniform(-0.6, 0.6)
        s = rng.uniform(0.7, 1.25)
        rock_chunk(rocks, caps, x, fy0 - 0.15 + rng.uniform(-0.2, 0.3), 0.0, s * rng.uniform(0.6, 0.9),
            s * 1.3, s * 1.1, "%s_foot%d" % (name, i), inset=0.25, n=7, boxy=0.7,
            moss=rng.random() < 0.6, drape=(0.06, 0.2))
    _finish_rocks(rocks, caps, out_dir + "/%s.glb" % name)


def mossy_boulder(name, size, parts=1, seed=1):
    kit.reset()
    rng.seed(seed)
    rocks, caps = [], []
    sx, sy, sz = size
    rock_chunk(rocks, caps, 0.0, 0.0, 0.0, sz, sx, sy, name, inset=0.3, n=8, boxy=0.85,
        lean=(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)), drape=(0.2, 0.5))
    for i in range(parts - 1):
        a = rng.uniform(0, math.tau)
        k = rng.uniform(0.4, 0.6)
        rock_chunk(rocks, caps, math.cos(a) * sx * 0.55, math.sin(a) * sy * 0.55, 0.0, sz * k,
            sx * k * 1.1, sy * k * 1.1, "%s_%d" % (name, i), inset=0.25, n=7, boxy=0.75,
            moss=rng.random() < 0.7, drape=(0.05, 0.18))
    _finish_rocks(rocks, caps, out_dir + "/%s.glb" % name)


def village_rocks():
    # Vách cao (bờ Bắc/Tây - phông nền phía camera nhìn tới), gờ thấp (bờ Nam - phía camera, không che).
    mossy_cliff("cliff_moss_tall_a", 8.6, [(0.0, 2.4, -1.9, 3.4, 3), (2.0, 3.9, -0.9, 3.0, 3),
        (3.5, 5.3, 0.0, 2.6, 2)], foot=4, seed=11)
    mossy_cliff("cliff_moss_tall_b", 8.6, [(0.0, 2.0, -1.7, 3.2, 3), (1.7, 3.6, -0.7, 3.0, 2),
        (3.3, 4.8, 0.2, 2.4, 3)], foot=3, seed=23)
    mossy_cliff("cliff_moss_low", 8.2, [(0.0, 1.15, -1.1, 2.6, 3), (0.9, 1.9, -0.2, 2.2, 2)],
        foot=3, seed=37)
    mossy_boulder("boulder_moss_a", (1.9, 1.6, 1.3), parts=1, seed=41)
    mossy_boulder("boulder_moss_b", (2.4, 1.9, 1.7), parts=3, seed=53)
    mossy_boulder("boulder_moss_c", (1.3, 1.1, 0.8), parts=2, seed=67)


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 2] if len(sys.argv) > sys.argv.index("--") + 2 else "all"
    if which in ("all", "well"):
        stone_well()
    if which in ("all", "rocks"):
        village_rocks()
