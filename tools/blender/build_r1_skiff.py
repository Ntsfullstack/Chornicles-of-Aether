"""Blender 5.3, object mode. Local X follows the river. Skiff waterline at 0.22 m."""
from math import cos, sin, tau
from pathlib import Path
import runpy

kit = runpy.run_path(str(Path(__file__).with_name("build_r1_crag_tree.py")),
                     run_name="build_r1_crag_tree")


def lotus(b):
    greens = [b.spec(c, lit=.08, ao=.06) for c in ("#398269", "#71a748", "#a2c94c")]
    pink = b.spec("#b32e79", "#ffaddd", .08, .37, ao=0)
    blush = b.spec("#f660aa", "#fff1d5", .16, .44, ao=0)
    gold = b.spec("#ffad2e", "#ffe576", .2, .36, ao=0)
    for i, (x, y, r, a) in enumerate([(0,0,.49,.3),(-.57,.31,.29,2.8),
            (.48,-.36,.25,4.5),(.67,.24,.32,1.7),(-.61,-.27,.21,3.5)]):
        # Cupped blade, open notch and alternating radial panels.
        z = .009*i
        center = b.bm.verts.new((x,y,z))
        rim = []
        for j in range(15):
            v = a + j*(tau-.43)/14
            d = r*(1+.045*sin(5*v))
            rim.append(b.bm.verts.new((x+d*cos(v),y+d*sin(v),z+.038+.024*sin(3*v))))
        for j in range(14):
            b._face([center,rim[j],rim[j+1]], greens[i%2 + int(j in (1,5,9,12))])
    for layer, count in enumerate((9,7,5)):
        for i in range(count):
            a = tau*i/count + layer*.5
            kit["add_tuft"](b, (0,0,.075+layer*.036),
                            (cos(a),sin(a),.48+layer*.77), .35-layer*.026,
                            .093-layer*.012,.047,pink if not layer else blush)
    b.boulder((0,0,.345),.078,.078,.065,gold,37,sides=6)


def skiff(b):
    wood = b.spec("#482839","#b36338",0,.62)
    honey = b.spec("#854230","#e9a658",.15,.75)
    trim = b.spec("#ffcf76")
    teal = b.spec("#174354","#359a94",.2,.7)
    floor = b.spec("#613935")
    # Hollow clinker hull with upswept ends, recessed floor and contrasting rails.
    stations = [(-1.74,.035,.83),(-1.14,.47,.64),(-.32,.61,.58),
                (.64,.59,.61),(1.34,.38,.72),(1.85,.035,.99)]
    for sign in (-1,1):
        rings = []
        for x,w,h in stations:
            keel = max(0, h-.68)
            rings.append([(x,sign*y,z) for y,z in (
                (0,keel),(.78*w,keel+.09),(.95*w,h-.17),(w,h-.085),
                (w+.02,h),(max(0,w-.07),h),(.70*w,.34+keel),(0,.34+keel))])
        b.tapered_ring(rings, wood, side_pids=[wood,wood,teal,honey,trim,honey,floor,floor])
    for x,w in [(-.87,.48),(.06,.56),(.98,.44)]:
        b.box((x,0,.52),(.24,w*2,.075),honey)
    for i in range(3):
        b.box((-.41+i*.19,0,.35),(.17,.75,.036),wood)
    # Paddle rests diagonally across the gunwales.
    b.tube([(-1.2,-.23,.76),(1.12,.47,.76)],[.033,.042],trim,sides=6)
    b.box((.94,.416,.76),(.54,.18,.058),honey,rot=(0,0,.29),taper=(.98,.82))
    for j in range(3):
        loop = [(-.84+.17*cos(tau*i/10),.14+.17*sin(tau*i/10),.576+.043*j)
                for i in range(11)]
        b.tube(loop,[.027]*11,trim,sides=4)


if __name__ == "__main__":
    kit["OUT_DIR"].mkdir(parents=True, exist_ok=True)
    kit["export_asset"]("lotus", lotus)
    kit["export_asset"]("skiff", skiff)
