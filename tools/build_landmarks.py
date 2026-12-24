"""Models Colombo landmarks from their real proportions. Front faces +Z."""
import math, os, numpy as np
from meshlib import Mesh, write_glb
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "landmarks"); os.makedirs(OUT, exist_ok=True)
sin, cos, pi = math.sin, math.cos, math.pi
LM = {}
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
    for i, (w, d) in enumerate(((36,64),(33,61),(30,58))): m.box("stone", 0, i*.6, 0, w, .6, d)
    m.stairs("stone", 0, 0, 33, 14, 1.8, 6, 7)
    for x in (-13,-8.2,8.2,13):
        for z in np.linspace(-26, 26, 12):
            m.box("sandstone", x, 1.8, z, 1.3, 1, 1.3); m.lathe("sandstone", [(.62,2.8),(.5,3.4),(.5,6.6),(.62,6.9),(.75,7.1),(.95,7.5),(1.15,8.1)], 8, cx=x, cz=z); m.box("sandstone", x, 8.1, z, 2.5, .5, 1.2)
    m.box("sandstone", 0, 8.6, 0, 31, .9, 57)
    with m.push(0, 9.5, 0, 90): m.hip("roof_tile", 0, 0, 0, 57, 31, 4.2, 40, 1.6)
    m.box("sandstone", 0, 12.4, 0, 15, 2.6, 41)
    with m.push(0, 15, 0, 90): m.gable("roof_tile", 0, 0, 0, 42, 16, 5.2, "sandstone", 1.6)
    for z in (-22.5, 22.5): m.cyl("gold", 0, 20, z*.95, .25, 1.6, 8, .05)
    for sx in (-1, 1):   # guardian lions
        for z in np.linspace(-27, 27, 6):
            with m.push(sx*20.5, 0, z, sx*90):
                m.box("sandstone", 0, 0, 0, 1.6, 1.2, 2.6); m.lathe("sandstone", [(.55,1.2),(.62,1.7),(.5,2.3),(.42,2.7)], 10, cz=-.1); m.dome("sandstone", 0, 2.5, .35, .62, .8, 12); m.cyl("sandstone", .3, 1.2, .8, .17, 1.2, 8); m.cyl("sandstone", -.3, 1.2, .8, .17, 1.2, 8)

@lm
def old_parliament(m):
    m.box("sandstone", 0, 0, 0, 84, 3.4, 34); m.stairs("sandstone", 0, 0, 21.5, 40, 3.4, 9, 14); m.box("f_colonial", 0, 3.4, -2, 78, 14.4, 26, top="roof")
    m.columns("sandstone", [(x, 14.6) for x in np.linspace(-37, 37, 18)], 3.4, 13, .85, 18); m.box("sandstone", 0, 16.4, 0, 82, 2.4, 33.5, top="roof"); m.box("sandstone", 0, 18.8, 0, 80, 1, 31.5, top="roof")
    m.box("sandstone", 0, 18.8, 8, 26, 5.4, 16, top="roof"); 
    for x in np.linspace(-10, 10, 6): m.box("copper", x, 19.5, 16.2, 2.2, 3.4, .5)
    m.cyl("metal", 0, 24, 6, .14, 12, 8)

@lm
def fort_station(m):
    m.box("f_station", 0, 0, 0, 118, 8.4, 18, top="roof")
    for x in (-50, 0, 50): m.box("cream", x, 0, 1, 18, 12.4, 20, top="roof"); m.box("trim", x, 12.4, 1, 19.4, .6, 21.4, top="roof"); m.arcade("cream", x-8, x+8, 0, 12.4, 6, 3); m.box("trim", x, 13, 10.5, 9, 1.8, .6)
    for a, b in ((-41,-9),(9,41)): m.arcade("cream", a, b, 0, 13, 5, 7, 1); m.box("roof_metal", (a+b)/2, 5.35, 11, 33, .25, 5.2)
    m.cyl("white", 0, 9.6, 11.1, 0, .01); 
    with m.push(0, 10, 11.3, 0, 90): m.cyl("white", 0, 0, 0, 1.3, .25, 24)
    for k in range(3): m.gable("roof_metal", 0, 7.5, -16-k*12, 118, 11, 2.2, "trim"); [m.cyl("metal", x, 0, -10.5-k*12, .18, 7.5, 8) for x in range(-56, 57, 8)]

@lm
def red_mosque(m):
    # candy striped brick courses
    def st(x, z, w, d, y, h):
        n = int(h/.8)
        for i in range(n): m.box("brick_red" if i % 2 else "white", x, y+i*.8, z, w, .8, d)
    st(0, 0, 24, 28, 0, 14.4); 
    for x in np.linspace(-9.6, 9.6, 5):
        for y in (1, 5.4, 9.8): m.box("dark", x, y, 14.05, 2.3, 2.7, .1); m.lathe("dark", [(1.15,0),(0,.01)], 12) if 0 else None; m.box("white", x, y+2.7, 14.1, 2.7, .35, .3)
    for x, z in ((-12,14),(12,14),(-12,-14),(12,-14),(-4.4,14.4),(4.4,14.4)):
        H = 24 if abs(x) < 5 else 20
        n = int(H/.8)
        for i in range(n): m.lathe("brick_red" if i % 2 else "white", [(1.3,i*.8),(1.3,i*.8+.8)], 12, cx=x, cz=z)
        m.lathe("white", [(1.3,n*.8),(1.9,n*.8+.4),(1.9,n*.8+.8),(1.2,n*.8+.8)], 12, cx=x, cz=z); m.columns("white", [(x+sin(a), z+cos(a)) for a in np.linspace(0, 2*pi, 7)[:-1]], n*.8+.8, 2.2, .16, 6, False); m.dome("brick_red", x, n*.8+3, z, 1.5, 2, 16, 10, .3); m.cyl("gold", x, n*.8+5.4, z, .07, 1.4, 6)
    for x, z, r in ((0,8,3.8),(-7,-3,2.8),(7,-3,2.8),(0,-8,3)):
        m.cyl("white", x, 14.4, z, r, 2.4, 24); m.dome("brick_red", x, 16.8, z, r*1.05, r*1.35, 28, 14, .3); m.cyl("gold", x, 16.8+r*1.66, z, .1, 1.8, 6)
    st(0, 15, 8, 2, 0, 18.4); m.box("dark", 0, 0, 16.05, 3.4, 5, .1); m.box("clock", 0, 13.4, 16.06, 2.4, 2.4, .1)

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
        tower(m, x, 0, 30, 30, 134, "f_glass", 7, 16); m.lathe("f_glass", [(12,150),(12,156)], 8); m.prism("concrete", [(x-9,-9),(x+9,-9),(x+9,9),(x-9,9)], 150, 7, "roof"); m.cyl("metal", x, 157, 0, .25, 18, 8)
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
    m.box("f_colonial", 0, 0, 0, 92, 15, 22, top="roof"); m.hip("roof_tile", 0, 15, 0, 92, 22, 5)
    for x in (-42, 0, 42): m.box("f_colonial", x, 0, 1.5, 15, 18, 27); m.hip("roof_tile", x, 18, 1.5, 15, 27, 5.5, 2)
    for a, b in ((-34,-8),(8,34)):
        for y in (0, 4.6, 9.2): m.arcade("white", a, b, y, 14.5, 4.4, 8, 3, y > 0)
    m.arcade("white", -7, 7, 0, 18.5, 5.4, 3, 4); m.box("white", 0, 5.8, 16.6, 15, .8, 5)
@lm
def one_galle_face(m):
    m.box("f_glass", 0, 0, 4, 108, 24, 46, top="roof"); m.box("light", 0, 23.4, 27.1, 100, .5, .2)
    for x, h in ((-38,112),(38,112)): tower(m, x, -4, 24, 26, h, "f_apt", 2, 24)
    tower(m, 0, -8, 36, 24, 88, "f_glass", 5, 24)
@lm
def cinnamon_life(m):
    m.box("f_apt", 0, 0, 0, 100, 26, 58, top="roof")
    # terraced hotel mass with shifted window blocks
    for i in range(9): w = 62 - i*4.5; m.box("f_apt", -14 + (3 if i % 2 else -3), 26+i*9, 0, w, 9, 30 - (i % 3)*2, top="roof")
    tower(m, 36, -10, 22, 24, 92, "f_glass", 2, 26); tower(m, 36, 18, 22, 18, 74, "f_apt", 2, 26)
@lm
def altair(m):
    # straight tower with a second tower leaning into it
    m.box("f_glass", 0, 0, 0, 70, 14, 44, top="roof"); m.box("f_apt", 16, 14, 0, 26, 226, 30, top="roof"); m.box("white", 29.2, 14, 0, .8, 228, 30.6); m.box("white", 16, 240, 0, 27, 3, 31)
    n = 44
    for i in range(n):
        y = 14 + i*4.4; x = -26 + 27.5*(i/n); 
        if y > 206: break
        m.box("f_apt", x, y, 0, 22, 4.0, 26); m.box("white", x, y+4.0, 0, 23.4, .4, 27.4)
@lm
def seema_malaka(m):
    m.box("concrete", 0, -.6, 0, 60, 1.1, 32)
    for x, w, d, h in ((0,20,20,5.2),(-21,12,14,4.2),(21,12,14,4.2)):
        m.box("stone", x, .5, 0, w, .5, d); m.columns("wood", [(x+sx*(w/2-1.2), z) for sx in (-1,1) for z in np.linspace(-d/2+1.2, d/2-1.2, 5)] + [(x+q, sz*(d/2-1.2)) for sz in (-1,1) for q in np.linspace(-w/4, w/4, 3)], 1, h-1, .2, 8, False)
        m.hip("roof_blue", x, h, 0, w, d, 2.6, max(1, w-d), 1.6); m.hip("roof_blue", x, h+2.2, 0, w*.55, d*.55, 3, .5, .8); m.cyl("gold", x, h+5, 0, .22, 1.6, 8, .03)
    for x in np.linspace(-28, 28, 15):
        with m.push(x, .5, 15): buddha(m, .8)
    m.box("concrete", 0, -.4, 21, 3.4, .8, 12)
def buddha(m, s, mat="gold"):
    with m.push(sc=s):
        m.lathe("stone", [(1.1,0),(1.1,.35),(.95,.5)], 14); m.lathe(mat, [(1.0,.5),(1.05,.7),(.8,.92),(.5,1.0)], 16, lambda a, t: 1+.18*abs(sin(a))); m.lathe(mat, [(.5,.95),(.46,1.3),(.55,1.75),(.42,2.0),(.16,2.1),(.15,2.2)], 14, lambda a, t: 1-.25*abs(cos(a))); m.lathe(mat, [(.15,2.15),(.26,2.3),(.28,2.5),(.22,2.7),(.12,2.8),(.09,2.92),(0,3.0)], 14)
@lm
def gangaramaya(m):
    m.box("stone", 0, 0, 0, 44, .5, 44); m.lathe("white", [(9,.5),(9,1.3),(8.4,1.3),(8.4,2),(7.8,2),(7.8,2.7)], 48, cx=-10, cz=-9); m.dome("dome_white", -10, 2.7, -9, 7.2, 7.4, 48, 14); m.box("white", -10, 9.9, -9, 3, 1.8, 3); m.lathe("gold", [(1.2,11.7),(.8,13.5),(.5,15.5),(.2,17.5),(0,18.6)], 16, cx=-10, cz=-9)
    m.box("cream", 11, .5, -6, 18, 7, 24); m.hip("roof_tile", 11, 7.5, -6, 18, 24, 3.2, 2, 1.4); m.box("cream", 11, 9.2, -6, 9, 2.6, 14); m.hip("roof_tile", 11, 11.8, -6, 9, 14, 3, 1, 1.2)
    m.columns("wood", [(1.4, z) for z in np.linspace(-17, 5, 7)], .5, 6.6, .28, 10)
    with m.push(-10, .5, 9): buddha(m, 2.1)
    m.box("wood", 0, 0, 22, 9, .3, 1); [m.box("cream", x, 0, 22, 1.4, 6, 1.4) for x in (-4.6,4.6)]; m.box("cream", 0, 5, 22, 10.6, 1, 1.2); m.hip("roof_tile", 0, 6, 22, 10.6, 2.6, 1.8, 6)
    for a in np.linspace(0, 2*pi, 9)[:-1]:
        with m.push(-10+sin(a)*12.5, .5, -9+cos(a)*12.5, math.degrees(a)): buddha(m, .55)
@lm
def nelum_pokuna(m):
    m.lathe("water", [(37,.3),(0,.3)], 64); m.lathe("stone", [(38,0),(38,.5),(36.6,.5),(36.6,.2)], 64); m.box("stone", 0, 0, 32, 12, .5, 14)
    m.lathe("glass", [(24,.3),(25,12),(23,19)], 64)
    for k in range(8):   # eight petal tiers inspired by the stone lotus pond
        a = 2*pi*k/8
        for t, (r, w, h) in enumerate(((31,24.5,5),(29,22,9.5),(26.5,19,14),(23.5,16,18.5))):
            with m.push(0, 0, 0, math.degrees(a)):
                T = np.linspace(-1, 1, 13)
                for u, v in zip(T, T[1:]):
                    f = lambda q: (q*w/2, h, r*cos(q*.52) + 2.2*cos(q*pi/2))
                    p, q = f(u), f(v); m.quad("white", (p[0],h-1.0,p[2]),(q[0],h-1.0,q[2]),q,p); m.quad("white", p, q, (q[0]*.55,h+.15,q[2]*.6), (p[0]*.55,h+.15,p[2]*.6)); m.quad("white", (q[0],h-1,q[2]),(p[0],h-1,p[2]),(p[0]*.7,h-1,p[2]*.75),(q[0]*.7,h-1,q[2]*.75))
    m.lathe("white", [(18,18),(17,21),(0,22)], 48); m.box("dark", 0, .5, 25.2, 9, 4.6, .3)
@lm
def national_museum(m):
    m.box("stone", 0, 0, 0, 94, 1, 26); m.box("f_colonial", 0, 1, -2, 92, 12, 18, top="roof"); m.box("white", 0, 13, -2, 93.4, 1, 19.4, top="roof")
    for a, b in ((-38,-9),(9,38)):
        for y in (1, 7): m.arcade("white", a, b, y, 10.5, 5.6, 8, 3.4, y > 1)
    for x in (-42, 42): m.box("f_colonial", x, 1, 1, 9, 13.4, 24, top="roof"); m.box("white", x, 14.4, 1, 10, .9, 25, top="roof")
    m.box("white", 0, 1, 2, 17, 14.6, 20, top="roof"); m.arcade("white", -8, 8, 1, 15, 6, 3, 4); m.arcade("white", -8, 8, 7.4, 14, 5.4, 3, 2.6, True); m.box("white", 0, 15.6, 2, 18.4, 1.1, 21.4, top="roof"); m.stairs("stone", 0, 0, 18, 14, 1, 5, 5)
@lm
def galle_face_pier(m):
    m.box("wood", 0, .9, 0, 6, .3, 56, bottom=True)
    for z in range(-26, 28, 6):
        for x in (-2.7, 2.7): m.cyl("concrete", x, -6, z, .3, 7, 10); m.box("metal", x*1.05, 1.2, z, .08, 1.1, .08)
        m.box("light", 2.8, 2.3, z, .22, .3, .22)
    for x in (-2.84, 2.84): m.box("metal", x, 2.2, 0, .07, .07, 56); m.box("metal", x, 1.75, 0, .04, .04, 56)
@lm
def shop_vehicle_center(m): shop(m, 38, 24, 9, "glass_clear")
@lm
def shop_property_center(m): shop(m, 28, 22, 16, "f_glass")
@lm
def shop_clothing_center(m): shop(m, 30, 22, 11, "glass_clear")
@lm
def shop_customization_center(m): shop(m, 36, 24, 8, "glass_clear", True)
def shop(m, w, d, h, front, bays=False):
    m.box("tile_floor", 0, 0, 0, w+6, .14, d+14); m.box("white", 0, .14, -d/2, w, h, .5); [m.box("white", sx*w/2, .14, 0, .5, h, d) for sx in (-1, 1)]
    m.box("white", 0, h, 1, w+2.5, .9, d+4, bottom=True, top="roof"); m.box("brand", 0, h+.12, d/2+3.02, w+2.52, .5, .06); m.box("light", 0, h-.08, d/2+1.4, w, .1, .4, bottom=True)
    if bays:
        for i in range(4): x = -w/2 + w*(i+.5)/4; m.box("metal", x, h-1.6, d/2, w/4-1, 1.4, .3); m.box("brand", x-w/8, .14, d/2, .5, h, .6); m.box("paint_bay", x, .15, 0, 4, .03, 9)
    else:
        n = int(w/4)
        for i in range(n+1): m.box("metal", -w/2 + w*i/n, .14, d/2, .14, h-.2, .2)
        for i in range(n):
            if i != n//2: m.box(front, -w/2 + w*(i+.5)/n, .14, d/2, w/n-.14, h-.2, .05)
    for i in range(3): m.box("light", -w/3 + i*w/3, h-.12, 0, w/5, .08, .5, bottom=True)
    m.box("wood", 0, .14, -d/2+3, 6, 1.1, 1.2); m.box("brand", 0, 2.4, -d/2+.3, 8, 2.4, .08)
    for sx in (-1, 1): m.cyl("stone", sx*(w/2+1.6), .14, d/2+4, .7, .8, 16, .85); m.dome("leaf", sx*(w/2+1.6), .9, d/2+4, .95, 1.2, 12, 6)
if __name__ == "__main__":
    for n, f in LM.items():
        m = Mesh(); f(m); print(n, write_glb(os.path.join(OUT, n + ".glb"), [(n, m, (0,0,0))]))
