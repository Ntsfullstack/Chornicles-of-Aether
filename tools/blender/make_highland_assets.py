"""R7, metres, ground at zero and front facing -Y.

blender -b --factory-startup --python tools/blender/make_highland_assets.py -- assets/custom/environment/highland [names...]
Use 'sheet' to assemble existing exports at the same scale.
"""
import os
import sys
from math import pi, tau, sin, cos, atan2, hypot
from pathlib import Path

import bpy
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_river_assets as kit
import make_harbor_assets as harbor
import make_village_assets as village
import make_coast_buildings as coast
from make_coast_buildings import add, parts, local, block, beam, rod, cone, ball, mesh, panel

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("HIGHLAND_PREVIEWS", "C:/tmp/art-audit/b07_r7_highland"))
coast.audit = audit
out.mkdir(parents=True, exist_ok=True)
audit.mkdir(parents=True, exist_ok=True)
C, rand, jitter = kit.srgb, kit.rng.uniform, kit.jitter
stone, ash, slate, coal, iron = map(C, ("63606A", "98918B", "454353", "211D26", "383444"))
hide, rust, red, cord, ivory = map(C, ("CF864E", "A64327", "742C24", "EAAF54", "FFE8B6"))
gold, hot, fire, wood, bone = map(C, ("D8903B", "FFDC62", "FF6416", "61362A", "E6C99D"))
ochre_rune, wind_rune, fire_rune = map(C, ("E0B46A", "9FE8FF", "FF7A2E"))
bone_dark, hide_dark, ember_deep = map(C, ("B89A72", "8B4E2E", "C93612"))
sides = (-1, 1)
builders = {}


def asset(fn):
    builders[fn.__name__] = fn
    return fn


def sweep(path, c, n=8, flat=1):
    """Parallel transport of a polygon down a tapering horn, rib or pipe."""
    pts = [Vector(p[:3]) for p in path]
    verts, faces = [], [list(range(n))]
    for i, (p, row) in enumerate(zip(pts, path)):
        tangent = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized()
        u = tangent.orthogonal().normalized() if not i else (u-tangent*u.dot(tangent)).normalized()
        v = tangent.cross(u)
        for j in range(n):
            a = tau*j/n
            verts.append(p+row[3]*(u*cos(a)+v*flat*sin(a)))
            if i:
                k, m = i*n+j, i*n+(j+1)%n
                faces.append((k-n, m-n, m, k))
    faces.append(list(range(len(verts)-n, len(verts))))
    return mesh(verts, faces, c)


def crag(x, y, h, w, d, c=stone, base=-.42):
    rocks = []
    village.rock_chunk(rocks, [], x, y, base, h, w, d, "Basalt", jitter(c, .17),
                       lean=(rand(-.13, .13), .06), n=7, moss=False)
    for o in rocks:
        add(o, min(.055, w*.08))


def weather(p, n, c):
    # Preserve vivid ember glow and carved rune inlays from darkening/dust.
    r, g, b = c
    if (r > .78 and g < .75 and b < .18) or (b > .70 and g > .65) or (r > .88 and g > .62 and b < .25):
        return [min(1, v * 1.04) for v in c]
    grain = noise.noise(p*1.65) + .46*noise.noise(p*5.1)
    dust = kit.smooth01(.65, -.16, p.z)
    c = kit.mix(c, C("88432C"), dust*(.33+.19*grain))
    if n.z > .45:
        c = kit.mix(c, C("EFB768"), .18*kit.smooth01(.12, .78, grain))
    return [min(1, v*(1 + .15*grain - .28*dust)) for v in c]


def brazier_cup(x, y, z, r=.38, h=.34):
    """Compact forged iron & bronze ember basin for pillars and steps."""
    with local(x, y, z):
        cone(0, 0, -.04, .08, r*.72, r*.62, iron, 8)
        cone(0, 0, .06, h, r*.58, r*1.04, iron, 8)
        add(harbor.ring(h, r*1.02, .036, "Rim", gold, 12, 4))
        cone(0, 0, h-.05, h+.02, r*.84, r*.84, fire, 8)
        for i in range(5):
            a = tau*i/5 + .3
            ball(cos(a)*r*.38, sin(a)*r*.38, h+.03, .11, .11, .09, (hot, fire, ember_deep)[i%3])


@asset
def last_flame():
    # Recessed dark basalt core kept cleanly inside the bevelled stone ring.
    cone(0, 0, -.42, .52, .84, .82, slate, 12)
    for layer in range(2):
        for i in range(9):
            with local(yaw=tau*(i+.5*layer)/9):
                r = 1.12-.09*layer
                pts = [(sin(a)*k, -cos(a)*k, z) for z in
                       ((-.24, .34) if not layer else (.32, rand(.62, .73)))
                       for a, k in ((-.34, .56), (-.34, r), (.34, r), (.34, .56))]
                add(kit.hexa(pts, "Hearth", jitter(ash if layer else stone, .21)), .04)
    cone(0, 0, .48, .70, .52, .80, iron, 14)
    add(harbor.ring(.71, .76, .048, "Lip", gold, 18, 5))
    # Forged iron strap claws anchoring the bronze bowl into the basalt ring.
    for i in range(4):
        with local(yaw=tau*i/4 + pi/4):
            block(0, -.84, .54, .11, .16, .42, iron, .012)
            block(0, -.78, .73, .14, .16, .09, gold)
    cone(0, 0, .67, .72, .70, .70, fire, 14)
    for i in range(18):
        with local(yaw=i*2.4):
            ball(rand(.10, .56), 0, .73, .12, .13, rand(.07, .14), (hot, fire, rust)[i%3])
    for i in range(7):
        with local(yaw=tau*i/7):
            a, b = (.52, .12, .77), (.03, -.08, rand(1.14, 1.42))
            rod(a, b, .105, wood if i%2 else coal)
            rod(a, (.56, .135, .74), .081, hide)
            rod((.52, .02, .79), (.16, -.14, 1.09), .024, fire, 5)
    # Iron fire-poker & spare charred logs resting cleanly outside the stone ring.
    rod((1.04, -.94, -.02), (.74, -.64, .92), .024, iron, 5)
    rod((.74, -.64, .92), (.68, -.58, .98), .042, gold, 5)
    for j in range(3):
        with local(-.92 - j*.14, -.72 + j*.12, .12, yaw=.65 + j*.18):
            rod((0, -.36, 0), (0, .36, 0), .085, wood if j != 1 else coal, 6)


def open_lantern(x, y, z, drop=.30):
    """Hanging open-cage forged iron ember lantern with visible glowing core."""
    with local(x, y, z):
        rod((0, 0, 0), (0, 0, -drop), .022, iron, 5)
        cone(0, 0, -drop-.06, -drop+.02, .17, .09, iron, 6)
        cone(0, 0, -drop-.36, -drop-.30, .12, .15, iron, 6)
        for i in range(4):
            a = tau*i/4 + pi/4
            rod((cos(a)*.12, sin(a)*.12, -drop-.05), (cos(a)*.11, sin(a)*.11, -drop-.31), .016, iron, 4)
        ball(0, 0, -drop-.18, .10, .10, .12, hot)


@asset
def keeper_tent():
    """Fire-keeper hide tent framed by curved dragon-bone arches over a basalt ring."""
    # Grounded basalt foundation ring extending below grade (-0.45 m).
    cone(0, 0, -.45, .14, 2.38, 2.28, slate, 12)
    cone(0, 0, .10, .18, 2.18, 2.15, rust, 12)
    # Perimeter basalt anchor stones.
    for i in range(10):
        a = tau*i/10 + .15
        if abs(a - 1.5*pi) < .48:
            continue
        with local(cos(a)*2.24, sin(a)*2.08, .02, yaw=a):
            block(0, 0, .14, .48, .58, .52, jitter(stone if i%2 else ash, .14), .04)
    # Shared dome profile function so ribs hug the hide canopy tightly with zero gap.
    rx_base, ry_base = 2.16, 2.00
    def dome_pt(ang, z_frac):
        # Smooth yurt/tepee dome from r=1.0 at z=0.08 to r=0.22 at z=2.96.
        r = 1.0 - 0.78 * (z_frac ** 1.35)
        z = 0.08 + 2.88 * z_frac
        return Vector((cos(ang)*rx_base*r, sin(ang)*ry_base*r, z))

    # 10 evenly spaced radial gores around the full 360 deg; front gore (-pi/2) open on lower 2 tiers!
    n_gores = 10
    z_levels = [0.0, 0.34, 0.68, 1.0]
    gore_angles = [-pi/2 - pi/n_gores + i*(tau/n_gores) for i in range(n_gores + 1)]
    # Curved bone ribs hugging the outside of every gore seam.
    for idx in range(n_gores):
        ang = gore_angles[idx]
        path = []
        for k in range(8):
            t = k / 7.0
            p = dome_pt(ang, t)
            # Push rib 0.07m outward along radial normal so it sits proudly on the hides.
            out_n = Vector((cos(ang), sin(ang), .12)).normalized()
            p_rib = p + out_n * .075
            if k == 0:
                p_rib.z = -.20
            path.append((p_rib.x, p_rib.y, p_rib.z, .078 * (1.0 - .35*t)))
        # Extend tip past smoke ring as crossed crown pole.
        top_p = dome_pt(ang, 1.0)
        tip = Vector((top_p.x*.35, top_p.y*.35, 3.55))
        path.append((tip.x, tip.y, tip.z, .042))
        sweep(path, jitter(bone if idx % 2 == 0 else ivory, .07), n=6, flat=.80)
    # Lashed smoke-vent collar ring at apex.
    add(harbor.ring(2.98, .50, .068, "SmokeRing", cord, 14, 5))
    add(harbor.ring(2.88, .55, .055, "SmokeBone", bone_dark, 14, 5))
    # Stitched layered hide canopy panels (gore 0 is the front doorway centered on -pi/2).
    for g in range(n_gores):
        a0, a1 = gore_angles[g], gore_angles[g + 1]
        am = (a0 + a1) * 0.5
        out_v = Vector((cos(am)*.065, sin(am)*.065, .035))
        for ti in range(len(z_levels) - 1):
            # Leave lower two tiers open on the front gore (g == 0) for the 2.0 m doorway!
            if g == 0 and ti < 2:
                continue
            z0, z1 = z_levels[ti], z_levels[ti + 1]
            if ti == 2:
                col = rust if g % 2 == 0 else red
            elif ti == 1:
                col = hide if (g + ti) % 2 == 0 else rust
            else:
                col = hide_dark if g % 3 == 0 else hide
            p00, p10 = dome_pt(a0, z0), dome_pt(a1, z0)
            p11, p01 = dome_pt(a1, z1), dome_pt(a0, z1)
            add(kit.hexa([p00, p10, p11, p01, p00+out_v, p10+out_v, p11+out_v, p01+out_v],
                         "HidePanel", jitter(col, .09)))
        # Gold-cord decorative trim seam along the mid belt (skip open doorway).
        if g != 0:
            p0 = dome_pt(a0, z_levels[1]) + Vector((cos(a0)*.07, sin(a0)*.07, 0))
            p1 = dome_pt(a1, z_levels[1]) + Vector((cos(a1)*.07, sin(a1)*.07, 0))
            rod(p0, p1, .034, cord, 5)
    # Recessed dark interior screen tucked strictly inside the tent cone.
    panel([(-.88, .14), (.88, .14), (.46, 1.94), (-.46, 1.94)], -.88, .12, coal)
    # Interior rug + hide bedroll visible just inside the open doorway.
    block(0, -1.45, .19, 1.28, .92, .05, red)
    block(0, -1.45, .21, .92, .62, .04, cord)
    # Front arched jawbone/rib doorway portal facing -Y (Godot +Z).
    for s in sides:
        jamb = [
            (s*.94, -1.94, -.28, .115),
            (s*.92, -1.98, .62, .105),
            (s*.82, -1.94, 1.38, .095),
            (s*.52, -1.80, 1.98, .082),
            (s*.08, -1.66, 2.28, .068),
            (s*-.38, -1.52, 2.66, .045),
        ]
        sweep(jamb, ivory, n=6, flat=.8)
        # Tied-back rust-red leather entry curtains framing the doorway.
        panel([(s*.18, 2.18), (s*.92, 1.96), (s*1.02, .18), (s*.64, .22), (s*.56, 1.18)],
              -1.84, .07, red if s < 0 else rust)
        rod((s*.58, -1.90, 1.12), (s*.98, -1.88, 1.08), .030, cord, 5)
        # Guy-line + bone stake outside front flanks.
        rod((s*1.76, -1.12, 1.08), (s*2.32, -1.48, .08), .022, cord, 4)
        rod((s*2.32, -1.48, -.25), (s*2.32, -1.48, .28), .045, bone, 5)
    # Carved bone brow crest & hanging open-cage ember lantern over the doorway.
    rod((-.66, -1.86, 2.12), (.66, -1.86, 2.12), .070, bone, 6)
    add(harbor.ring(2.22, .15, .038, "CrestLash", cord, 8, 4, 0, -1.76))
    open_lantern(0, -1.88, 2.12, .22)
    # Storytelling props: hide-stretching frame on -X side, firewood & clay water jar on +X.
    with local(-2.42, -.25, 0, yaw=-.22):
        for sy in (-.48, .48):
            rod((0, sy, -.28), (.16, sy, 1.38), .048, wood, 5)
        rod((.04, -.54, .32), (.04, .54, .32), .036, bone, 5)
        rod((.14, -.54, 1.24), (.14, .54, 1.24), .036, bone, 5)
        panel([(-.42, .38), (.42, .42), (.36, 1.18), (-.38, 1.15)], .09, .045, hide)
    for j in range(3):
        with local(1.92 + j*.14, -1.18 - j*.06, .12 + (j == 2)*.14, yaw=.42):
            rod((0, -.34, 0), (0, .34, 0), .08, wood, 6)
    cone(1.88, -.68, -.05, .36, .18, .26, rust, 8)
    cone(1.88, -.68, .36, .62, .26, .14, rust, 8)
    add(harbor.ring(.62, .15, .035, "JarLip", cord, 8, 4, 1.88, -.68))


@asset
def keeper_shelter():
    """Secondary fire-keeper hide awning on curved bone ribs with supply rack & fire standard."""
    # Basalt stone plinth extending below grade (-0.45 m).
    block(0, 0, -.20, 3.65, 3.05, .52, slate, .04)
    for i in range(4):
        for j in range(3):
            block(-1.26 + i*.84, -.92 + j*.92, .08, .80, .86, .12,
                  jitter(stone if (i+j)%2 == 0 else ash, .14), .018)
    # Four curved bone-rib uprights (taller in front -Y, sloping back to +Y).
    for s in sides:
        for t, y_pos, h_top in ((-1, -1.24, 2.52), (1, 1.24, 1.78)):
            rib = [
                (s*1.58, y_pos, -.30, .10),
                (s*1.66, y_pos, h_top*.48, .09),
                (s*1.52, y_pos, h_top, .078),
                (s*1.32, y_pos, h_top+.32, .045),
            ]
            sweep(rib, ivory if t < 0 else bone, n=6, flat=.82)
            # Stone socket collar at foot.
            block(s*1.58, y_pos, .16, .34, .34, .34, stone, .03)
        # Side eaves beam & arched bone rafter.
        rod((s*1.52, -1.36, 2.48), (s*1.52, 1.38, 1.76), .068, wood, 6)
    # Front and rear cross-poles + central ridge rib.
    rod((-1.78, -1.24, 2.48), (1.78, -1.24, 2.48), .075, bone, 6)
    rod((-1.72, 1.24, 1.76), (1.72, 1.24, 1.76), .072, wood, 6)
    rod((0, -1.38, 2.74), (0, 1.38, 2.02), .075, bone, 6)
    # Draped stitched hide awning panels with slight center crown.
    n_x = 4
    xs = [-1.68 + i*(3.36/n_x) for i in range(n_x + 1)]
    for i in range(n_x):
        x0, x1 = xs[i], xs[i + 1]
        c0 = .28 * (1.0 - (x0/1.68)**2)
        c1 = .28 * (1.0 - (x1/1.68)**2)
        for seg, (y0, y1, zf0, zf1) in enumerate(((-1.42, 0.0, 2.50, 2.16), (0.0, 1.42, 2.16, 1.76))):
            col = rust if (i + seg) % 2 == 0 else hide
            if seg == 0 and i in (1, 2):
                col = red
            p00 = Vector((x0, y0, zf0 + c0))
            p10 = Vector((x1, y0, zf0 + c1))
            p11 = Vector((x1, y1, zf1 + c1))
            p01 = Vector((x0, y1, zf1 + c0))
            th = Vector((0, 0, .075))
            add(kit.hexa([p00, p10, p11, p01, p00+th, p10+th, p11+th, p01+th],
                         "Awning", jitter(col, .09)))
    # Front valance banner strip in cord-gold & rust.
    for i in range(5):
        x = -1.32 + i*.66
        panel([(x-.30, 2.46), (x+.30, 2.46), (x+.24, 2.14), (x, 2.02), (x-.24, 2.14)],
              -1.36, .045, cord if i%2 == 1 else rust)
    # Rear hide windbreak wall.
    panel([(-1.56, .14), (1.56, .14), (1.56, 1.76), (-1.56, 1.76)], 1.24, .07, hide_dark)
    # Supply bench, stacked pine fuel logs, amphorae, and hanging ember brazier inside.
    block(-.68, .48, .54, 1.42, .68, .12, wood, .016)
    for sx in (-1.22, -.14):
        block(sx, .48, .30, .14, .56, .48, wood)
    for j in range(4):
        rod((-1.22, .32 + (j%2)*.26, .68 + (j//2)*.16), (-.16, .32 + (j%2)*.26, .68 + (j//2)*.16),
            .078, wood if j%2 == 0 else coal, 6)
    for cx, cy, sc in ((.78, .52, 1.0), (1.18, .22, .82)):
        cone(cx, cy, .12, .52*sc, .22*sc, .28*sc, rust, 8)
        cone(cx, cy, .52*sc, .82*sc, .28*sc, .14*sc, hide, 8)
        add(harbor.ring(.82*sc, .16*sc, .035*sc, "Rim", gold, 8, 4, cx, cy))
    # Tall Fire-Keeper bone standard & ember ring at front-right corner (replaces old banner).
    rod((1.72, -1.26, -.35), (1.76, -1.26, 3.62), .068, bone, 6)
    add(harbor.ring(3.52, .22, .045, "SunCrest", gold, 10, 4, 1.76, -1.26))
    ball(1.76, -1.26, 3.52, .11, .11, .11, fire)
    rod((1.76, -1.26, 3.16), (2.48, -1.26, 3.16), .04, wood, 5)
    panel([(1.82, 3.14), (2.44, 3.14), (2.40, 1.78), (2.12, 2.08), (1.84, 1.72)], -1.26, .045, rust)
    panel([(1.96, 2.78), (2.28, 2.78), (2.12, 2.26)], -1.29, .03, cord)
    # Hanging open-cage ember lantern under front ridge (cleanly clear of bench).
    open_lantern(0, -1.24, 2.70, .28)


@asset
def dragon_mural():
    """Carved basalt dragon-mural monument with sleeping-dragon bas-relief and 3 rune niches."""
    # Wide stepped basalt foundation plinth (-0.45 m below grade).
    block(0, .05, -.20, 4.35, 1.85, .56, slate, .05)
    block(0, .05, .24, 3.92, 1.48, .36, stone, .04)
    # Flanking rocky basalt outcrops anchoring the stele into the highland earth.
    crag(-2.05, .22, 1.38, .92, .98, slate)
    crag(2.08, .18, 1.24, .88, .94, stone)
    # Main carved basalt stele slab (front face at y = -0.34).
    block(0, .06, 1.72, 3.48, .78, 2.76, slate, .045)
    # Twin stepped side-pilasters with bronze bands & dragon-tooth finials.
    for s in sides:
        block(s*1.68, -.02, 1.78, .54, .94, 2.86, stone, .04)
        block(s*1.68, -.02, .62, .64, 1.04, .24, ash, .025)
        block(s*1.68, -.02, 2.98, .68, 1.08, .26, ash, .025)
        block(s*1.68, -.02, 2.48, .58, .98, .10, gold)
        sweep([(s*1.68, .02, 3.08, .18), (s*1.82, -.02, 3.46, .13), (s*2.02, -.06, 3.72, .05)],
              ash, n=6, flat=.85)
    # Massive overhanging stepped lintel with central dragon-brow peak.
    block(0, -.04, 3.16, 4.12, 1.12, .34, stone, .04)
    panel([(-1.55, 3.30), (0, 3.74), (1.55, 3.30), (1.35, 3.14), (-1.35, 3.14)], -.04, .92, ash)
    block(0, -.48, 3.16, 3.24, .12, .10, gold)
    # Recessed dark basalt tablet face framed inside the pillars.
    block(0, -.34, 1.72, 2.84, .12, 2.38, coal, .02)
    # Upper frieze (z = 1.95..2.88): sculpted bas-relief sleeping dragon curled horizontally.
    body_pts = [
        (-1.10, -.41, 2.26, .12),
        (-.74, -.42, 2.48, .16),
        (-.24, -.43, 2.56, .18),
        (.32, -.43, 2.48, .17),
        (.80, -.42, 2.30, .14),
        (1.12, -.40, 2.10, .10),
        (.78, -.39, 1.98, .07),
    ]
    sweep(body_pts, ash, n=6, flat=.55)
    # Dorsal ridge spikes along the sleeping dragon's back.
    for sx, sz in ((-.72, 2.66), (-.42, 2.74), (-.08, 2.76), (.26, 2.70), (.60, 2.54), (.90, 2.38)):
        panel([(sx-.07, sz-.10), (sx+.02, sz+.08), (sx+.09, sz-.08)], -.44, .05, gold)
    # Folded angular dragon wing relief above body.
    panel([(-.42, 2.50), (.20, 2.86), (.88, 2.64), (.50, 2.38), (-.12, 2.40)], -.43, .08, stone)
    for wx, wz in ((-.08, 2.64), (.26, 2.68), (.56, 2.54)):
        beam((wx-.22, -.47, wz-.14), (wx+.16, -.47, wz+.08), .042, gold)
    # Sculpted dragon snout, lower jaw, tucked foreclaw & twin sweeping horns on the left.
    block(-.94, -.45, 2.22, .38, .15, .20, ash, .02)
    block(-1.16, -.45, 2.18, .26, .14, .13, ash, .016)
    block(-1.12, -.44, 2.08, .22, .12, .07, stone, .01)
    # Tucked foreclaw beneath chin.
    for cx in (-.72, -.62, -.52):
        beam((cx, -.44, 2.12), (cx-.06, -.45, 1.96), .036, ivory)
    sweep([(-.82, -.45, 2.30, .052), (-.56, -.47, 2.46, .034), (-.32, -.47, 2.58, .015)], gold, n=5)
    sweep([(-.90, -.45, 2.28, .046), (-.68, -.47, 2.52, .026), (-.48, -.47, 2.68, .014)], gold, n=5)
    block(-1.04, -.53, 2.24, .09, .04, .05, fire)
    # Divider frieze band between dragon relief and 3 rune niches.
    block(0, -.39, 1.84, 2.88, .14, .10, stone)
    # Three recessed carved elemental rune niches (Stone -> Wind -> Fire, left to right).
    for i, (rx, rcol) in enumerate(((-.90, ochre_rune), (0.0, wind_rune), (.90, fire_rune))):
        with local(rx, -.36, 1.18):
            add(harbor.arch_panel((0, -.04, .08), .78, 1.04, .28, .14, 0, "Niche", stone, 6), .015)
            # Dark inner recessed tablet cleanly framed by stone arch.
            add(harbor.arch_panel((0, -.11, .05), .56, .82, .20, .05, 0, "Recess", coal, 6))
            if i == 0:
                panel([(-.18, -.22), (0, .28), (.18, -.22)], -.15, .05, rcol)
                panel([(-.24, -.26), (-.08, .04), (.08, -.26)], -.14, .04, rcol)
            elif i == 1:
                beam((-.18, -.15, -.16), (.14, -.15, .04), .055, rcol)
                beam((-.14, -.15, .04), (.18, -.15, .24), .055, rcol)
                beam((-.16, -.15, .18), (.06, -.15, .30), .045, rcol)
            else:
                panel([(-.16, -.24), (-.06, .18), (0, .02), (.06, .30), (.16, -.24)], -.15, .05, rcol)
                ball(0, -.16, -.08, .09, .05, .11, hot)
    for s in sides:
        block(s*1.45, -.74, .22, .48, .48, .54, stone, .03)
        brazier_cup(s*1.45, -.74, .50, .24, .22)


@asset
def dawn_steps():
    """Weathered basalt processional terrace steps & carved brazier cheek-walls for Bậc Đá Bình Minh."""
    block(0, 0, -.29, 6.80, 5.80, .60, slate, .03)
    # Broad walkable center flagstone terrace with subtle 3-tier dawn riser profile.
    rows = 6
    for r in range(rows):
        y = -2.35 + r * .94
        cols = 4 if r % 2 == 0 else 5
        span = 4.20
        step_w = span / cols
        tier_z = (r // 2) * .045
        for j in range(cols):
            x = -span/2 + (j + .5)*step_w + rand(-.03, .03)
            h = .07 + tier_z + rand(-.012, .012)
            block(x, y, h*.5, step_w - .07, .86, h + .08,
                  jitter(ash if (r+j)%3 == 0 else stone, .13), .022, yaw=rand(-.02, .02))
        if r in (2, 4):
            # Subtle bronze dawn-riser inlay strip marking each step terrace.
            block(0, y - .46, .06 + tier_z, 4.10, .08, .06, gold)
    # Central inlaid dawn sun-ring emblem flush in the middle flagstones.
    add(harbor.ring(.13, .62, .035, "DawnInlay", gold, 14, 4, 0, 0))
    for s in sides:
        block(s*2.18, 0, .09, .14, 5.45, .12, gold)
        block(s*2.78, 0, .30, .92, 5.40, .82, slate, .04)
        block(s*2.78, .25, .64, .82, 4.10, .44, stone, .035)
        block(s*2.78, .55, .92, .72, 2.40, .34, ash, .03)
        for ty in (-1.2, 0.0, 1.2):
            block(s*2.78, ty, .96, .88, .18, .14, gold)
        for end_y, pier_h in ((-2.48, 1.48), (2.48, 1.72)):
            block(s*2.82, end_y, pier_h*.5 - .12, 1.06, 1.06, pier_h + .24, stone, .045)
            block(s*2.82, end_y, pier_h - .04, 1.18, 1.18, .20, ash, .025)
            block(s*2.82, end_y, pier_h - .34, 1.12, 1.12, .10, gold)
            block(s*2.26, end_y, pier_h*.52, .08, .24, pier_h*.58, fire)
            brazier_cup(s*2.82, end_y, pier_h + .06, .36, .30)
    crag(-3.35, -.8, .72, .75, .95, slate)
    crag(3.38, .9, .68, .72, .88, stone)


@asset
def dwarf_forge():
    """Ancient dwarf forge carved into a basalt cliff: doorway, furnace glow, anvil, bellows, chimneys."""
    # Wide stone forge apron & deep buried foundation (-0.55 m below grade).
    block(0, -.35, -.28, 7.60, 6.40, .60, slate, .04)
    # Bevelled flagstones across the front smithy terrace (-Y side).
    for r in range(3):
        y = -3.10 + r * .92
        for j in range(6):
            x = -2.80 + j * 1.12 + rand(-.04, .04)
            block(x, y, .05, 1.04, .84, .14, jitter(stone if (r+j)%2 == 0 else ash, .14), .02)
    # Craggy basalt cliff outcrop rising behind (+Y) and wrapping the flanks (+-X).
    crag(0.0, 1.95, 5.85, 4.60, 2.85, slate, -.55)
    crag(-2.55, 1.25, 4.95, 2.75, 2.60, stone, -.55)
    crag(2.65, 1.35, 5.15, 2.85, 2.55, slate, -.55)
    crag(-3.20, -.45, 3.10, 1.85, 2.10, stone, -.55)
    crag(3.25, -.35, 3.25, 1.90, 2.05, ash, -.55)
    crag(-1.25, 2.45, 6.45, 2.45, 2.15, stone, -.55)
    crag(1.35, 2.35, 6.20, 2.35, 2.10, slate, -.55)
    # Hewn dwarven cliff-facade monolith framing the recessed furnace doorway (face at y = -1.10).
    block(0, .20, 2.15, 5.45, 2.35, 4.35, slate, .05)
    # Stepped angular dwarven portal jambs & buttresses flanking the doorway.
    for s in sides:
        block(s*2.12, -1.02, 2.10, 1.18, .92, 4.25, stone, .045)
        block(s*2.32, -.85, 1.05, .86, 1.25, 2.15, ash, .04)
        # Geometric dwarven bronze-gold stepped bands & diamond key plates.
        for bz in (.95, 2.55, 3.72):
            block(s*2.12, -1.06, bz, 1.28, .98, .12, gold)
        with local(s*2.12, -1.50, 1.75, roll=pi/4):
            block(0, 0, 0, .36, .08, .36, gold)
            block(0, -.04, 0, .18, .06, .18, fire)
        # Flanking doorway ember braziers.
        block(s*2.42, -1.96, .34, .68, .68, .72, stone, .035)
        brazier_cup(s*2.42, -1.96, .72, .32, .28)
    # Massive overhanging stepped-chevron dwarven lintel & hammer-anvil crest.
    block(0, -1.08, 4.22, 5.90, 1.32, .56, stone, .045)
    block(0, -1.16, 4.62, 4.90, 1.12, .36, ash, .04)
    panel([(-1.75, 4.78), (0, 5.42), (1.75, 4.78), (1.45, 4.55), (-1.45, 4.55)], -1.12, .92, stone)
    block(0, -1.72, 4.22, 4.85, .10, .12, gold)
    # Carved dwarven hammer & anvil emblem on the tympanum face.
    block(0, -1.62, 4.88, .58, .10, .18, gold)
    block(0, -1.62, 4.70, .30, .10, .20, gold)
    rod((-.42, -1.66, 5.02), (.42, -1.66, 5.02), .045, iron, 5)
    block(.38, -1.66, 5.02, .16, .12, .30, gold)
    # Deep recessed arched furnace doorway with iron arch ring, grate & glowing molten hearth!
    add(harbor.arch_panel((0, -1.06, 1.88), 3.05, 3.68, 1.25, .42, 0, "ForgeArch", ash, 8), .03)
    add(harbor.arch_panel((0, -1.24, 1.72), 2.38, 3.12, .96, .18, 0, "FurnaceMouth", coal, 8))
    # Glowing molten ember hearth backing & blazing coal mound inside the furnace doorway.
    add(harbor.arch_panel((0, -1.28, 1.32), 1.88, 2.08, .76, .10, 0, "EmberBack", ember_deep, 8))
    block(0, -1.25, .64, 1.98, .78, .66, iron, .025)
    block(0, -1.26, .98, 1.76, .68, .18, fire)
    for i in range(11):
        cx = -.68 + (i % 5) * .34 + rand(-.04, .04)
        cy = -1.36 + (i // 5) * .22
        ball(cx, cy, 1.12 + rand(0, .16), .18, .16, .14, (hot, fire, ember_deep)[i % 3])
    # Heavy vertical forged-iron furnace grate teeth across upper arch.
    for gx in (-.64, -.32, 0.0, .32, .64):
        block(gx, -1.38, 2.32, .08, .08, 1.05, iron)
    block(0, -1.38, 1.92, 1.78, .10, .10, iron)
    # Twin tall angular dwarven chimney vents rising from the cliff with ember-orange glow!
    for s in sides:
        cx, cy = s*1.68, .55
        block(cx, cy, 4.95, 1.26, 1.26, 3.10, slate, .04)
        block(cx, cy, 6.20, 1.06, 1.06, 1.15, stone, .035)
        for hz in (4.85, 5.72, 6.42):
            block(cx, cy, hz, 1.32 if hz < 5.5 else 1.14, 1.32 if hz < 5.5 else 1.14, .12, iron)
        # Ember-orange glowing chimney vent core & slatted iron cap visible from above!
        block(cx, cy, 6.84, .76, .76, .42, fire)
        ball(cx, cy, 7.02, .42, .42, .20, hot)
        for sx in (-.48, .48):
            for sy in (-.48, .48):
                block(cx + sx, cy + sy, 6.96, .16, .16, .52, iron)
        block(cx, cy, 7.26, 1.24, 1.24, .16, slate, .025)
        # Side ember glow louver slits proudly visible along chimney front face (-Y).
        block(cx, cy - .64, 5.26, .62, .10, .18, fire)
        block(cx, cy - .66, 5.26, .38, .08, .09, hot)
        block(cx, cy - .54, 6.08, .54, .10, .16, fire)
        block(cx, cy - .56, 6.08, .32, .08, .08, hot)
    # Central lower exhaust vent hood on cliff crest.
    block(0, .95, 5.55, 1.38, 1.08, 1.15, stone, .035)
    block(0, .95, 6.18, .92, .72, .26, fire)
    block(0, .95, 6.40, 1.48, 1.18, .14, iron, .02)
    # --- Forecourt Smithy Props (unobstructed on the front terrace) ---
    # 1. Heavy Dwarven Horn Anvil on iron-banded charred oak stump (front-left, x = -1.35, y = -2.42).
    with local(-1.35, -2.42, .08, yaw=.26):
        cone(0, 0, -.04, .68, .44, .38, wood, 10)
        for hz in (.18, .54):
            cone(0, 0, hz, hz+.07, .42, .41, iron, 10)
        # Anvil foot, waist, broad working face & tapered horn.
        block(0, 0, .74, .68, .36, .14, iron, .016)
        block(0, 0, .90, .42, .26, .22, slate, .014)
        block(-.04, 0, 1.06, .78, .36, .16, iron, .018)
        # Tapered conical anvil horn pointing +X (toward furnace/camera).
        with local(.34, 0, 1.06, roll=pi/2):
            cone(0, 0, 0, .44, .12, .025, ash, 8)
        # Red-hot glowing forged blade & smith's hammer resting on the anvil face!
        block(-.06, .02, 1.16, .62, .11, .03, hot, yaw=-.18)
        rod((-.26, -.12, 1.17), (.08, -.28, 1.17), .028, wood, 5)
        block(-.28, -.10, 1.18, .12, .22, .12, iron)
    # 2. Heavy Double-Chamber Leather & Timber Bellows (front-right, x = 1.48, y = -2.28, nozzle aimed into furnace).
    with local(1.48, -2.28, .08, yaw=.62):
        for sx in (-.34, .34):
            beam((sx, -.42, 0), (sx, -.12, .88), .09, wood)
            beam((sx, .48, 0), (sx, .12, .88), .09, wood)
        block(0, .02, .74, .82, .96, .10, wood, .014)
        for bi, (bz, bw, bl) in enumerate(((.86, .74, .92), (1.06, .66, .84), (1.24, .58, .74))):
            block(0, .05, bz, bw, bl, .15, rust if bi % 2 == 0 else hide_dark, .02)
        block(0, .06, 1.38, .66, .84, .09, wood, .014, pitch=.14)
        for sx in (-.24, .24):
            ball(sx, .28, 1.44, .04, .04, .04, gold)
        # Operating lever angled outward (+Y in local -> front-right in world) so it never clips the wall.
        rod((0, -.22, 1.40), (0, -.86, 1.82), .036, wood, 5)
        with local(0, .44, .98, pitch=-pi/2):
            cone(0, 0, 0, .68, .14, .055, iron, 8)
            cone(0, 0, .62, .70, .065, .065, fire, 8)
    # 3. Stone quenching trough on far-left (-2.72, -2.55) + coal & ember bin on far-right (2.72, -2.65).
    with local(-2.68, -2.62, .08, yaw=.18):
        block(0, 0, .34, 1.04, .68, .68, stone, .03)
        block(0, 0, .62, .82, .46, .12, wind_rune)
    with local(2.68, -2.68, .08, yaw=-.22):
        block(0, 0, .30, .96, .78, .62, wood, .025)
        for z in (.16, .48):
            block(0, 0, z, 1.02, .84, .08, iron)
        for i in range(6):
            ball(rand(-.28, .28), rand(-.20, .20), .64, .17, .16, .13, coal if i%3 else fire)


def rune_base_ring(stone_col, accent_col, count=5):
    """Shared grounded basalt plinth + open-front carved stone circle (front -Y left clear)."""
    cone(0, 0, -.45, .14, 1.38, 1.18, slate, 8)
    cone(0, 0, .10, .32, 1.12, .96, stone_col, 8)
    # 5 perimeter carved marker stones spaced around back/sides (skipping front -pi/2).
    for i in range(count):
        a = -0.35 + i * (pi + 0.70) / (count - 1)
        r = 1.92
        with local(cos(a)*r, sin(a)*r, 0, yaw=a + pi/2):
            h = rand(.44, .68)
            block(0, 0, h*.5 - .22, .62, .44, h + .44, jitter(stone_col, .15), .04,
                  pitch=rand(-.12, .12))
            block(0, -.21, h*.65, .36, .06, .08, accent_col)


@asset
def rune_stone():
    """Earth/Stone carved basalt monolith with terraced shoulders & ochre-gold diamond runes."""
    rune_base_ring(stone, ochre_rune, 5)
    # Heavy tiered hexagonal basalt obelisk (crown cradle at z = 3.55 for floating crystal at 3.9).
    cone(0, 0, .24, 1.55, .94, .78, slate, 6, .04)
    cone(0, 0, 1.48, 2.88, .76, .58, stone, 6, .04)
    cone(0, 0, 2.82, 3.55, .56, .42, ash, 6, .035)
    # Chunky stepped monolithic shoulder buttresses on +-X.
    for s in sides:
        block(s*.76, 0, 1.18, .44, .78, 1.85, stone, .04)
        block(s*.76, 0, 2.16, .52, .84, .18, ash, .025)
        block(s*.76, 0, 1.84, .48, .82, .10, ochre_rune)
    # Raised ochre-gold carved earth-mountain glyphs on front (-Y) and rear (+Y) faces.
    for s in sides:
        with local(0, s*.72, 1.65, yaw=0 if s < 0 else pi):
            panel([(-.28, -.42), (0, .48), (.28, -.42)], -.06, .09, ochre_rune)
            panel([(-.14, -.24), (0, .18), (.14, -.24)], -.11, .06, slate)
            block(0, -.06, .68, .48, .08, .09, gold)
            block(0, -.06, -.64, .58, .08, .09, gold)
    # Four-prong carved stone cradle at z = 3.45..3.72 framing the floating crystal.
    for i in range(4):
        a = tau*i/4 + pi/4
        beam((cos(a)*.34, sin(a)*.34, 3.38), (cos(a)*.46, sin(a)*.46, 3.74), .12, ash)


@asset
def rune_wind():
    """Wind carved split-twin sweeping basalt spire with spiral cyan gale inlays."""
    rune_base_ring(ash, wind_rune, 5)
    # Sculpted wind-worn stepped base collar.
    cone(0, 0, .24, .92, .88, .74, slate, 8, .035)
    # Twin curved sweeping stone blades arching around an open central wind-eye!
    for s in sides:
        blade = [
            (s*.52, 0, .75, .28),
            (s*.72, s*.06, 1.52, .25),
            (s*.68, s*.08, 2.28, .21),
            (s*.46, s*.04, 2.98, .16),
            (s*.36, 0, 3.68, .09),
        ]
        sweep(blade, ash if s > 0 else stone, n=6, flat=.62)
        # Carved sky-cyan wind-channel inlays sweeping up the inner edge of each blade.
        inlay = [
            (s*.42, -.16, 1.05, .055),
            (s*.54, -.18, 1.82, .055),
            (s*.46, -.16, 2.58, .048),
            (s*.30, -.12, 3.22, .036),
        ]
        sweep(inlay, wind_rune, n=5, flat=.7)
    # Central stone wind-ring anchored cleanly into both curved stone blades via bronze tie-bars.
    with local(0, 0, 2.05, pitch=pi/2):
        add(harbor.ring(0, .42, .082, "WindEye", stone, 12, 5))
        add(harbor.ring(-.06, .37, .042, "WindGlow", wind_rune, 12, 4))
    for s in sides:
        block(s*.52, 0, 2.05, .36, .16, .14, gold)
    # Horizontal wind-fin cross-bar at base of the eye.
    block(0, 0, .96, 1.48, .26, .16, gold, .02)


@asset
def rune_fire():
    """Fire jagged volcanic obsidian-basalt horn monolith with glowing magma fissures."""
    rune_base_ring(slate, fire_rune, 5)
    # Scorched basalt bowl collar with glowing ember cracks.
    cone(0, 0, .20, .86, .96, .82, coal, 8, .035)
    add(harbor.ring(.86, .78, .072, "MagmaRing", fire, 12, 5))
    # Central jagged volcanic obsidian shaft.
    cone(0, 0, .68, 3.45, .64, .34, coal, 6, .035)
    # Bold glowing ember-orange flame emblem & magma fissures carved into the front (-Y) and rear faces!
    for s in sides:
        with local(0, s*.55, 1.85, yaw=0 if s < 0 else pi):
            panel([(-.24, -.46), (-.08, .28), (0, .06), (.08, .48), (.24, -.46)], -.06, .09, fire_rune)
            panel([(-.12, -.36), (0, .18), (.12, -.36)], -.11, .06, hot)
            beam((-.18, -.08, -.52), (.16, -.08, -.82), .055, fire)
            beam((.14, -.08, .54), (-.10, -.08, .92), .05, fire_rune)
    # Three swept basalt flame-fin buttresses curving upward into horned tips around z = 3.72.
    for i in range(3):
        with local(yaw=tau*i/3 - pi/6):
            fin = [
                (0, -.76, .42, .24),
                (0, -.82, 1.38, .21),
                (0, -.68, 2.34, .16),
                (0, -.48, 3.18, .12),
                (0, -.56, 3.74, .065),
            ]
            sweep(fin, slate if i % 2 == 0 else stone, n=6, flat=.72)
            # Prominent ember-orange magma vein proud on the outer spine of each fin!
            vein = [
                (0, -.96, .64, .068),
                (0, -1.00, 1.54, .062),
                (0, -.84, 2.44, .054),
                (0, -.62, 3.24, .042),
            ]
            sweep(vein, fire_rune if i != 1 else hot, n=5, flat=.70)
    cone(0, 0, 3.36, 3.52, .32, .36, fire, 8)
    ball(0, 0, 3.54, .22, .22, .14, hot)


@asset
def dragon_ribs():
    """Monumental articulated ancient dragon spine & sweeping ribcage archway for the graveyard."""
    # Continuous sinuous spinal column rising out of the earth at the tail (-X) and arching to neck (+X).
    n_v = 11
    spine_pts = []
    spine_sweep = []
    for i in range(n_v):
        t = i / (n_v - 1)
        x = -6.2 + 12.4 * t
        y = 1.15 * sin(t * pi * 1.4 - .3)
        # Smooth arch: tail emerges from ground (z=0.45), peak arches 4.25 m high over road, neck dips to 1.85 m.
        z = .45 + 3.80 * sin(t * pi * .86 + .12)
        if i == 0:
            z = -.35
        spine_pts.append(Vector((x, y, z)))
        spine_sweep.append((x, y, z, .28 + .18 * sin(t * pi)))
    sweep(spine_sweep, bone_dark, n=8, flat=.85)
    # Sculpted articulated vertebra collars & curved swept-back dorsal fin blades along the spine.
    for i in range(1, n_v):
        p = spine_pts[i]
        t = i / (n_v - 1)
        sz = .34 + .18 * sin(t * pi)
        tang = (spine_pts[min(i+1, n_v-1)] - spine_pts[max(i-1, 0)]).normalized()
        yaw = atan2(tang.y, tang.x)
        pitch_v = -atan2(tang.z, hypot(tang.x, tang.y))
        with local(p.x, p.y, p.z, yaw=yaw, roll=pitch_v):
            # Rounded hourglass vertebra spool instead of sharp cubes.
            with local(roll=pi/2):
                cone(0, 0, -.34, 0, sz*1.08, sz*.86, jitter(bone, .08), 8)
                cone(0, 0, 0, .34, sz*.86, sz*1.08, jitter(bone, .08), 8)
            # Swept-back curved dorsal neural spine blade.
            fin_h = .72 + .48 * sin(t * pi)
            sweep([(0, 0, sz*.55, .14), (-.22, 0, sz*.55 + fin_h*.52, .11),
                   (-.48, 0, sz*.55 + fin_h, .042)], jitter(ivory, .07), n=5, flat=.45)
            # Rounded transverse bony sockets where ribs attach.
            for s in sides:
                cone(0, s*sz*.68, -.06, .12, .20, .14, bone_dark, 6)
        # Sweeping curved dragon ribs arching high & wide over the walkway!
        if 1 <= i <= n_v - 2:
            for s in sides:
                broken = (i == 2 and s < 0) or (i == 6 and s > 0) or (i == 8 and s < 0)
                reach = 3.20 + 1.35 * sin(t * pi)
                k_max = 5 if broken else 8
                rib_path = []
                for k in range(k_max):
                    u = k / 7.0
                    ang = u * pi * .68
                    lat = sin(ang) * reach * (1.0 + .12*u)
                    z_rib = p.z + .52 * sin(u * pi * .85) - (p.z + .62) * (u ** 1.75)
                    dx_sweep = -0.55 * sin(u * pi)
                    rx = p.x + dx_sweep - tang.y * s * lat
                    ry = p.y + tang.x * s * lat
                    thick = (.26 + .06*sin(t*pi)) * (1.0 - .52*u)
                    rib_path.append((rx, ry, z_rib, thick))
                sweep(rib_path, jitter(ivory if (i + (1 if s > 0 else 0)) % 2 == 0 else bone, .08),
                      n=6, flat=.48)
    # Half-buried fallen broken rib shards & anchoring basalt rocks along the outer flanks.
    for bx, by, bw in ((-5.4, -2.6, 1.35), (1.8, 3.8, 1.5), (5.2, -3.1, 1.25)):
        crag(bx, by, .95, bw, 1.15, slate, -.45)
    sweep([(-2.8, -4.1, -.25, .20), (-2.1, -3.4, .58, .17), (-1.4, -2.9, .96, .12)], bone_dark, n=6, flat=.5)
    sweep([(2.2, 4.2, -.25, .22), (2.9, 3.5, .64, .18), (3.6, 3.0, .92, .11)], ivory, n=6, flat=.5)


@asset
def dragon_skull():
    """Sculpted ancient dragon skull half-embedded in basalt crags: tapered cranium, snout, fangs, horns."""
    # Organic basalt crags & buried earthen cradle (no flat rectangular slab!).
    crag(-1.55, .95, 1.05, 1.45, 1.55, slate, -.52)
    crag(1.58, .78, .96, 1.38, 1.42, stone, -.52)
    crag(0.0, 1.72, 1.15, 1.85, 1.35, slate, -.52)
    # Sculpted continuous organic cranium -> forehead -> elongated tapering snout via sweep!
    cranium_snout = [
        (0, 1.62, 1.28, 1.04),
        (0, .92, 1.36, 1.18),
        (0, .20, 1.24, .98),
        (0, -.52, 1.12, .78),
        (0, -1.28, .98, .60),
        (0, -1.98, .86, .44),
        (0, -2.48, .74, .26),
    ]
    sweep(cranium_snout, bone, n=8, flat=.66)
    # Sculpted upper nasal bridge & sagittal dorsal crest spine sweeping back over skull.
    sweep([(0, -2.18, .96, .12), (0, -1.32, 1.24, .16), (0, -.32, 1.48, .18),
           (0, .68, 1.88, .18), (0, 1.48, 2.08, .10)], ivory, n=5, flat=.55)
    # Deep shadowed orbital eye sockets & fiercely sculpted supraorbital brow horns!
    for s in sides:
        # Sunken dark orbital sockets tucked beneath the brow arches.
        ball(s*.76, .18, 1.16, .42, .48, .38, coal)
        # Sculpted bone cheek-plate & flared zygomatic arch framing the eye.
        sweep([(s*.48, .92, 1.78, .22), (s*1.04, .36, 1.84, .21),
               (s*1.08, -.28, 1.54, .17), (s*.74, -.64, 1.26, .13)], ivory, n=6, flat=.72)
        sweep([(s*.84, .82, .76, .20), (s*1.38, 1.08, .96, .16),
               (s*1.88, 1.58, 1.34, .06)], bone_dark, n=6, flat=.76)
        # Flared occipital frill spike behind jaw.
        sweep([(s*.92, 1.32, 1.18, .18), (s*1.46, 1.86, 1.46, .12), (s*1.82, 2.28, 1.72, .045)],
              bone, n=6, flat=.75)
        # Massive sweeping twin great dragon horns with subtle sculpted ridge flare (no grey spikes!).
        horn = [
            (s*.56, 1.18, 1.66, .30),
            (s*.88, 1.68, 2.00, .25),
            (s*1.12, 2.04, 2.26, .26),
            (s*1.34, 2.48, 2.58, .20),
            (s*1.52, 3.04, 3.10, .14),
            (s*1.48, 3.48, 3.60, .052),
        ]
        sweep(horn, jitter(bone_dark if s < 0 else bone, .06), n=7, flat=.86)
        # Sunken nostril cavities near snout tip.
        ball(s*.22, -1.94, .92, .12, .22, .11, coal)
    # Curved row of jagged upper ivory fangs along both maxilla sides.
    for s in sides:
        for fi, (fy, fl) in enumerate(((-.44, .46), (-.92, .56), (-1.40, .50), (-1.86, .42), (-2.22, .34))):
            fx = s * (.64 - fi * .085)
            fz = .76 - fi * .045
            cone(fx, fy, fz - fl, fz + .04, .022, .085, ivory if fi % 2 == 0 else bone, 5)
    # Cracked, slightly agape lower mandible resting in the highland dirt!
    for s in sides:
        jaw = [
            (s*.90, .82, .36, .24),
            (s*.74, -.22, .24, .21),
            (s*.52, -1.16, .18, .17),
            (s*.24, -1.98, .16, .15),
            (0, -2.28, .18, .14),
        ]
        sweep(jaw, bone_dark, n=6, flat=.74)
        for fy, fl in ((-.62, .28), (-1.22, .34), (-1.78, .28)):
            fx = s * (.48 if fy > -1.0 else (.36 if fy > -1.5 else .22))
            cone(fx, fy, .24, .24 + fl, .072, .018, ivory, 5)
    # Dark shadowed throat cavity tucked inside the jaws.
    ball(0, -.12, .56, .68, .92, .42, coal)


def gallery():
    """Assemble contact sheet of all 11 highland exports with zero overlap and 1.7 m scale boxes."""
    kit.reset()
    right = Vector((14, 8, 0)).normalized()
    back = Vector((-8, 14, 0)).normalized()
    layout = [
        [("last_flame", -19), ("keeper_tent", -7), ("keeper_shelter", 6), ("dragon_mural", 19)],
        [("dawn_steps", -19), ("dwarf_forge", -5), ("rune_stone", 9), ("rune_wind", 19)],
        [("rune_fire", -18), ("dragon_ribs", -1), ("dragon_skull", 16)],
    ]
    row_y = [15.5, 0.0, -15.5]
    for r_idx, row in enumerate(layout):
        for name, col in row:
            if not (out/(name+".glb")).is_file():
                continue
            pos = right * col + back * row_y[r_idx]
            bpy.ops.import_scene.gltf(filepath=str(out/(name+".glb")))
            o, = [o for o in bpy.context.selected_objects if o.type == 'MESH']
            o.location = pos
            lo_y = min(v.co.y for v in o.data.vertices)
            lo_x = min(v.co.x for v in o.data.vertices)
            kit.box(pos + Vector((lo_x - .85, lo_y - .65, .85)), (.48, .38, 1.7), "1.7m", red)
    coast.preview("contact_sheet", 9.0, True)


# BUILDERS
def build(name):
    kit.reset()
    parts.clear()
    kit.rng.seed("R7-"+name)
    builders[name]()
    mat = bpy.data.materials.new("Highland")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    col = nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .91
    mat.node_tree.links.new(col.outputs["Color"], shader.inputs["Base Color"])
    # Recenter the complete footprint, leaving the ground plane unchanged.
    bounds = [v.co.copy() for o in parts for v in o.data.vertices]
    shift = [-(min(p[i] for p in bounds)+max(p[i] for p in bounds))/2 for i in (0, 1)]
    for o in parts:
        o.data.transform(Matrix.Translation((*shift, 0)))
        o.data.materials.append(mat)
    kit.finish(parts, (out/(name+".glb")).as_posix(), .49, 0, weather=weather)
    obj = bpy.context.active_object
    tris = sum(len(f.vertices)-2 for f in obj.data.polygons)
    print(name, obj.dimensions[:], "offset", shift, flush=True)
    coast.preview(name, max(v.co.z for v in obj.data.vertices))
    assert tris <= (9000 if name in ("dwarf_forge", "dragon_ribs") else 6000)


if __name__ == "__main__":
    names = sys.argv[sys.argv.index("--")+2:]
    for key in names or builders:
        if key != "sheet":
            build(key)
    if not names or "sheet" in names:
        gallery()
