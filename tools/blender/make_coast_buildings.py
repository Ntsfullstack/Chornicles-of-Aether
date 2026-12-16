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


builders = [fisher_house_a, fisher_house_b, harbor_tavern, harbor_townhall, harbor_market, harbor_workshop, harbor_chapel, shipyard_shed, harbor_watermill, coastal_windmill, coastal_windmill_sails]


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
                  coastal_windmill=(6,6),coastal_windmill_sails=(6,6))
    budget = 9000 if name in ("harbor_townhall","harbor_chapel","shipyard_shed") else 6000
    raw = (out/(name+".glb")).read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["nodes"]) == 1
    assert not doc.get("images") and not doc.get("textures")
    prim, = doc["meshes"][0]["primitives"]
    assert prim["material"] == 0 and set(prim["attributes"]) == {"POSITION","NORMAL","COLOR_0"}
    assert doc["accessors"][prim["indices"]]["count"] == 3*info["tris"] <= 3*budget
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    lo, hi = pos["min"], pos["max"]
    for i, limit, dimension in zip((0,2),limits[name],info["footprint"]):
        assert max(abs(lo[i]),abs(hi[i])) <= limit/2 and abs(hi[i]-lo[i]-dimension)<.001, name
    if info["door"]:
        assert lo[1] <= -.39 and abs(hi[1]-info["height"])<.001
        assert max(abs(lo[i]+hi[i]) for i in (0,2))<.001, name
    else:
        assert abs(hi[1]-lo[1]-info["height"])<.001
    print("Verified", name, flush=True)


if __name__ == "__main__":
    out.mkdir(parents=True,exist_ok=True)
    audit.mkdir(parents=True,exist_ok=True)
    names = [Path(s).stem for s in sys.argv[sys.argv.index("--")+2:]]
    unknown = set(names)-{fn.__name__ for fn in builders}
    if unknown:
        raise ValueError("Unknown building names: "+str(unknown))
    manifest = out/"manifest.json"
    data = json.loads(manifest.read_text()) if names and manifest.exists() else {}
    for fn in builders:
        if not names or fn.__name__ in names:
            data[fn.__name__+".glb"] = build(fn)
            verify(fn.__name__,data[fn.__name__+".glb"])
            manifest.write_text(json.dumps(data, indent=2, sort_keys=True)+"\n")
    if all((out/(fn.__name__+".glb")).exists() and fn.__name__+".glb" in data for fn in builders):
        gallery(data)

