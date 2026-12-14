"""North gate waylight, Blender 5.3. Local +X points into the road."""
from math import cos, sin, tau
from pathlib import Path
import runpy

kit = runpy.run_path(str(Path(__file__).with_name("build_r1_crag_tree.py")),
                     run_name="build_r1_crag_tree")
out = kit["OUT_DIR"].parent / "village"
export = kit["export_asset"]
export.__globals__["OUT_DIR"] = out


def waylight(b):
    wood = b.spec("#482939", "#a46b43", 0, 4)
    slate = b.spec("#434459", "#9aa6a8", 0, .78)
    brass = b.spec("#b36927", "#ffce68", 0, 4.4)
    blue = b.spec("#173565", "#2994c8", 1.6, 4.4)
    glass = b.spec("#ffb237", "#fff6bc", 2.62, 3.28, glow=.85)
    b.box((0,0,.29),(.69,.69,.58),slate,taper=(.8,.8))
    b.box((0,0,2.23),(.38,.38,3.52),wood,taper=(.78,.78))
    for h, width in [(.61,.63),(.81,.45),(3.46,.4),(3.92,.49)]:
        b.box((0,0,h),(width,width,.105),brass)
    b.box((.45,0,3.75),(2.16,.26,.23),wood)
    b.box((0,0,4.12),(.8,.8,.35),blue,taper=(.22,.22))
    b.box((0,0,4.39),(.2,.2,.25),brass,taper=(.04,.04))
    # Suspended six-sided lantern. Rigid pieces share one vertex-colour surface.
    x = 1.16
    b.tube([(x,0,2.38),(x,0,3.74)],[.046,.046],brass)
    b.tube([(x,0,2.56),(x,0,3.16)],[.25,.33],glass)
    b.tube([(x,0,2.46),(x,0,2.61)],[.16,.32],brass)
    b.tube([(x,0,3.15),(x,0,3.23),(x,0,3.45)],[.44,.44,.1],blue)
    for j in range(6):
        a = tau*j/6
        b.tube([(x+.25*cos(a),.25*sin(a),2.56),(x+.33*cos(a),.33*sin(a),3.17)],
               [.025,.031],wood,sides=4)
    # Two embroidered faces keep the crest readable coming from either region.
    for sign in (-1,1):
        y = sign*.25
        b.poly_plate([(-.39,y,3.54),(.39,y,3.54),(.35,y,1.84),(0,y,1.48),
                      (-.35,y,1.84)],(0,-sign*.045,0),blue)
        b.box((0,y,3.53),(.98,.095,.085),brass)
        for h,w,t in [(2.67,.284,.47),(1.92,.083,.12)]:
            b.poly_plate([(0,y,h+t),(w,y,h),(0,y,h-t),(-w,y,h)],
                         (0,sign*.026,0),brass)
    # Low planting kept outside the walkable strip on both sides.
    leaf = b.spec("#105843","#94ce50",0,.63)
    bloom = b.spec("#c05145","#ffcb5a",.28,.63)
    for j in range(16):
        a = tau*j/16
        dx,dy = cos(a),sin(a)
        kit["add_tuft"](b,(dx*.27,dy*.27,.035),(dx,dy,1.25+.5*sin(3*a)),
                        .61+.12*cos(5*a),.15,.076,leaf)
        if j % 3 == 0:
            b.boulder((dx*.48,dy*.48,.42),.135,.135,.13,bloom,122+j,sides=5,rings=1)


if __name__ == "__main__":
    out.mkdir(parents=True,exist_ok=True)
    export("waylight",waylight)
