"""Models Colombo landmarks from their real proportions. Front faces +Z."""
import math, os, numpy as np
from meshlib import Mesh, write_glb
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "landmarks"); os.makedirs(OUT, exist_ok=True)
sin, cos, pi = math.sin, math.cos, math.pi
LM = {}
from holy import HOLY   # temples, mosques, churches and kovils
def flag(m, x, z, h=11, mat="flag_gold"):
    m.cyl("stone", x, 0, z, .5, .5, 12); m.cyl("chrome", x, .5, z, .09, h, 8, .06); m.dome("gold", x, h+.5, z, .13, n=8, m=4)
    for i in range(10):   # one real flag picture across a waving sheet, 2.4 by 1.2 metres
        f = lambda k: (x+.07+k*.24, .13*sin(k*.75)*min(1, k/3)); a, b = f(i), f(i+1); u0, u1 = i/10, (i+1)/10; t = h+.34
        m.quad("flag_lk", (a[0],t-1.2,z+a[1]),(b[0],t-1.2,z+b[1]),(b[0],t,z+b[1]),(a[0],t,z+a[1]), uv=[(u0,1),(u1,1),(u1,0),(u0,0)]); m.quad("flag_lk", (b[0],t-1.2,z+b[1]),(a[0],t-1.2,z+a[1]),(a[0],t,z+a[1]),(b[0],t,z+b[1]), uv=[(u1,1),(u0,1),(u0,0),(u1,0)])
def bed(m, x, z, w, d):   # clipped hedge around flowers
    m.box("stone", x, 0, z, w+.5, .28, d+.5); m.box("hedge", x, .2, z, w, .55, d)
    for i in range(int(w/.8)):
        for j in range(max(1, int(d/.8))): m.dome(("flower_pink","flower_yellow","flower_red")[(i*7+j*3) % 3], x-w/2+.4+i*.8+.12*sin(i*5+j), .66, z-d/2+.4+j*.8, .26, .22, 7, 3)
def pointed(m, mat, x, y, z, w, h, d=.12):   # pointed arch panel facing +z
    a = w/2; pts = [(-a,0),(a,0),(a,h*.62)] + [(a*(1-t)**.62, h*(.62+.38*t)) for t in np.linspace(.15, 1, 7)] + [(-a*(1-t)**.62, h*(.62+.38*t)) for t in np.linspace(.85, .15, 6)] + [(-a,h*.62)]
    for i in range(1, len(pts)-1): m.tri(mat, *[(x+q[0], y+q[1], z+d) for q in (pts[0], pts[i], pts[i+1])])
def lm(f): LM[f.__name__] = f; return f

@lm
def lotus_tower(m):
    m.lathe("stone", [(47,0),(47,.5),(44,.5),(44,1),(0,1)], 64)
    # podium: ring of lotus petals around a glass drum
    m.lathe("glass", [(31,1),(33,9),(32,16),(27,21)], 64); m.lathe("white", [(33.4,8.6),(34.2,9),(33.4,9.4)], 64); m.lathe("white", [(32.6,15.6),(33.4,16),(32.4,16.4)], 64); m.lathe("white", [(27.5,20.6),(28.3,21.2),(0,23.5)], 64)
    def petal(mat, r0, y0, h, w, lean, curl, ang, n=10):
        for sd in (0, 1):
            for i in range(n):
                for j in range(-4, 4):
                    def p(i, j):
                        t = i/n; ww = w * sin(pi*min(1, .22+.78*t))**.75 if t < 1 else 0; k = j/4
                        r = r0 + lean*sin(t*pi*.62) - curl*t**2.6; a = ang + k*ww/max(r, 1); rr = r + (.10*w)*(1-k*k) - sd*.35
                        return (sin(a)*rr, y0 + h*t - abs(k)**2*h*.02, cos(a)*rr)
                    q = [p(i,j), p(i,j+1), p(i+1,j+1), p(i+1,j)]
                    if sd: q = q[::-1]
                    m.quad(mat, *q)
    for k in range(12): petal("lotus_green", 34, .8, 14, 8, 6, 1.5, 2*pi*k/12)
    for k in range(12): petal("lotus_pale", 30, 5, 20, 7.6, 5.5, 6, 2*pi*(k+.5)/12)
    # stem with vertical ribs
    lob = lambda a, t: 1 + .11*(1-t*.5)*cos(a*8)**3
    ys = np.linspace(20, 212, 34); m.lathe("tower_green", [(7.2 + 8.6*(1-(y-20)/192)**2.6, y) for y in ys], 64, lob)
    for k in range(8):
        a = 2*pi*k/8
        for y in range(34, 206, 6): r = 7.35 + 8.6*(1-(y-20)/192)**2.6; m.box("light", sin(a)*r*1.105, y, cos(a)*r*1.105, .35, 1.6, .35)
    # bud
    m.lathe("glass", [(7,206),(12,211),(15,217),(16,224),(16,232),(14.5,240),(11,247),(8,252)], 64)
    for y, r in ((217,15.4),(224,16.4),(232,16.4),(240,14.9)): m.lathe("light", [(r,y-.25),(r+.3,y),(r,y+.25)], 64)
    for k in range(8): petal("lotus_green", 7.6, 200, 22, 7.5, 13.5, -1.2, 2*pi*k/8)
    for k in range(8): petal("lotus_pink", 13, 209, 40, 9.2, 10.5, 13, 2*pi*(k+.5)/8)
    for k in range(8): petal("lotus_pink2", 14, 213, 44, 7.4, 6.8, 14, 2*pi*k/8)
    m.lathe("white", [(8,250),(8.5,254),(5.5,257),(4.2,262),(3.4,268),(3.4,276)], 32)
    y = 276; r = 2.3
    for h, r2, mt in ((26,2.3,"white"),(18,1.7,"red"),(14,1.2,"white"),(10,.8,"red"),(7.5,.35,"white")):
        m.cyl(mt, 0, y, 0, r2, h, 12); m.lathe("metal", [(r2+.5,y),(r2+.5,y+.4),(r2,y+.4)], 12); y += h
    m.dome("beacon", 0, y, 0, .6, n=8, m=4)

@lm
def town_hall(m):
    m.box("stone", 0, 0, 0, 112, 1.2, 40); m.stairs("stone", 0, 0, 25, 30, 3.4, 10, 12)
    for sx in (-1, 1):
        m.box("f_colonial", sx*33, 1.2, 0, 34, 14, 26, top="roof"); m.box("white", sx*33, 15.2, 0, 35.5, 1, 27.5, top="roof"); m.box("white", sx*33, 16.2, 0, 34.5, 1.1, 26.5, top="roof")
        m.box("f_colonial", sx*51, 1.2, 0, 10, 15.4, 32, top="roof"); m.box("white", sx*51, 16.6, 0, 11.5, 1.1, 33.5, top="roof")
        for i in range(8): m.columns("white", [(sx*(18.6+i*4), 14.2)], 3.2, 11.6, .55)
    m.box("f_colonial", 0, 1.2, 0, 32, 17, 32, top="roof"); m.box("white", 0, 18.2, 0, 34, 1.2, 36, top="roof")
    m.box("white", 0, 1.2, 18, 32, 2.2, 6); m.columns("white", [(x, 19.5) for x in (-13.5,-8.1,-2.7,2.7,8.1,13.5)], 3.4, 14.6, .95, 20)
    with m.push(0, 19.4, 9.5, 90): m.gable("white", 0, 0, 0, 22, 32, 6.5)
    m.lathe("white", [(12.5,19),(12.5,24),(11.6,24.4),(11.6,25)], 48); m.cyl("f_colonial", 0, 25, 0, 9.2, 9.2, 48)
    m.columns("white", [(sin(a)*10.8, cos(a)*10.8) for a in np.linspace(0, 2*pi, 21)[:-1]], 25, 8.8, .42, 10); m.lathe("white", [(11.6,33.8),(12,34.4),(12,35),(10.6,35.4),(10.4,37)], 48)
    m.dome("dome_white", 0, 37, 0, 10.2, 11.5, 48, 14); m.columns("white", [(sin(a)*1.7, cos(a)*1.7) for a in np.linspace(0, 2*pi, 9)[:-1]], 48.2, 2.6, .18, 8); m.dome("dome_white", 0, 50.8, 0, 2.1, 1.7, 20); m.cyl("gold", 0, 52.4, 0, .12, 2.2, 8)

@lm
def independence_hall(m):
    # open assembly hall in the Kandyan manner: carved pillars, two tier roof, lions and the statue of the first Prime Minister
    m.box("pave_light", 0, 0, 6, 62, .16, 96)
    for i, (w, d) in enumerate(((36,64),(33,61),(30,58))): m.box("stone", 0, .16+i*.55, 0, w, .55, d)
    m.stairs("stone", 0, .16, 33.2, 12, 1.65, 6, 6); m.stairs("stone", 0, .16, -33.2, 12, 1.65, 6, 6) if 0 else None
    def pillar(x, z):
        m.box("sandstone", x, 1.8, z, 1.25, .9, 1.25); m.lathe("sandstone", [(.6,2.7),(.66,2.85),(.5,3.0),(.46,4.1),(.58,4.25),(.58,4.55),(.46,4.7),(.44,5.9),(.56,6.05),(.56,6.3),(.44,6.45),(.5,6.9),(.72,7.1)], 8, cx=x, cz=z)
        for q in range(4): m.box("sandstone", x, 7.1+q*.32, z, .9+q*.42, .32, .9+q*.12)
    for x in (-13.2,-8.4,8.4,13.2):
        for z in np.linspace(-26, 26, 14): pillar(x, z)
    for x in (-4, 4): pillar(x, 26); pillar(x, -26)
    m.box("sandstone", 0, 8.4, 0, 30.4, .8, 57); m.box("wood", 0, 8.25, 0, 28, .15, 55, bottom=True)
    # lower roof: a skirt with a gentle pitch, upper roof: steep with gablets
    def skirt(y0, w0, d0, y1, w1, d1, mat="roof_tile"):
        a = [(-w0/2,y0,d0/2),(w0/2,y0,d0/2),(w0/2,y0,-d0/2),(-w0/2,y0,-d0/2)]; b = [(-w1/2,y1,d1/2),(w1/2,y1,d1/2),(w1/2,y1,-d1/2),(-w1/2,y1,-d1/2)]
        for i in range(4): j = (i+1) % 4; m.quad(mat, a[i], a[j], b[j], b[i], [(0,0),(math.dist(a[i],a[j]),0),(math.dist(a[i],a[j])*.8,math.dist(a[i],b[i])),(math.dist(a[i],a[j])*.2,math.dist(a[i],b[i]))])
    m.box("wood", 0, 9.05, 0, 33.6, .28, 60.2, bottom=True); skirt(9.3, 34.4, 61, 12.2, 19, 45.6); m.box("cream", 0, 12, 0, 18, 2.5, 44.6)
    for z in np.linspace(-20, 20, 15): [m.box("wood", sx*9.02, 12.5, z, .1, 1.5, 1.5) for sx in (-1, 1)]
    m.box("wood", 0, 14.4, 0, 21, .25, 47.6, bottom=True); skirt(14.6, 21.8, 48.4, 17.6, 9.6, 38)
    a, z0, y0, y1 = 4.8, 19, 17.6, 21.6
    for sx in (-1, 1): q = [(sx*a,y0,sx*z0),(sx*a,y0,-sx*z0),(0,y1,-sx*z0),(0,y1,sx*z0)]; m.quad("roof_tile", *q, uv=[(0,0),(38,0),(38,6.2),(0,6.2)])
    for sz in (-1, 1):
        m.tri("wood", (-sz*a,y0,sz*(z0-.4)),(sz*a,y0,sz*(z0-.4)),(0,y1-.2,sz*(z0-.4))); m.lathe("gold", [(.32,21.5),(.42,21.9),(.2,22.2),(.26,22.5),(.05,23.2),(0,23.6)], 10, cz=sz*(z0-.3))
    def lion(k=1):
        m.box("sandstone", 0, 0, 0, 1.7, 1.1, 2.9); m.lathe("sandstone", [(.62,1.1),(.66,1.6),(.52,2.2),(.4,2.6)], 12, lambda a, t: 1+.12*cos(a), cz=-.35); m.dome("sandstone", 0, 2.35, .25, .6, .95, 14, 6); m.lathe("sandstone", [(.66,2.35),(.74,2.7),(.6,3.1)], 14, lambda a, t: 1+.08*sin(a*9), cz=.12); m.box("sandstone", 0, 2.55, .78, .42, .36, .34)
        for sx in (-1, 1): m.cyl("sandstone", sx*.33, 1.1, .75, .18, 1.35, 8); m.box("sandstone", sx*.33, 1.1, 1.0, .36, .2, .5); m.dome("sandstone", sx*.42, 1.1, -.5, .42, .75, 10, 5); m.cyl("sandstone", sx*.36, 3.1, .2, .12, .2, 6)
    for sx in (-1, 1):
        for z in np.linspace(-27, 27, 7):
            with m.push(sx*20.6, .16, z, sx*90): lion()
        with m.push(sx*7.6, .16, 37): lion()
        m.box("stone", sx*26.5, .1, 0, 6.4, .5, 60); m.box("water", sx*26.5, .5, 0, 5.4, .12, 59)
        for z in np.linspace(33, 50, 4): flag(m, sx*13, z, 10)
        bed(m, sx*7.5, 47, 5, 5)
    # statue on its plinth, looking down the avenue
    m.lathe("stone", [(3.4,.16),(3.4,.6),(2.7,.6),(2.7,1.0)], 8, cz=48); m.box("sandstone", 0, 1, 48, 2.3, 3.2, 2.3); m.box("stone", 0, 4.2, 48, 2.7, .3, 2.7)
    with m.push(0, 4.5, 48, sc=1.55):
        for sx in (-1, 1): m.cyl("bronze", sx*.13, 0, .02, .12, .95, 10, .15); m.box("bronze", sx*.13, 0, .08, .16, .1, .34); m.cyl("bronze", sx*.31, .92, 0, .075, .62, 8, .09)
        m.lathe("bronze", [(.25,.85),(.3,1.1),(.27,1.35),(.31,1.55),(.12,1.66),(.09,1.74)], 14); m.dome("bronze", 0, 1.78, 0, .13, .17, 12, 6); m.lathe("bronze", [(.09,1.7),(.13,1.8)], 12)
@lm
def old_parliament(m):
    # sandstone neo baroque block with an Ionic colonnade on a rusticated base
    for i in range(6): m.box("sandstone", 0, i*.57, 0, 84-(.25 if i % 2 else 0), .57, 34-(.25 if i % 2 else 0))
    m.stairs("sandstone", 0, 0, 21.5, 34, 3.4, 9, 14); [m.box("sandstone", sx*18.6, 0, 21, 3, 4.2, 9) for sx in (-1, 1)]; [m.lathe("copper", [(.5,4.2),(.6,4.6),(.3,5.6),(.45,6.6),(.7,6.9),(0,7.6)], 10, cx=sx*18.6, cz=23) for sx in (-1, 1)]
    m.box("f_sand", 0, 3.4, -2.4, 78, 13, 25, top="roof")
    for x in np.linspace(-37, 37, 20):
        if abs(x) > 14: m.columns("sandstone", [(x, 14.6)], 3.4, 13, .8, 20)
    for x in np.linspace(-12.5, 12.5, 6): m.columns("sandstone", [(x, 16.6)], 3.4, 13, .95, 22)
    for x in np.linspace(-37, 37, 20): m.box("sandstone", x, 3.4, 10.3, 1.5, 13, .5) if abs(x) > 14 else None
    m.box("sandstone", 0, 16.4, 0, 82, 1.2, 33.4, top="roof"); m.box("sandstone", 0, 17.6, 0, 80, 1.0, 31.6, top="roof"); m.box("sandstone", 0, 18.6, 0, 83.4, .55, 34.8, top="roof", bottom=True); m.box("sandstone", 0, 19.15, 0, 79, 1.1, 31, top="roof")
    m.box("sandstone", 0, 16.4, 16.2, 28.4, 2.7, 4.4, bottom=True); m.box("sandstone", 0, 19.1, 9, 29.4, 5.4, 19.6, top="roof"); m.box("sandstone", 0, 24.5, 9, 30.6, .6, 20.8, top="roof", bottom=True)
    for x in np.linspace(-11, 11, 7): m.box("bronze", x, 20, 18.86, 2.3, 3.4, .16); m.box("sandstone", x+1.85, 19.6, 18.95, .7, 4.3, .3) if x < 10 else None
    for x in np.linspace(-39, 39, 40): m.box("sandstone", x, 18.05, 16.6, .7, .5, .7)
    for x in (-5, 0, 5): m.box("wood", x, 3.4, 10.2, 2.6, 6, .2); m.box("sandstone", x, 9.4, 10.3, 3.6, .6, .5)
    with m.push(0, 25.1, 9): flag(m, 0, 0, 11)
    for sx in (-1, 1): bed(m, sx*30, 23.5, 16, 3); flag(m, sx*24, 27, 9)
@lm
def fort_station(m):
    m.box("f_station", 0, 0, 0, 118, 8.4, 18, top="roof")
    for x in (-50, 0, 50):
        m.box("cream", x, 0, 1, 18, 12.4, 20, top="roof"); m.box("white", x, 7.1, 1, 18.5, .45, 20.5); m.box("white", x, 12.4, 1, 19.6, .7, 21.6, top="roof", bottom=True); m.box("cream", x, 13.1, 1, 18, 1.0, 20, top="roof"); m.arcade("white", x-8, x+8, 0, 12.4, 6, 3)
        for k in (-5.4, 0, 5.4):
            if x or k: m.box("dark", x+k, 8.3, 11.04, 2.2, 3, .1); m.box("white", x+k, 11.3, 11.1, 2.8, .4, .3)
        for sx in (-1, 1): m.box("white", x+sx*8.7, 0, 11.1, .9, 12.4, .5); m.lathe("white", [(.5,14.1),(.6,14.5),(.25,15),(.4,15.4),(0,16)], 10, cx=x+sx*8.4, cz=10.6)
    m.box("cream", 0, 14.1, 9.6, 9, 3, 1.8); m.box("white", 0, 17.1, 9.6, 10, .4, 2.6, bottom=True)
    with m.push(0, 17.5, 9.6): m.gable("white", 0, 0, 0, 2.2, 9, 0.01) if 0 else m.tri("white", (-4.8,0,1.1),(4.8,0,1.1),(0,2.2,1.1))
    m.box("station_blue", 0, 5.6, 14.2, 15, 1.5, .2)
    for a, b in ((-41,-9),(9,41)): m.arcade("cream", a, b, 0, 13, 5, 7, 1); m.box("roof_metal", (a+b)/2, 5.35, 11, 33, .25, 5.2)
    m.cyl("white", 0, 9.6, 11.1, 0, .01); 
    with m.push(0, 10, 11.1, 0, 90): m.cyl("clock_face", 0, 0, 0, 1.45, .25, 28); m.lathe("dark", [(1.45,0),(1.7,.2),(1.45,.32)], 28)
    m.box("dark", 0, 10, 11.4, .12, 1.1, .05); m.box("dark", .38, 9.95, 11.4, .8, .12, .05)
    for k in range(3): m.gable("roof_metal", 0, 7.5, -16-k*12, 118, 11, 2.2, "trim"); [m.cyl("metal", x, 0, -10.5-k*12, .18, 7.5, 8) for x in range(-56, 57, 8)]

@lm
def clock_tower(m):
    m.box("stone", 0, 0, 0, 10, .8, 10); m.box("cream", 0, .8, 0, 6.6, 6, 6.6); m.box("white", 0, 6.8, 0, 7.2, .5, 7.2); m.box("cream", 0, 7.3, 0, 5.6, 11, 5.6); m.box("white", 0, 18.3, 0, 6.6, .7, 6.6); m.box("cream", 0, 19, 0, 5.2, 4.4, 5.2)
    for a in range(4):
        with m.push(0, 21.2, 0, a*90):
            with m.push(0, 0, 2.62, 0, 90): m.cyl("clock_face", 0, 0, 0, 1.6, .08, 28); m.lathe("dark", [(1.6,.0),(1.85,.12),(1.6,.18)], 28)
            m.box("dark", 0, 0, 2.74, .12, 1.25, .05); m.box("dark", .4, -.05, 2.74, .85, .12, .05); m.box("dark", 0, -20.4, 3.32, 2, 3.4, .06)
    m.box("white", 0, 23.4, 0, 6.8, .6, 6.8); m.cyl("white", 0, 24, 0, 1.9, 1.2, 16); m.cyl("glass", 0, 25.2, 0, 1.5, 2.4, 16); m.dome("dark", 0, 27.6, 0, 1.9, 1.5, 20); m.cyl("metal", 0, 29, 0, .06, 1.8, 6); m.dome("beacon", 0, 25.4, 0, .6, 1.2, 10)

def tower(m, x, z, w, d, h, mat="f_glass", bev=3, y=0, crown=True):
    a, b = w/2, d/2; m.prism(mat, [(x-a+bev,z-b),(x+a-bev,z-b),(x+a,z-b+bev),(x+a,z+b-bev),(x+a-bev,z+b),(x-a+bev,z+b),(x-a,z+b-bev),(x-a,z-b+bev)], y, h, "roof")
    if crown: m.box("concrete", x, y+h, z, w*.5, 4, d*.5, top="roof")
@lm
def wtc(m):
    m.box("f_glass", 0, 0, 0, 84, 16, 44, top="roof")
    for x in (-21, 21):
        tower(m, x, 0, 30, 30, 134, "f_glass", 7, 16); m.lathe("f_glass", [(12,150),(12,156)], 8, cx=x); m.prism("concrete", [(x-9,-9),(x+9,-9),(x+9,9),(x-9,9)], 150, 7, "roof"); m.cyl("metal", x, 157, 0, .25, 18, 8)
        for y in (54, 98): m.box("dark", x, y, 0, 30.3, 2.4, 16); m.box("dark", x, y, 0, 16, 2.4, 30.3)
@lm
def boc_tower(m):
    m.box("f_apt", 0, 0, 0, 40, 12, 40, top="roof"); m.lathe("f_glass", [(16,12),(16,122)], 40); m.lathe("white", [(16.4,122),(17.2,124),(17.2,127),(14,127),(0,127.2)], 40); m.cyl("concrete", 0, 127, 0, 8, 6, 24)
    for a in np.linspace(0, 2*pi, 17)[:-1]: m.box("white", sin(a)*16.3, 12, cos(a)*16.3, .8, 111, .8)
@lm
def dutch_hospital(m):
    # low colonnaded ranges around two courtyards
    for z in (-20, 0, 20): m.box("cream", 0, 0, z, 58, 5, 7.6); m.gable("roof_tile", 0, 5, z, 58, 12, 4, "cream"); m.columns("cream", [(x, z+5.4) for x in np.linspace(-27, 27, 13)], 0, 4.6, .38, 12)
    for x in (-25, 25):
        with m.push(x, 0, 0, 90): m.box("cream", 0, 0, 0, 38, 5, 7.6); m.gable("roof_tile", 0, 5, 0, 38, 12, 4, "cream")
    for x in np.linspace(-22, 22, 9): m.box("wood", x, 0, 23.85, 2, 3.2, .12); m.box("light", x+2.5, 2.6, 23.9, .3, .5, .2)
@lm
def galle_face_hotel(m):
    """the long front looks north over the Green, the terrace lies on the sea side. drawn from photographs:
    cream walls, red tiles, three taller pavilions, an arcade under a lean roof and a dark porch"""
    W, T, L = "hotel_cream", "roof_tile", "hotel_trim"
    def windows(x0, x1, y, z, n, h=1.9, w=1.15, hood=True):
        for i in range(n):
            x = x0+(x1-x0)*(i+.5)/n; m.box("dark", x, y, z-.10, w, h, .14)
            for s in (-1, 1): m.box("shutter", x+s*(w/2+.02), y, z+.03, w*.46, h, .08)
            m.box(L, x, y-.16, z+.02, w*2.1, .14, .3, bottom=True); m.box(L, x, y+h, z+.02, w*2.0, .16, .22, bottom=True)
            if hood: m.quad("shutter", (x-w*.8,y+h*.78,z+.75),(x+w*.8,y+h*.78,z+.75),(x+w*.8,y+h+.1,z+.06),(x-w*.8,y+h+.1,z+.06)); m.quad("shutter", (x+w*.8,y+h*.78,z+.75),(x-w*.8,y+h*.78,z+.75),(x-w*.8,y+h+.1,z+.06),(x+w*.8,y+h+.1,z+.06))
    zf = 14.0; m.box("pave_light", 0, 0, 2, 87.4, .22, 44)
    m.box(W, 0, .2, zf-8, 86, 12.6, 16); m.hip(T, 0, 12.8, zf-8, 86, 16, 3.6, 76, .9); m.box(L, 0, 12.45, zf-8, 86.9, .35, 16.9, bottom=True)
    for x, w in ((-36.5,13),(0,15),(36.5,13)):   # the pavilions
        m.box(W, x, .2, zf-7.2, w, 16.4, 17.6); m.box(L, x, 16.2, zf-7.2, w+1.0, .4, 18.6, bottom=True); m.hip(T, x, 16.6, zf-7.2, w, 17.6, 4.2, 1.5, 1.6); m.box(L, x, 12.4, zf-7.2, w+.3, .3, 17.9, bottom=True)
        windows(x-w/2+1.4, x+w/2-1.4, 13.1, zf+1.6, 3, 2.3, 1.25, False); windows(x-w/2+1.4, x+w/2-1.4, 9.4, zf+1.6, 2); windows(x-w/2+1.4, x+w/2-1.4, 5.9, zf+1.6, 2)
        for s in (-1, 1): m.box(L, x+s*(w/2-.3), .2, zf+1.5, .7, 16, .35)
        m.cyl("chrome", x, 20.8, zf-7.2, .05, 2.4, 6)
    for a, b, n in ((-30,-7.5,8),(7.5,30,8)):   # arcade under a lean tiled roof, two rows of windows above
        m.arcade(W, a, b, .2, zf+3.4, 4.5, 6, .7); m.box("dark", (a+b)/2, .2, zf+.05, b-a-.4, 4.0, .1)
        m.quad(T, (a,4.6,zf+4.2),(b,4.6,zf+4.2),(b,5.9,zf),(a,5.9,zf)); m.box(L, (a+b)/2, 4.5, zf+3.9, b-a, .18, .5, bottom=True)
        for k in (0, 1): windows(a+.6, b-.6, 6.6+k*3.2, zf, n, 1.7, .95)
        for i in range(4): m.lathe("light", [(.0,3.2),(.16,3.35),(.0,3.6)], 8, cx=a+(b-a)*(i+.5)/4, cz=zf+1.8)
    for x in (-36.5, 36.5): m.arcade(W, x-5.6, x+5.6, .2, zf+2.6, 4.6, 3, .8); m.box("dark", x, .2, zf+1.63, 10.8, 4.2, .06)
    for s in (-1, 1):   # windows on the outer ends
        with m.push(s*43, 0, zf-7.2, s*90):
            for y, h in ((2, 2.0), (5.9, 1.9), (9.4, 1.9), (13.1, 2.2)): windows(-7.2, 7.2, y, .02, 4, h, 1.1, y < 13)
    with m.push(-43, 0, -11.5, -90): [windows(-9.4, 9.4, y, .02, 6, 1.8, 1.0) for y in (2, 5.6, 9.2)]
    for x in (-36.5, 36.5):
        with m.push(x, 0, -22, 180): [windows(-5.4, 5.4, y, .02, 3, 1.8, 1.0) for y in (2, 5.6, 9.2)]
    with m.push(0, 0, zf-16, 180): [windows(-29, 29, y, .02, 16, 1.8, 1.0) for y in (2, 5.6, 9.2)]
    # porch for arriving cars, a dark scalloped roof on white columns
    m.box("canopy_dark", 0, 4.7, zf+7.2, 17, .5, 9.5, bottom=True); m.hip("canopy_dark", 0, 5.2, zf+7.2, 17, 9.5, 1.3, 6, .5)
    for i in range(24): m.tri("canopy_dark", (-8.5+i*.708,4.72,zf+12),(-7.79+i*.708,4.72,zf+12),(-8.15+i*.708,4.2,zf+12)); m.tri("canopy_dark", (-7.79+i*.708,4.72,zf+11.98),(-8.5+i*.708,4.72,zf+11.98),(-8.15+i*.708,4.2,zf+11.98))
    m.columns("white", [(sx*x, z) for sx in (-1,1) for x in (3.2, 7.4) for z in (zf+4.2, zf+10.9)], .2, 4.5, .36, 16); m.box("wood_dark", 0, .2, zf+1.66, 3.4, 3.6, .12); m.box("gold", 0, 4.0, zf+1.8, 4.6, .4, .1)
    # wings towards the south, the sea side one with open verandas over the terrace
    for x in (-36.5, 36.5): m.box(W, x, .2, -11.5, 13, 12.2, 21); m.hip(T, x, 12.4, -11.5, 13, 21, 3.4, 0, .9)
    with m.push(43, 0, -11.5, 90):
        for y in (.2, 4.4): m.box("dark", 0, y, .06, 19.6, 3.6, .1); m.columns("white", [(q, 3.0) for q in np.linspace(-9.6, 9.6, 8)], y, 3.7, .17, 10); m.box(L, 0, y+3.7, 1.6, 20.4, .25, 3.6, bottom=True); m.box("white", 0, y+.95, 3.0, 19.4, .1, .12); [m.box("white", q, y, 3.0, .06, .95, .06) for q in np.linspace(-9.4, 9.4, 40)]
        m.quad(T, (-10.4,8.2,4.0),(10.4,8.2,4.0),(10.4,9.4,0),(-10.4,9.4,0)); windows(-9.4, 9.4, 9.6, .02, 7, 1.8, 1.0)
    m.box("wood", 45.6, .1, -11, 3.6, .12, 24)
    for x in (-24, -16, 16, 24): bed(m, x, zf+8.5, 5, 1.6)
@lm
def one_galle_face(m):
    # retail podium with a glazed curve and garden deck, two homes towers and an office tower
    m.box("f_glass", 0, 0, 4, 108, 24, 46, top="deck"); m.box("white", 0, 24, 4, 109.4, .5, 47.4, top="deck", bottom=True)
    for y in (6, 12, 18): m.box("white", 0, y, 27.4, 106, .35, 1.2, bottom=True)
    m.lathe("glass_clear", [(13,0),(13,24)], 28, a0=-90, a1=90, cz=27); m.lathe("white", [(13.6,24),(13.6,24.8),(0,24.8)], 28, a0=-90, a1=90, cz=27); m.box("light", 0, 23.4, 27.1, 100, .5, .2)
    for x in np.linspace(-46, 46, 13): m.dome("hedge", x, 24.5, 24, 1.3, 1.5, 9, 5)
    for x, h in ((-38,112),(38,112)):
        tower(m, x, -4, 24, 26, h, "f_res", 2, 24)
        for k in range(int(h/3.4)): m.box("white", x, 24+k*3.4, -4, 25.6, .28, 27.6) if k % 2 else m.box("white", x, 24+k*3.4, -4, 24.6, .28, 28.6)
        m.box("white", x, 24+h, -4, 26, 1.2, 28)
    tower(m, 0, -8, 36, 24, 88, "f_glass", 5, 24); [m.box("chrome", x, 24, 4.1, .3, 88, .5) for x in np.linspace(-11, 11, 8)]
@lm
def cinnamon_life(m):
    # podium, stepped hotel with stacked shifting floors and two slim towers
    m.box("f_glass", 0, 0, 0, 100, 14, 58, top="deck"); m.box("bronze_panel", 0, 14, 0, 101.5, 3, 59.5, top="deck", bottom=True); m.box("f_res", 0, 17, 0, 98, 9, 56, top="deck"); m.box("light", 0, 13.7, 29.9, 96, .25, .2)
    for i in range(18):
        w = 62-i*2.2; x = -14+(3.2 if (i//2) % 2 else -3.2); d = 30-((i//2) % 3)*2; m.box("f_res", x, 26+i*4.4, 0, w, 3.9, d, top="deck"); m.box("white", x, 29.9+i*4.4, 0, w+1.4, .5, d+1.4, bottom=True)
        if i % 3 == 0: [m.dome("hedge", x+sx*(w/2-1), 30.3+i*4.4, 0, 1.1, 1.2, 8, 4) for sx in (-1, 1)]
    tower(m, 36, -12, 22, 24, 96, "f_glass", 2, 26); tower(m, 36, 18, 22, 18, 78, "f_res", 2, 26); [m.box("white", 36, 26+k*3.4, 18, 23.2, .28, 19.2) for k in range(23)]
    for sx in (-1, 1): m.box("bronze_panel", 36+sx*11.2, 26, -12, .5, 100, 6)
@lm
def altair(m):
    # a straight tower and a second one leaning into it
    m.box("f_glass", 0, 0, 0, 70, 14, 44, top="deck"); m.box("white", 0, 14, 0, 71.4, .6, 45.4, top="deck", bottom=True); [m.dome("hedge", x, 14.6, 19, 1.4, 1.6, 9, 5) for x in np.linspace(-32, 32, 10)]
    m.box("f_res", 16, 14, 0, 26, 226, 30, top="roof"); [m.box("white", 16+sx*13.1, 14, 0, .6, 228, 30.8) for sx in (-1, 1)]; m.box("white", 16, 240, 0, 27.4, 3, 31.4)
    for k in range(66): m.box("white", 16, 14+k*3.42, 0, 26.2, .26, 31.6)
    n = 56
    for i in range(n):
        y = 14+i*3.42; x = -27+27.6*(i/n); m.box("f_res", x, y, 0, 21.4, 3.2, 26); m.box("white", x, y+3.16, 0, 22.8, .28, 27.8)
    for sz in (-1, 1): m.quad("white", (-38.2,14,sz*13.6),(-37.2,14,sz*13.6),(-10,14+n*3.42,sz*13.6),(-11,14+n*3.42,sz*13.6)); m.quad("white", (-37.2,14,sz*13.6),(-38.2,14,sz*13.6),(-11,14+n*3.42,sz*13.6),(-10,14+n*3.42,sz*13.6))
    m.box("white", .6, 14+n*3.42, 0, 23, 2, 28)
def bar(m, mat, a, b, r=.08):
    a, b = np.array(a, float), np.array(b, float); d = b-a; l = np.linalg.norm(d); d /= l; u = np.cross(d, [0,1,0] if abs(d[1]) < .9 else [1,0,0]); u /= np.linalg.norm(u); v = np.cross(d, u); q = [r*(cos(t)*u+sin(t)*v) for t in (pi/4,3*pi/4,5*pi/4,7*pi/4)]
    for k in range(4): m.quad(mat, tuple(a+q[k]), tuple(a+q[(k+1)%4]), tuple(b+q[(k+1)%4]), tuple(b+q[k]))
@lm
def nelum_pokuna(m):
    # eight flaring petals of blue glass on a steel net, terracotta louvres round the lower half and a white hall inside
    def S(k, u, t, out=0): a = k*pi/4+u*pi/8; r = 22.5+12.2*t**.86; r *= 1+.105*(1-u*u)-.03; r += out; y = 1.6+t*(23.2+3.0*(1-u*u)); return (sin(a)*r, y, cos(a)*r)
    m.lathe("pave_light", [(37,0),(37,.5),(35.6,.55),(0,.55)], 72); m.lathe("stone", [(27,.5),(26.4,1.6),(0,1.6)], 64)
    m.lathe("white", [(17.5,1.6),(17.5,20),(18.4,20.2),(18.4,21.2),(16.5,21.4),(15.5,24.2),(9,25.6),(0,26)], 56); m.lathe("f_res", [(19.4,1.6),(19.4,16.6)], 56); m.lathe("white", [(17.5,16.6),(20.2,16.6),(20.2,17.3),(17.5,17.5)], 56)
    nu, nt = 12, 12
    for k in range(8):
        for i in range(nu):
            for j in range(nt):
                q = [S(k, -1+2*(i+e)/nu, (j+f)/nt) for e, f in ((0,0),(1,0),(1,1),(0,1))]
                if k == 0 and j < 3 and 3 <= i < 9: continue   # main entrance
                m.quad("glass_petal", *q); m.quad("glass_petal", *q[::-1])
        for i in range(nu+1):
            u = -1+2*i/nu; big = i in (0, 6, 12); P = [S(k, u, t, -.10) for t in np.linspace(0 if not (k == 0 and 3 < i < 9) else .25, 1, 9)]
            for a, b in zip(P, P[1:]): bar(m, "petal_steel", a, b, .17 if big else .065)
        for j in range(nt*2+1):
            t = j/(nt*2); P = [S(k, u, t, -.05) for u in np.linspace(-1, 1, nu+1)]
            for i, (a, b) in enumerate(zip(P, P[1:])):
                if not (k == 0 and t < .25 and 3 <= i < 9): bar(m, "petal_steel", a, b, .15 if j in (0, 16, 24) else .045)
        for j in range(26):   # terracotta louvres thin out towards the top
            t = .012+j*.0205+max(0, j-17)**1.6*.004
            if t > .66: break
            for i in range(nu):
                if k == 0 and t < .26 and 3 <= i < 9: continue
                a, b = S(k, -1+2*i/nu, t, .16), S(k, -1+2*(i+1)/nu, t, .16); h = .34 if j < 18 else .16; c, d = (b[0]*1.004,b[1]+h,b[2]*1.004), (a[0]*1.004,a[1]+h,a[2]*1.004); m.quad("terracotta", a, b, c, d); m.quad("terracotta", b, a, d, c)
        a = (k+.5)*pi/4   # slanted steel struts that carry the net
        for s_ in (-.30, .30): bar(m, "petal_steel", (sin(a)*20, 17.2, cos(a)*20), (sin(a+s_)*31.6, 21.5, cos(a+s_)*31.6), .16)
    for ry, w_, z0 in ((0, 13, 23), (90, 9, 22), (-90, 9, 22), (180, 9, 22)):   # leaf canopies on tree columns
        with m.push(0, 0, 0, ry):
            G = [[(u*w_*max(.0, 1-(v*2-1)**6*(v > .5))**.5*(.72+.28*sin(pi*min(1, v*.9))), 6.4+1.7*v**2+.9*(1-u*u), z0+v*15) for u in np.linspace(-1, 1, 15)] for v in np.linspace(0, 1, 11)]
            for A, B in zip(G, G[1:]):
                for i in range(14): q = [A[i], B[i], B[i+1], A[i+1]]; m.quad("white", *q); m.quad("canopy_net", *[(p[0], p[1]-.35, p[2]) for p in q[::-1]])
            for sx in (-1, 1): [bar(m, "petal_steel", (sx*w_*.42, .5, z0+8.5), (sx*w_*.42+dx, 7.0, z0+8.5+dz), .15) for dx, dz in ((-2.4,-2.6),(2.4,-2.6),(-2.4,2.6),(2.4,2.6),(0,0))]
    m.stairs("stone", 0, .1, 27, 17, 1.5, 6, 8); m.box("glass", 0, 1.6, 19.6, 12, 5.2, .3); [m.box("petal_steel", x, 1.6, 19.8, .14, 5.2, .14) for x in np.linspace(-6, 6, 7)]
    for sx in (-1, 1): m.box("terracotta", sx*31, .3, 9, 9, 5.6, .8); m.box("water", sx*15, .56, 31.5, 9, .03, 5); flag(m, sx*9, 36.5, 10); bed(m, sx*24, 32, 6, 2)
@lm
def york_arcade(m):
    # the red and white commercial palace of York Street, 1906
    W, D = 58, 30
    m.box("stone", 0, 0, 0, W+2, .35, D+2); m.box("f_red", 0, .35, 0, W, 19, D, top="roof")
    for y, h, o in ((5.6,.5,1.0),(6.6,.25,.5),(10.6,.28,.5),(11.4,.25,.5),(15.6,.28,.5),(19.2,.8,1.6),(20,.4,1.0)): m.box("white", 0, y, 0, W+o, h, D+o, top="roof", bottom=True)
    for ry, L_, o in ((0,W,D/2),(90,D,W/2),(-90,D,W/2),(180,W,D/2)):
        with m.push(0, 0, 0, ry): 
            n = int(L_/4.6); m.arcade("white", -L_/2, L_/2, .35, o+3.0, 5.2, n, .8); m.box("white", 0, 5.9, o+1.5, L_+.6, .3, 3.4, bottom=True); m.box("brick_red", 0, 6.2, o+2.85, L_, .85, .3); m.box("white", 0, 7.05, o+2.85, L_+.3, .16, .5)
            for i in range(n+1): x = -L_/2+L_*i/n; m.box("white", x, 6.2, o+.12, .55, 13, .28)
            for g in ((-L_/3, 0, L_/3) if L_ > 40 else (0,)):   # curved gables
                P = [(-3.6,0),(-3.6,1.1),(-2.9,1.5),(-2.5,2.6),(-1.5,3.1),(-1.2,4.2),(0,4.9),(1.2,4.2),(1.5,3.1),(2.5,2.6),(2.9,1.5),(3.6,1.1),(3.6,0)]
                for z, mt in ((o+.25, "brick_red"),): [m.tri(mt, (g,20.4,z), (g+b[0],20.4+b[1],z), (g+a[0],20.4+a[1],z)) or m.tri(mt, (g,20.4,z), (g+a[0],20.4+a[1],z), (g+b[0],20.4+b[1],z)) for a, b in zip(P, P[1:])]
                [bar(m, "white", (g+a[0],20.4+a[1],o+.25), (g+b[0],20.4+b[1],o+.25), .17) for a, b in zip(P, P[1:])]
                with m.push(g, 22.4, o+.32, 0, 90): m.lathe("white", [(1.0,-.02),(1.0,.12),(.72,.12)], 24); m.cyl("dark", 0, 0, 0, .74, .06, 24)
    for sx in (-1, 1): m.box("f_red", sx*(W/2-3), 19.4, D/2-3, 6.6, 5, 6.6, top="roof"); m.box("white", sx*(W/2-3), 24.4, D/2-3, 7.4, .5, 7.4, top="roof", bottom=True); m.dome("roof_metal", sx*(W/2-3), 24.9, D/2-3, 3.1, 3.6, 28, 10); m.cyl("gold", sx*(W/2-3), 28.4, D/2-3, .1, 1.8, 8)
@lm
def harbour_light(m):
    # the 1952 harbour lighthouse on its 12 metre base with four lions
    m.box("stone", 0, 0, 0, 20, .8, 20); m.stairs("stone", 0, .8, 9, 5, 2, 3, 6)
    for k, (w, y, h) in enumerate(((15,.8,2.2),(13,3,9))): m.box("concrete", 0, y, 0, w, h, w, top="pave_light")
    for sx in (-1, 1): [m.box("dark", sx*3, y, 6.52, 1.1, 1.8, .06) for y in (4.2, 8)]
    m.box("wood", 0, 3, 6.53, 1.8, 3, .1); m.box("white", 0, 11.6, 0, 14, .5, 14, top="pave_light", bottom=True)
    for ry in range(0, 360, 90):
        with m.push(0, 0, 0, ry): 
            for x in np.linspace(-6.4, 6.4, 9): m.box("white", x, 12.1, 6.6, .16, 1.0, .16)
            m.box("white", 0, 13.0, 6.6, 13.4, .14, .2)
        with m.push(sin(math.radians(ry+45))*7.6, 3, cos(math.radians(ry+45))*7.6, ry+45): sitlion(m)
    m.lathe("concrete", [(2.7,12.1),(2.5,12.8),(1.95,24.5),(2.5,25),(2.9,25.6),(2.9,25.9),(1.5,25.9)], 40)
    for i in range(10):   # sea side painted in black and white squares
        for j in range(8):
            a0, a1 = pi-.9+j*.225, pi-.9+(j+1)*.225; r0, r1 = 2.52-.55*i/10, 2.52-.55*(i+1)/10; y0, y1 = 13+i*1.12, 13+(i+1)*1.12; m.quad("dark" if (i+j) % 2 else "dome_white", (sin(a0)*r0,y0,cos(a0)*r0), (sin(a1)*r0,y0,cos(a1)*r0), (sin(a1)*r1,y1,cos(a1)*r1), (sin(a0)*r1,y1,cos(a0)*r1))
    for a in np.linspace(0, 2*pi, 17)[:-1]: m.cyl("white", sin(a)*2.75, 25.9, cos(a)*2.75, .04, 1.0, 6)
    m.lathe("white", [(2.8,26.9),(2.72,26.96),(2.8,27.0)], 32); m.lathe("glass_clear", [(1.35,25.9),(1.35,28.4)], 20); m.lathe("light", [(.4,26.2),(.55,27),(.4,27.8),(0,28)], 14); m.lathe("roof_metal", [(1.7,28.4),(1.5,28.8),(.6,29.6),(0,29.9)], 24); m.cyl("chrome", 0, 29.8, 0, .05, 2, 6)
def sitlion(m, mat="stone"):
    m.box(mat, 0, 0, 0, 1.5, .5, 2.4); m.lathe(mat, [(.62,.5),(.66,1.0),(.52,1.7),(.40,2.2),(0,2.4)], 14, cz=-.25); m.lathe(mat, [(.0,1.75),(.42,1.9),(.55,2.3),(.46,2.75),(.2,2.95),(0,3.0)], 14, cz=.18); m.box(mat, 0, 2.1, .72, .34, .34, .3); [m.cyl(mat, sx*.3, .5, .72, .16, 1.35, 8) for sx in (-1, 1)]; [m.box(mat, sx*.3, .5, .95, .3, .16, .4) for sx in (-1, 1)]; [m.dome(mat, sx*.3, 2.85, .1, .13, .2, 8, 4) for sx in (-1, 1)]
@lm
def conference_hall(m):
    # octagonal memorial hall with tall slim columns under a wide flat roof
    A = [pi/8+k*pi/4 for k in range(9)]; P = lambda r, a: (sin(a)*r, cos(a)*r); oc = lambda r: [P(r, a) for a in A[:8]]
    m.prism("stone", oc(44), 0, 1.2, "pave_light"); m.prism("stone", oc(41), 1.2, .8, "pave_light"); m.prism("f_glass", oc(30), 2, 13.4, "roof"); m.prism("white", oc(39.5), 15.4, 1.5, "roof"); m.prism("white", oc(38), 16.9, .8, "roof"); m.prism("f_shade", oc(23), 17.7, 5, "roof"); m.prism("white", oc(24.4), 22.7, 1.1, "roof")
    for a, b in zip(A, A[1:]):
        p, q = P(37.5, a), P(37.5, b)
        for i in range(6): x, z = p[0]+(q[0]-p[0])*i/6, p[1]+(q[1]-p[1])*i/6; m.lathe("petal_white", [(.62,2),(.42,2.6),(.36,8),(.44,13),(1.25,15.3)], 14, cx=x, cz=z)
    m.stairs("stone", 0, 0, 45, 22, 2, 8, 9); m.box("white", 0, 8.6, 33, 16, .5, 12, bottom=True); m.lathe("stone", [(8,0),(8,.7),(7.4,.7),(7.4,.4)], 40, cz=62); m.lathe("water", [(7.5,.5),(0,.5)], 40, cz=62); m.lathe("glass_clear", [(.15,.5),(.3,3),(1.4,4),(2.2,2.6),(2.6,.5)], 20, cz=62)
    for i in range(6): [flag(m, sx*(14+i*4.4), 52, 10) for sx in (-1, 1)]
    for sx in (-1, 1): bed(m, sx*24, 57, 20, 3)
@lm
def victoria_memorial(m):
    # striped red and cream eye hospital of 1906 with domed corner towers
    def striped(x, z, w, d, h, mat="f_red"): m.box(mat, x, .6, z, w, h, d, top="roof"); [m.box("cream", x, y, z, w+.14, .42, d+.14) for y in np.arange(1.5, h, 1.55)]
    m.box("stone", 0, 0, 0, 50, .6, 28); striped(0, 0, 44, 20, 12.5); striped(0, 4, 12, 18, 16)
    for sx in (-1, 1): striped(sx*21, 7, 7.5, 7.5, 16); m.box("cream", sx*21, 16.6, 7, 8.6, .6, 8.6, top="roof", bottom=True); m.lathe("cream", [(3.2,17.2),(3.2,19.4),(3.6,19.6)], 8, cx=sx*21, cz=7); m.dome("brick_red", sx*21, 19.6, 7, 3.4, 4, 24, 10, .16); m.cyl("gold", sx*21, 24, 7, .08, 2, 6)
    m.box("cream", 0, 13.1, 0, 45, .7, 21, top="roof", bottom=True); m.box("cream", 0, 16.6, 4, 13.2, .7, 19.2, top="roof", bottom=True); m.dome("brick_red", 0, 17.3, 6, 4.4, 5, 32, 12, .16); m.cyl("gold", 0, 22.8, 6, .1, 2.4, 6)
    m.arcade("cream", -6, 6, .6, 14.4, 6, 3, 1.4); [m.arcade("cream", a, b, .6, 12.4, 5, 3, 2.4) for a, b in ((-17,-6),(6,17))]; m.stairs("stone", 0, 0, 16, 9, .6, 2, 3)
    for x in np.linspace(-16, 16, 9): m.box("cream", x, 13.8, 10.2, .8, 1.1, .5); m.dome("cream", x, 14.9, 10.2, .4, .5, 8, 4)
@lm
def khan_clock(m):
    # four faced memorial clock of Pettah with a slim tapering shaft
    m.lathe("stone", [(6,0),(6,.4),(5.4,.4),(5.4,.7),(0,.7)], 40); m.box("cream", 0, .7, 0, 4.6, 5, 4.6)
    for ry in range(0, 360, 90):
        with m.push(0, 0, 0, ry):
            pointed(m, "white", 0, .7, 2.3, 2.7, 4.2, .03); pointed(m, "dark", 0, .7, 2.3, 2.1, 3.7, .07); [m.box("white", sx*1.95, .7, 2.32, .5, 17.5 if False else 5, .3) for sx in (-1, 1)]
            [pointed(m, "white", 0, y, 1.8-.02*y*.0, 1.3, 2.3, .06) for y in (7.0, 11.2)]; [pointed(m, "dark", 0, y+.1, 1.8, .9, 1.9, .1) for y in (7.0, 11.2)]
            with m.push(0, 16.9, 1.86, 0, 90): m.cyl("clock", 0, 0, 0, 1.15, .08, 32); m.lathe("dark", [(1.12,.0),(1.24,.1),(1.24,0)], 32)
            with m.push(0, 16.9, 1.98): m.box("dark", 0, 0, 0, .09, .85, .03); m.box("dark", .28, -.05, 0, .55, .09, .03)
    m.box("cream", 0, 5.7, 0, 3.6, 13.2, 3.6)
    for y, w in ((5.6,5.2),(10.3,4.2),(14.9,4.2),(18.8,4.6)): m.box("white", 0, y, 0, w, .4, w, bottom=True)
    m.columns("white", [(sx*1.35, sz*1.35) for sx in (-1,1) for sz in (-1,1)], 19.2, 2.6, .2, 10, False); m.box("white", 0, 21.8, 0, 3.8, .3, 3.8, bottom=True); m.dome("roof_metal", 0, 22.1, 0, 1.7, 2.1, 24, 9, .12); m.cyl("gold", 0, 24.4, 0, .06, 1.5, 6)
@lm
def cenotaph(m):
    # tall victory column with a curved wall of honour
    for r, y in ((11,0),(9.6,.4),(8.2,.8)): m.lathe("stone", [(r,y),(r,y+.4),(0,y+.4)], 48)
    m.box("white", 0, 1.2, 0, 4.4, 3.2, 4.4); m.box("stone", 0, 4.4, 0, 3.6, .8, 3.6); m.lathe("white", [(1.5,5.2),(1.42,6.4),(1.02,22.5),(1.3,23),(1.5,23.4),(1.5,23.8),(.7,24),(.7,24.6)], 4*6, lambda a, t: 1-.04*abs(sin(a*8))); m.lathe("bronze", [(.4,24.6),(.8,25.2),(1.0,25.5),(.2,25.6),(0,25.6)], 20); m.lathe("gold", [(.0,25.5),(.5,25.9),(.3,26.6),(0,27.4)], 12)
    for ry in range(0, 360, 90):
        with m.push(0, 0, 0, ry): m.box("bronze", 0, 2, 2.21, 2.6, 1.6, .05)
    for i in range(16): a0, a1 = pi-1.1+i*.1375, pi-1.1+(i+1)*.1375; q = [(sin(a)*r, cos(a)*r) for a, r in ((a0,9),(a1,9),(a1,9.9),(a0,9.9))]; m.prism("white", q, .8, 3.2)
    for sx in (-1, 1): bed(m, sx*7.2, 6, 3, 1.6)
@lm
def racecourse(m):
    # colonial grandstand with a terraced front, arcades and a slim roof
    W = 78; m.box("stone", 0, 0, 0, W+4, .4, 30); m.box("f_colonial", 0, .4, -5, W, 13, 14, top="roof"); [m.arcade("white", a, a+26, .4, -12.0+ -0, 6, 5, 1.6) for a in (-39,-13,13)] if 0 else None
    for i in range(10): m.box("concrete", 0, .4, 1.6+i*1.05-0, W, .7+(9-i)*.72, 1.06, top="pave_light")
    with m.push(0, 0, -5, 180): [m.arcade("white", a, a+26, y, 8.6, 5.6, 5, 1.6, y > 2) for a in (-39,-13,13) for y in (.4, 6.6)]
    for x in np.linspace(-W/2+1, W/2-1, 14): m.cyl("white", x, 1.2, 11.2, .16, 13, 10); bar(m, "white", (x,11.4,11.2), (x,14,8.4), .08); bar(m, "white", (x,11.4,11.2), (x,14,13.6), .08)
    m.box("roof_metal", 0, 14.2, 2.5, W+3, .3, 25, bottom=True); m.box("white", 0, 13.7, 14.6, W+3, .6, .2)
    for sx in (-1, 0, 1): m.box("f_colonial", sx*(W/2-5), .4, -5, 10, 17, 15, top="roof"); m.box("white", sx*(W/2-5), 17.4, -5, 11, .8, 16, top="roof", bottom=True); m.hip("roof_tile", sx*(W/2-5), 18.2, -5, 9, 13, 3, None, .5)
    [bed(m, x, 18, 14, 2) for x in (-28, 0, 28)]; m.box("white", 0, 0, 21, W, .1, .12); [m.box("white", x, 0, 21, .1, 1.1, .1) for x in np.linspace(-W/2, W/2, 27)]; m.box("white", 0, 1.05, 21, W, .08, .14)
@lm
def planetarium(m):
    # concrete lotus bud of 1965: folded ribs that lean in to a crown
    n = 20; m.lathe("stone", [(21,0),(21,.5),(0,.5)], 60); m.lathe("water", [(20,.52),(17.4,.52)], 60)
    def R(t): return 14.6+1.8*sin(pi*min(1,t*1.7))-11.4*t**2.0
    T = np.linspace(0, 1, 13); H_ = lambda t: .5+t*21
    for k in range(n):
        a = 2*pi*k/n; h = pi/n
        for t0, t1 in zip(T, T[1:]):
            f = lambda da, o, t: (sin(a+da)*(R(t)+o), H_(t), cos(a+da)*(R(t)+o)); 
            for s_ in (1, -1): q = [f(0,1.25*(1-.5*t0),t0), f(s_*h*.62,0,t0), f(s_*h*.62,0,t1), f(0,1.25*(1-.5*t1),t1)]; m.quad("concrete", *(q if s_ > 0 else q[::-1]))
            q = [f(h*.62,-.1,t0), f(2*h-h*.62,-.1,t0), f(2*h-h*.62,-.1,t1), f(h*.62,-.1,t1)]; m.quad("glass" if t0 > .15 else "white", *q)
        tip = (sin(a)*(R(1)+2.2), H_(1)+3.0, cos(a)*(R(1)+2.2)); p, q = (sin(a-h*.62)*R(1),H_(1),cos(a-h*.62)*R(1)), (sin(a+h*.62)*R(1),H_(1),cos(a+h*.62)*R(1)); m.tri("concrete", p, q, tip); m.tri("concrete", q, p, tip)
    m.lathe("roof_metal", [(R(1)+.1,H_(1)),(2,H_(1)+.8),(0,H_(1)+1)], 40); m.box("concrete", 0, 4, 17.5, 9, .5, 8, bottom=True); [m.box("concrete", sx*4, .5, 20.5, .5, 3.5, .5) for sx in (-1, 1)]; m.box("glass", 0, .5, 15.6, 6, 3.5, .2)
@lm
def national_museum(m):
    m.box("stone", 0, 0, 0, 94, 1, 26); m.box("f_shade", 0, 1, -2, 92, 12, 18, top="roof"); m.box("white", 0, 6.7, 6.9, 78, .35, 7.4, bottom=True); m.box("white", 0, 13, -2, 93.4, 1, 19.4, top="roof")
    for a, b in ((-38,-9),(9,38)):
        for y in (1, 7): m.arcade("white", a, b, y, 10.5, 5.6, 8, 3.4, y > 1)
    for x in (-42, 42): m.box("f_colonial", x, 1, 1, 9, 13.4, 24, top="roof"); m.box("white", x, 14.4, 1, 10, .9, 25, top="roof")
    m.box("white", 0, 1, 2, 17, 14.6, 20, top="roof"); m.arcade("white", -8, 8, 1, 15, 6, 3, 4); m.arcade("white", -8, 8, 7.4, 14, 5.4, 3, 2.6, True); m.box("white", 0, 15.6, 2, 18.4, 1.1, 21.4, top="roof"); m.stairs("stone", 0, 0, 18, 14, 1, 5, 5)
@lm
def galle_face_pier(m):
    """runs straight out from the promenade. shore end at z = -30, wide platform at the sea end.
    the tall mast with the national flag stands on the promenade beside it"""
    m.quad("wood", (-2.8,.16,-34),(-2.8,1.2,-27.5),(2.8,1.2,-27.5),(2.8,.16,-34)); [m.quad("concrete", *q) for sx in (-1,1) for q in [[(sx*2.8,.0,-34),(sx*2.8,.0,-27.5),(sx*2.8,1.2,-27.5),(sx*2.8,.16,-34)][::sx]]]
    m.box("wood", 0, .9, -3.0, 5.6, .3, 49.2, bottom=True); m.box("wood", 0, .9, 25.4, 13.6, .3, 9, bottom=True)
    for z in np.arange(-26, 22, .62): m.box("wood_dark", 0, 1.2, z, 5.5, .012, .03)
    for z in np.arange(21.3, 29.8, .62): m.box("wood_dark", 0, 1.2, z, 13.4, .012, .03)
    for z in range(-24, 21, 6): m.box("concrete", 0, .45, z, 6.0, .45, .5, bottom=True); [m.cyl("concrete", x, -6, z, .28, 6.5, 12) for x in (-2.4, 2.4)]
    for z in (23, 28): m.box("concrete", 0, .45, z, 13.4, .45, .5, bottom=True); [m.cyl("concrete", x, -6, z, .28, 6.5, 12) for x in (-6, -2, 2, 6)]
    R = [((-2.7,-27.5),(-2.7,21)),((2.7,-27.5),(2.7,21)),((-2.7,21),(-6.7,21)),((2.7,21),(6.7,21)),((-6.7,21),(-6.7,29.8)),((6.7,21),(6.7,29.8)),((-6.7,29.8),(6.7,29.8))]
    for a, b in R:
        l = math.hypot(b[0]-a[0], b[1]-a[1]); n = max(1, round(l/2))
        for k in range(n+1): q = k/n; m.cyl("metal", a[0]+(b[0]-a[0])*q, 1.2, a[1]+(b[1]-a[1])*q, .045, 1.08, 8)
        for y in (1.55, 1.9, 2.27): bar(m, "metal", (a[0],y,a[1]), (b[0],y,b[1]), .035 if y < 2 else .05)
    for z in (-24, -12, 0, 12): m.cyl("metal", 2.7, 1.2, z, .05, 3.1, 8); m.box("light", 2.45, 4.25, z, .5, .1, .2)
    for x in (-6.4, 6.4): m.cyl("metal", x, 1.2, 29.4, .05, 3.1, 8); m.box("light", x*.96, 4.25, 29.4, .5, .1, .2)
    for z in (24, 27): m.box("wood_dark", 0, 1.6, z, 3.2, .08, .5); [m.box("metal", s*1.3, 1.2, z, .08, .4, .4) for s in (-1, 1)]
    x, z, h = 24, -42, 30.0; m.box("stone", x, 0, z, 6, .35, 6); m.box("stone", x, .35, z, 4, .35, 4); m.box("white", x, .7, z, 1.6, 1.0, 1.6); m.cyl("white", x, 1.7, z, .20, h, 14, .09); m.dome("gold", x, h+1.7, z, .28, n=12, m=6); H = 4.2; n = 26
    for i in range(n):
        f = lambda k: (x+.12+k*2*H/n, .52*sin(k*.52)*min(1, k/6)); a, b = f(i), f(i+1); u0, u1 = i/n, (i+1)/n; t = h+1.3
        m.quad("flag_lk", (a[0],t-H,z+a[1]),(b[0],t-H,z+b[1]),(b[0],t,z+b[1]),(a[0],t,z+a[1]), uv=[(u0,1),(u1,1),(u1,0),(u0,0)]); m.quad("flag_lk", (b[0],t-H,z+b[1]),(a[0],t-H,z+a[1]),(a[0],t,z+a[1]),(b[0],t,z+b[1]), uv=[(u1,1),(u0,1),(u0,0),(u1,0)])
@lm
def shop_vehicle_center(m): store(m, 40, 24, "motors")
@lm
def shop_property_center(m): store(m, 34, 22, "homes")
@lm
def shop_codexus(m): store(m, 34, 22, "agency")
@lm
def shop_clothing_center(m): store(m, 34, 22, "wear")
@lm
def shop_customization_center(m): store(m, 38, 24, "studio")
@lm
def shop_electronics(m): store(m, 32, 22, "tech")
@lm
def shop_ewowe(m): store(m, 34, 22, "tech")
@lm
def shop_flaventia(m): store(m, 32, 22, "juice")
@lm
def shop_agro(m): store(m, 32, 22, "plants")
@lm
def shop_publications(m): store(m, 32, 22, "books")
@lm
def shop_xivix(m): store(m, 36, 24, "lab")
@lm
def shop_adlab(m): store(m, 32, 22, "agency")
def store(m, w, d, kind):
    """Modern flagship store: glass hall, floating clad volume for the digital wall, lit portal and a furnished interior. Front faces +Z."""
    G, H = 4.6, 10.4; f = d/2
    m.box("pave_light", 0, 0, 2, w+6, .14, d+12); m.box("floor_gloss", 0, .14, 0, w-.6, .05, d-.6)
    m.box("panel_dark", 0, .14, -f, w, G+.2, .4); [m.box("panel_dark", sx*(w/2), .14, -d*.16, .4, G+.2, d*.68) for sx in (-1, 1)]
    m.box("wall_in", 0, .19, -f+.24, w-.6, G-.3, .06); [m.box("wall_in", sx*(w/2-.24), .19, -d*.16, .06, G-.3, d*.68-.2) for sx in (-1, 1)]
    # upper volume floats past the glass
    m.box("panel_dark", 0, G+.2, .9, w+1.6, H-G-.2, d+1.8, top="roof", bottom=True); m.box("panel_light", 0, H, .9, w+2.2, .35, d+2.4, top="roof", bottom=True)
    for k in range(int((d-2)/.9)): [m.box("accent", sx*(w/2+.9), G+.9, -f+1.4+k*.9, .22, H-G-1.6, .18) for sx in (-1, 1)]
    zf = f+1.8+.02
    for y in (G+.22, H-.14): m.box("accent_glow", 0, y, zf, w+1.62, .11, .1); [m.box("accent_glow", sx*(w/2+.82), y, .9, .1, .11, d+1.8) for sx in (-1, 1)]
    m.box("light", 0, G+.12, f+1.1, w-1, .06, .22, bottom=True)
    for i in range(-3, 4): m.box("light", i*w/7.4, G-.02, 1, .14, .05, d*.72, bottom=True)
    m.box("ceiling", 0, G+.03, 0, w-.6, .1, d-.6, bottom=True)
    # glass front and corners
    n = int(w/3.2); gw = w/n
    for i in range(n):
        x = -w/2+gw*(i+.5)
        if abs(x) > gw*.75: m.box("glass_clear", x, .14, f, gw-.05, G, .04)
        if i and abs(-w/2+gw*i) > gw*.4: m.box("chrome", -w/2+gw*i, .14, f, .06, G, .12)
    for sx in (-1, 1): m.box("glass_clear", sx*w/2, .14, f-d*.08, .04, G, d*.16); m.box("chrome", sx*w/2, .14, f, .14, G, .14)
    pw = gw*1.5 if n % 2 else gw*1.05
    for sx in (-1, 1): m.box("panel_light", sx*pw, .14, f+.6, .5, 4.1, 2.2); m.box("accent_glow", sx*(pw-.27), .14, f+1.55, .05, 4.1, .08)
    m.box("panel_light", 0, 4.1, f+.6, pw*2+.5, .5, 2.2, bottom=True); m.box("accent_glow", 0, 4.05, f+1.55, pw*2-.5, .05, .08); m.box("mat", 0, .14, f+1.2, pw*2-.9, .02, 2.4)
    # planters, bollards and bench outside
    for sx in (-1, 1):
        m.box("panel_light", sx*(w/2-3.4), .14, f+4.6, 6, .65, 1.2); m.box("hedge", sx*(w/2-3.4), .7, f+4.6, 5.7, .55, .95); [m.dome("hedge", sx*(w/2-3.4)+q*1.8, 1.15, f+4.6, .62, .75, 10, 5) for q in (-1, 0, 1)]
        m.box("wood", sx*(pw+4.6), .5, f+4.9, 2.4, .1, .6); m.box("panel_dark", sx*(pw+4.6), .14, f+4.9, 2, .36, .4)
        for q in range(3): m.cyl("chrome", sx*(3+q*2.2), .14, f+7.2, .07, .85, 10)
    for x, z, a in ((-w*.28,-3,2.4),(w*.22,-5,1.8),(w*.33,3,1.5)): m.box("panel_light", x, H+.35, z, a, 1.1, a*.8); m.cyl("metal", x, H+1.45, z, a*.28, .12, 16)
    if kind == "studio": m.box("panel_dark", 0, .16, -f+1.4, w-4, 1, 1.0); m.box("accent", 0, 1.16, -f+1.4, w-4, .06, 1.05)
    else: m.box("panel_light", 0, .19, -f+3, 5.4, 1.05, .9); m.box("accent_glow", 0, .35, -f+3.47, 5.4, .05, .03); m.box("panel_dark", 0, 1.24, -f+3, 5.7, .06, 1.1); [m.box("screen", x, 1.32, -f+3, .55, .36, .03) for x in (-1.4, 1.4)]
    r_ = np.random.default_rng(len(kind)*7+w); C = ["cloth_a","cloth_b","cloth_c","cloth_d","cloth_e","cloth_f"]
    def table(x, z, tw=2.6, td=1.1, mat="wood_light", h=.82): m.box(mat, x, .19+h, z, tw, .07, td); [m.box("chrome", x+sx*(tw/2-.12), .19, z+sz*(td/2-.12), .05, h, .05) for sx in (-1, 1) for sz in (-1, 1)]
    def plinth(x, z, r=.75): m.cyl("panel_light", x, .19, z, r, .16, 28); m.lathe("accent_glow", [(r+.01,.2),(r+.04,.23),(r+.01,.26)], 28, cx=x, cz=z)
    if kind == "motors":
        for x in (-12.5, 0, 12.5): m.cyl("panel_light", x, .19, .5, 3.2, .14, 56); m.lathe("accent_glow", [(3.21,.2),(3.26,.26),(3.21,.32)], 56, cx=x, cz=.5)
        for sx in (-1, 1): m.box("seat_white", sx*8, .19, -f+3, 2.6, .42, .9); m.box("seat_white", sx*8, .6, -f+2.6, 2.6, .45, .2)
    if kind == "studio":
        for x in (-12, 0, 12): m.box("paint_bay", x-3, .2, 1, .1, .01, 9); m.box("paint_bay", x+3, .2, 1, .1, .01, 9); m.box("chrome", x-1.0, .19, 1, .35, .12, 5); m.box("chrome", x+1.0, .19, 1, .35, .12, 5); m.box("light", x, G-.25, 1, 5, .08, .3, bottom=True)
        for i in range(14): x = -16+i*2.4; m.lathe("tyre", [(.2,1.6),(.34,1.62),(.36,1.75),(.34,1.88),(.2,1.9)], 18, cx=x, cz=-f+1.4) ; m.cyl("rim", x, 1.62, -f+1.4, .2, .22, 14)
    if kind == "wear":
        for sx in (-1, 1):
            for z in (-4.5, .5): # rails with garments
                m.box("chrome", sx*(w/2-2.2), 1.62, z, .05, .05, 3.6); [m.box("chrome", sx*(w/2-2.2), .19, z+q*1.75, .05, 1.45, .05) for q in (-1, 1)]
                for i in range(15): m.box(C[int(r_.integers(6))], sx*(w/2-2.2), .72+.1*r_.random(), z-1.6+i*.23, .52, .86-.1*r_.random(), .07)
            table(sx*6.5, 1.5, 3, 1.3); [m.box(C[(i*5+j) % 6], sx*6.5-1.1+i*.55, 1.08+j*.07, 1.5+k*.35, .42, .06, .3) for i in range(5) for j in range(4) for k in (-1, 1)]
            [plinth(sx*x, f-2.2) for x in (5.6, 9.4, 13.2)]
    if kind == "juice":
        for sx in (-1, 1):
            m.box("panel_dark", sx*(w/2-1), .19, -1, 1, 2.7, 9); m.box("light", sx*(w/2-1), 2.9, -1, 1.02, .1, 9)
            for y in (.5, 1.15, 1.8, 2.35): m.box("chrome", sx*(w/2-1.52), y, -1, .3, .03, 8.8)
            table(sx*6, 2, 3.2, 1.4, "panel_light"); m.box("panel_light", sx*6, 1.08, 2, 1.6, .3, .8)
            for z in (5.5, 8): m.cyl("panel_light", sx*11, .19, z, .55, .95, 24, .5); [m.cyl("accent", sx*11+q, .19, z+.9, .22, .62, 16) for q in (-.6, .6)]
    if kind == "tech":
        for x in (-10, -3.6, 3.6, 10):
            for z in (-2.5, 3.2):
                table(x, z, 3.4, 1.2)
                for i in range(5): 
                    with m.push(x-1.35+i*.67, 1.09, z, 0, -28): m.box("dark", 0, 0, 0, .19, .36, .02); m.box("screen_b" if i % 2 else "screen", 0, .015, .012, .17, .33, .004)
    if kind == "plants":
        for sx in (-1, 1):
            for lv in range(3): m.box("wood_light", sx*(w/2-1.5+lv*.0)-sx*lv*.55, .19, -1, .55, 1.4-lv*.45, 9)
            for lv in range(3):
                for i in range(11): x, y, z = sx*(w/2-1.5)-sx*lv*.55, 1.59-lv*.45, -5+i*.8; m.cyl("pot", x, y, z, .15, .28, 12, .2); m.dome(("hedge","leaf")[(i+lv) % 2], x, y+.25, z, .28, .42, 9, 5); m.dome(("flower_pink","flower_yellow","flower_red")[(i+lv) % 3], x, y+.6, z, .1, .1, 6, 3)
            for x, z in ((5,0),(8.5,3),(5,5.5)): m.cyl("pot", sx*x, .19, z, .42, .75, 20, .55); m.cyl("wood", sx*x, .9, z, .06, 1.1, 8); [m.dome("hedge", sx*x+.3*sin(q*2.1), 1.7+.28*q, z+.3*cos(q*2.1), .5, .5, 9, 5) for q in range(4)]
    if kind == "books":
        for sx in (-1, 1):
            for x, z, ry in ((w/2-1, -4, 90), (w/2-1, 1, 90), (6, -2.5, 0), (6, 2.5, 0)):
                with m.push(sx*x, .19, z, ry):
                    m.box("wood_light", 0, 0, 0, 4.2, 2.3, .06); [m.box("wood_light", q*2.1, 0, 0, .06, 2.3, .62) for q in (-1, 1)]
                    for lv in range(5):
                        m.box("wood_light", 0, lv*.45+.08, 0, 4.2, .04, .62)
                        for sd in (-1, 1):
                            q = -2.0
                            while q < 1.95: t = r_.uniform(.055, .11); m.box(C[int(r_.integers(6))], q, lv*.45+.12, sd*.17, t, r_.uniform(.24, .33), .2); q += t+.006
            table(sx*11.5, 6.5, 2.4, 1.2); [m.box(C[(i+j) % 6], sx*11.5-.8+i*.4, 1.08+j*.05, 6.5, .3, .045, .42) for i in range(5) for j in range(5)]
    if kind == "lab":
        plinth(0, 2, 2.0); m.lathe("holo", [(.0,1.0),(.9,1.5),(1.25,2.3),(.9,3.1),(0,3.6)], 24, cz=2); m.lathe("accent_glow", [(1.5,2.28),(1.56,2.31),(1.5,2.34)], 48, cz=2)
        for sx in (-1, 1):
            for z in (-3.5, 3):
                x = sx*10; table(x, z, 4, 1.5, "panel_light"); m.box("screen", x-1, 1.1, z-.3, .9, .55, .04); m.box("screen_b", x+.1, 1.1, z-.3, .9, .55, .04)
                m.cyl("panel_light", x+1.4, 1.08, z, .22, .25, 16); 
                with m.push(x+1.4, 1.33, z, 0, 0, sx*22): m.box("seat_white", 0, 0, 0, .2, .85, .2); m.cyl("accent", 0, .8, 0, .14, .16, 12); m.push(0, .9, 0, 0, 0, -sx*70); m.box("seat_white", 0, 0, 0, .16, .7, .16); m.cyl("chrome", 0, .7, 0, .05, .22, 8); m.box("dark", -.07, .9, 0, .04, .16, .08); m.box("dark", .07, .9, 0, .04, .16, .08); m.stack.pop()
    if kind == "agency":
        for x in (-10, -5, 5, 10):
            table(x, 0, 2.6, 1.3, "wood_light"); m.box("dark", x, 1.09, -.25, 1.1, .62, .04); m.box("screen", x, 1.13, -.226, 1.04, .54, .01); m.cyl("seat", x, .19, 1.1, .3, .5, 16); m.box("seat", x, .7, 1.35, .5, .6, .08)
        for sx in (-1, 1): m.box("accent", sx*13, .19, 6.5, 2.2, .42, 1); m.box("accent", sx*13, .6, 6.95, 2.2, .45, .2)
    if kind == "homes":
        for x in (-8.5, 8.5):
            m.box("panel_light", x, .19, 1.5, 5.4, .8, 3.8); m.box("lawn", x, .99, 1.5, 5.2, .02, 3.6); m.box("glass_clear", x, 1.0, 1.5, 5.3, .9, 3.7)
            for i in range(9):
                for j in range(6): m.box(("panel_light","cream","glass")[(i*3+j) % 3], x-2.2+i*.55, 1.01, 0+j*.6, .32, .08+.55*r_.random()**2, .32) if (i, j) != (4, 3) else None
        for sx in (-1, 1): table(sx*13.4, -3, 2.2, 1.1); m.cyl("seat", sx*13.4, .19, -1.9, .3, .5, 14); m.box("screen", sx*13.4, 1.1, -3, .8, .5, .04)
LM.update(HOLY)
if __name__ == "__main__":
    import sys
    for n, f in LM.items():
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        m = Mesh(); f(m); print(n, write_glb(os.path.join(OUT, n + ".glb"), [(n, m, (0,0,0))]))
