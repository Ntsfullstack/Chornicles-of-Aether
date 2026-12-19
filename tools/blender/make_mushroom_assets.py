"""R8 · Glowcap Woods. Blender -b --factory-startup --python tools/blender/make_mushroom_assets.py -- assets/custom/environment/mushroom [names...]
Metres, Z up, front -Y. Set MUSHROOM_AUDIT to redirect the Workbench plates.
"""
import os
import sys
from math import cos, sin, pi, tau, sqrt, atan2
from pathlib import Path

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_river_assets as kit
import make_harbor_assets as harbor

C, rng, mix = kit.srgb, kit.rng, kit.mix
out = Path(kit.out_dir).resolve()
audit = Path(os.getenv("MUSHROOM_AUDIT", "C:/tmp/art-audit/b08_r8_mushroom"))
parts = []
wood, bark, gold, rope = map(C, ("995634", "502F32", "EBA545", "F6CE87"))
ink, teal, cyan, pink = map(C, ("27203F", "227C80", "58FFF1", "FF69C9"))
ivory, rose, stone, moss = map(C, ("FFEDBD", "CE3742", "616079", "41836A"))


def add(obj, bevel=0, soft=False):
    if bevel:
        kit.bevel_all([obj], bevel, segments=1)
    if soft:
        harbor.smooth([obj])
    parts.append(obj)
    return obj


def block(p, dims, c, b=0, yaw=0, pitch=0):
    return add(kit.box(p, dims, "Block", kit.jitter(c, .09), pitch, yaw), b)


def stick(a, b, r, c, n=7):
    return add(harbor.rod(a, b, r, "Rod", c, n))


def bud(p, dims, c, sub=1):
    return add(kit.blob(p, dims, "Spore", c, sub, .065), soft=True)


def skin(rows, colors, soft=True):
    """Stack closed rings. Per-ring colours retain gradients even with very few sides."""
    n = len(rows[0])
    last = (len(rows)-1)*n
    faces = [tuple(reversed(range(n))), tuple(range(last, last+n))]
    for k in range(0, last, n):
        for i in range(n):
            a, b = k+i, k+(i+1)%n
            faces.append((a, b, b+n, a+n))
    me = bpy.data.meshes.new("Skin")
    me.from_pydata([v for row in rows for v in row], [], faces)
    me.update()
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for loop in me.loops:
        attr.data[loop.index].color = (*colors[loop.vertex_index//n], 1)
    obj = bpy.data.objects.new("Skin", me)
    bpy.context.collection.objects.link(obj)
    return add(obj, soft=soft)


def polar(a, r, z=0):
    return Vector((r*cos(a), r*sin(a), z))


def stem(profile, n=14):
    rows = []
    for x, y, z, r, col in profile:
        rows.append([Vector((x,y,z)) + polar(a, r*(1+.045*sin(a*5+z))) for a in
                     (tau*i/n for i in range(n))])
    skin(rows, [p[-1] for p in profile])


def cap(p, r, h, palette, spots, count=14, n=16, tilt=.08):
    """Rolled rim, scalloped gills and scales conforming to the same asymmetric dome."""
    gill, lip, base, crown = palette
    phase = rng.random()*tau

    def point(a, t, z):
        wobble = .039*sin(3*a+phase)+.022*cos(5*a)
        return Vector(p) + polar(a, r*t*(1+wobble), z*h+r*t*(tilt*cos(a)+wobble))

    bands = [(.24,-.23,gill), (.88,-.09,gill), (1,.02,lip),
             (.995,.115,base), (.86,.52,base), (.57,.86,mix(base,crown,.68)), (.22,1,crown)]
    if n == 16:
        bands[2:4] = [(1,.02,gill), (1,.125,lip), (.976,.169,base)]
    skin([[point(tau*i/n,t,z) for i in range(n)] for t,z,c in bands], [b[2] for b in bands])
    for i in range(count):
        a = i*2.4 + phase
        t = .14 + .74*sqrt(i/max(1,count-1))
        w = rng.uniform(.048,.104) * (1.35 if i%4 == 0 else 1)
        # Scale plates follow the local tangent of the dome.
        def sample(u, v, lift):
            x, y = t*cos(a)+u, t*sin(a)+v
            s = min(.989, sqrt(x*x+y*y))
            z = 1.0
            for (u0,z0,_),(u1,z1,_) in zip(bands[3:],bands[4:]):
                if u1 <= s <= u0:
                    z = z0+(z1-z0)*(s-u0)/(u1-u0)
            return point(atan2(y,x),s,z)+Vector((0,0,lift*r))
        sides = 6 if n>=20 else 5
        rows = [[sample(w*k*cos(tau*j/sides), w*k*sin(tau*j/sides), dz)
                 for j in range(sides)] for k,dz in [(1,-.037),(.74,.022)]]
        skin(rows, [mix(spots,base,.45),spots])
    if n >= 20:
        for i in range(n):
            a = i*tau/n
            stick(point(a,.35,-.215),point(a,.92,-.068),r*.022,mix(gill,ivory,.4),5)


RED = (C("EBA178"), ivory, C("B82042"), C("FF6C39"))
BLUE = (cyan, C("CAFFF2"), C("13688E"), C("3BDBCD"))
VIOLET = (pink, C("FFD4FA"), C("5B327E"), C("E447A6"))


def lantern(x, y, z):
    bud((x,y,z),(.16,.16,.24),C("FFCF54"),2)
    for side in (-1,1):
        stick((x,y,z+side*.16),(x,y,z+side*.225),.14,bark,8)
    stick((x,y,z+.2),(x,y,z+.42),.025,gold)


def picker_hut():
    stem([(0,0,-.42,1.91,stone),(0,0,.28,1.88,C("B78261")),(0,0,.72,1.75,ivory),
          (0,.02,2.15,1.59,C("FFE7B3")),(-.06,.03,2.7,1.7,ivory),
          (-.12,0,3.42,2.21,C("BB7567"))],24)
    for i in range(16):
        a = tau*i/16
        block(polar(a,1.76,-.015),(.49,.73,.83),stone,.055,a)
    # Portico cut into the stem, boarded door with round spyhole.
    for w,h,y,col in [(1.72,2.55,-1.69,bark),(1.48,2.43,-1.79,gold),(1.34,2.36,-1.85,ink)]:
        add(harbor.arch_panel((0,y,h/2+.09),w,h,.68,.2,0,"Door",col,8),.019 if col==bark else 0)
    for i in range(-3,4):
        x = i*.176
        h = 1.46+sqrt(.65**2-x*x)
        block((x,-1.968,.19+h/2),(.166,.08,h),teal,.01)
    for z in (.43,1.29):
        block((0,-2.025,z),(1.23,.07,.1),bark,.012)
        for x in (-.49,.49):
            bud((x,-2.075,z),(.043,)*3,gold)
    bud((.4,-2.088,.99),(.087,)*3,gold,2)
    for a in (0,1.06,-1.1,2.85):
        d = polar(a-pi/2,1)
        center = d*(2.03 if not a else 1.68)+Vector((0,0,1.81 if not a else 1.55))
        r = .235 if not a else .49
        for t,rad,col in [(-.12,r+.095,bark),(.025,r+.033,gold),(.065,r,C("FFBE54"))]:
            stick(center+d*(t-.17),center+d*t,rad,col,12)
        for axis in [Vector((0,0,1)), polar(a,1)]:
            stick(center+d*.08-r*axis,center+d*.08+r*axis,.038,bark)
        if a:
            block(center-Vector((0,0,.57)),(1.24,.4,.12),wood,.02,a)
            cap(center+Vector((0,0,.58)),.65,.29,RED,ivory,0,9)
    for i in range(2):
        block((0,-2.36+.26*i,-.17+.07*i),(1.84-.13*i,.56,.48+.1*i),stone,.04)
    for s in (-1,1):
        stick((s*.98,-1.27,2.39),(s*.98,-1.98,2.39),.07,bark)
        lantern(s*.98,-1.89,1.97)
    cap((-.14,0,3.39),3.08,1.99,RED,ivory,28,28,.055)
    # Crooked flue with double brass bands.
    for a,b,r in [((1.35,.58,4.26),(1.35,.58,5.2),.245),
                  ((1.35,.58,5.14),(1.68,.58,5.4),.23),
                  ((1.68,.58,5.34),(1.68,.58,5.91),.21)]:
        stick(a,b,r,ink,10)
    for z in (5.49,5.77):
        stick((1.68,.58,z),(1.68,.58,z+.09),.26,gold,10)
    for x,y,z in [(-1.58,-1.16,.8),(-1.83,-1.38,.54),(1.65,-1.19,.56)]:
        stick((x,y,-.2),(x,y,z),.107,ivory)
        cap((x,y,z),.34,.26,BLUE,cyan,0,9)


def tent(main, trim, tall):
    h = 3.32 if tall else 3.13
    n = 12
    # Each panel dips between its two cords. A dark inset and tucked flaps frame the entry.
    def rib(i, r, z):
        a = tau*i/n-pi/2
        return polar(a,r*(.95 if i%1 else 1),z)
    for i in range(n):
        a = tau*(i+.5)/n-pi/2
        wall = ink if i in (0,n-1) else kit.jitter(main,.13)
        for j in (i,i+.5):
            for lo,hi,c in [((1.62,-.4),(1.59,.19),trim),((1.59,.19),(1.42,1.84),wall),
                            ((1.63,1.85),(1.59,2),trim),((1.59,2),(.77,h-.77 if tall else h-.47),main),
                            ((.77,h-.77 if tall else h-.47),(.21,h-.08),main),((.21,h-.08),(.05,h+.06),trim)]:
                def edge(k, pair):
                    r,z = pair
                    return rib(k,r,z-(.085 if k%1 and z>1.8 else 0))
                pts = [edge(j,lo),edge(j+.5,lo),edge(j+.5,hi),edge(j,hi)]
                add(kit.hexa(pts+[v-polar(a,.045) for v in pts],"Sail",kit.jitter(c,.06)))
        # Scalloped skirt with a contrast piping.
        for j in (i,i+.5):
            pts = [rib(k,1.64,z-(.14 if k%1 else 0)) for z in (1.65,1.88) for k in (j,j+.5)]
            pts[2],pts[3] = pts[3],pts[2]
            add(kit.hexa(pts+[v-polar(a,.12) for v in pts],"Edge",trim))
            stick(pts[0],pts[1],.031,rope,5)
        stick(rib(i,1.61,1.98),rib(i,.77,h-.77 if tall else h-.46),.026,rope,5)
        stick(rib(i,.77,h-.77 if tall else h-.46),rib(i,.21,h-.06),.026,rope,5)
        if i:
            stick(rib(i,1.64,-.28),rib(i,1.49,1.98),.053,bark)
        if i in (2,4,8,10):
            stick(rib(i,1.61,1.89),rib(i,2.05,.17),.025,rope,5)
            stick(rib(i,2.03,-.38),rib(i,2.07,.34),.06,wood)
    for s in (-1,1):
        for x,z,r in [(.59,.8,.16),(.73,.86,.12)]:
            stick((s*x,-1.55,.07),(s*.64,-1.44,z),r,main,8)
            stick((s*.64,-1.44,z),(s*(x-.35),-1.59,1.78),r,main,8)
        stick((s*.64,-1.44,.72),(s*.64,-1.44,.87),.195,gold)
    if not tall:
        for i in range(0,12,2):
            a = (i+.5)*tau/12-pi/2
            p = polar(a,1.066,2.328)
            block(p,(.214,.162,.214),gold,.018,a-pi/2,.74)
        cap((0,0,h+.08),.52,.24,BLUE,ivory,0,12)
    stick((0,0,h-.35),(0,0,h+.98),.055,bark)
    bud((0,0,h+.98),(.094,)*3,gold)
    pts = [(0,0,h+.52),(.38,-.08,h+.48),(.38,-.08,h+.84),(0,0,h+.89)]
    add(kit.hexa(pts+[(x,y+.035,z) for x,y,z in pts],"Flag",trim))
    pts = [pts[1],(.89,.07,h+.74),(.88,.07,h+.75),pts[2]]
    add(kit.hexa(pts+[(x,y+.035,z) for x,y,z in pts],"Flag",trim))
    stick((.87,-1.29,1.59),(.87,-1.79,1.59),.058,bark)
    lantern(.87,-1.73,1.17)
    block((0,-1.76,-.16),(1.13,.73,.476),trim,.014)
    for x in (-.49,.49):
        block((x,-1.76,.081),(.042,.71,.012),gold)


def saffron_tent():
    tent(C("F0B560"), C("982F48"), True)


def indigo_tent():
    tent(C("397B99"), C("3B325B"), False)


def drying_rack():
    # A-frame, lashings, braided strings of caps and a ventilated slat tray.
    for x in (-1.21,1.21):
        for s in (-1,1):
            stick((x,s*.58,-.38),(x,-s*.09,2.18),.078,wood)
            stick((x,s*.08,1.71),(x,s*.035,1.89),.097,rope)
        block((x,0,.53),(.12,1.05,.12),bark,.012)
    stick((-1.48,0,1.99),(1.48,0,1.99),.087,bark,9)
    for x in (-1.36,-1.2,1.2,1.36):
        stick((x-.04,0,1.99),(x+.04,0,1.99),.102,gold)
    for i in range(6):
        block((0,(i-2.5)*.15,.63),(2.47,.127,.081),wood,.012)
    for y in (-.46,.46):
        block((0,y,.7),(2.72,.08,.16),bark,.016)
    for i in range(7):
        x = (i-3)*.324
        z = rng.uniform(1.46,1.7)
        stick((x,0,z-.39),(x,0,2.07),.017,rope,5)
        stick((x-.024,0,1.99),(x+.024,0,1.99),.103,rope,8)
        for j in range(2):
            at = (x,0,z-j*.32)
            r = rng.uniform(.127,.167)
            stick((x,0,at[2]-.184),at,.054,ivory,6)
            cap(at,r,.115,[RED,BLUE,RED][(i+j)%3],ivory,0,7,.18)
    for i in range(15):
        x,y = (i%5-2)*.414+rng.uniform(-.06,.06), (i//5-1)*.24
        bud((x,y,.745),(.16,.135,.099),rng.choice([gold,rose,ivory]))


def bracket(x,y,z,r):
    # Fan of polypore with concentric growth bands.
    rings = [(.27,-.32,rope),(.92,-.09,ivory),(1,0,ivory),(.92,.105,rose),
             (.72,.17,C("FF8044")),(.62,.21,rose),(.25,.27,C("90213B"))]
    rows = []
    for k,dz,c in rings:
        rows.append([(x+r*k*cos(a),y+.81*r*k*sin(a),z+r*(dz+.087*cos(a)+.05*sin(5*a)))
                     for a in (tau*i/14 for i in range(14))])
    skin(rows,[c for k,dz,c in rings])


def lichen(x,y,z,r):
    for j in range(6):
        a = j*tau/6
        bud((x+r*.68*cos(a),y+r*.53*sin(a),z),(.45*r,.37*r,rng.uniform(.11,.22)),kit.jitter(moss,.28))
    for j in range(4):
        h = rng.uniform(.16,.51)
        bud((x+r*rng.uniform(-.68,.68),y-r*.52,z-h*.36),(.11,.13,h*.7),moss)


def seal(x,y,z):
    block((x,y,z),(.76,.105,.91),ink,.044)
    for i in range(4):
        def tip(j):
            return (x+.32*cos(j*pi/2),y-.063,z+.405*sin(j*pi/2))
        stick(tip(i),tip(i+1),.035,gold,5)
    bud((x,y-.09,z),(.127,.091,.26),cyan)


def redcap_wall():
    # Staggered bond with the longer stepped return on the right.
    for j,(lo,hi) in enumerate([(-2.49,2.49),(-2.48,2.49),(-2.38,2.32),(-1.78,2.29),
                                (-1.44,1.95),(-1.3,1.47),(-1.12,.49)]):
        x = lo
        while x < hi:
            w = rng.uniform(.81,1.36)
            if x+w+.46>hi:
                w = hi-x
            block((x+w/2,0,j*.52-.21),(w-.018,rng.uniform(.84,1),.518),
                  mix(stone,C("9689A2"),rng.random()*.85),.05,rng.uniform(-.038,.038))
            x += w
    for z,w,h in [(.03,1.44,.78),(.59,1.27,.33),(1.69,1.1,1.9),(2.76,1.23,.3),
                  (3.03,1.44,.24),(3.32,1.31,.34)]:
        block((-.42,-.11,z),(w,w,h),stone if h>.32 else C("ABA0A2"),.052)
    seal(-.42,-.69,1.99)
    for p in [(-.43,-.18,3.49,.8),(-1.98,-.17,1.58,.44),(1.48,-.17,2.12,.48),
              (2.18,-.21,1.6,.41),(-.8,-.55,.45,.43)]:
        lichen(*p)
    for p in [(.18,-.66,1.36,.67),(.65,-.62,1.04,.5),(.16,-.77,.73,.34),
              (-1.03,-.62,2.57,.51),(-1.27,-.55,2.26,.35),(1.89,-.42,.81,.54),
              (2.28,-.3,.53,.31),(-1.9,-.45,.46,.44),(.63,.42,1.71,.54)]:
        bracket(*p)
    for x,y,z,r in [(-.65,-.22,4.13,.54),(-.17,.05,3.85,.33),(1.4,0,2.62,.35)]:
        stick((x,y,z-.71),(x,y,z),r*.25,ivory)
        cap((x,y,z),r,r*.62,RED,ivory,7,12)


def redcap_pier():
    for i in range(6):
        block((0,0,-.14+i*.48),(1.08,1.03,.48),kit.jitter(stone,.23),.052,rng.uniform(-.072,.072))
    for z in (.21,2.32):
        block((0,0,z),(1.24,1.19,.2),C("A49392"),.042)
    block((-.13,.025,2.55),(.91,1.04,.34),stone,.07,.12,.09)
    lichen(-.15,-.16,2.7,.54)
    seal(0,-.53,1.63)
    for p in [(-.38,-.46,.73,.43),(-.13,-.56,.46,.31),(.51,-.24,2.05,.415),
              (.52,.14,1.71,.34),(-.37,.41,1.24,.35)]:
        bracket(*p)
    stick((-.25,.04,2.65),(-.34,.07,3.08),.096,ivory)
    cap((-.34,.07,3.08),.42,.3,RED,ivory,7,12)


def cluster(tall):
    # Nominal 6 m stem, 0.99 m collision radius in the region builder.
    primary,secondary = (BLUE,VIOLET) if tall else (VIOLET,BLUE)
    glow = primary[0]
    foot,shadow = C("436181"), C("B87887")
    dx = -.47 if tall else .44
    stem([(0,0,-.4,1.09,foot),(0,0,.42,.96,C("B89A86")),(-dx*.45,0,1.74,.78,ivory),
          (dx*.33,.04,3.72,.56,ivory),(dx,.07,5.01,.61,shadow),
          (dx,0,5.83,1.1,glow)],12)
    cap((dx,0,5.84),2.16 if tall else 2.33,2.1 if tall else 1.48,primary,glow,13,16,dx*.31)
    # Frilled veil and branching fruiting bodies, all rooted inside the existing trunk.
    stem([(dx,.03,4.42,.92,glow),(dx,.03,4.58,.94,ivory),
          (dx,.02,4.98,.54,shadow)],12)
    for x,y,z,r in [(1.36,-.49,3.12,.96),(-.91,-1,1.64,.73)]:
        if not tall:
            x,z = -x,z*.84
        stem([(0,0,.21,.34,foot),(x*.83,y*.85,z*.66,r*.28,ivory),(x,y,z,r*.19,secondary[0])],7)
        cap((x,y,z),r,r*.82,secondary,secondary[0],3,9,.145)
    for i in range(9):
        a = tau*i/9
        z = 5.63+dx*.65*cos(a)
        p = Vector((dx,0,z))+polar(a,1.76)
        drop = rng.uniform(.13,.54)
        stick(p+Vector((0,0,.37)),p-Vector((0,0,drop)),.027,glow,4)
        bud(p-Vector((0,0,drop)),(.092,.092,.17),glow)


def moon_cluster():
    cluster(True)


def orchid_cluster():
    cluster(False)


def queen_arch():
    # A half ellipse with vertical legs. Wind three tapering strands around its tangent.
    path = [Vector((-3.58,0,z)) for z in (-.41,.21,.83,1.45,2.07,2.69)]
    for i in range(21):
        a = pi*(1-i/20)
        path.append(Vector((3.58*cos(a),0,3.26+2.82*sin(a))))
    path += [Vector((3.58,0,z)) for z in (2.69,2.07,1.45,.83,.21,-.41)]
    for j,(color,width) in enumerate([(ivory,.46),(C("E9AB8C"),.41),(teal,.21)]):
        rows, colors = [], []
        for i,p in enumerate(path):
            t = (path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
            u,v = Vector((t.z,0,-t.x)),Vector((0,1,0))
            a = i*.61+j*tau/3
            d = 1+.38*kit.smooth01(1.48,0,p.z)
            center = p+(u*cos(a)+v*sin(a))*.395*d
            rows.append([center+width*d*(u*cos(k*tau/9)+v*sin(k*tau/9)) for k in range(9)])
            colors.append(mix(color,ink,.36*max(0,sin(a))))
        skin(rows,colors)
    # Crown of the queen and suspended seed.
    for x,z,r in [(-1.45,6.78,.91),(1.49,6.88,.85),(0,7.29,1.66)]:
        stem([(x*.85,0,5.81,.48,ivory),(x,0,z-.33,.32,ivory),(x,0,z,.41,pink)],10)
        cap((x,0,z),r,r*.66,VIOLET if not x else BLUE,ivory,13 if not x else 6,18,.16*x)
    for side in (-1,1):
        for x,z,r in [(3.85,1,.85),(4.01,1.53,.64),(3.2,3.36,.63),(3.61,4.09,.85)]:
            cap((side*x,-.51,z),r,.45*r,BLUE if z>2 else VIOLET,ivory,4,11)
        for k in range(5):
            x = side*(.86+.44*k)
            z = 5.93-.21*k-.41*(k%2)
            anchor = 3.26+2.82*sqrt(1-(x/3.58)**2)
            stick((x,0,anchor),(x,-.84,anchor),.05,gold,6)
            bud((x,-.84,anchor),(.099,)*3,gold)
            stick((x,-.84,anchor),(x,-.84,z-.64),.029,gold,5)
            bud((x,-.84,z-.64),(.107,.107,.228),pink if k%2 else cyan)
        for k in range(6):
            a = tau*k/6
            p = Vector((side*3.55,0,.02))+polar(a,.78)
            bud(p,(.43,.44,.33),teal)
            bud(p+Vector((0,0,.27)),(.16,.16,.27),cyan)
    stick((0,-.7,6.22),(0,-.7,5.4),.054,gold)
    hoop = add(harbor.ring(0,.62,.061,"Halo",gold,24,5))
    hoop.data.transform(Matrix.Translation((0,-.7,5.02)) @ Matrix.Rotation(pi/2,4,'X'))
    bud((0,-.7,5.02),(.31,.25,.62),cyan,2)
    bud((0,-.7,4.3),(.146,.145,.25),pink)


def weather(p, normal, col):
    f = noise.noise(p*1.35)
    tint = (.55+.34*f)*kit.smooth01(.81,-.12,p.z)
    c = mix(col,C("224050"),tint)
    k = 1+.11*f+.06*noise.noise(p*4)+.05*normal.z
    return [min(v*k,1) for v in c]


def preview(name):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light, sh.studio_light, sh.color_type = "STUDIO", "paint.sl", "VERTEX"
    sh.show_object_outline = sh.show_specular_highlight = False
    sh.show_shadows = sh.show_cavity = True
    sh.cavity_type, sh.shadow_intensity = "BOTH", .28
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = .45
    sc.display.render_aa = "16"
    sc.render.resolution_percentage = 100
    sc.render.resolution_x = sc.render.resolution_y = 720
    eye = Vector((8,-14,11))
    bpy.ops.object.camera_add(location=eye)
    cam = sc.camera = bpy.context.object
    cam.rotation_euler = (-eye).to_track_quat('-Z','Y').to_euler()
    cam.data.type = 'ORTHO'
    bpy.context.view_layer.update()
    coords = [cam.matrix_world.inverted() @ o.matrix_world @ v.co for o in sc.objects
              if o.type=='MESH' for v in o.data.vertices if v.co.z>=-.1]
    bounds = [(min(p[k] for p in coords),max(p[k] for p in coords)) for k in range(2)]
    w,h = [b-a for a,b in bounds]
    cam.data.ortho_scale = max(w,h)*1.17
    cam.location += cam.rotation_euler.to_matrix() @ Vector([sum(b)/2 for b in bounds]+[0])
    if name == "contact_sheet":
        cam.data.ortho_scale = w+2
        sc.render.resolution_x = 3200
        sc.render.resolution_y = round(3200*(h+2)/(w+2))
        cam.data.clip_end = 160
        cam.location += eye
    kit.box((0,0,-.06),(140,140,.119),"Ground",C("A1AFB5"))
    sc.render.filepath = str(audit/(name+".png"))
    bpy.ops.render.render(write_still=True)


def build(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed(name)
    fn()
    mat = bpy.data.materials.new("Glowcap")
    if mat.node_tree is None:
        mat.use_nodes = True
    tree = mat.node_tree
    col = tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .88
    tree.links.new(col.outputs["Color"],shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    parts[0].name = name
    kit.finish(parts,(out/(name+".glb")).as_posix(),.47,0,weather=weather)
    preview(name)


def gallery():
    kit.reset()
    # Two rows in the camera plane. Shared scale, one 1.7 m marker per row.
    for name,x,y in [("queen_arch",-8,6),("moon_cluster",.1,6),("orchid_cluster",6,6),
                     ("picker_hut",-10,-5),("saffron_tent",-4,-5),("indigo_tent",.4,-5),
                     ("drying_rack",4.5,-5),("redcap_wall",9,-5),("redcap_pier",13,-5)]:
        bpy.ops.import_scene.gltf(filepath=str(out/(name+".glb")))
        for obj in bpy.context.selected_objects:
            if obj.type == "MESH":
                obj.location = polar(atan2(8,14),x)+polar(atan2(8,14)+pi/2,y)
    for x,y in [(10,6),(-6,-6)]:
        p = polar(atan2(8,14),x,.85)+polar(atan2(8,14)+pi/2,y)
        kit.box(p,(.52,.44,1.7),"Scale",C("D64935"))
    preview("contact_sheet")


ASSETS = [queen_arch, orchid_cluster, moon_cluster, redcap_pier, redcap_wall, drying_rack, indigo_tent, saffron_tent, picker_hut]
out.mkdir(parents=True, exist_ok=True)
audit.mkdir(parents=True, exist_ok=True)
names = sys.argv[sys.argv.index("--")+2:]
for fn in ASSETS:
    if not names or fn.__name__ in names:
        build(fn)

if not names or "contact_sheet" in names:
    gallery()
