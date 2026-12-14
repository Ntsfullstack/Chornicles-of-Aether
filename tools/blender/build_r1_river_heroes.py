"""Blender 5.3. Run in a clean object-mode session. Writes two R1 GLBs only."""
from math import cos, sin, tau
from pathlib import Path
from random import Random
import runpy

kit = runpy.run_path(str(Path(__file__).with_name("build_r1_crag_tree.py")),
                     run_name="build_r1_crag_tree")
export = kit["export_asset"]
cushion = kit["add_cushion"]
tuft = kit["add_tuft"]


def alder(b):
    bark = b.spec("#4c3040", "#ab6d42", 0, 4.6, ao=.4)
    b.tube([(0, 0, 0), (0, 0, .42), (-.23, .05, 1.65), (.06, 0, 2.6),
            (.52, .18, 3.65), (.4, .32, 4.45), (.82, .25, 5.28)],
           [.49, .32, .26, .22, .16, .11, .05], bark, sides=8, twist=.36)
    for i in range(5):
        a = tau * i / 5
        b.tube([(0, 0, .65), (.42*cos(a), .42*sin(a), .18),
                (.92*cos(a), .92*sin(a), .04)], [.18, .14, .025], bark, sides=5)
    # Staggered fans leave windows between the low boughs and the crown.
    fans = [(-1.62, -.35, 3.15, 1.01), (1.72, -.65, 3.61, .92),
            (-.42, 1.26, 3.95, 1.12), (-.36, -1.02, 4.32, .91),
            (1.38, .53, 4.68, 1.04), (-.78, .04, 5.08, 1.19),
            (.72, .24, 5.54, 1.05)]
    rng = Random(124)
    for i, (x, y, z, r) in enumerate(fans):
        start = (-.13, 0, 1.86) if i < 3 else (.37, .12, 3.34)
        b.tube([start, (x*.54, y*.5, z-.82), (x*.85, y*.86, z-.42), (x,y,z)],
               [.145, .107, .072, .033], bark, sides=5)
        leaf = b.spec("#155959", "#a6d94c" if i % 2 else "#83d451",
                      z-.49, z+.56, ao=0, lit=.16)
        tip = b.spec("#438954", "#c7ea61", z-.32, z+.62, ao=0)
        cushion(b, (x,y,z), r, .88*r, .69*r, .08, leaf, i, sides=8)
        for j in range(4):
            a = tau*j/4 + i*1.7
            dx, dy = cos(a), sin(a)
            h = z + rng.uniform(-.22, .34)
            p = (x+.76*r*dx, y+.64*r*dy, h)
            cushion(b, p, .51*r, .44*r, .41*r, .09, leaf, 31+i*5+j,
                    sides=5, rot=(0, -.18, a))
            tuft(b, p, (dx,dy,.33), .78*r, .21*r, .11, tip)
            tuft(b, p, (dx-.52*dy,dy+.52*dx,.68), .64*r, .15*r, .09, tip)


def cliff(b):
    # Broken sandstone spurs. The back spine and central lip support both sheets.
    rng = Random(606)
    moss = b.spec("#315544", "#849c45", 0, 3.8, lit=.19)
    cap = b.spec("#628443", "#b8ce61", 0, 3.8)

    def face_tone(p, n, rgb):
        # Cool the return faces and darken the underside of the broken lip.
        shade = min(.72, max(0, .25 - .38*n.x + .05*n.y - .42*n.z))
        # Broad mineral bands baked into the corners, no runtime noise lookup.
        band = .5 + .5*sin(5.7*p.z + 1.1*p.x - .8*p.y)
        warm = kit["mix"](rgb, kit["hx"]("#ffdaae"), .16*band)
        return kit["mix"](warm, kit["hx"]("#524f71"), shade)
    pillars = [(-.46,.12,.94,.82,3.8,-.14), (.72,.13,.79,.78,3.14,.17),
               (-1.51,.08,.75,.64,2.58,-.15), (1.63,.04,.64,.63,1.83,.08),
               (-.08,.71,.87,.55,3.43,.2), (-.26,-.47,.94,.54,2.72,.12),
               (-1.11,-.69,.62,.49,1.56,-.18), (.89,-.68,.67,.49,1.12,.22)]
    for i, (x,y,w,d,h,lean) in enumerate(pillars):
        stone = b.spec("#685977", ("#f4c497","#edbd98","#dbb79e")[i%3],
                       .06, h*.94, ao=.24, lit=.08, fn=face_tone)
        seam = b.spec("#60516a", "#c38f79", 0, h)
        phase = rng.random()*.6
        angles = [phase+tau*j/7+rng.uniform(-.14,.14) for j in range(7)]
        split = rng.uniform(.36,.68)
        rings = []
        for t, radius in [(0,1.05),(split,.79),(split+.035,1.04),(.84,.92),(.96,.86),(1,.73)]:
            ring = []
            for a in angles:
                s = radius*rng.uniform(.94,1.06)
                lift = .05*sin(a+phase) if 0 < t < .96 else 0
                if t == .96:
                    lift = .032 - .092 * max(0, cos(2*a+phase))**3
                ring.append((x+lean*t+w*s*cos(a),y+d*s*sin(a),h*(t+lift)))
            rings.append(ring)
        b.tapered_ring(rings, [stone,seam,stone,stone,moss], cap_pids=(stone,cap))
        if i in (1,2,3,6):
            for j in range(3):
                a = 3.7+j*.57
                tuft(b, (x+lean+.48*w*cos(a), y+.48*d*sin(a), h-.03),
                     (cos(a),sin(a),1.1), .27, .062, .035, cap)
    # Keep the existing cascade footprint and crest contract.
    for k, size in enumerate((4.6, 2.5, 3.8)):
        lo = min(v.co[k] for v in b.bm.verts)
        hi = max(v.co[k] for v in b.bm.verts)
        for v in b.bm.verts:
            v.co[k] = (v.co[k]-lo)*size/(hi-lo) - (size*.5 if k < 2 else 0)


if __name__ == "__main__":
    kit["OUT_DIR"].mkdir(parents=True, exist_ok=True)
    export("hero_alder", alder)
    export("hero_cliff", cliff)
