"""Original R2 harbour district.

blender -b --factory-startup --python tools/blender/make_coast_buildings.py -- assets/custom/environment/coast/buildings [names...]

Dimensions in metres. Geometry helpers use Blender coordinates. Builders return
the front threshold (x, y) before centring. The manifest uses Godot coordinates,
includes all overhangs and uses height above grade, excluding buried foundations.
The rotor is measured in its rest pose, about the spindle rather than the ground.
Set COAST_PREVIEWS to override the audit directory.
"""
import json
import struct
import os
import sys
from contextlib import contextmanager
from math import sin, cos, pi, tau, atan2, hypot, ceil
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_river_assets as kit
import make_harbor_assets as harbor

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("COAST_PREVIEWS", "C:/tmp/art-audit/coast_buildings"))
rng = kit.rng
rand = rng.uniform
C, mix, ramp = kit.srgb, kit.mix, kit.smooth01
wood, oak, dark, pine = map(C, ("704932", "996037", "50352B", "B57E49"))
stone, sand, mortar, cream = map(C, ("A89E8E", "CFBE9F", "82796F", "E9DFC6"))
slate, ridge, clay = map(C, ("577896", "38536D", "B45F40"))
teal, blue, iron, brass = map(C, ("398695", "2F607E", "313843", "E7AE51"))
glass, rope, linen, red = map(C, ("37505B", "BFA171", "FFF0CD", "CD4B35"))
sides = (-1, 1)
parts = []
frame = Matrix.Identity(4)


@contextmanager
def local(x=0, y=0, z=0, yaw=0, roll=0, pitch=0):
    """Use local -Y as the outside of each wall."""
    global frame
    old = frame
    frame = (old @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, 'Z')
             @ Matrix.Rotation(roll, 4, 'Y') @ Matrix.Rotation(pitch, 4, 'X'))
    try:
        yield
    finally:
        frame = old


def add(o, bevel=0):
    o.data.transform(frame)
    if bevel:
        kit.bevel_all([o], bevel, segments=1)
    parts.append(o)
    return o


def block(x, y, z, w, d, h, c=wood, b=0, pitch=0, yaw=0):
    return add(kit.box((x, y, z), (w, d, h), "Block", kit.jitter(c, .065), pitch, yaw), b)


def beam(a, b, w=.14, c=wood, depth=None):
    v = Vector(b) - Vector(a)
    with local(*((Vector(a)+Vector(b))*.5), yaw=atan2(v.y, v.x), roll=-atan2(v.z, hypot(v.x, v.y))):
        block(0, 0, 0, v.length+.025, depth or w, w, c)


def rod(a, b, r, c, n=8):
    add(harbor.rod(a, b, r, "Spar", c, n))


def cone(x, y, z, top, r, rt, c, n=12, b=0):
    return add(harbor.cyl(z, top, r, rt, "Turned", c, n, x, y), b)


def ball(x, y, z, w, d, h, c):
    return add(kit.blob((x, y, z), (w, d, h), "Bud", c, subdiv=1, noise=.05))


def mesh(points, faces, c):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in points]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(kit.obj_from_bmesh(bm, "Joinery", c))


def panel(profile, y, d, c):
    n = len(profile)
    mesh([(x, j, z) for j in (y-d/2, y+d/2) for x, z in profile],
         [range(n), range(n, 2*n)] + [(i, (i+1)%n, (i+1)%n+n, i+n) for i in range(n)], c)


def weather(p, n, c):
    a = noise.noise(p*1.45)
    k = 1 + .105*a + .055*noise.noise(p*4.3)
    r, g, b = c
    if r > g*1.48 and g > b*1.4 and r < .55:
        c = mix(c, C("C3B39C"), .13*ramp(.2, -2, p.y)*(.6+.4*a))
    green = ramp(.08, .52, a)
    if p.z < .8:
        k *= .64+.36*ramp(-.12, .58, p.z)
        c = mix(c, C("647D44"), green*.61*ramp(.8, .24, p.z))
    elif p.z > 2.6 and n.z > .12 and (b > r*1.7 or r > g*2.6):
        c = mix(c, C("77844A"), .38*green*ramp(-.15, .48, n.y))
    return [min(1, v*k) for v in c]


def footing(w, d, h=.51, rows=2):
    block(0, 0, (h-.4)/2, w+.08, d+.08, h+.4, mortar, .035)
    for s in sides:
        for length, span, a in ((w+.24, d, 0), (d, w, pi/2)):
            with local(yaw=a+(pi if s<0 else 0)):
                for j in range(rows):
                    step = (h+.14)/rows
                    x = -length/2
                    while x < length/2-.01:
                        end = x+rand(.75, 1.18)
                        if end > length/2-.48:
                            end = length/2
                        block((x+end)/2, -span/2-rand(.045, .073), -.14+(j+.5)*step,
                              end-x-.022, .13, step-rand(.015,.036), kit.jitter(stone,.17))
                        x = end
    block(0, 0, h+.045, w+.31, d+.31, .14, sand, .028)


def house(w, d, h, base=.5, rows=2, posts=True):
    footing(w, d, base, rows)
    block(0, 0, (base+h)/2, w, d, h-base, cream, .04)
    block(0, 0, h-.14, w+.24, d+.24, .24, dark, .025)
    if posts:
        for s in sides:
            for t in sides:
                block(s*w/2, t*d/2, (base+h)/2, .21, .21, h-base, wood, .024)


def roof(length, span, eave, rise, wall=0, color=slate, tile=.65, rows=None, half=False):
    """Local X ridge. A continuous soffit backs the open-bottom slate courses."""
    r = span/2
    l = length/2
    peak = eave+rise
    cap = ridge if color == slate else C("8E4433")
    n = rows or ceil(hypot(r,rise)/.51)
    if wall:
        with local(yaw=pi/2):
            panel([(-r, eave-.12), (r, eave-.12), (0, peak-.07)], 0, wall, cream)
            for s in sides:
                block(0, s*wall/2, eave-.03, span-.48, .15, .17, wood)
                block(0, s*wall/2, eave+rise*.46, .15, .16, rise*.92, wood)
    for s in ([-1] if half else sides):
        angle = -s*atan2(rise,r)
        block(0, s*r/2, eave+rise/2, length, hypot(r,rise)+.03, .14, dark, pitch=angle)
        block(0, s*r, eave-.04, length+.08, .15, .22, oak, .022)
        for t in sides:
            block(t*l, s*r/2, eave+rise/2, .155, hypot(r,rise)+.25, .245, oak, .02, pitch=angle)
        for j in range(n):
            count = max(2, round(length/tile))
            cuts = [-l-.06]+[-l+(i-.46*(j%2))*length/count+rand(-.035,.035)
                              for i in range(1,count+j%2)]+[l+.06]
            for u,v in zip(cuts, cuts[1:]):
                # Overhanging lip, staggered joints, lifted corners at verges
                low = (j-rand(.08,.17))/n
                high = (j+1.04)/n
                lift = rand(-.012,.014)
                pts = []
                for f, dz in ((low,.06),(low,.19),(high,.106)):
                    for x in (u+.007,v-.007):
                        pts.append((x, s*r*(1-f), eave+rise*f+dz+lift+.058*(x/l)**2))
                faces = [(0,1,3,2),(2,3,5,4),(0,2,4),(1,3,5)]
                if s<0:
                    faces = [tuple(reversed(f)) for f in faces]
                o = mesh(pts, faces, kit.jitter(color,.23))
                if o.data.polygons[1].normal.z < 0:
                    o.data.flip_normals()
    block(0,0,peak+.145,length+.24,.34,.26,cap,.046)
    for t in sides:
        block(t*(l+.055),0,peak+.185,.19,.395,.32,brass if length>4 else oak,.028)


def window(x, y, z, angle=0, shutters=True, flowers=False, paint=teal, w=.93, h=1.14):
    with local(x,y,z,angle):
        block(0,-.075,0,w+.17,.2,h+.18,dark)
        block(0,-.182,0,w,.04,h,glass)
        block(0,-.21,0,.057,.057,h,linen)
        block(0,-.214,.13,w,.06,.055,linen)
        block(0,-.15,-h/2-.1,w+.38,.39,.14,oak,.018)
        block(0,-.115,h/2+.105,w+.32,.28,.14,wood)
        if shutters:
            for s in sides:
                with local(s*(w*.68+.105),-.14,0,-s*.12):
                    block(0,0,0,.35*w,.11,h+.07,paint)
                    for t in sides:
                        block(0,-.066,t*h*.32,.36*w,.055,.085,blue)
        if flowers:
            block(0,-.39,-h/2-.15,w+.21,.32,.26,pine)
            block(0,-.4,-h/2-.05,w+.29,.36,.065,wood)
            for i in range(5):
                u = (i-2)*w*.22
                ball(u,-.42,-h/2,.22,.22,.2,C("669250"))
                ball(u,-.54,-h/2+rand(.07,.18),.115,.1,.105,red if i%2 else brass)


def door(x, y, z=.18, double=False, paint=teal, trim=wood):
    w = 1.96 if double else 1.18
    with local(x,y,z):
        for width, height, off, c in ((w+.34,2.43,.08,trim),(w,2.24,.18,paint)):
            add(harbor.arch_panel((0,-off,height/2),width,height,.43,.19,0,"Entry",c,8),.022)
        count = 8 if double else 5
        for i in range(count):
            block(((i+.5)/count-.5)*w,-.28,.905,w/count-.012,.045,1.81,paint)
        block(0,-.303,1.79,w,.07,.105,blue)
        if double:
            block(0,-.305,1.1,.055,.08,2.2,dark)
        for s in (sides if double else [1]):
            ball(s*(.17 if double else .38),-.365,1.03,.094,.086,.094,brass)
            for h in (.39,1.49):
                block(-s*w*.336,-.325,h,w*.31,.08,.085,iron)
        if z < 1:
            for i in range(round(z/.18)):
                top = z-i*.18
                block(0,-.3-i*.268,top/2-.04,w+.68+i*.2,.60,top+.08,sand,.035)
    return (x,y-.3)


def lamp(x,y,z):
    block(x,y-.22,z+.32,.085,.48,.09,iron)
    rod((x,y-.41,z+.12),(x,y-.41,z+.32),.035,iron,5)
    cone(x,y-.41,z-.18,z+.15,.129,.17,C("FFCC66"),6)
    cone(x,y-.41,z+.15,z+.28,.224,.06,iron,6)
    cone(x,y-.41,z-.24,z-.17,.076,.16,iron,6)


def chimney(x,y,top,w=.63):
    block(x,y,top-1.48,w,w,2.96,stone,.045)
    for k in range(5):
        block(x+(-1)**k*w*.26,y-w/2,top-.43-k*.28,w*.38,.057,.14,sand)
    for dz, size, c in ((-.35,.09,mortar),(-.12,.23,sand),(0,.08,clay)):
        block(x,y,top+dz,w+size,w+size,.15,c,.025)
    block(x,y,top+.08,w*.68,w*.68,.025,iron)


def fisher_house_a():
    with local(-.42,.09):
        house(4.75,4.45,3.14)
        roof(5.67,5.35,3.1,2.52,4.75)
        chimney(-1.86,.49,6.22)
        entry = door(-1.16,-2.225)
        lamp(-.15,-2.25,2.15)
        window(1.04,-2.225,1.59,flowers=True)
        window(2.375,.1,3.95,pi/2,False,w=.72,h=.77)
        window(2.375,-.44,1.64,pi/2,False)
        for s in sides:
            beam((2.4,1.57*s,3.12),(2.4,.78*s,3.92),.13)
        window(-2.375,.35,1.61,-pi/2)
        for x in (-1.1,1.1):
            window(x,2.225,1.6,pi,False)
        with local(.57,-1.57):
            block(0,0,4.02,1.62,1.52,1.39,cream,.025)
            with local(yaw=pi/2):
                roof(2.06,2.06,4.71,.83,1.52,rows=3)
            window(0,-.76,4.155,shutters=False,w=.88,h=.79)
            for s in sides:
                block(.78*s,-.76,4.06,.13,.16,1.23,teal)
        # Diamond net with cork floats on the sunward rack
        with local(3.17,.18,0,pi/2):
            for t in sides:
                block(t*1.63,0,1.05,.13,.15,2.32,oak,.02)
            block(0,0,2.08,3.62,.145,.14,wood)
            for i in range(11):
                ball(i*.3-1.5,-.03,1.94,.106,.096,.122,red if i%3==0 else rope)
            for t in sides:
                for i in range(-4,9):
                    a, b = max(0,-i), min(5,9-i)
                    rod((t*((i+a)/3-1.5),0,1.97-a*.31),
                        (t*((i+b)/3-1.5),0,1.97-b*.31),.022,rope,4)
            for t in sides:
                block(0,0,1.2+t*.78,3.26,.055,.055,rope)
        for x,y,z in ((2.81,-2.43,0),(3.54,-2.25,0),(3.16,-2.32,.55)):
            cone(x,y,z,z+.55,.36,.24,oak,8)
            cone(x,y,z+.55,z+.56,.15,.15,dark,8)
            for k in range(3):
                r = .365-.043*k
                cone(x,y,z+.05+k*.21,z+.11+k*.21,r,r-.01,rope,8)
    return (entry[0]-.42,entry[1]+.09)


def belt(w,d,h):
    block(0,0,h,w+.32,d+.32,.22,dark,.028)
    block(0,0,h+.15,w+.2,d+.2,.095,oak)


def braces(w,d,bottom,top,bays):
    for s in sides:
        for length,span,yaw,count in ((w,d,0,bays),(d,w,pi/2,2)):
            with local(yaw=yaw+(pi if s<0 else 0)):
                for i in range(1,count):
                    block(length*(i/count-.5),-span/2,(top+bottom)/2,.16,.17,top-bottom,wood)
                for t in sides:
                    beam((t*length/2,-span/2,bottom+.85),
                         (t*(length/2-.64),-span/2,bottom),.145)
                    beam((t*length/2,-span/2,top-.88),
                         (t*(length/2-.66),-span/2,top),.145)


def fisher_house_b():
    with local(-.59,.15):
        house(3.69,4.35,5.97,.62)
        belt(3.69,4.35,3.02)
        braces(3.69,4.35,3.12,5.85,2)
        with local(yaw=pi/2):
            roof(5.24,4.5,5.96,2.04,4.35,clay,.68,6)
        chimney(-1.15,1.07,7.93,.55)
        entry = door(-.77,-2.175,paint=blue)
        window(.88,-2.175,1.62,shutters=False,w=.8)
        lamp(.15,-2.175,2.27)
        for s in sides:
            window(s*.87,-2.175,4.52,shutters=False,flowers=s<0,w=.8)
            window(0,2.175,3+s*1.45,pi,False)
            window(-1.845,.25,3+s*1.45,-pi/2)
        window(0,-2.175,6.66,shutters=False,h=.68,w=.66)
        # Stair ascends toward a small side gallery
        with local(1.845,1.38,0,pi/2):
            door(0,0,3.12,paint=blue)
        block(2.49,1.38,3.015,1.33,1.77,.21,oak,.02)
        for i in range(15):
            block(2.49,-2.48+i*.205,.195*(i+1)-.074,1.23,.236,.15,pine,yaw=rand(-.009,.009))
        for x in (1.98,3.01):
            beam((x,-2.57,-.06),(x,.63,2.96),.19)
        for y,z in ((-2.5,.14),(-1.05,1.55),(.55,3.1),(2.18,3.1)):
            block(3.05,y,(z+.88)/2-.1,.14,.14,z+1.08)
            block(3.05,y,z+.92,.19,.19,.1,teal)
        for h in (.43,.88):
            beam((3.05,-2.52,.14+h),(3.05,.55,3.1+h),.105,oak)
            block(3.05,1.38,3.1+h,.115,1.72,.11,oak)
            block(2.47,2.18,3.1+h,1.2,.11,.11,oak)
        window(1.845,-.96,4.49,pi/2,False)
    return entry[0]-.59,entry[1]+.15


def fish(x,y,z,size,c):
    with local(x,y,z):
        ball(0,0,0,.45*size,.09*size,.21*size,c)
        panel([(-.29*size,0),(-.59*size,.2*size),(-.59*size,-.2*size)],0,.065,c)
        if size>.6:
            ball(.21*size,-.076, .055,.036,.036,.036,iron)


def harbor_tavern():
    with local(0,.51):
        house(7.22,4.57,5.98,.55,1)
        belt(7.22,4.57,3)
        braces(7.22,4.57,3.09,5.91,3)
        roof(8.29,5.24,5.94,2.11,7.22,tile=.78,rows=6)
        chimney(2.81,.69,8.93,.96)
        for x in (-2.34,0,2.34):
            window(x,-2.285,4.56,shutters=x==0,flowers=x==0)
        for s in sides:
            for z in (1.56,4.46):
                window(s*3.61,-.88,z,s*pi/2,False)
                window(s*3.61,1.02,z,s*pi/2,False)
                window(1.85*s,2.285,z,pi,False)
        # Faceted projecting bay with a patinated copper cap
        with local(2.14,-2.29):
            for z,top,r,rt,c in ((.03,.8,1.19,1.19,stone),(.76,.9,1.25,1.25,wood),
                                 (.89,2.37,1.16,1.16,cream),(2.36,2.86,1.31,.83,teal)):
                with local(yaw=pi/8):
                    cone(0,0,z,top,r,rt,c,8)
            for a in (-pi/4,0,pi/4):
                with local(yaw=a):
                    window(0,-1.04,1.61,shutters=False,w=.67,h=1.07)
        entry = door(-.54,-2.285,paint=blue)
        lamp(-1.43,-2.3,2.1)
        with local(-1.42,-2.22,2.8):
            roof(4.64,2.99,-.24,.34,half=True,rows=3,tile=.72)
        for x in (-3.43,.56):
            block(x,-3.46,1.22,.18,.18,2.64,wood,.02)
            block(x,-3.46,.18,.32,.32,.59,stone)
            beam((x,-3.46,1.96),(x,-2.37,2.93))
        for z,y in ((.54,-2.79),(.96,-2.51)):
            block(-2.46,y,z,1.65,.51 if z<.6 else .1,.13 if z<.6 else .34,pine)
        for x in (-3,-1.91):
            block(x,-2.76,.25,.15,.4,.58)
            block(x,-2.53,.73,.1,.12,.5)
        block(.54,-3.19,3.82,.11,1.81,.115,iron)
        beam((.54,-2.35,3.31),(.54,-3.16,3.82),.09,iron)
        with local(.54,-3.85,3.14,.29):
            for x in (-.39,.39):
                rod((x,0,.33),(0,0,.69),.029,brass,5)
            block(0,0,0,1.24,.14,.75,oak,.06)
            block(0,-.075,0,1.12,.045,.63,blue)
            fish(.04,-.114,0,.95,brass)
    return entry[0],entry[1]+.51


def spire(x,y,z,r,h):
    for i in range(5):
        a = i/5
        b = (i+1)/5
        with local(x,y,z,yaw=pi/4):
            cone(0,0,a*h,b*h,1.414*r*((1-a)**1.35+.068),
                 1.414*r*((1-b)**1.35+.013),kit.jitter(slate,.13),4)
    rod((x,y,z+h-.28),(x,y,z+h+.47),.048,brass)
    ball(x,y,z+h+.16,.18,.18,.18,brass)


def clock_face():
    for y,r,c in ((0,.72,wood),(-.08,.625,brass),(-.13,.55,blue)):
        rod((0,y,0),(0,y-.1,0),r,c,14)
    for i in range(12):
        with local(roll=i*pi/6):
            block(0,-.245,.458,.048,.043,.116,linen)
    for a,l in ((-pi/3,.31),(.55,.43)):
        with local(roll=a):
            block(0,-.28,l/2,.068,.067,l,brass)
    ball(0,-.32,0,.096,.07,.096,linen)


def harbor_townhall():
    house(7.81,5.26,6.04,2.93,6)
    belt(7.85,5.29,3.09)
    braces(7.81,5.26,3.14,5.89,4)
    roof(8.54,6.08,6.02,2.27,7.81,tile=.79,rows=7)
    entry = door(0,-2.64,.54,True,blue,sand)
    for s in sides:
        lamp(s*1.54,-2.73,2.18)
        window(s*2.66,-2.71,1.62,shutters=False,h=1.36)
        for x in (.985,2.89):
            window(min(x,2.72)*s,-2.63,4.57,shutters=x<2,paint=blue,h=1.32)
        for z in (1.61,4.56):
            for t in sides:
                window(s*(3.99 if z<2 else 3.91),1.24*t,z,s*pi/2,False,h=1.3)
            window(1.9*s,2.72 if z<2 else 2.63,z,pi,False)
        for t in sides:
            for j in range(5):
                block(s*3.81,t*2.55,.27+j*.57,.53 if j%2 else .62,.52,.526,sand)
        # Harbour colours on split-tail banners
        with local(3.64*s,-2.9,4.55):
            block(0,0,.86,.71,.09,.09,brass)
            panel([(-.26,.84),(.26,.84),(.26,-1), (0,-.76),(-.26,-1)],0,.06,blue)
            with local(0,-.04,0,roll=pi/4):
                block(0,0,0,.265,.06,.265,brass)
    block(0,0,8.78,2.17,2.17,3.25,cream,.055)
    for s in sides:
        for t in sides:
            block(s*1.045,t*1.045,8.81,.19,.19,3.14)
    for a in range(4):
        with local(yaw=a*pi/2):
            with local(0,-1.09,9.33):
                clock_face()
    for z in (8.04,10.26):
        block(0,0,z,2.51,2.51,.23,wood,.04)
    spire(0,0,10.36,1.42,2.11)
    rod((-3.1,0,8.21),(-3.1,0,10.91),.062,oak)
    ball(-3.1,0,10.95,.13,.13,.13,brass)
    with local(-3.1,0,10.69):
        panel([(0,0),(1.41,-.11),(1,-.39),(1.46,-.7),(0,-.82)],0,.055,red)
        block(.36,0,-.4,.14,.072,.74,linen)
    return entry



def pier(x,y,h):
    block(x,y,.05,.54,.54,.9,stone,.04)
    block(x,y,.5,.62,.62,.135,sand)
    block(x,y,.5+h/2,.245,.245,h,wood,.022)
    for z in (.76,h+.18):
        block(x,y,z,.29,.29,.125,iron)


def harbor_market():
    roof(7.53,4.09,3.31,1.51,tile=.74,rows=5)
    for s in sides:
        block(0,s*1.62,3.38,7.51,.24,.25)
        for x in (-3.36,0,3.36):
            if x == 0 and s < 0:
                continue
            pier(x,s*1.62,3.04)
            for t in sides:
                if abs(x+t)<4:
                    beam((x,s*1.62,2.57),(x+t*.78,s*1.62,3.37),.165,oak)
        block(s*3.37,0,3.38,.23,3.57,.23)
        block(s*3.37,0,4.02,.17,.17,1.38)
        for t in sides:
            beam((s*3.37,t*1.58,3.39),(s*3.37,0,4.68),.17,oak)
            beam((s*3.37,t*1.62,2.52),(s*3.37,t*.91,3.38),.15)
        # Separate canvas pitches, cut scalloped valances
        with local(s*1.67,-1.66):
            for i in range(9):
                x = (i-4)*.364
                c = linen if i%2 else blue
                block(x,-.81,2.88,.364,1.79,.06,c,pitch=.416)
                panel([(x-.182,2.55),(x+.182,2.55),(x+.182,2.33),
                       (x+.09,2.25),(x-.09,2.25),(x-.182,2.33)],-1.62,.05,c)
            for t in sides:
                rod((1.57*t,0,2.3),(1.57*t,-1.6,2.53),.048,oak,6)
            rod((-1.68,-1.58,2.51),(1.68,-1.58,2.51),.057,oak)
        with local(s*1.97,-1.66):
            block(0,-1.16,.46,2.77,.9,.91,wood,.025)
            for i in range(10):
                block((i-4.5)*.274,-1.63,.49,.258,.075,.82,kit.jitter(oak,.19))
            for z in (.16,.94):
                block(0,-1.17,z,2.88,1.08,.11,pine)
            for i in range(3):
                with local((i-1)*.95,-1.2,1.04,yaw=rand(-.01,.01),pitch=.19):
                    block(0,0,0,.9,.84,.17,pine)
                    for t in sides:
                        block(0,t*.4,.12,.94,.06,.19,oak)
                        block(t*.437,0,.12,.06,.78,.18,oak)
                    if s>0:
                        for j in range(6):
                            ball((j%3-1)*.248,(j//3-.5)*.35,.19,.163,.17,.17,
                                 kit.jitter([red,C("98AB4A"),brass][i],.18))
                    else:
                        for j in range(3):
                            with local(.04,(j-1)*.23,.21,pitch=-pi/2):
                                fish(0,0,0,.71,[C("80AFB8"),C("D8C4A6"),C("6692AB")][i])
    for s in sides:
        lamp(s*3.36,-1.65,2.11)
        # Support the cantilevered cloth at the counter ends and tie it to the beam.
        for x in (.61,3.31):
            block(s*x,-3.17,1.72,.094,.094,1.65,oak)
            beam((s*x,-3.17,2.49),(s*x,-1.62,3.26),.079)
        for j in range(3):
            with local(s*(2.81-.74*(j%2)),.85,.37+.73*(j//2),yaw=rand(-.12,.12)):
                block(0,0,0,.69,.69,.73,pine,.02)
                for z in (-.28,.28):
                    block(0,0,z,.73,.73,.084,wood)
                beam((-.29,-.352,-.25),(.29,-.352,.25),.075,oak)
    return 0,-3.36


def harbor_workshop():
    with local(-1.78,0):
        house(3.33,4.49,3.52,.56,1)
        with local(yaw=pi/2):
            roof(5.49,4.04,3.47,1.8,4.49,tile=.67,rows=5)
        door(-.47,-2.245)
        window(.91,-2.245,1.63,shutters=False,w=.68)
        window(0,-2.245,4.09,shutters=False,h=.62,w=.67)
        window(0,2.245,1.78,pi)
        window(-1.665,.4,1.71,-pi/2)
        lamp(-1.4,-2.28,2.18)
    with local(-.15,0,yaw=pi/2):
        roof(5.32,7.82,2.86,1.24,half=True,rows=7,tile=.79)
    for t in sides:
        pier(3.36,t*2.24,2.55)
        beam((3.36,t*2.24,2.16),(2.42,t*2.24,3.19),.16,oak)
        block(1.61,t*2.24,2.86,3.6,.19,.19,wood)
    block(3.36,0,2.86,.23,5.22,.21,wood)
    # Loosely folded canvas hung from the outboard rail
    rod((3.37,-2.21,2.56),(3.37,2.24,2.56),.066,oak)
    for i in range(9):
        y = -.74+i*.327
        pts = [(3.37+(-1)**(i+k)*.087+.16*(j==0),y+k*.327,
                2.59 if j else .85+.29*(y+k*.327-.67)**2)
               for j in range(2) for k in range(2)]
        mesh(pts,[(0,1,3,2)],kit.jitter(linen,.05))
        beam(pts[0],pts[1],.065,teal)
    # Rope drum, end cheeks, winding handle and long twisting bed
    for x in (.59,2.45):
        for t in sides:
            beam((x,-1.85+t*.49,.02),(x,-1.85,1.36),.17,wood)
        block(x,.13,.63,.14,4.32,.16,oak)
        block(x,1.96,.49,.17,.18,1.03)
    rod((.3,-1.85,1.14),(2.94,-1.85,1.14),.104,iron)
    for x in (.82,2.22):
        rod((x-.085,-1.85,1.14),(x+.085,-1.85,1.14),.75,pine,12)
    for i in range(11):
        x = .9+.112*i
        rod((x,-1.85,1.14),(x+.11,-1.85,1.14),rand(.53,.58),kit.jitter(rope,.12),10)
    beam((2.9,-1.85,1.14),(2.9,-2.14,.77),.095,iron)
    rod((2.88,-2.14,.77),(3.29,-2.14,.77),.073,oak)
    block(1.52,1.96,.98,2.03,.17,.14,wood)
    for x in (.96,1.56,2.1):
        rod((x,1.96,1.06),(x,-1.85,1.67),.033,rope,5)
    for i in range(3):
        add(harbor.ring(.069+i*.108,.4-i*.027,.065,"Hawser",rope,12,4,3.29,-1.32))
    return -2.25,-2.545


def harbor_chapel():
    with local(0,1.15):
        house(5.56,6.01,4.63,.93,2,False)
        with local(yaw=pi/2):
            roof(7,6.48,4.6,3.83,6.01,tile=.64,rows=10)
        for s in sides:
            for y in (-2.83,-.98,.98,2.83):
                block(s*2.87,y,2.31,.42,.41,4.6,stone,.035)
                block(s*2.91,y,1.02,.54,.56,.22,sand)
                block(s*2.91,y,4.05,.54,.56,.22,sand)
            for y in (-1.93,0,1.93):
                with local(2.78*s,y,1.32,s*pi/2):
                    for w,h,d,c in ((1.15,2.63,.1,sand),(.87,2.43,.22,blue)):
                        add(harbor.arch_panel((0,-d,h/2),w,h,w*.5,.18,0,"Lancet",c,7))
                    block(0,-.32,1.23,.084,.05,2.34,rope)
                    block(0,-.32,1.45,.87,.05,.072,rope)
                    with local(0,-.35,1.45,roll=pi/4):
                        block(0,0,0,.32,.06,.32,brass)
            window(s*1.26,3.005,2.51,pi,False,h=1.92)
    with local(0,-2.73):
        house(2.95,2.9,7.72,1.21,3,False)
        for s in sides:
            for j in range(11):
                block(s*1.39,-1.37,1.52+j*.557,.43 if j%2 else .56,.46,.525,stone)
        door(0,-1.49,.36,True,blue,stone)
        for s in sides:
            lamp(1.27*s,-1.56,2.14)
        # Brass wheel tracery on deep blue glass
        with local(0,-1.51,4.88):
            for y,r,c in ((0,1.15,stone),(-.12,1.045,sand),(-.22,.89,blue)):
                rod((0,y,0),(0,y-.15,0),r,c,20)
            for i in range(8):
                with local(roll=i*pi/4):
                    block(0,-.38,.5,.085,.09,.8,rope)
                    ball(0,-.42,.63,.116,.054,.16,teal)
            rod((0,-.38,0),(0,-.52,0),.264,brass,12)
        for z in (3.11,7.3,7.69,10.57):
            block(0,0,z,3.37,3.38,.23,sand,.039)
        for s in sides:
            for t in sides:
                block(s*1.25,t*1.25,9.155,.4,.4,2.8,stone,.034)
                for z in (7.94,10.35):
                    block(s*1.25,t*1.25,z,.55,.55,.23,sand)
            window(1.475*s,0,4.92,s*pi/2,False,w=.62,h=1.48)
        block(0,-.42,10.31,2.86,.23,.21,wood)
        rod((0,-.42,9.48),(0,-.42,10.32),.085,iron)
        for z,h,r,rt in ((8.24,.14,.79,.8),(8.38,.32,.8,.52),(8.7,.61,.52,.43),(9.31,.23,.43,.15)):
            cone(0,-.42,z,z+h,r,rt,brass,16)
        ball(0,-.42,8.2,.16,.16,.24,dark)
        spire(0,0,10.64,1.79,3.33)
        rod((0,0,14.05),(0,0,15.18),.071,brass)
        rod((-.39,0,14.77),(.39,0,14.77),.067,brass)
    return 0,-4.52



def shipyard_shed():
    # Short high roof leaves the bow and first frames exposed to daylight.
    with local(0,1.01,0,pi/2):
        roof(4.46,10.12,4.42,2.35,tile=.74,rows=10)
    for s in sides:
        for y in (-.93,1.07,2.96):
            pier(s*4.41,y,4.15)
            beam((s*4.41,y,3.41),(s*3.21,y,4.66),.24,oak)
        block(s*4.41,1.02,4.53,.27,4.31,.27)
        for z in (1.15,2.04):
            block(s*4.41,1.04,z,.17,4.06,.18,oak)
        beam((s*4.41,-.88,1.23),(s*4.41,1.04,3.93),.16)
        for y in (-.93,2.96):
            beam((s*4.54,y,4.53),(0,y,6.61),.22,oak)
            beam((s*2.49,y,4.55),(0,y,6.46),.19)
    for y in (-.93,2.96):
        block(0,y,4.56,9.27,.25,.24)
        block(0,y,5.55,.19,.24,2.16,oak)
    # Stone ways, timber sleepers and keel blocks
    block(0,0,-.15,5.42,6.67,.5,mortar,.04)
    for k in range(10):
        y = (k-4.5)*.667
        for j in range(4):
            block((j-1.5)*1.34,y,.088,1.32,.64,.156,kit.jitter(stone,.16))
    # Stations measured from bow. Each rib follows a rising keel and flared sheer.
    stations = [(-3.16,.07,.96),(-2.68,.73,.4),(-2.04,1.28,.14),(-1.23,1.63,.03),
                (-.34,1.78,0),(.58,1.79,0),(1.47,1.64,.03),(2.28,1.39,.12),(2.88,1.16,.25)]

    def hull(i,s,t):
        y,w,lift = stations[i]
        return Vector((s*w*(1-(1-t)**2),y,.76+lift+(1.88-.6*lift)*t))

    # Set the cradle against the outside of the planking at each supported rib.
    for i in (1,3,4,6,8):
        y,_,lift = stations[i]
        block(0,y,.24,4.36,.31,.16,oak,.023)
        block(0,y,.51+lift/2,.53,.39,.4+lift,wood)
        for s in sides:
            end = hull(i,s,.34)+Vector((s*.11,0,0))
            beam((s*1.86,y,.27),end,.15,oak)

    for i in range(len(stations)):
        for s in sides:
            for j in range(4):
                beam(hull(i,s,j/4),hull(i,s,(j+1)/4),.145,pine)
            if not i:
                continue
            beam(hull(i-1,s,1),hull(i,s,1),.16,wood)
            if s == 1:
                beam(hull(i-1,s,0),hull(i,s,0),.16,wood)
            # Leave planking unfinished on starboard to reveal the ribs.
            for j in range(7 if s<0 or i<=2 else 4):
                pts = [hull(k,s,t)+Vector((s*dx,0,0)) for dx in (.04,.139)
                       for k,t in ((i-1,j/8),(i,j/8),(i,(j+.94)/8),(i-1,(j+.94)/8))]
                add(kit.hexa(pts,"Strake",kit.jitter(teal if j==5 else oak,.22)))
    beam((0,-2.87,.94),(0,-3.27,3.36),.24,wood)
    block(0,-3.25,3.32,.285,.33,.18,brass)
    # Lifting tackle and a rack of rough sawn boards
    for s in sides:
        x = s*2.98
        rod((x,-.91,4.61),(x,-.91,2.66),.039,rope)
        rod((x,-1.01,2.69),(x,-.8,2.69),.224,oak)
        rod((x,-1.04,2.69),(x,-.77,2.69),.085,iron)
        rod((x,-.91,2.47),(s*1.7,-1.23,2.52),.047,rope)
        lamp(s*4.41,-1.03,3.17)
    for i in range(5):
        for j in range(3):
            block(-3.39+j*.44,-1.34,.095+.18*i,.431,rand(3.14,3.86),.17,
                  kit.jitter(pine,.2),yaw=rand(-.027,.027))
    for k in range(4):
        add(harbor.ring(.072+k*.124,.48-.029*k,.072,"Coil",rope,14,4,3.81,-2.11))
    return 0,-3.32


def harbor_watermill():
    with local(-1.15,0):
        house(4.56,5.36,5.45,2.57,4)
        belt(4.56,5.36,2.64)
        braces(4.56,5.36,2.72,5.34,2)
        roof(5.23,6.41,5.44,2.21,4.56,tile=.72,rows=7)
        entry = door(-.94,-2.77)
        window(1.04,-2.75,1.44,shutters=False,flowers=True)
        lamp(.08,-2.75,2.15)
        for s in sides:
            window(s*1.09,-2.68,4.04,paint=blue)
            window(-2.28,1.21*s,4.1,-pi/2,False)
            window(.98*s,2.68,4.12,pi,False)
        window(2.28,0,6.17,pi/2,False,h=.83)
    # Sluice trough and gate
    block(2.57,0,-.22,2.42,6.81,.36,mortar)
    for x in (1.43,3.64):
        block(x,0,.075,.24,6.81,.93,stone,.035)
        block(x,0,.57,.32,6.85,.12,sand)
        block(x,2.83,1.04,.2,.24,2.19)
    block(2.58,2.83,1.05,2.11,.15,1.37,oak)
    block(2.58,2.83,2.14,2.49,.25,.18,wood)
    # Two rims tied by buckets, with a short bearing projecting from the wall
    with local(2.51,0,2.49):
        rod((-1.49,0,0),(1.15,0,0),.22,dark,12)
        rod((.82,0,0),(1.08,0,0),.55,oak,12)
        rod((1.06,0,0),(1.22,0,0),.312,iron,10)
        rod((1.21,0,0),(1.26,0,0),.155,brass,8)
        for i in range(16):
            with local(pitch=i*tau/16):
                for s in sides:
                    if i%2==0:
                        block(s*.78,0,1.06,.19,.19,2.08,oak)
                    for r,w,c in ((1.99,.265,wood),(2.12,.067,iron)):
                        block(s*.78,0,r,.226,2*r*.201,w,c)
                block(0,0,2.117,1.5,.127,.49,kit.jitter(pine,.22),pitch=.21)
    return entry[0]-1.15,entry[1]



HUB = (0,-2.67,6.46)


def coastal_windmill():
    cone(0,0,-.4,.38,2.34,2.34,stone,20,.042)
    cone(0,0,.25,7.41,2.2,1.53,mortar,32)
    for j in range(14):
        n = 17 if j<6 else 14
        for i in range(n):
            a = (i+.5*(j%2))*tau/n
            z = .36+j*.5
            r = 2.32-.047*j+rand(-.014,.014)
            pts = [(rad*cos(t),rad*sin(t),h) for h,rr in ((z,r),(z+.478,r-.047))
                   for rad,t in ((rr-.24,a+.006),(rr,a+.006),
                                 (rr,a+tau/n-.006),(rr-.24,a+tau/n-.006))]
            add(kit.hexa(pts,"Course",kit.jitter(stone if j<5 else sand,.135)))
    for z,r,c in ((.36,2.42,sand),(2.88,2.23,stone),(3.03,2.19,cream),(7.27,1.97,wood)):
        cone(0,0,z-.1,z+.09,r,r,c,20)
    for i in range(12):
        with local(yaw=i*tau/12):
            beam((0,-1.55,6.76),(0,-2.09,7.43),.164,oak)
    cone(0,0,7.33,7.54,2.24,2.24,oak,20,.029)
    for j in range(6):
        a = j/6
        b = (j+1)/6
        cone(0,0,7.5+2.36*a,7.5+2.36*b,2.29*(1-a)**1.27+.15,
             2.29*(1-b)**1.27+.04,kit.jitter(slate,.18),20)
    rod((0,0,9.68),(0,0,10.55),.062,brass)
    ball(0,0,9.94,.185,.185,.185,brass)
    panel([(0,10.54),(.93,10.46),(.66,10.29),(.94,10.1),(0,10.14)],0,.04,red)
    for a in (0,pi/2,pi,3*pi/2):
        with local(yaw=a):
            window(0,-1.88,4.34,shutters=False,w=.7,h=1.09)
            if a:
                window(0,-2.14,1.63,shutters=False,w=.67,h=.96)
    for s in sides:
        with local(yaw=s*.51):
            lamp(0,-2.19,2.03)
    # A flat reveal bridges the taper behind the door
    add(harbor.arch_panel((0,-2.1,1.4),1.59,2.54,.47,.46,0,"Reveal",stone))
    entry = door(0,-2.33)
    rod((0,-1.35,HUB[2]),HUB,.234,wood,12)
    rod((0,-1.51,HUB[2]),(0,-1.93,HUB[2]),.43,iron,12)
    return entry


def coastal_windmill_sails():
    # The local Y axle becomes Godot Z. No embedded translation.
    for i in range(4):
        with local(roll=.53+i*pi/2):
            block(0,0,1.445,.15,.16,2.87,wood,.018)
            for x in (.32,.64):
                block(x,0,1.8,.066,.078,2.04,oak)
            for j in range(8):
                block(.316,-.02,.8+j*.284,.829,.105,.069,pine)
            for j in (0,1,2):
                block(.318,.046,2.064+j*.285,.607,.032,.283,linen if j<2 else teal)
            block(0,0,2.819,.18,.19,.17,brass)
            beam((.02,.02,.45),(.624,.02,.822),.053,rope)
    rod((0,.16,0),(0,-.145,0),.44,oak,12)
    rod((0,-.14,0),(0,-.236,0),.352,iron,12)
    rod((0,-.23,0),(0,-.315,0),.221,brass,10)
    return None


# ======================================================================
# Batch b02: Navy, Pirates, and Farm district buildings
# ======================================================================

ashlar, navy, ochre = map(C, ("B2AA9B", "254566", "D69B3A"))
drift, sail_red, sail_ochre = map(C, ("8B7D6B", "B34B3A", "CFA255"))
thatch, thatch_dark, terra = map(C, ("CFA858", "9F7A36", "BD5B3B"))
rock_light, rock_dark = map(C, ("989083", "6D675F"))


def ashlar_body(w, d, h, base=.6, rows=1, quoins=True):
    """Warm grey ashlar stone volume with heavy footing and corner quoins."""
    footing(w, d, base, rows)
    block(0, 0, (base + h) / 2, w, d, h - base, ashlar, .038)
    if quoins:
        n_q = max(2, int((h - base) / .78))
        step = (h - base - .18) / n_q
        for s in sides:
            for t in sides:
                for j in range(n_q):
                    qw = .44 if j % 2 else .56
                    qd = .56 if j % 2 else .44
                    block(s * (w / 2 - qw / 2 + .06), t * (d / 2 - qd / 2 + .06),
                          base + .12 + (j + .5) * step, qw, qd, step - .04,
                          kit.jitter(sand if j % 2 else stone, .1))
    block(0, 0, h - .06, w + .28, d + .28, .18, sand, .022)


def battlement(w, d, z, mh=.58, mw=.66, thick=.34):
    """Corbelled stone parapet deck with chunky merlons."""
    block(0, 0, z - .12, w + .34, d + .34, .24, stone)
    block(0, 0, z + .05, w + .44, d + .44, .18, sand, .022)
    # Corbel brackets under parapet lip
    for s in sides:
        for length, span, yaw in ((w, d, 0), (d, w, pi / 2)):
            n_c = max(2, int(length / 1.15))
            with local(yaw=yaw + (pi if s < 0 else 0)):
                for i in range(n_c):
                    x = -length / 2 + .42 + i * (length - .84) / max(1, n_c - 1)
                    block(x, -span / 2 - .14, z - .26, .22, .26, .28, mortar)
    # Low parapet breastwork wall
    for s in sides:
        block(0, s * (d / 2 + .05), z + .28, w + .38, thick, .32, ashlar)
        block(s * (w / 2 + .05), 0, z + .28, thick, d + .38, .32, ashlar)
    # Chunky merlons + coping caps
    for s in sides:
        for length, span, yaw in ((w + .38, d + .38, 0), (d + .38, w + .38, pi / 2)):
            count = max(2, round(length / (mw + .42)))
            with local(yaw=yaw + (pi if s < 0 else 0)):
                for i in range(count):
                    x = -length / 2 + mw / 2 + i * (length - mw) / max(1, count - 1)
                    block(x, -span / 2 + thick / 2, z + .42 + mh / 2, mw, thick + .02, mh,
                          kit.jitter(stone, .08))
                    block(x, -span / 2 + thick / 2, z + .44 + mh, mw + .08, thick + .08, .11,
                          sand)


def arrow_slit(x, y, z, angle=0, h=1.05):
    with local(x, y, z, angle):
        block(0, -.06, 0, .54, .18, h + .22, sand, .016)
        block(0, -.15, 0, .14, .08, h, iron)
        block(0, -.15, .14, .34, .08, .11, iron)


def navy_banner(x, y, z, angle=0, sc=1.0, invert=False):
    c_main, c_acc = (ochre, navy) if invert else (navy, ochre)
    with local(x, y, z, angle):
        block(0, -.12 * sc, .82 * sc, .74 * sc, .09 * sc, .09 * sc, brass)
        rod((0, 0, .82 * sc), (0, -.14 * sc, .82 * sc), .04 * sc, iron, 6)
        panel([(-.27 * sc, .8 * sc), (.27 * sc, .8 * sc), (.27 * sc, -.88 * sc),
               (0, -.64 * sc), (-.27 * sc, -.88 * sc)], -.12 * sc, .055 * sc, c_main)
        with local(0, -.16 * sc, .08 * sc, roll=pi / 4):
            block(0, 0, 0, .26 * sc, .05 * sc, .26 * sc, c_acc)
        block(0, -.155 * sc, -.42 * sc, .52 * sc, .045 * sc, .09 * sc, c_acc)


def flag_pole(x, y, z0, z1, c_main=navy, c_acc=ochre):
    rod((x, y, z0), (x, y, z1), .058, oak, 8)
    ball(x, y, z1 + .06, .12, .12, .12, brass)
    with local(x, y, z1 - .14):
        panel([(0, 0), (1.35, -.08), (.96, -.34), (1.38, -.62), (0, -.72)], 0, .05, c_main)
        block(.34, 0, -.36, .14, .068, .66, c_acc)


def cannon_unit(x, y, z, yaw=0, sc=1.0):
    """Naval iron cannon on a wheeled oak carriage."""
    with local(x, y, z, yaw):
        # Carriage cheeks + axle + wheels
        for s in sides:
            block(s * .28 * sc, .08 * sc, .32 * sc, .11 * sc, .96 * sc, .36 * sc, oak, .015)
            for ty in (-.26, .34):
                rod((s * .35 * sc, ty * sc, .16 * sc), (s * .45 * sc, ty * sc, .16 * sc), .16 * sc, dark, 8)
        block(0, .14 * sc, .22 * sc, .56 * sc, .84 * sc, .14 * sc, wood)
        # Tapered barrel pointing -Y
        with local(0, -.04 * sc, .56 * sc, pitch=pi / 2 + .06):
            cone(0, 0, -.58 * sc, .88 * sc, .21 * sc, .14 * sc, iron, 10)
            cone(0, 0, .74 * sc, .88 * sc, .175 * sc, .175 * sc, iron, 10)
            for bz, br in ((-.42, .22), (.02, .195), (.44, .17)):
                cone(0, 0, (bz - .04) * sc, (bz + .04) * sc, br * sc, br * sc, brass, 10)
        ball(0, .58 * sc, .53 * sc, .11 * sc, .11 * sc, .11 * sc, brass)


def barrel(x, y, z, r=.32, h=.68, c=oak):
    cone(x, y, z, z + h * .5, r * .86, r, kit.jitter(c, .1), 8)
    cone(x, y, z + h * .5, z + h, r, r * .86, kit.jitter(c, .1), 8)
    for hz in (.14, .52):
        cone(x, y, z + hz * h, z + (hz + .08) * h, r * 1.01, r * 1.01, iron, 8)


def crate(x, y, z, sz=.68, yaw=0, c=pine):
    with local(x, y, z + sz / 2, yaw):
        block(0, 0, 0, sz, sz, sz, kit.jitter(c, .12), .018)
        for zf in (-.38, .38):
            block(0, 0, zf * sz, sz * 1.06, sz * 1.06, sz * .13, wood)


def navy_keep():
    """Coastal naval garrison keep with arched gatehouse, battlements, and corner turret."""
    # Main keep hall
    with local(-.45, .35):
        ashlar_body(5.6, 4.4, 5.7, .68, 1)
        battlement(5.6, 4.4, 5.72, .56, .66, .32)
        roof(5.45, 4.35, 5.95, 1.85, 4.75, color=slate, tile=.82, rows=5)
        chimney(-2.1, .9, 8.2, .68)
        for x in (-1.55, 1.45):
            window(x, 2.2, 3.85, pi, False, w=.82, h=1.08)
        window(-2.8, .35, 3.85, -pi / 2, True, paint=navy, w=.84, h=1.12)
        window(-2.8, -1.1, 1.85, -pi / 2, False, w=.72, h=.96)
        arrow_slit(-2.8, 1.15, 1.9, -pi / 2)
        arrow_slit(1.55, -2.2, 1.95, 0)
        window(1.55, -2.2, 3.95, 0, True, paint=navy, w=.88, h=1.15)
    # Projecting gatehouse wing on front-left (-X, -Y)
    with local(-1.35, -2.15):
        ashlar_body(3.5, 2.1, 4.95, .62, 1)
        battlement(3.5, 2.1, 4.98, .54, .6, .3)
        # Arched stone gateway + recessed timber double gate + portcullis teeth
        add(harbor.arch_panel((0, -1.06, 1.38), 2.36, 2.76, .68, .28, 0, "GateArch", sand, 8), .022)
        entry = door(0, -1.05, .22, double=True, paint=navy, trim=stone)
        # Portcullis iron grate visible across upper arch
        for ix in (-.62, -.31, 0, .31, .62):
            block(ix, -1.24, 2.02, .055, .07, .62, iron)
        block(0, -1.24, 1.86, 1.56, .075, .065, iron)
        for s in sides:
            lamp(s * 1.32, -1.12, 2.2)
            navy_banner(s * 1.28, -1.12, 3.92, 0, .78, invert=(s > 0))
        # Stone heraldic shield over gate
        panel([(-.38, 3.62), (.38, 3.62), (.34, 3.04), (0, 2.78), (-.34, 3.04)], -1.14, .12, ochre)
        block(0, -1.21, 3.24, .11, .06, .66, navy)
        block(0, -1.21, 3.34, .54, .06, .11, navy)
    # Tall corner watch turret on rear-right (+X, +Y)
    with local(2.35, .95):
        ashlar_body(2.55, 2.55, 8.75, .68, 1)
        battlement(2.55, 2.55, 8.78, .52, .58, .28)
        spire(0, 0, 9.35, 1.52, 2.45)
        flag_pole(.78, .78, 8.85, 11.85, ochre, navy)
        for a in (0, pi / 2, pi):
            with local(yaw=a):
                if a:
                    arrow_slit(0, -1.28, 4.1)
                window(0, -1.28, 7.35, shutters=False, w=.68, h=1.02)
        navy_banner(1.32, 0, 5.7, pi / 2, .82)
    # Courtyard props on front-right step
    crate(1.55, -2.52, 0, .64, .18)
    barrel(2.26, -2.38, 0, .3, .66)
    barrel(2.68, -2.02, 0, .28, .62)
    return entry[0] - 1.35, entry[1] - 2.15


def navy_barracks():
    """Stone coastal garrison barracks with projecting covered timber gallery."""
    with local(0, .3):
        ashlar_body(6.2, 3.85, 3.05, .58, 1)
        # Upper storey: plaster with heavy timber framing
        block(0, 0, 4.22, 6.05, 3.72, 2.38, cream, .035)
        belt(6.16, 3.82, 3.04)
        braces(6.05, 3.72, 3.12, 5.32, 3)
        roof(6.95, 4.75, 5.36, 1.98, 6.05, color=slate, tile=.78, rows=5)
        chimney(-2.25, .75, 7.65, .62)
        entry = door(-1.62, -1.93, .22, paint=navy, trim=sand)
        lamp(-.68, -1.95, 2.15)
        window(1.25, -1.93, 1.58, 0, True, paint=navy, w=.9, h=1.08)
        for s in sides:
            window(s * 3.03, .1, 4.25, s * pi / 2, False, w=.82, h=1.02)
            arrow_slit(s * 3.1, .15, 1.65, s * pi / 2)
            window(s * 1.45, 1.86, 4.25, pi, False, w=.86, h=1.04)
            window(s * 1.45, 1.93, 1.62, pi, False, w=.86, h=1.04)
        # Projecting upper timber gallery along the front (-Y)
        block(0, -2.44, 3.06, 6.18, 1.18, .18, oak, .02)
        for x in (-2.85, -.42, 1.22, 2.85):
            block(x, -2.92, 1.42, .2, .2, 3.04, wood, .02)
            block(x, -2.92, .15, .34, .34, .58, stone)
            beam((x, -2.92, 2.25), (x, -1.93, 3.02), .14, oak)
            block(x, -2.92, 4.22, .16, .16, 2.28, oak, .018)
        # Gallery railing + banners + lean-to eaves cover
        for hz in (3.55, 4.02):
            block(0, -2.92, hz, 5.9, .1, .1, oak)
        for i in range(11):
            x = -2.6 + i * .52
            block(x, -2.92, 3.56, .085, .085, .92, pine)
        with local(0, -1.86, 5.38):
            roof(6.65, 2.38, -.22, .42, color=slate, half=True, rows=3, tile=.78)
        for x in (-1.55, 0, 1.55):
            window(x, -1.86, 4.25, shutters=False, w=.84, h=1.05)
        for s in sides:
            navy_banner(s * 2.45, -3.0, 3.55, 0, .72, invert=(s < 0))
        # Open-framed spear rack + barrel tucked under gallery
        for sx in (1.72, 2.48):
            block(sx, -2.35, .64, .11, .14, 1.18, wood)
        for sz in (.28, .96):
            block(2.1, -2.35, sz, .86, .11, .09, oak)
        for k in range(3):
            px = 1.86 + k * .24
            rod((px, -2.4, .14), (px, -2.28, 1.68), .032, oak, 5)
            cone(px, -2.28, 1.64, 1.88, .052, .01, iron, 5)
        barrel(-2.45, -2.42, 0, .28, .62)
    return entry[0], entry[1] + .3


def navy_archery():
    """Low covered naval archery range: stone backstop + 3 targets on -X facing +X, pavilion on +X."""
    # Ground stone curb plinth so range never floats on slope
    block(0, 0, -.18, 6.2, 4.3, .46, mortar, .03)
    block(0, 0, .06, 6.08, 4.18, .12, sand, .02)
    # Stone & timber backstop berm on left (-X) so all 3 bullseyes face +X (toward camera!)
    block(-2.65, 0, .92, .68, 3.85, 1.98, stone, .04)
    block(-2.65, 0, 1.94, .78, 3.96, .16, sand, .02)
    for y in (-1.45, -.48, .48, 1.45):
        block(-2.27, y, .95, .13, .88, 1.8, kit.jitter(wood, .14))
    # Three painted straw archery targets on wooden A-frames facing +X
    for ty in (-1.26, 0.0, 1.26):
        with local(-1.62, ty, .12):
            for s in sides:
                beam((.08, s * .42, 0), (-.18, s * .22, 1.46), .08, oak)
            beam((-.44, 0, 0), (-.18, 0, 1.42), .08, wood)
            for dx, r, c in ((0, .48, thatch), (.05, .37, linen), (.078, .24, navy), (.098, .12, red)):
                rod((dx, 0, 1.02), (dx + .06, 0, 1.02), r, c, 12)
            # Arrows stuck in target
            rod((.1, .05, 1.04), (.56, .08, 1.13), .018, pine, 4)
            rod((.1, -.09, .93), (.52, -.12, 1.01), .018, pine, 4)
    flag_pole(-2.65, 1.65, 1.95, 3.95, ochre, navy)
    # Covered timber shooting pavilion on right (+X)
    with local(1.92, 0):
        for s in sides:
            h_post = 2.95 if s < 0 else 2.52
            for y in (-1.68, 1.68):
                pier(s * .82, y, h_post - .48)
                beam((s * .82, y, h_post - .72), (s * .82, y * .56, h_post - .06), .12, oak)
            block(s * .82, 0, h_post, .18, 3.68, .18, wood)
        for y in (-1.68, 1.68):
            beam((-.82, y, 2.95), (.82, y, 2.52), .15, oak)
        # Properly aligned lean-to slate roof spanning full pavilion (-X high to +X low)
        with local(-.98, 0, 2.98, yaw=pi / 2):
            roof(4.18, 4.12, -.48, .56, color=slate, half=True, rows=4, tile=.72)
        # Shooting counter & arrow quivers on the range-facing side (-X of pavilion)
        block(-.74, 0, .86, .56, 3.15, .12, pine, .018)
        for y in (-1.28, 0, 1.28):
            block(-.74, y, .43, .42, .16, .84, wood)
        for y in (-1.0, .95):
            cone(-.72, y, .92, 1.46, .15, .18, oak, 8)
            for k in range(3):
                rod((-.72 + (k - 1) * .04, y + (k % 2 - .5) * .04, 1.32),
                    (-.72 + (k - 1) * .06, y + (k % 2 - .5) * .06, 1.76), .018, linen, 4)
        navy_banner(.86, -1.72, 1.82, 0, .68)
        lamp(-.82, -1.74, 2.2)
    return 1.0, -2.15


def navy_watchtower():
    """Tall slender square ashlar stone watchtower with corbelled slate lookout roof."""
    # Tapered stone tower shaft (lower broader plinth + main shaft)
    footing(3.45, 3.45, .72, 2)
    ashlar_body(3.15, 3.15, 4.1, .72, 1)
    ashlar_body(2.85, 2.85, 7.35, 4.05, 1)
    entry = door(0, -1.58, .22, paint=navy, trim=sand)
    lamp(.92, -1.62, 2.08)
    for a in (0, pi / 2, pi, 3 * pi / 2):
        with local(yaw=a):
            if a:
                arrow_slit(0, -1.58, 2.35)
            arrow_slit(0, -1.43, 5.95)
    navy_banner(0, -1.48, 4.78, 0, .76, invert=True)
    # Overhanging timber/stone watch deck + chunky parapet + pyramidal slate roof
    battlement(3.05, 3.05, 7.38, .48, .55, .26)
    for s in sides:
        for t in sides:
            block(s * 1.42, t * 1.42, 8.42, .22, .22, 1.62, wood, .02)
            beam((s * 1.32, t * 1.32, 7.65), (s * 1.42, t * 1.42, 9.05), .12, oak)
    block(0, 0, 9.18, 3.18, 3.18, .22, dark, .02)
    spire(0, 0, 9.25, 1.88, 2.05)
    # Hanging signal lantern on front crane arm
    block(0, -1.78, 8.92, .12, .95, .12, oak)
    lamp(0, -1.88, 8.42)
    return entry


def navy_cannon_tower():
    """Round battered stone coastal cannon bastion with embrasures and iron cannons."""
    cone(0, 0, -.42, .45, 2.28, 2.24, stone, 18, .035)
    cone(0, 0, .4, 4.92, 2.12, 1.84, mortar, 20)
    # Staggered curved stone courses
    for j in range(9):
        n = 14
        z = .42 + j * .495
        r = 2.16 - .032 * j
        for i in range(n):
            a = (i + .5 * (j % 2)) * tau / n
            pts = [(rad * cos(t), rad * sin(t), h) for h, rr in ((z, r), (z + .47, r - .03))
                   for rad, t in ((rr - .2, a + .01), (rr, a + .01),
                                  (rr, a + tau / n - .01), (rr - .2, a + tau / n - .01))]
            add(kit.hexa(pts, "BastionCourse", kit.jitter(ashlar if j % 2 else stone, .13)))
    for z, r, c in ((.46, 2.26, sand), (2.82, 2.06, sand), (4.86, 2.08, sand)):
        cone(0, 0, z - .1, z + .1, r, r, c, 18)
    # Flared fighting platform + chunky merlons leaving 3 cannon embrasures
    cone(0, 0, 4.92, 5.18, 1.98, 2.22, stone, 18)
    cone(0, 0, 5.16, 5.32, 2.24, 2.24, sand, 18)
    # 6 curved parapet merlons at 0, ±60, ±120, 180 deg -> open embrasures at ±30, ±90, ±150 deg!
    for i in range(6):
        ang = i * tau / 6
        span = .52 if i in (0, 1, 5) else .66
        with local(0, 0, 5.32, yaw=ang):
            block(0, -1.96, .42, span * 1.4, .44, .82, kit.jitter(stone, .08))
            block(0, -1.96, .86, span * 1.5, .52, .12, sand)
    # Two protruding naval cannons aimed cleanly through the ±30 deg front embrasures
    cannon_unit(-.78, -1.25, 5.32, yaw=-pi / 6, sc=.95)
    cannon_unit(.78, -1.25, 5.32, yaw=pi / 6, sc=.95)
    # Stacked cannonball pyramid + powder barrel on deck
    for bx, by in ((-.15, -.38), (.15, -.38), (0, -.12)):
        ball(bx, by, 5.44, .12, .12, .12, iron)
    ball(0, -.3, 5.62, .12, .12, .12, iron)
    barrel(.98, .72, 5.32, .26, .56)
    # Central stone stairwell hood + short slate cap + flag
    with local(0, .75):
        block(0, 0, 5.95, 1.42, 1.24, 1.28, ashlar, .03)
        roof(1.78, 1.62, 6.55, .86, 1.42, color=slate, tile=.62, rows=3)
    flag_pole(-1.32, .72, 5.32, 8.45, navy, ochre)
    # Door reveal on front (-Y)
    add(harbor.arch_panel((0, -2.02, 1.38), 1.54, 2.52, .46, .48, 0, "Reveal", stone))
    entry = door(0, -2.24, .22, paint=navy, trim=sand)
    lamp(.98, -2.02, 2.08)
    navy_banner(-1.12, -1.86, 3.82, -.55, .72)
    return entry


def navy_siege_tower():
    """Siege-engine yard bastion with stone magazine base and timber catapult deck."""
    # Heavy stone magazine base
    ashlar_body(3.65, 3.65, 3.72, .62, 2)
    entry = door(0, -1.84, .22, double=True, paint=navy, trim=sand)
    for s in sides:
        lamp(s * 1.36, -1.88, 2.05)
        arrow_slit(s * 1.84, 0, 2.15, s * pi / 2)
    arrow_slit(0, 1.84, 2.15, pi)
    # Cantilevered timber artillery deck
    block(0, 0, 3.84, 4.35, 4.35, .24, oak, .025)
    for s in sides:
        for t in sides:
            beam((s * 1.68, t * 1.68, 2.82), (s * 2.12, t * 2.12, 3.78), .18, wood)
            block(s * 2.06, t * 2.06, 4.52, .22, .22, 1.28, wood, .02)
    # Timber parapet hoardings (low in front so catapult reads clearly)
    for s in sides:
        block(s * 2.06, 0, 4.42, .16, 4.18, .92, oak, .018)
    block(0, 2.06, 4.46, 4.18, .16, 1.0, oak, .018)
    block(0, -2.06, 4.24, 4.18, .16, .52, oak, .018)
    navy_banner(-1.25, -2.14, 3.55, 0, .74, invert=True)
    # Mounted timber mangonel / catapult on upper deck facing -Y
    with local(0, .05, 3.96):
        for s in sides:
            block(s * .82, 0, .16, .22, 2.65, .24, wood, .018)
            block(s * .82, -.45, .92, .22, .24, 1.62, wood, .018)
            beam((s * .82, -1.18, .22), (s * .82, -.48, 1.55), .16, oak)
            beam((s * .82, .92, .22), (s * .82, -.42, 1.48), .16, oak)
        block(0, -.45, 1.66, 1.92, .28, .22, oak, .02)
        block(0, .95, .22, 1.88, .24, .22, wood)
        # Torsion rope bundle + throwing arm + stone cup
        rod((-.96, .18, .44), (.96, .18, .44), .16, rope, 8)
        beam((0, .18, .44), (0, 1.28, 2.55), .18, pine)
        # Sling bucket with stone boulder inside
        cone(0, 1.26, 2.42, 2.78, .28, .36, oak, 8)
        ball(0, 1.26, 2.74, .26, .26, .26, stone)
        # Winch drum + crank at rear
        rod((-.96, 1.15, .52), (1.18, 1.15, .52), .11, iron, 8)
        rod((0, 1.15, .52), (0, .82, 1.65), .035, rope, 5)
    # Corner signal mast on -X rear corner so pennant flies inward over deck
    flag_pole(-1.98, 1.98, 4.95, 8.15, navy, ochre)
    for bx, by in ((1.92, -1.35), (2.22, -1.15), (2.15, -1.52)):
        ball(bx, by, .22, .22, .22, .22, stone)
    ball(2.1, -1.34, .46, .21, .21, .21, stone)
    return entry


# --- Pirates (Smugglers' Cove Camp) -----------------------------------

bone, charcoal = map(C, ("EAE0C9", "24272D"))


def skull_banner(x, y, z, yaw=0, sc=1.0):
    """Original stylized skull-and-bones pennant on a driftwood yardarm, offset cleanly in front of mast."""
    with local(x, y, z, yaw):
        rod((-.62 * sc, -.13 * sc, .58 * sc), (.62 * sc, -.13 * sc, .62 * sc), .045 * sc, drift, 6)
        rod((0, 0, .6 * sc), (0, -.14 * sc, .6 * sc), .04 * sc, rope, 6)
        panel([(-.54 * sc, .58 * sc), (.54 * sc, .6 * sc), (.52 * sc, -.56 * sc),
               (.22 * sc, -.38 * sc), (0, -.64 * sc), (-.26 * sc, -.42 * sc), (-.54 * sc, -.6 * sc)],
              -.13 * sc, .055 * sc, charcoal)
        # Crossed bones on both faces
        for side_y in (-.172 * sc, -.088 * sc):
            for ang in (.58, -.58):
                with local(0, side_y, -.06 * sc, roll=ang):
                    block(0, 0, 0, .64 * sc, .035 * sc, .085 * sc, bone)
            # Stylized skull cranium + jaw + dark eyes
            ball(0, side_y, .16 * sc, .21 * sc, .055 * sc, .19 * sc, bone)
            block(0, side_y, -.02 * sc, .22 * sc, .05 * sc, .14 * sc, bone)
            for s in sides:
                block(s * .08 * sc, side_y + (.035 if side_y > -.13 * sc else -.035) * sc, .16 * sc,
                      .065 * sc, .025 * sc, .07 * sc, charcoal)


def pirate_tent():
    """Patched sailcloth smugglers' tent over crooked driftwood poles with barrels and rope."""
    # Timber sleeper base extending -0.44m below grade for sandy/sloped shore
    block(0, 0, -.2, 3.85, 3.65, .48, drift, .025)
    for i in range(6):
        block(0, -1.55 + i * .62, .08, 3.72, .52, .1, kit.jitter(wood if i % 2 else drift, .16),
              yaw=rand(-.02, .02))
    # Main ridge driftwood poles + crossed end-shears
    for y in (-1.75, 1.75):
        rod((-.12, y, -.35), (.08, y, 3.15), .095, drift, 7)
        for s in sides:
            rod((s * 1.65, y, -.32), (s * .06, y, 2.95), .075, kit.jitter(wood, .14), 6)
        add(harbor.ring(2.72, .12, .04, "Lash", rope, 8, 4, 0, y))
    rod((0, -2.02, 2.86), (.06, 2.02, 2.78), .085, drift, 7)
    # Faceted draped sailcloth roof (slightly sagging mid-ridge, faded red + ochre + linen patches)
    n_y = 5
    ys = [-1.88 + i * (3.76 / n_y) for i in range(n_y + 1)]
    for s in sides:
        for i in range(n_y):
            y0, y1 = ys[i], ys[i + 1]
            sag0 = -.14 * (1 - (y0 / 1.88) ** 2)
            sag1 = -.14 * (1 - (y1 / 1.88) ** 2)
            # Upper slope and lower flared skirt
            p_top = [(0, y0, 2.88 + sag0), (0, y1, 2.88 + sag1)]
            p_mid = [(s * 1.24, y0, 1.48 + sag0 * .5), (s * 1.24, y1, 1.48 + sag1 * .5)]
            p_bot = [(s * 2.05, y0, .14), (s * 2.05, y1, .14)]
            c_up = sail_red if (i + (0 if s < 0 else 1)) % 2 == 0 else sail_ochre
            c_lo = sail_ochre if (i % 3 == 0) else (linen if (i == 2 and s > 0) else sail_red)
            for a0, a1, b0, b1, col in ((p_top[0], p_top[1], p_mid[0], p_mid[1], c_up),
                                        (p_mid[0], p_mid[1], p_bot[0], p_bot[1], c_lo)):
                thick = Vector((s * .055, 0, .055))
                pts = [a0, a1, b1, b0,
                       Vector(a0) + thick, Vector(a1) + thick, Vector(b1) + thick, Vector(b0) + thick]
                add(kit.hexa(pts, "Sail", kit.jitter(col, .11)))
        # Guy-ropes + wooden stakes along the sides
        for y in (-1.35, .15, 1.45):
            rod((s * 1.98, y, .26), (s * 2.38, y, .04), .024, rope, 5)
            rod((s * 2.38, y, -.25), (s * 2.38, y, .24), .048, wood, 5)
    # Rear closed canvas flap
    panel([(-1.95, .14), (1.95, .14), (0, 2.84)], 1.86, .08, sail_ochre)
    # Open tied-back front flaps + hanging brass lantern
    for s in sides:
        panel([(0, 2.84), (s * 1.95, .14), (s * 1.38, .14), (s * .55, 1.68)], -1.84, .07,
              sail_red if s < 0 else linen)
    lamp(0, -1.62, 2.28)
    # Front ridge mast pennant
    rod((0, -1.96, 2.86), (.04, -2.02, 3.68), .045, drift, 6)
    with local(.04, -2.02, 3.56):
        panel([(0, 0), (.88, -.08), (.62, -.24), (.9, -.42), (0, -.48)], 0, .04, sail_red)
    # Smuggler's cargo inside & flanking entrance: barrels, crate, coiled rope
    barrel(-1.05, -.45, .12, .31, .68, oak)
    barrel(-.52, .35, .12, .29, .64, wood)
    crate(.85, -.25, .12, .68, .22, pine)
    crate(.62, .55, .12, .56, -.15, oak)
    for k in range(3):
        add(harbor.ring(.18 + k * .1, .34 - k * .02, .055, "Coil", rope, 10, 4, -1.45, -1.85))
    return 0.0, -2.15


def pirate_shack():
    """Smugglers' shack topped with an upturned clinker boat hull, driftwood porch & skull banner."""
    # Stone & timber foundation sill extending -0.45m below ground
    block(0, .2, -.16, 4.95, 3.55, .62, mortar, .035)
    block(0, .2, .18, 5.05, 3.65, .14, drift, .02)
    # Salvaged plank cabin walls (low, horizontal profile so camera stays unobstructed)
    with local(0, .2):
        block(0, 0, 1.24, 4.75, 3.35, 2.02, wood, .03)
        # Exterior irregular horizontal salvage planks
        for s in sides:
            for k in range(6):
                z = .36 + k * .32
                block(0, s * 1.72, z, 4.82, .09, .27,
                      kit.jitter(drift if k % 2 else oak, .16))
            for k in range(6):
                z = .36 + k * .32
                block(s * 2.42, 0, z, .09, 3.42, .27,
                      kit.jitter(oak if k % 2 else drift, .16))
        # Crooked driftwood corner posts
        for s in sides:
            for t in sides:
                rod((s * 2.44, t * 1.72, -.2), (s * 2.38, t * 1.68, 2.32), .13, drift, 7)
        # Crooked timber door + ship's brass porthole window
        entry = door(-.82, -1.72, .22, paint=sail_red, trim=drift)
        lamp(.08, -1.78, 1.98)
        with local(1.18, -1.72, 1.38):
            for y, r, c in ((0, .44, brass), (-.07, .33, glass)):
                rod((0, y, 0), (0, y - .09, 0), r, c, 12)
            block(0, -.17, 0, .06, .04, .64, brass)
            block(0, -.17, 0, .64, .04, .06, brass)
        # Round porthole on +X gable wall too
        with local(2.44, .05, 1.38, pi / 2):
            for y, r, c in ((0, .42, brass), (-.07, .31, glass)):
                rod((0, y, 0), (0, y - .09, 0), r, c, 12)
        # Upturned clinker boat hull roof! Bow at -X (-3.15), flat transom stern at +X (+2.75)
        stations = [
            (-3.18, .12, 2.95), (-2.55, 1.12, 2.52), (-1.65, 1.88, 2.28),
            (-.55, 2.18, 2.18), (.65, 2.14, 2.18), (1.78, 1.86, 2.26), (2.68, 1.48, 2.42)
        ]

        def hull_pt(idx, side, t):
            x, hw, z_gun = stations[idx]
            # t=0 at gunwale edge (lowest), t=1 at upturned keel ridge (highest)
            y = side * hw * (1 - t ** 1.75)
            z = z_gun + (4.05 - z_gun) * (1 - (1 - t) ** 1.65)
            return Vector((x, y, z))

        for i in range(1, len(stations)):
            for s in sides:
                for j in range(5):
                    t0, t1 = j / 5, (j + .96) / 5
                    a0, a1 = hull_pt(i - 1, s, t0), hull_pt(i, s, t0)
                    b1, b0 = hull_pt(i, s, t1), hull_pt(i - 1, s, t1)
                    off = Vector((0, s * .07, .07))
                    col = sail_red if (i == 3 and j in (2, 3) and s < 0) else (
                        sail_ochre if (i == 4 and j == 1 and s < 0) else (
                            drift if j % 2 else oak))
                    add(kit.hexa([a0, a1, b1, b0, a0 + off, a1 + off, b1 + off, b0 + off],
                                 "HullStrake", kit.jitter(col, .15)))
            # Prominent upturned timber keel along the ridge
            beam(hull_pt(i - 1, 1, 1) + Vector((0, 0, .08)),
                 hull_pt(i, 1, 1) + Vector((0, 0, .08)), .2, dark)
        # Flat transom stern board at +X end
        transom_pts = [(-1.48, 2.42), (1.48, 2.42), (.92, 3.45), (0, 4.02), (-.92, 3.45)]
        with local(2.68, 0, 0, pi / 2):
            panel(transom_pts, 0, .14, wood)
        # Driftwood awning porch on front-right + skull banner mast
        for px in (0.35, 2.38):
            rod((px, -2.62, -.2), (px, -2.56, 2.15), .095, drift, 6)
        rod((.28, -2.56, 2.08), (2.46, -2.56, 2.02), .08, wood, 6)
        # Patched sailcloth awning sloping from hull eaves to front porch rail
        for k in range(4):
            x0, x1 = .36 + k * .52, .86 + k * .52
            c_aw = sail_red if k % 2 == 0 else sail_ochre
            pts = [(x0, -1.72, 2.35), (x1, -1.72, 2.35), (x1, -2.65, 1.98), (x0, -2.65, 1.98),
                   (x0, -1.72, 2.42), (x1, -1.72, 2.42), (x1, -2.65, 2.05), (x0, -2.65, 2.05)]
            add(kit.hexa(pts, "Awning", kit.jitter(c_aw, .1)))
        # Stub ship mast on front-left corner flying skull-and-bones banner
        rod((-2.48, -1.92, -.25), (-2.38, -1.86, 4.48), .1, drift, 7)
        skull_banner(-2.39, -1.88, 3.72, -.28, .85)
        # Cargo props under porch
        barrel(1.88, -2.18, .12, .3, .66, oak)
        barrel(1.32, -2.28, .12, .27, .6, wood)
        crate(.68, -2.18, .12, .62, .16, pine)
        for k in range(3):
            add(harbor.ring(.18 + k * .09, .32 - k * .02, .05, "Coil", rope, 10, 4, -1.95, -2.18))
    return entry[0], entry[1] + .2


def pirate_lookout():
    """Slender open-framed rickety driftwood lookout tower with crow's nest and skull banner."""
    # Four corner stone/timber footings extending -0.45m below grade
    for s in sides:
        for t in sides:
            block(s * 1.38, t * 1.38, -.1, .56, .56, .72, stone, .03)
            # Canted driftwood main legs tapering inward toward crow's nest
            rod((s * 1.38, t * 1.38, -.35), (s * .88, t * .88, 5.75), .14, drift, 7)
    # Mid-level platform (z = 2.85) + irregular salvaged planks + diagonal X-bracing
    for i in range(6):
        block(0, -1.05 + i * .42, 2.85, 2.55, .36, .11,
              kit.jitter(drift if i % 2 else oak, .16), yaw=rand(-.025, .025))
    for s in sides:
        # Cross beams at z=2.76 and diagonal X-braces below & above mid-deck
        rod((-1.22, s * 1.22, 2.74), (1.22, s * 1.22, 2.74), .09, wood, 6)
        rod((s * 1.22, -1.22, 2.74), (s * 1.22, 1.22, 2.74), .09, wood, 6)
        beam((-1.32, s * 1.32, .35), (1.16, s * 1.16, 2.68), .1, drift)
        beam((1.32, s * 1.32, .35), (-1.16, s * 1.16, 2.68), .1, wood)
        beam((s * 1.16, -1.16, 2.95), (s * .92, .92, 5.45), .095, drift)
        beam((s * 1.16, 1.16, 2.95), (s * .92, -.92, 5.45), .095, wood)
    # Patched red/ochre windbreak cloth hung on one side of mid-deck
    panel([(-1.12, 3.85), (1.12, 3.92), (1.16, 2.94), (-1.16, 2.94)], 1.18, .06, sail_red)
    panel([(-.45, 3.72), (.55, 3.76), (.52, 3.12), (-.48, 3.1)], 1.14, .06, sail_ochre)
    # Climbing wooden ladder up the front-left (-Y)
    for lx in (-.45, .15):
        rod((lx, -1.48, -.25), (lx, -1.02, 5.82), .055, oak, 6)
    for k in range(13):
        t = k / 12
        ly = -1.46 + t * .44
        lz = .35 + t * 5.2
        rod((-.48, ly, lz), (.18, ly, lz), .038, pine, 5)
    # Upper crow's nest platform (z = 5.65..6.85) — salvaged barrel-stave octagonal basket
    cone(0, 0, 5.56, 5.76, 1.36, 1.44, wood, 10)
    for i in range(12):
        ang = i * tau / 12
        with local(0, 0, 6.26, yaw=ang):
            block(0, -1.36, rand(-.03, .03), .64, .11, 1.06,
                  kit.jitter(drift if i % 2 else oak, .16))
    for hz in (5.92, 6.56):
        add(harbor.ring(hz, 1.45, .045, "Hoop", iron, 14, 4))
    # Cantilevered struts under crow's nest
    for a in (0, pi / 2, pi, 3 * pi / 2):
        with local(yaw=a):
            beam((0, -.92, 4.75), (0, -1.36, 5.64), .11, oak)
    # Topmast + patched sailcloth sun canopy + skull-and-bones banner at masthead!
    rod((.18, .22, 5.68), (.12, .16, 8.75), .095, drift, 8)
    # Small patched sail awning rigged off rear mast over half the crow's nest
    rod((-.85, .62, 7.65), (.98, .62, 7.52), .055, wood, 6)
    pts = [(-.82, .62, 7.62), (.92, .62, 7.5), (.88, -.68, 7.18), (-.82, -.68, 7.26),
           (-.82, .62, 7.69), (.92, .62, 7.57), (.88, -.68, 7.25), (-.82, -.68, 7.33)]
    add(kit.hexa(pts, "NestCanopy", sail_ochre))
    skull_banner(.12, .16, 8.15, -.25, .92)
    # Storytelling props: mid-deck barrel + hanging lantern + base barrels & rope coil
    barrel(.75, .25, 2.9, .27, .6, oak)
    lamp(.98, -1.16, 2.38)
    barrel(.98, -.78, 0, .3, .66, oak)
    crate(-.88, .68, 0, .64, .25, pine)
    for k in range(3):
        add(harbor.ring(.08 + k * .09, .34 - k * .02, .05, "Coil", rope, 10, 4, .88, .75))
    return -.15, -1.65


# --- Farm (Coastal Farmstead) -----------------------------------------

ember, coal, salt_cry = map(C, ("E85424", "272628", "DDE8EC"))


def thatch_roof(length, span, eave, rise, wall=0, rows=5):
    """Cozy thick layered golden-straw thatch roof with staggered bundles & pinned ridge."""
    r = span / 2
    l = length / 2
    peak = eave + rise
    if wall:
        with local(yaw=pi / 2):
            panel([(-r + .24, eave - .1), (r - .24, eave - .1), (0, peak - .08)], 0, wall, cream)
            for s in sides:
                block(0, s * wall / 2, eave - .02, span - .68, .15, .17, wood)
                block(0, s * wall / 2, eave + rise * .44, .15, .16, rise * .88, wood)
    for s in sides:
        angle = -s * atan2(rise, r)
        block(0, s * r / 2, eave + rise / 2, length - .06, hypot(r, rise) + .04, .16, dark, pitch=angle)
        for j in range(rows):
            f0 = (j - .16) / rows
            f1 = (j + 1.05) / rows
            t_thick = .23 - .016 * j
            count = max(5, round(length / .68))
            cuts = [-l - .06] + [-l + (i - .45 * (j % 2)) * length / count + rand(-.04, .04)
                                 for i in range(1, count + j % 2)] + [l + .06]
            for idx, (x0, x1) in enumerate(zip(cuts, cuts[1:])):
                sag = rand(-.02, .02)
                pts = []
                for dz_off in (.05, .05 + t_thick):
                    for f in (f0, f1):
                        y_p = s * r * (1 - f)
                        z_p = eave + rise * f + dz_off + sag + (.055 if f == f0 else 0)
                        for x in (x0, x1):
                            pts.append((x, y_p, z_p))
                hexa_pts = [pts[0], pts[1], pts[3], pts[2], pts[4], pts[5], pts[7], pts[6]]
                col = mix(thatch, thatch_dark, rand(0.0, .42))
                add(kit.hexa(hexa_pts, "Thatch", kit.jitter(col, .08)))
    # Rounded straw bolster ridge + crossed wooden thatch pins
    rod((-l - .08, 0, peak + .22), (l + .08, 0, peak + .22), .22, thatch_dark, 8)
    for i in range(max(3, round(length / 1.1))):
        rx = -l + .48 + i * (length - .96) / max(1, round(length / 1.1) - 1)
        for s in sides:
            beam((rx, s * .24, peak + .1), (rx, -s * .14, peak + .46), .06, wood)


def hay_bale(x, y, z, yaw=0, w=.92, d=.62, h=.56):
    with local(x, y, z + h / 2, yaw):
        block(0, 0, 0, w, d, h, kit.jitter(thatch, .1), .03)
        for sx in (-w * .24, w * .24):
            block(sx, 0, 0, .06, d + .04, h + .04, rope)


def log_stack(x, y, z, yaw=0, length=2.0):
    with local(x, y, z, yaw):
        coords = [(-.42, .2), (0, .2), (.42, .2), (-.21, .56), (.21, .56), (0, .9)]
        for ly, lz in coords:
            rod((-length / 2, ly, lz), (length / 2, ly, lz), .19, kit.jitter(wood, .14), 8)
            for s in sides:
                rod((s * (length / 2 - .02), ly, lz), (s * (length / 2 + .02), ly, lz), .15, pine, 8)


def wagon_wheel(x, y, z, yaw=0, tilt=0.14, r=.58):
    with local(x, y, z, yaw, pitch=tilt):
        add(harbor.ring(0, r, .065, "Rim", oak, 12, 4))
        add(harbor.ring(0, r + .055, .024, "Tire", iron, 12, 4))
        cone(0, 0, -.12, .12, .13, .13, wood, 8)
        for i in range(6):
            ang = i * pi / 3
            rod((0, 0, 0), (r * cos(ang), r * sin(ang), 0), .035, pine, 5)


def farm_cottage_a():
    """Cozy single-storey coastal farmhouse with thick golden thatch roof & flower boxes."""
    with local(-.2, .05):
        house(4.45, 3.75, 2.95, .52, 1)
        thatch_roof(5.25, 4.65, 2.86, 2.35, 4.45, rows=4)
        chimney(-1.55, .58, 5.65, .62)
        entry = door(-1.02, -1.88, .18, paint=terra, trim=wood)
        lamp(-.12, -1.92, 2.02)
        window(.88, -1.88, 1.52, 0, True, flowers=True, paint=ochre, w=.82, h=1.04)
        window(-2.23, .1, 1.54, -pi / 2, True, paint=ochre, w=.82, h=1.02)
        window(2.23, -.15, 1.54, pi / 2, False, w=.82, h=1.02)
        for s in sides:
            window(s * 1.05, 1.88, 1.54, pi, False, w=.82, h=1.02)
        # Side firewood rack + rainwater barrel on +X
        with local(2.55, .35):
            for y in (-.72, .72):
                block(0, y, .65, .42, .11, 1.28, wood)
            block(0, 0, 1.28, .54, 1.62, .12, oak, pitch=.14)
            for k in range(3):
                for j in range(4):
                    rod((-.18, -.58 + j * .38, .14 + k * .24),
                        (.18, -.58 + j * .38, .14 + k * .24), .095, kit.jitter(wood, .14), 6)
        barrel(2.58, -1.15, 0, .31, .68, oak)
        hay_bale(-1.75, -2.28, 0, .14, .82, .56, .52)
    return entry[0] - .2, entry[1] + .05


def farm_cottage_b():
    """Compact two-storey farmhouse with warm terracotta roof (narrow width for tight lot)."""
    house(3.92, 3.88, 5.38, .55, 1)
    belt(3.92, 3.88, 2.86)
    braces(3.92, 3.88, 2.94, 5.26, 2)
    # Front-gabled terracotta roof so ±X eaves stay compact (~4.65m total width!)
    with local(yaw=pi / 2):
        roof(4.65, 4.62, 5.34, 1.92, 3.88, color=terra, tile=.72, rows=5)
    chimney(-1.25, .82, 7.25, .56)
    entry = door(-.72, -1.94, .2, paint=ochre, trim=wood)
    lamp(.16, -1.96, 2.08)
    window(.92, -1.94, 1.52, shutters=False, flowers=True, w=.78, h=1.04)
    for s in sides:
        window(s * .88, -1.94, 4.18, shutters=False, flowers=(s > 0), w=.78, h=1.02)
        window(s * 1.96, .15, 4.18, s * pi / 2, False, w=.78, h=1.02)
        window(s * 1.96, .15, 1.54, s * pi / 2, False, w=.78, h=1.02)
        window(s * .85, 1.94, 4.18, pi, False, w=.78, h=1.02)
    window(0, -1.94, 6.08, shutters=False, w=.64, h=.68)
    # Small timber canopy over front door (sticks forward -Y, not sideways ±X)
    with local(-.72, -1.95, 2.68):
        roof(1.75, 1.15, -.16, .28, color=terra, half=True, rows=2, tile=.65)
    barrel(1.42, -2.28, 0, .28, .62, oak)
    return entry


def farm_stables():
    """Barn-style coastal stables with 3 open horse-stall bays, terracotta roof & hayloft."""
    with local(0, .18):
        # Heavy stone plinth under rear & side walls
        footing(6.05, 4.05, .52, 1)
        # Rear wall + side walls + gable walls (open front -Y for stalls!)
        block(0, 1.88, 1.92, 6.05, .28, 2.92, cream, .03)
        for s in sides:
            block(s * 2.88, 0, 1.92, .28, 4.05, 2.92, cream, .03)
            # Timber framing on side walls
            block(s * 2.92, 0, 3.24, .22, 4.18, .22, dark)
            block(s * 2.92, 0, 1.88, .18, 4.12, .16, wood)
            window(s * 3.02, .35, 1.92, s * pi / 2, False, w=.84, h=.96)
        block(0, 1.96, 3.24, 6.18, .22, .22, dark)
        block(0, -1.96, 3.24, 6.18, .22, .24, wood, .02)
        # Front 4 oak barn posts + knee braces + 3 horse stalls with half-height Dutch doors
        xs = (-2.88, -.96, .96, 2.88)
        for x in xs:
            pier(x, -1.96, 2.74)
            for t in sides:
                if abs(x + t * .6) < 2.95:
                    beam((x, -1.96, 2.52), (x + t * .56, -1.96, 3.22), .13, oak)
        for x in (-.96, .96):
            # Interior timber stall dividers
            block(x, -.12, .95, .14, 3.62, 1.48, oak)
        for bx in (-1.92, 0.0, 1.92):
            # Half-height wooden stall gates (middle one ajar!)
            yaw_g = -.32 if bx == 0 else 0.0
            with local(bx, -1.92, .72, yaw_g):
                block(0, 0, 0, 1.68, .1, 1.06, kit.jitter(pine, .12))
                for z in (-.36, .36):
                    block(0, -.05, z, 1.72, .06, .1, wood)
                beam((-.74, -.05, -.38), (.74, -.05, .38), .08, wood)
            # Bedding straw inside each stall
            block(bx, .25, .14, 1.62, 2.6, .16, thatch)
        # Steep terracotta barn roof with hayloft gable dormer + hoist beam!
        roof(6.85, 5.05, 3.22, 2.38, 6.05, color=terra, tile=.74, rows=6)
        with local(0, -1.35):
            block(0, 0, 4.18, 1.78, 1.65, 1.45, cream, .025)
            with local(yaw=pi / 2):
                roof(2.25, 2.25, 4.88, .92, 1.65, color=terra, tile=.64, rows=3)
            # Open hayloft door with golden hay poking out + hoist beam
            block(0, -.84, 4.12, 1.06, .14, 1.12, dark)
            hay_bale(0, -.86, 3.58, .08, .84, .54, .48)
            for s in sides:
                block(s * .72, -.88, 4.12, .38, .08, 1.12, oak, yaw=-s * .28)
            block(0, -1.12, 5.12, .16, .95, .16, wood)
            rod((0, -1.48, 5.08), (0, -1.48, 4.35), .035, rope, 5)
        lamp(-2.88, -2.02, 2.28)
        lamp(2.88, -2.02, 2.28)
        # Wooden feeding trough + stacked hay bales beside front corners
        block(-1.95, -2.52, .36, 1.42, .52, .48, oak, .02)
        block(-1.95, -2.52, .58, 1.28, .38, .08, thatch)
        hay_bale(2.35, -2.42, 0, .18, .92, .62, .54)
        hay_bale(2.28, -2.45, .54, -.12, .84, .56, .48)
    return 0.0, -2.35


def farm_lumbermill():
    """Coastal farm lumber mill with tool cabin, open saw shed, circular saw & log pile."""
    # Enclosed tool cabin on left (-X)
    with local(-1.92, .15):
        house(2.68, 3.85, 3.15, .5, 1)
        with local(yaw=pi / 2):
            roof(4.65, 3.45, 3.1, 1.58, 3.85, color=terra, tile=.72, rows=5)
        entry = door(-.18, -1.93, .18, paint=oak, trim=wood)
        lamp(.72, -1.96, 2.02)
        window(-1.34, .1, 1.56, -pi / 2, True, paint=terra, w=.8, h=.98)
        window(0, 1.93, 1.56, pi, False, w=.82, h=1.0)
    # Open sawmill shed roof extending +X
    with local(-.15, .15, yaw=pi / 2):
        roof(4.55, 7.15, 2.86, 1.05, color=terra, half=True, rows=6, tile=.78)
    # Timber saw-bay posts + stone deck extending -0.42m
    block(1.38, .15, -.16, 4.15, 4.15, .52, mortar, .03)
    block(1.38, .15, .14, 4.05, 4.05, .12, sand, .02)
    for t in sides:
        pier(3.15, .15 + t * 1.86, 2.52)
        beam((3.15, .15 + t * 1.86, 2.15), (2.25, .15 + t * 1.86, 2.98), .15, oak)
        block(1.35, .15 + t * 1.86, 2.88, 3.75, .18, .18, wood)
    block(3.15, .15, 2.88, .2, 4.15, .2, wood)
    # Heavy oak sawing bench + prominent toothed steel circular saw blade + half-sawn pine log!
    with local(1.28, -.15, .18):
        block(0, 0, .78, 2.95, .86, .16, oak, .02)
        for sx in (-1.22, 0, 1.22):
            block(sx, 0, .38, .18, .76, .76, wood)
        # Saw blade axle & gleaming toothed steel circular saw disk cleanly visible in front of the cut
        rod((.18, -.54, .92), (.18, .54, .92), .075, iron, 8)
        rod((.18, -.06, 1.24), (.18, .06, 1.24), .72, C("C4CDD4"), 16)
        rod((.18, -.09, 1.24), (.18, .09, 1.24), .18, iron, 10)
        for i in range(14):
            ang = i * tau / 14
            block(.18 + .72 * cos(ang), 0, 1.24 + .72 * sin(ang), .1, .07, .1, iron)
        # Pine log resting on saw carriage stopping right at the teeth so saw disk gleams!
        rod((-1.36, .08, 1.06), (.05, .08, 1.06), .2, wood, 8)
        rod((-1.38, .08, 1.06), (-1.34, .08, 1.06), .16, pine, 8)
        rod((.36, -.22, 1.02), (1.38, -.22, 1.02), .14, pine, 6)
        rod((.36, .22, 1.02), (1.38, .22, 1.02), .14, pine, 6)
        # Sawdust mound under saw blade
        ball(.18, 0, .06, .54, .48, .26, thatch)
    # Felled log pile on front-right + neatly stacked cut boards at rear-right
    log_stack(1.92, -1.78, .14, .08, 1.95)
    for k in range(4):
        for j in range(3):
            block(.72 + j * .42, 1.38, .25 + k * .14, .38, 1.55, .12,
                  kit.jitter(pine, .15), yaw=rand(-.02, .02))
    return entry[0] - 1.92, entry[1] + .15


def farm_mine():
    """Mine entrance carved into a faceted coastal rock face with timber adit, rails & ore cart."""
    # Layered coastal quarry rock face behind and above the mine mouth (extends to -0.48m)
    block(0, .75, -.12, 5.6, 3.8, .72, rock_dark, .04)
    boulders = [
        (0, 1.1, 2.25, 2.55, 1.95, 2.35, rock_light, 2),
        (-1.85, .55, 1.45, 1.48, 1.55, 1.75, stone, 2),
        (1.88, .48, 1.55, 1.52, 1.58, 1.82, rock_light, 2),
        (-1.15, 1.45, 3.15, 1.45, 1.25, 1.45, stone, 2),
        (1.12, 1.28, 3.35, 1.58, 1.32, 1.52, rock_light, 2),
        (0, 1.55, 3.85, 1.72, 1.18, 1.25, stone, 2),
        (-2.38, -.35, .58, .88, .95, .86, rock_dark, 1),
        (2.42, -.28, .66, .95, .98, .92, stone, 1),
        (-.62, .85, 3.42, 1.15, 1.05, .95, rock_dark, 1),
        (1.65, 1.62, 2.35, 1.15, 1.08, 1.15, rock_dark, 1),
    ]
    for bx, by, bz, rx, ry, rz, col, sd in boulders:
        add(kit.blob((bx, by, bz), (rx, ry, rz), "Crag", kit.jitter(col, .1), subdiv=sd, noise=.14))
    # Shadowed deep mine tunnel recess facing -Y
    block(0, -.38, 1.15, 1.92, 1.45, 2.28, charcoal)
    # Heavy notched timber mine-portal frames (two bays deep!)
    for py in (-.65, -1.25):
        for s in sides:
            block(s * 1.08, py, 1.18, .28, .28, 2.55, wood, .022)
            beam((s * .98, py, 1.78), (s * .45, py, 2.28), .18, oak)
        block(0, py, 2.38, 2.58, .32, .3, oak, .024)
    # Longitudinal timber lagging boards overhead & along sides
    for x in (-.92, -.46, 0, .46, .92):
        block(x, -.95, 2.56, .34, 1.12, .11, kit.jitter(pine, .15))
    for s in sides:
        for z in (.55, 1.25, 1.92):
            block(s * 1.22, -.95, z, .11, 1.02, .38, kit.jitter(oak, .14))
    lamp(1.12, -1.36, 1.98)
    # Timber sleepers & twin iron mine rails emerging from adit to y = -2.65
    block(0, -1.55, -.2, 2.2, 2.4, .46, mortar)
    for k in range(8):
        ry = -.45 - k * .32
        block(0, ry, .05, 1.38, .14, .09, kit.jitter(wood, .14))
    for s in sides:
        block(s * .48, -1.58, .12, .07, 2.48, .08, iron)
    # Wooden & iron-banded ore cart sitting on the rails loaded with iron ore & sea-salt crystals!
    with local(0, -1.92, .16):
        # 4 iron wheels on rails
        for s in sides:
            for wy in (-.36, .36):
                rod((s * .44, wy, .18), (s * .54, wy, .18), .18, iron, 8)
        block(0, 0, .24, .88, 1.08, .12, wood)
        # Flared hopper tub
        pts = [(-.42, -.54, .3), (.42, -.54, .3), (.42, .54, .3), (-.42, .54, .3),
               (-.56, -.66, .92), (.56, -.66, .92), (.56, .66, .92), (-.56, .66, .92)]
        add(kit.hexa(pts, "CartTub", oak))
        block(0, 0, .92, 1.18, 1.38, .09, iron)
        # Ore & pale salt-crystal heap inside cart
        for ox, oy, oz, r, col in (
            (-.18, -.16, 1.02, .24, rock_dark), (.2, -.12, 1.05, .26, salt_cry),
            (0, .22, 1.04, .28, iron), (-.05, -.05, 1.18, .22, salt_cry),
            (.22, .25, .98, .2, rock_light),
        ):
            ball(ox, oy, oz, r, r * .9, r * .85, col)
    # Quarry props: barrel + pickaxe leaning on portal + scattered boulders
    barrel(-1.68, -1.55, 0, .29, .64, oak)
    rod((-1.28, -1.58, .04), (-1.12, -1.36, 1.18), .035, oak, 5)
    block(-1.12, -1.36, 1.15, .56, .08, .09, iron, yaw=.2)
    ball(1.68, -1.78, .22, .38, .32, .28, stone)
    return 0.0, -2.75


def farm_blacksmith():
    """Coastal blacksmith forge: enclosed stone/whitewash workshop + open forge bay, glowing hearth, chimney & anvil."""
    # Enclosed left workshop (-X)
    with local(-1.72, .1):
        house(2.85, 4.15, 3.18, .55, 1)
        entry = door(-.28, -2.08, .18, paint=wood, trim=stone)
        lamp(.78, -2.12, 2.08)
        window(-1.43, .1, 1.56, -pi / 2, True, paint=terra, w=.82, h=1.02)
        window(0, 2.08, 1.56, pi, False, w=.84, h=1.02)
    # Shared warm terracotta roof covering BOTH the workshop and the open forge bay!
    with local(0, .1):
        roof(6.68, 5.05, 3.14, 2.02, 0, color=terra, tile=.74, rows=5)
        with local(yaw=pi / 2):
            # yaw=+pi/2 maps local +Y -> world -X (enclosed left wall) and local -Y -> world +X (open forge bay!)
            panel([(-2.08, 3.04), (2.08, 3.04), (0, 5.08)], 3.14, .18, cream)
            block(0, 3.14, 3.12, 4.02, .18, .16, wood)
            block(0, 3.14, 4.02, .16, .18, 1.82, wood)
            # Open right timber truss gable over forge bay (+X)
            block(0, -2.96, 3.16, 4.12, .2, .2, wood)
            block(0, -2.96, 4.08, .18, .2, 1.88, oak)
            for s in sides:
                beam((s * 2.0, -2.96, 3.18), (0, -2.96, 5.05), .16, oak)
    # Stone hearth floor under open right forge bay (+X)
    block(1.38, .1, -.16, 3.65, 4.25, .52, mortar, .03)
    block(1.38, .1, .14, 3.55, 4.15, .12, stone, .02)
    # Open bay corner piers + timber eaves beam supporting shared terracotta roof
    for t in sides:
        pier(2.96, .1 + t * 1.98, 2.72)
        beam((2.96, .1 + t * 1.98, 2.38), (2.15, .1 + t * 1.98, 3.14), .14, oak)
    block(2.96, .1, 3.18, .22, 4.25, .22, wood)
    for t in sides:
        block(1.45, .1 + t * 1.98, 3.18, 3.18, .2, .22, wood)
    # Open-arched stone forge hearth + glowing embers + tall chimney rising through roof at rear-right!
    with local(1.62, 1.28):
        block(0, 0, .55, 1.95, 1.38, .92, stone, .035)
        block(0, 0, 1.04, 2.06, 1.48, .12, sand, .02)
        # Rear fireback wall + two front stone hearth cheeks leaving open glowing firebox
        block(0, .44, 1.56, 1.88, .44, .96, ashlar)
        for s in sides:
            block(s * .76, -.36, 1.56, .34, .44, .96, stone)
        # Glowing coal & ember bed clearly visible in open firebox!
        block(0, -.08, 1.14, 1.28, .92, .16, coal)
        for ex, ey, er in ((-.32, -.18, .18), (.08, -.1, .22), (.34, -.22, .16), (-.06, -.28, .18), (.18, .05, .17)):
            ball(ex, ey, 1.25, er, er * .92, er * .7, ember if ex < .2 else brass)
        # Hooded stone chimney stack starting ABOVE open firebox (z = 2.02) and punching through roof
        block(0, .12, 2.48, 1.86, 1.28, .96, stone, .035)
        block(0, .18, 3.35, 1.36, 1.06, .95, ashlar, .03)
        chimney(0, .24, 6.28, .92)
        # Leather bellows beside hearth
        with local(-1.05, -.28, 1.12, yaw=.35):
            panel([(-.32, 0), (.32, 0), (0, .62)], 0, .18, oak)
            rod((0, -.02, -.07), (.45, .12, 0), .06, iron, 6)
    # Classic horn anvil on heavy oak chopping stump front-center in open bay!
    with local(1.45, -.78, .18):
        cone(0, 0, 0, .68, .38, .35, wood, 10)
        cone(0, 0, .66, .7, .33, .33, pine, 10)
        # Iron anvil base, waist, face, and conical horn
        block(0, 0, .78, .54, .34, .14, iron)
        block(0, 0, .92, .34, .24, .18, iron)
        block(-.04, 0, 1.08, .66, .32, .16, C("454D59"), .018)
        with local(.32, 0, 1.09, roll=-pi / 2):
            cone(0, 0, -.02, .34, .14, .03, C("454D59"), 8)
    # Wooden quenching water tub + weapon rack + coal pile
    cone(2.45, -.95, .18, .78, .38, .42, oak, 10)
    cone(2.45, -.95, .7, .74, .36, .36, teal, 10)
    add(harbor.ring(.58, .41, .03, "TubHoop", iron, 10, 4, 2.45, -.95))
    # Glowing coal heap on front-right corner
    for cx, cy, cr in ((2.58, .12, .22), (2.38, .32, .2), (2.68, .36, .18)):
        ball(cx, cy, .26, cr, cr, cr * .8, coal)
    return entry[0] - 1.72, entry[1] + .1


def farm_workshop():
    """Coastal farm wainwright & craft workshop with golden thatch roof, porch bench & wagon wheels."""
    with local(-.55, .1):
        house(4.35, 3.85, 3.12, .52, 1)
        thatch_roof(5.15, 4.78, 3.04, 2.28, 4.35, rows=4)
        chimney(-1.55, .62, 5.75, .58)
        entry = door(-.88, -1.93, .18, double=False, paint=ochre, trim=wood)
        lamp(.05, -1.96, 2.08)
        window(1.02, -1.93, 1.56, 0, True, paint=terra, w=.86, h=1.04)
        window(-2.18, .15, 1.56, -pi / 2, True, paint=terra, w=.82, h=1.02)
        for s in sides:
            window(s * 1.02, 1.93, 1.56, pi, False, w=.82, h=1.02)
    # Covered side craft-porch lean-to on +X with workbench, barrels & leaning wagon wheel!
    with local(2.38, .1):
        block(0, 0, -.16, 1.75, 3.65, .48, mortar, .03)
        block(0, 0, .1, 1.68, 3.55, .1, sand)
        for y in (-1.58, 1.58):
            pier(.72, y, 2.05)
            beam((.72, y, 1.78), (-.25, y, 2.65), .12, oak)
        block(.72, 0, 2.42, .16, 3.45, .16, wood)
        with local(-.55, 0, 2.86, yaw=pi / 2):
            roof(3.95, 3.05, -.46, .52, color=terra, half=True, rows=3, tile=.72)
        # Carpenter's workbench + sawhorse + crates/barrels
        block(-.05, .35, .86, .78, 2.15, .12, pine, .018)
        for y in (-.52, 1.22):
            block(-.05, y, .44, .64, .14, .82, wood)
        crate(.18, -1.18, .12, .62, .2, pine)
        barrel(-.35, -1.35, .12, .28, .62, oak)
        # Leaning wooden wagon wheel propped upright against front post!
        wagon_wheel(.86, -.52, .68, yaw=pi / 2 + .18, tilt=pi / 2 - .18, r=.56)
    # Flour sacks leaning beside front-left step
    for sx, sy, sr in ((-2.28, -2.02, .28), (-1.82, -2.12, .25)):
        ball(sx, sy, .34, sr, sr * .85, .38, linen)
    return entry[0] - .55, entry[1] + .1


b02_builders = [
    navy_keep, navy_barracks, navy_archery, navy_watchtower, navy_cannon_tower, navy_siege_tower,
    pirate_tent, pirate_shack, pirate_lookout,
    farm_cottage_a, farm_cottage_b, farm_stables, farm_lumbermill, farm_mine, farm_blacksmith, farm_workshop,
]


def b02_gallery(data):
    """Contact sheet of all 16 Batch b02 buildings (Navy, Pirates, Farm) with 1.7 m red scale box."""
    kit.reset()
    right = Vector((14, 8, 0)).normalized()
    back = Vector((-8, 14, 0)).normalized()
    rows = [
        [("navy_keep", -25), ("navy_barracks", -14), ("navy_watchtower", -4),
         ("navy_cannon_tower", 6), ("navy_siege_tower", 16), ("navy_archery", 26)],
        [("pirate_tent", -22), ("pirate_shack", -11), ("pirate_lookout", 0),
         ("farm_cottage_a", 11), ("farm_cottage_b", 22)],
        [("farm_stables", -23), ("farm_lumbermill", -11), ("farm_mine", 1),
         ("farm_blacksmith", 13), ("farm_workshop", 25)],
    ]
    for row, items in enumerate(rows):
        for name, col in items:
            pos = right * col + back * (20 - 20 * row)
            load_glb(name, pos)
            door_x, door_z = data[name + ".glb"]["door"]
            kit.box(pos + Vector((door_x - .12, -door_z - 1.05, .85)), (.5, .38, 1.7), "1.7 m", red)
    preview("contact_sheet", 9, True)
builders = [fisher_house_a, fisher_house_b, harbor_tavern, harbor_townhall, harbor_market, harbor_workshop, harbor_chapel, shipyard_shed, harbor_watermill, coastal_windmill, coastal_windmill_sails] + b02_builders


def preview(name, h, sheet=False):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light = 'STUDIO'
    sh.studio_light = 'paint.sl'
    sh.show_object_outline = False
    sh.shadow_intensity = .27
    sc.view_settings.exposure = .43
    sh.color_type = 'VERTEX'
    sh.show_shadows = sh.show_cavity = True
    sh.cavity_type = 'BOTH'
    sh.show_specular_highlight = False
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = 920
    sc.render.resolution_percentage = 100
    sc.display.render_aa = '16'
    eye = Vector((8,-14,11))
    bpy.ops.object.camera_add(location=Vector((0,0,h/2))+eye)
    cam = sc.camera = bpy.context.object
    cam.rotation_euler = (-eye).to_track_quat('-Z','Y').to_euler()
    cam.data.type = 'ORTHO'
    bpy.context.view_layer.update()
    coords = [cam.matrix_world.inverted() @ o.matrix_world @ v.co
              for o in sc.objects if o.type=='MESH' for v in o.data.vertices if v.co.z+o.location.z>=-.1]
    bounds = [(min(p[k] for p in coords),max(p[k] for p in coords)) for k in range(2)]
    cam.data.ortho_scale = max(b-a for a,b in bounds)*1.16
    cam.location += cam.rotation_euler.to_matrix() @ Vector([sum(pair)/2 for pair in bounds]+[0])
    if sheet:
        w, h = [b-a for a,b in bounds]
        cam.data.ortho_scale = w+3
        sc.render.resolution_x = 3600
        sc.render.resolution_y = round(3600*(h+3)/(w+3))
    kit.box((0,0,-.06),(150,150,.115),"Quay",C("AFB8B6"))
    sc.render.filepath = str(audit/(name+".png"))
    bpy.ops.render.render(write_still=True)


def build(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed(name)
    entry = fn()
    # Centre the complete envelope including stairs, signs and overhangs.
    graph = bpy.context.evaluated_depsgraph_get()
    corners = [tuple(v) for o in parts for v in o.evaluated_get(graph).bound_box]
    axes = [[p[k] for p in corners] for k in (0,1)]
    rotor = fn == coastal_windmill_sails
    dx,dy = (0,0) if rotor else [-(max(a)+min(a))/2 for a in axes]
    for o in parts:
        o.data.transform(Matrix.Translation((dx,dy,0)))
    if entry:
        entry = entry[0]+dx,entry[1]+dy
    # A single glTF material explicitly bound to Col, also for importers
    # that don't automatically enable vertex colours on an unassigned mesh.
    mat = bpy.data.materials.new("Harbour")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    col = nodes.new('ShaderNodeVertexColor')
    col.layer_name = "Col"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .88
    mat.node_tree.links.new(col.outputs["Color"],shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    kit.finish(parts, (out/(name+".glb")).as_posix(), ao_strength=.54,
               ground_z=-HUB[2] if rotor else 0,
               weather=(lambda p,n,c: weather(p+Vector(HUB),n,c)) if rotor else weather)
    me = bpy.context.active_object.data
    height = max(v.co.z for v in me.vertices)
    dims = [round(max(v.co[k] for v in me.vertices)-min(v.co[k] for v in me.vertices),3) for k in (0,1)]
    if rotor:
        height -= min(v.co.z for v in me.vertices)
        bpy.context.active_object.location.z = height/2+.15
    info = dict(footprint=dims, height=round(height,3), door=[round(entry[0],3),round(-entry[1],3)] if entry else None,
                tris=sum(len(p.vertices)-2 for p in me.polygons))
    if fn == coastal_windmill:
        info["hub"] = [round(HUB[0]+dx,4),HUB[2],round(-HUB[1]-dy,4)]
    print(name,info,flush=True)
    preview(name,height)
    return info


def load_glb(name, pos=(0,0,0)):
    bpy.ops.import_scene.gltf(filepath=str(out/(name+".glb")))
    o, = [o for o in bpy.context.selected_objects if o.type=='MESH']
    o.location = pos
    return o


def gallery(data):
    kit.reset()
    x,h,z = data["coastal_windmill.glb"]["hub"]
    hub = Vector((x,-z,h))
    tower = load_glb("coastal_windmill")
    sails = load_glb("coastal_windmill_sails",hub)
    # The complete swept disk stays in the lot. Outside the axle the rotor
    # must clear the nearest fixed surface, including the lip of the slate cap.
    radius = max(hypot(v.co.x,v.co.z) for v in sails.data.vertices)
    rear = max(v.co.y for v in sails.data.vertices)+hub.y
    front = min(v.co.y for v in sails.data.vertices)+hub.y
    nearest = min(v.co.y for v in tower.data.vertices
                  if .44 < hypot(v.co.x-hub.x,v.co.z-hub.z) < radius+.2)
    assert radius+abs(x)<3 and front>=-3 and rear<nearest
    print("Sail radius %.3f, rear clearance %.3f" % (radius,nearest-rear))
    preview("coastal_windmill_assembled",10.55)
    kit.reset()
    right = Vector((14,8,0)).normalized()
    back = Vector((-8,14,0)).normalized()
    rows = [
        [("fisher_house_b",-24),("harbor_tavern",-13),("harbor_townhall",0),
         ("harbor_chapel",12),("coastal_windmill",23)],
        [("fisher_house_a",-24),("harbor_market",-13),("shipyard_shed",0),
         ("harbor_workshop",13),("harbor_watermill",25)]
    ]
    for row,items in enumerate(rows):
        for name,col in items:
            pos = right*col + back*(11-22*row)
            load_glb(name,pos)
            if name=="coastal_windmill":
                load_glb(name+"_sails",pos+hub)
            door_x,door_z = data[name+".glb"]["door"]
            kit.box(pos+Vector((door_x-.12,-door_z-1.14,.85)),(.5,.38,1.7),"1.7 m",red)
    preview("contact_sheet",9,True)

    # Optional scale comparison only. These assets never enter a building export.
    lineup = [("../../river/stone_bridge",-16),("harbor_townhall",-5),
              ("../../harbor/lighthouse",6),("fisher_house_a",15)]
    if all((out/(name+".glb")).is_file() for name,_ in lineup):
        kit.reset()
        for name,col in lineup:
            load_glb(name,right*col)
        preview("style_comparison",12,True)


def verify(name, info):
    limits = dict(harbor_townhall=(9,7),harbor_market=(8,6),harbor_tavern=(9,7),
                  fisher_house_a=(7,6),fisher_house_b=(6,6),harbor_chapel=(7,10),
                  harbor_workshop=(8,6),shipyard_shed=(11,7),harbor_watermill=(8,7),
                  coastal_windmill=(6,6),coastal_windmill_sails=(6,6),
                  navy_keep=(9.2,8.0),navy_barracks=(7.6,6.0),navy_archery=(7.2,5.2),
                  navy_watchtower=(5.0,5.0),navy_cannon_tower=(5.2,5.4),navy_siege_tower=(5.2,5.2),
                  pirate_tent=(5.4,5.0),pirate_shack=(6.8,5.4),pirate_lookout=(4.6,4.6),
                  farm_cottage_a=(6.2,5.2),farm_cottage_b=(5.0,5.2),farm_stables=(7.4,5.8),
                  farm_lumbermill=(7.6,6.0),farm_mine=(7.2,6.4),farm_blacksmith=(7.4,5.8),
                  farm_workshop=(7.3,5.6))
    budget = 9000 if name in ("harbor_townhall","harbor_chapel","shipyard_shed","navy_keep") else 6000
    raw = (out/(name+".glb")).read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["nodes"]) == 1
    assert not doc.get("images") and not doc.get("textures")
    prim, = doc["meshes"][0]["primitives"]
    assert prim["material"] == 0 and set(prim["attributes"]) == {"POSITION","NORMAL","COLOR_0"}
    assert doc["accessors"][prim["indices"]]["count"] == 3*info["tris"] <= 3*budget, f"{name}: tris {info['tris']} > {budget}"
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    lo, hi = pos["min"], pos["max"]
    for i, limit, dimension in zip((0,2),limits[name],info["footprint"]):
        assert max(abs(lo[i]),abs(hi[i])) <= limit/2 and abs(hi[i]-lo[i]-dimension)<.001, f"{name} dim {dimension} limit {limit}"
    if info["door"]:
        assert lo[1] <= -.39 and abs(hi[1]-info["height"])<.001, f"{name} lo[1]={lo[1]}"
        assert max(abs(lo[i]+hi[i]) for i in (0,2))<.001, name
    else:
        assert abs(hi[1]-lo[1]-info["height"])<.001
    print("Verified", name, flush=True)


if __name__ == "__main__":
    out.mkdir(parents=True,exist_ok=True)
    audit.mkdir(parents=True,exist_ok=True)
    names = [Path(s).stem for s in sys.argv[sys.argv.index("--")+2:]]
    want_b02_sheet = "b02_sheet" in names
    names = [n for n in names if n != "b02_sheet"]
    unknown = set(names)-{fn.__name__ for fn in builders}
    if unknown:
        raise ValueError("Unknown building names: "+str(unknown))
    manifest = out/"manifest.json"
    data = json.loads(manifest.read_text()) if (names or want_b02_sheet) and manifest.exists() else {}
    for fn in builders:
        if (not names and not want_b02_sheet) or fn.__name__ in names:
            data[fn.__name__+".glb"] = build(fn)
            verify(fn.__name__,data[fn.__name__+".glb"])
            manifest.write_text(json.dumps(data, indent=2, sort_keys=True)+"\n")
    if want_b02_sheet and all((out/(fn.__name__+".glb")).exists() and fn.__name__+".glb" in data for fn in b02_builders):
        b02_gallery(data)
    if not names and not want_b02_sheet and all((out/(fn.__name__+".glb")).exists() and fn.__name__+".glb" in data for fn in builders[:11]):
        gallery(data)

