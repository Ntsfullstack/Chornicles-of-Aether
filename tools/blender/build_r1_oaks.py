"""Three R1-only canopy meshes. Run in a clean Blender 5.3 object-mode session."""
from math import sin, cos, tau
from pathlib import Path
from random import Random
import runpy

kit = runpy.run_path(str(Path(__file__).with_name("build_r1_crag_tree.py")),
                     run_name="build_r1_crag_tree")
export = kit["export_asset"]
out = kit["OUT_DIR"].parent / "trees"
export.__globals__["OUT_DIR"] = out

# x, y, z, radius in metres. Broad fork, upright leader, low spreading crown.
FORMS = {
    "a": [(-1.56,-.38,4.73,1.18),(1.36,-.74,5.05,1.21),(-.5,1.27,5.58,1.36),
          (-.61,-1.01,6.15,1.4),(1.18,.5,6.64,1.48),(-.56,.08,7.46,1.55)],
    "b": [(-1.24,.4,4.18,1.09),(.81,-1.06,5.07,1.18),(.83,.86,5.72,1.39),
          (-.98,-.55,6.29,1.32),(-.42,.61,7.13,1.22),(.51,-.12,8.01,1.35)],
    "c": [(1.72,.12,3.82,1.13),(-1.58,-.48,4.17,1.25),(-.56,1.28,4.58,1.49),
          (.48,-1.27,4.86,1.42),(1.08,.56,5.57,1.4),(-.69,-.21,6.18,1.64)],
}


def oak(b, key):
    rng = Random(311 + ord(key))
    fans = FORMS[key]
    top = fans[-1][2]
    bark = b.spec("#482c2b", "#99623f", 0, top, ao=.38)
    trunk = [(0,0,0),(0,0,.51),(.04,0,2.2),(-.21,.07,3.12),
             (.14,.18,top*.70),(-.08,0,top*.88),fans[-1][:3]]
    b.tube(trunk,[.45,.35,.29,.25,.182,.126,.05],bark,sides=8,twist=.38)
    for i in range(5):
        a = tau*i/5 + .3
        b.tube([(0,0,.78),(.45*cos(a),.45*sin(a),.17),(.92*cos(a),.92*sin(a),0)],
               [.18,.135,0],bark,sides=5,caps=(True,False))
    # Per-vertex gradients avoid splitting the canopy at every face for baked light.
    sun = {"a":"#90c852","b":"#73b96a","c":"#adc44c"}[key]
    for i,(x,y,z,r) in enumerate(fans):
        if i < 5:
            origin = max((p for p in trunk if p[2] < z-1.25),key=lambda p:p[2])
            b.tube([origin,(x*.52,y*.54,z-1.05),(x*.87,y*.9,z-.68),(x,y,z)],
                   [.155,.125,.087,.045],bark,sides=5)
        leaf = b.spec("#17514b" if i<3 else "#216140",sun,z-.64,z+1.24,ao=0,lit=0)
        tip = b.spec("#408446",sun,z-.42,z+.78,ao=0,lit=0)
        kit["add_cushion"](b,(x,y,z),r,.94*r,.82*r,.04,leaf,111+i,sides=8)
        for j in range(4):
            a = tau*j/4+i*2.13+rng.uniform(-.3,.3)
            u,v = cos(a),sin(a)
            p = (x+.72*r*u,y+.69*r*v,z+rng.uniform(-.32,.3))
            kit["add_cushion"](b,p,.55*r,.53*r,.56*r,.04,leaf,90+i*4+j,
                               sides=5,rot=(0,-.17,a))
            kit["add_tuft"](b,p,(u,v,.42),.75*r,.20*r,.14,tip)
    for face in b.bm.faces:
        if face[b.pid_layer] != bark:
            face.smooth = True


if __name__ == "__main__":
    out.mkdir(parents=True,exist_ok=True)
    for name in FORMS:
        export("lam_oak_"+name,lambda b: oak(b,name))
