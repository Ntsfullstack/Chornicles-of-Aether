"""R6 Thánh Điện Nhật Nguyệt. Metres, front -Y, Z=0 at grade.
blender -b --factory-startup -P tools/blender/make_temple_assets.py -- assets/custom/environment/temple [names ...]
"""
import os
import sys
from math import cos, sin, pi, tau, atan2
from pathlib import Path

import bpy
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_river_assets as kit
import make_harbor_assets as harbor
import make_coast_buildings as coast
from make_coast_buildings import local, block, panel, cone, rod, add, mesh, ball, parts

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("TEMPLE_PREVIEWS", "C:/tmp/art-audit/b06_r6_temple"))
C, jitter, rand = kit.srgb, kit.jitter, kit.rng.uniform
ivory, sand, marble, shadow, pale = map(C, ("FFF0CE", "EAC28B", "E6F1FA", "948877", "C9BCA3"))
gold, silver, bronze, midnight, teal = map(C, ("D9A93B", "8FA8C8", "975226", "27375A", "247083"))
clay, ember, ice, leaf, moss = map(C, ("C65A39", "FFCC62", "95E5FF", "427761", "779745"))
sides = (-1, 1)


def weather(p, n, c):
    a = noise.noise(p * 1.8)
    f = kit.smooth01(.72, -.15, p.z)
    c = kit.mix(c, moss, .49 * f * kit.smooth01(-.25, .4, a))
    k = 1 + .13*a + .065*noise.noise(p*5) - .23*f
    return [min(1, v*k) for v in c]


def drum(z, top, r, rt, color, n=12, bevel=0):
    return cone(0, 0, z, top, r, rt, jitter(color, .042), n, bevel)


def arch(z, r, rise, border, depth, color, n=13):
    # Tapered voussoirs with a projecting keystone.
    for i in range(n):
        a, b = pi*i/n+.004, pi*(i+1)/n-.004
        key = i == n//2
        t = border * (1.45 if key else 1)
        panel([((r+k)*cos(u), z+(rise+k)*sin(u)) for u,k in
               ((a,0),(a,t),(b,t),(b,0))], 0, depth+(.1 if key else 0), jitter(color,.09))


def lozenge(x, y, z, w, h, c, d=.09):
    panel([(x-w,z),(x,z+h),(x+w,z),(x,z-h)], y, d, c)


def halo(r, c, y=0, width=.062):
    with local(y=y, pitch=pi/2):
        add(harbor.ring(0,r,width,"Orbit",c,32,4))


def emblem(style, r):
    # Suspended needle rays, off-centre silver crescent, or both at conjunction.
    if style in ("sun","eclipse"):
        for i in range(12):
            with local(roll=tau*i/12):
                lozenge(0,0,.88*r,.095*r,(.30 if i%2==0 else .19)*r,gold,.15)
        rod((0,.1,0),(0,-.11,0),.57*r,bronze,24)
        rod((0,-.1,0),(0,-.16,0),.51*r,ember,24)
        lozenge(0,-.18,0,.21*r,.36*r,ivory)
    if style in ("moon","eclipse"):
        with local(y=-.28 if style=="eclipse" else 0,roll=-.38):
            profile = [(r*.82*cos(a), r*.82*sin(a)) for a in
                       [1.03+i*(tau-2.06)/24 for i in range(25)]]
            profile += [(r*(.42-.71*cos(a)),r*.70*sin(a)) for a in
                        [-pi/2+i*pi/20 for i in range(1,20)]]
            panel(profile,0,.17,marble)
            if style=="moon":
                lozenge(.39*r,0,0,.18*r,.34*r,ice,.18)
    if style=="star":
        for i in range(8):
            with local(roll=i*pi/4):
                lozenge(0,0,r*.52,r*.15,r*(.57 if i%2==0 else .26),silver,.13)
        lozenge(0,-.11,0,.27*r,.43*r,ice,.18)


def column(h, stone=ivory, metal=gold, accent=midnight):
    drum(-.4,.23,.79,.79,shadow,8,.04)
    for a,b,r,t,c in [(.2,.4,.77,.68,stone),(.4,.72,.60,.6,accent),(.72,.81,.66,.66,metal),
                      (.81,1,.61,.51,stone),(1,h-.85,.51,.41,stone),(h-.85,h-.74,.48,.48,metal),
                      (h-.74,h-.52,.48,.54,accent),(h-.52,h-.22,.54,.73,stone),
                      (h-.22,h-.13,.75,.75,metal)]:
        drum(a,b,r,t,c)
    block(0,0,h-.07,1.44,1.44,.18,stone,.045)
    for i in range(6):
        with local(yaw=tau*i/6):
            lozenge(0,-.441,h-1.22,.11,.45,metal,.055)
            lozenge(0,-.59,.56,.075,.105,metal,.05)


def crown(z, c, gem):
    drum(z,z+.17,.33,.28,c,8)
    drum(z+.17,z+.49,.17,.29,gem,6)
    drum(z+.49,z+1,.29,.012,gem,6)


def portal(style):
    sun = style=="sun"
    stone,metal,gem,band = (sand,gold,ember,bronze) if sun else (marble,silver,ice,midnight)
    for s in sides:
        with local(s*2.24):
            if s == 1:  # Downslope socket at the cliff edge, below the visible plinth.
                drum(-1.66 if sun else -.95,-.38,.7,.78,shadow,8)
            column(4.12,stone,metal,band)
            drum(4.11,4.37,.68,.45,stone,8)
            crown(4.37,metal,gem)
            # Swept wing on the outside of each capital.
            for i in range(3):
                with local(s*(.62+.23*i),0,3.75-i*.24,roll=s*.49):
                    lozenge(0,0,0,.19,.83-i*.12,metal if i==1 else stone,.35)
    arch(3.65,1.84,1.62,.48,.78,stone)
    for s in sides:
        with local(y=s*.42):
            arch(3.65,1.79,1.58,.102,.1,metal)
    with local(0,-.42,5.54):
        halo(.77,metal)
        rod((0,.2,0),(0,0,0),.74,band,24)
        with local(y=-.12):
            emblem(style,.69)
    for i in range(-2,3):
        block(i*.83,0,-.13,.82,1.34,.5,stone,.03)
        lozenge(i*.83,-.672,.028,.18,.07,metal)


def star_gate():
    portal("star")


def dawn_gate():
    portal("sun")


def doors(stone, metal, band):
    # The fixed 2.56 x .4 m door collider sits 1.92 m behind the centre shaft.
    with local(y=1.92):
        for w,h,d,c in [(2.54,5.35,.39,stone),(2.23,4.97,.415,metal),(2,4.8,.44,band)]:
            add(harbor.arch_panel((0,0,h/2),w,h,w/2,d,0,"Portal",c))
        for s in sides:
            for face in sides:
                block(.47*s,face*.23,1.27,.91,.05,2.34,teal,.02)
                block(.47*s,face*.265,1.27,.75,.04,2.16,band)
                lozenge(.47*s,face*.3,1.31,.26,.77,metal)
                ball(.17*s,face*.33,1.12,.08,.08,.08,gold)
            block(1.17*s,0,1.91,.23,.48,3.9,stone,.035)
        for j in range(3):
            block(0,0,.045+.09*j,2.81-.12*j,1.36-.31*j,.13,stone,.023)


def roof(width, depth, base, height, rows, color):
    # Stepped hip courses, clipped eaves and a gilded ridge.
    block(0,0,base-.15,width-.22,depth-.2,.27,midnight,.06)
    block(0,0,base-.04,width,depth,.085,gold)
    for i in range(rows):
        t = i/rows
        w,d = width-depth*.84*t,depth*(1-.88*t)
        z = base+height*t
        pts = [(s*(w/2-k*depth*.52/rows),u*(d/2-k*depth*.54/rows),z+k*height/rows)
               for k in (0,1) for s,u in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        add(kit.hexa(pts,"Hip",jitter(color,.14)))
        for j,(s,u) in enumerate([(-1,-1),(1,-1),(1,1),(-1,1)]):
            rod(pts[j],pts[j+4],.065,gold,6)
    for j in range(-int(width-.3),int(width-.3)+1):
        t = j*.445
        length = min(1,(width/2-abs(t))/(depth*.46))
        for s in sides:
            if j%2 and s>0:
                continue
            rod((t,s*depth/2,base),(t,s*depth*(.5-length*.44),base+height*length),.05,clay,4)
    block(0,0,base+height,width-depth*.75,.32,.22,gold,.04)


def lower_span(start, drop):
    # Shorten only the straight shafts. Keep mouldings, arch curves and sockets intact.
    for obj in parts[start:]:
        for v in obj.data.vertices:
            v.co.z -= drop * kit.smooth01(1.02,3.4,v.co.z)


def sanctum_facade():
    doors(ivory,gold,midnight)
    start = len(parts)
    # 30 degree spacing on the hall's existing 6.72 m radius.
    for s in sides:
        with local(x=3.36*s,y=-.9):
            column(5.34,ivory,gold if s>0 else silver)
            drum(5.34,5.61,.83,.68,sand,8)
            drum(5.61,6.82,.61,.61,midnight,8)
            for i in range(8):
                with local(yaw=tau*i/8):
                    lozenge(0,-.565,6.22,.144,.5,ember if s>0 else ice)
            roof(1.91,1.92,6.94,.91,4,clay)
            crown(7.94,gold,ember if s>0 else ice)
        with local(x=s*1.68,y=-.45,yaw=-s*atan2(.9,3.36)):
            arch(3.45,1.31,1.43,.41,.71,ivory)
            arch(3.45,1.23,1.37,.13,.79,gold)
            block(0,0,5.33,3.58,1.08,.22,sand,.035)
            block(0,0,5.51,3.54,1.18,.15,gold)
            for i in range(-2,3):
                block(i*.5,0,5.8,.44,.75,.55,ivory,.035)
                lozenge(i*.5,-.39,5.8,.135,.19,teal)
            with local(y=-.29,z=3.86):
                rod((0,0,.91),(0,0,.12),.024,gold)
                lozenge(0,0,0,.13,.3,ember if s>0 else ice,.18)
    column(5.38,sand,gold,teal)
    for i in range(4):
        block(0,0,5.67+i*.36,5.12-i*.69,2.3-i*.24,.37,ivory,.05)
        block(0,0,5.84+i*.36,5.2-i*.69,2.4-i*.24,.085,gold)
    with local(0,-1.18,7.37):
        rod((0,.56,0),(0,0,0),1.43,midnight,32)
        halo(1.46,gold,0,.105)
        halo(1.21,silver,-.05,.044)
        with local(y=-.15):
            emblem("eclipse",1.07)
        for i in range(-4,5):
            with local(roll=i*.32):
                lozenge(0,.16,1.69,.14,.43 if i%2==0 else .3,gold,.22)
    for s in sides:
        for i in range(3):
            with local(s*(1.61+.25*i),-.28,6.75-.23*i,roll=s*.23):
                lozenge(0,0,0,.24,1.03,ivory,.77)
    lower_span(start,1.44)

def side_hall():
    doors(ivory,gold,teal)
    column(3.61,ivory,gold,midnight)
    for s in sides:
        with local(s*3.36,-.9):
            column(3.61,ivory,silver,teal)
        with local(s*1.68,-.45,yaw=-s*atan2(.9,3.36)):
            arch(2.44,1.27,.86,.29,.59,sand,9)
            block(0,0,3.69,3.7,.91,.23,ivory,.03)
            block(0,0,3.85,3.65,.98,.1,gold)
            for i in range(-3,4):
                block(i*.46,0,3.99,.22,1.14,.23,bronze)
            roof(4.38,2.04,4.19,1.11,5,clay)
    with local(y=1.46):
        roof(3.65,2.72,5.45,1.13,5,clay)
        block(0,0,5.18,2.7,1.78,.32,ivory,.032)
        block(0,0,5.02,2.48,1.54,.13,gold)
        for s in sides:
            block(s*1.12,.43,2.37,.31,.69,4.85,sand)
            block(s*1.12,.43,4.84,.45,1.13,.33,midnight)
            block(s*1.12,.33,4.53,.41,.85,.29,gold)
        crown(6.65,gold,ice)
    with local(0,-1.36,4.62):
        rod((0,1,0),(0,0,0),.7,teal,12)
        halo(.71,gold)
        emblem("star",.58)

def paving(radius, center, stone, metal, band):
    # Follow the shallow undulations of the baked islands (Layout._n).
    start = len(parts)
    drum(-.4,-.09,radius,radius,shadow,32)
    drum(.052,.085,1.05,1.05,band,24)
    for k,(inner,outer,c) in enumerate([(1,1.17,metal),(1.17,.66*radius,stone),
                                       (.66*radius,.76*radius,band),(.76*radius,.8*radius,metal),
                                       (.8*radius,radius,stone)]):
        for i in range(32):
            a,b = tau*i/32+.002,tau*(i+1)/32-.002
            points = [(r*cos(u),r*sin(u),z) for z in (-.15,.09) for r,u in
                      ((inner,a),(outer,a),(outer,b),(inner,b))]
            add(kit.hexa(points,"Mosaic",jitter(c,.102)))
    for i in range(16):
        with local(yaw=tau*i/16):
            with local(y=radius*.71,z=.112,pitch=pi/2):
                lozenge(0,0,0,radius*.038,radius*.043,metal,.052)
            with local(y=radius*.4,z=.112,pitch=pi/2):
                lozenge(0,0,0,.17,radius*(.24 if i%2 else .15),band,.052)
    x,y,h = center
    for obj in parts[start:]:
        for v in obj.data.vertices:
            u,w = x+v.co.x,y-v.co.y
            v.co.z += .175*(sin(u*.19+.7)*cos(w*.23-1.1)+sin(u*.061+w*.083))-h


def altar(sun):
    stone,metal,band = (sand,gold,bronze) if sun else (marble,silver,midnight)
    paving(3.78,(-100,140,-.054) if sun else (-225,205,-.124),stone,metal,band)
    for a,b,r,t,c in [(0,.19,1.08,1,stone),(.19,.31,.91,.86,metal),(.31,.6,.82,.55,stone),
                      (.6,1.02,.55,.52,band),(1.02,1.14,.69,.69,metal),(1.14,1.42,.68,1,stone),
                      (1.42,1.54,1.05,1.05,metal),(1.54,1.59,.95,.92,band)]:
        drum(a,b,r,t,c,12,.02 if c==stone else 0)
    for i in range(8):
        with local(yaw=tau*i/8):
            lozenge(0,-.53,.81,.104,.2,metal)
            with local(0,-.87,1.63,pitch=.5):
                lozenge(0,0,0,.14,.38 if sun else .24,metal,.12)
    with local(y=.78,z=2.34):
        halo(1.21,metal,width=.088)
        halo(1.08,band,width=.04)
        if sun:
            for i in range(14):
                with local(roll=i*tau/14):
                    lozenge(0,0,1.48,.13,.5 if i%2==0 else .29,gold,.135)
        else:
            with local(y=-.12,roll=-.56):
                emblem("moon",1.65)
    for s in sides:
        with local(x=s*4.5):
            column(3.19,stone,metal,band)
            crown(3.21,metal,ember if sun else ice)


def sun_altar():
    altar(True)


def moon_altar():
    altar(False)


def hall_compass():
    paving(5.85,(-160,175,-.174),ivory,gold,midnight)
    for a,b,r,t,c in [(-.4,.13,1.02,1,shadow),(.13,.31,1.04,.86,ivory),(.31,.43,.84,.84,gold),
                      (.43,1,.74,.48,teal),(1,1.17,.54,.59,gold),(1.17,1.64,.55,1.07,ivory),
                      (1.64,1.79,1.1,1.13,gold),(1.79,1.87,1.03,.97,midnight)]:
        drum(a,b,r,t,c)
    for i in range(12):
        with local(yaw=i*tau/12):
            with local(0,-.94,1.96,pitch=.32):
                lozenge(0,0,0,.2,.81 if i%2==0 else .55,gold if i%2==0 else silver,.18)


def eclipse_court():
    paving(8.04,(-200,105,.02),pale,silver,midnight)
    with local(z=.135,pitch=pi/2):
        lozenge(0,0,0,.53,.87,gold,.034)

def display_lift(name):
    # Expose the relief of terrain-fitted mosaics above the flat studio floor.
    return .17 if name in ("hall_compass","moon_altar","eclipse_court","sun_altar") else 0


def broken_pillar():
    drum(-.4,.25,.778,.778,shadow,8,.04)
    drum(.24,.47,.78,.62,ivory,8)
    drum(.47,.68,.61,.61,midnight)
    drum(.68,.79,.65,.65,gold)
    drum(.79,.97,.61,.51,pale)
    pts = []
    for k in (0,1):
        for i in range(12):
            a = i*tau/12
            pts.append((.51*cos(a),.51*sin(a),.96+k*(.61+.34*sin(a)+rand(-.33,.34))))
    pts.append((.08,0,1.27))
    mesh(pts,[range(12)]+[(12+i,12+(i+1)%12,24) for i in range(12)]+[(i,(i+1)%12,(i+1)%12+12,i+12) for i in range(12)],ivory)
    for i in range(9):
        a=rand(-2.3,.7)
        ball(.58*cos(a),.58*sin(a),.78,.17,.15,rand(.09,.24),jitter(moss,.24))
    for i in range(6):
        a = -.6-i*.12
        ball(.635*cos(a),.635*sin(a),.74-i*.09,.14,.12,.139,jitter(leaf,.23))
    for i in range(5):
        a=rand(0,tau)
        with local(.68*cos(a),.68*sin(a),.18,yaw=a,pitch=rand(-.5,.5)):
            block(0,0,0,.32,.31,.33,ivory,.037)

def pergola(sun):
    stone,metal,band,flowers = (sand,gold,bronze,ember) if sun else (marble,silver,midnight,C("D79BFA"))
    for s in sides:
        with local(s*2.25):
            column(3.52,stone,metal,band)
        block(0,s*.49,3.62,6.39,.25,.28,band,.034)
        block(0,s*.49,3.76,6.52,.29,.063,metal)
        with local(s*1.48,-.56,2.93):
            rod((0,0,.58),(0,0,.22),.027,metal)
            drum(-.2,.22,.13,.22,flowers,6)
            drum(.22,.3,.25,.08,metal,6)
            drum(-.32,-.2,.025,.17,metal,6)
    arch(2.34,1.85,.96,.26,.46,stone)
    for j in range(-6,7):
        block(.5*j,0,3.88,.21,rand(2.1,2.42),.21,band,.027)
    for j in range(-2,3):
        block(0,.34*j,4,6.39,.1,.095,metal)
    # Asymmetrical flowering vines over the slats and down the shafts.
    for s in sides:
        for i in range(17 if s==-1 else 11):
            x = s*(2.98-i*.175)
            y = rand(-.78,.67)
            z = rand(4,4.24)
            ball(x,y,z,rand(.35,.57),.46,.25,jitter(leaf if i%3 else moss,.24))
            for j in range(2):
                ball(x+rand(-.16,.16),y+rand(-.21,.21),z+.22,.123,.131,.121,jitter(flowers,.18))
        for j in range(4):
            x = s*rand(1.85,2.79)
            for i in range(3+j):
                z = 3.98-i*.225+rand(-.055,.055)
                ball(x+rand(-.09,.09),-.79,z,.19,.22,.23,leaf if i<2 else moss)
                if i%3 or j==1:
                    ball(x+rand(-.095,.09),-.98,z,.105,.12,rand(.09,.156),flowers)


def sun_pergola():
    pergola(True)


def moon_pergola():
    pergola(False)

def eclipse_arcade():
    start = len(parts)
    # Four northern supports of the decagonal arena, centred on their footprint.
    r = 8.96
    offset = r*(sin(pi/5)+sin(2*pi/5))/2
    posts = [(r*cos(a*pi/5),r*sin(a*pi/5)-offset) for a in (4,3,2,1)]
    for i,(x,y) in enumerate(posts):
        with local(x,y):
            metal = silver if x<0 else gold
            column(5.28,marble,metal,midnight)
            drum(5.27,5.67,.82,.59,ivory,8)
            drum(5.67,6,.55,.53,midnight,8)
            crown(6,metal,ice if x<0 else ember)
    for j,((x,y),(u,v)) in enumerate(zip(posts,posts[1:])):
        with local((x+u)/2,(y+v)/2,yaw=atan2(v-y,u-x)):
            arch(3.83,2.33,2.1,.54,1.04,marble,17)
            arch(3.83,2.23,1.99,.149,1.15,gold if j else silver,17)
            if j==1:
                with local(y=-.43,z=6.39):
                    rod((0,.5,0),(0,-.11,0),1.35,midnight,32)
                    halo(1.38,gold,-.12,.115)
                    halo(1.73,silver,0,.066)
                    with local(y=-.22):
                        emblem("moon",1.36)
                    for i in range(-3,4):
                        with local(roll=i*.42):
                            lozenge(0,0,1.98,.16,.62 if i==0 else .34,ivory,.18)
            else:
                with local(y=-.55,z=5.89):
                    lozenge(0,0,0,.44,.88,midnight,.26)
                    lozenge(0,-.15,0,.29,.64,gold if j else silver)
                for s in sides:
                    for i in range(3):
                        with local(s*(.66+i*.54),0,6.11-.24*i):
                            drum(0,.53,.26,.23,ivory,8)
                            drum(.53,.64,.27,.26,gold if j else silver,8)
    lower_span(start,1.31)

def votive_basin():
    for a,b,r,t,c in [(-.4,.18,.61,.61,shadow),(.18,.34,.6,.49,ivory),
                      (.34,.42,.5,.5,gold),(.42,.78,.44,.31,teal),
                      (.78,.88,.34,.38,gold),(.88,1.24,.36,.6,ivory),
                      (1.24,1.33,.63,.63,gold),(1.33,1.36,.54,.52,midnight)]:
        drum(a,b,r,t,c,12,.023 if c==ivory else 0)
    for i in range(8):
        with local(yaw=i*pi/4):
            lozenge(0,-.385,.57,.09,.19,gold,.097)
            with local(0,-.53,1.33,pitch=.35):
                lozenge(0,0,0,.16,.31,gold if i%2 else silver,.14)

def gallery():
    kit.reset()
    coast.audit = audit
    right = Vector((14,8,0)).normalized()
    back = Vector((-8,14,0)).normalized()
    rows = [
        [("side_hall",-17),("sanctum_facade",-6),("eclipse_arcade",10)],
        [("star_gate",-18),("sun_pergola",-10),("moon_pergola",-2),
         ("dawn_gate",6),("broken_pillar",12),("votive_basin",16)],
        [("sun_altar",-20),("moon_altar",-10),("hall_compass",2),("eclipse_court",18)]
    ]
    for row,y in zip(rows,[17,2,-12]):
        for name,x in row:
            pos = right*x+back*y
            coast.load_glb(name,pos+Vector((0,0,display_lift(name))))
            depth = {"sun_altar":4,"moon_altar":4,"hall_compass":6,"eclipse_court":8.2}.get(name,1.6)
            kit.box(pos+Vector((-.45,-depth,.85)),(.49,.38,1.7),"1.7 m",C("C13C32"))
    coast.preview("contact_sheet",6,True)


def build(fn):
    kit.reset()
    parts.clear()
    kit.rng.seed(fn.__name__)
    fn()
    mat = bpy.data.materials.new("Celestial stone")
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
    for obj in parts:
        obj.data.materials.append(mat)
    kit.finish(parts,(out/(fn.__name__+".glb")).as_posix(),ao_strength=.53,ground_z=0,weather=weather)
    me = bpy.context.active_object.data
    limit = 6000 if fn == side_hall else 9000
    assert sum(len(p.vertices)-2 for p in me.polygons) <= limit
    coast.audit = audit/"previews"
    bpy.context.active_object.location.z = display_lift(fn.__name__)
    coast.preview(fn.__name__,max(v.co.z for v in me.vertices))


if __name__ == "__main__":
    out.mkdir(exist_ok=True,parents=True)
    (audit/"previews").mkdir(exist_ok=True,parents=True)
    builders = [sanctum_facade, side_hall, hall_compass, star_gate, dawn_gate, sun_altar,
                moon_altar, sun_pergola, moon_pergola, broken_pillar, eclipse_arcade,
                eclipse_court, votive_basin]
    names = sys.argv[sys.argv.index("--")+2:]
    for fn in builders:
        if not names or fn.__name__ in names:
            build(fn)
    if not names or "sheet" in names:
        gallery()
