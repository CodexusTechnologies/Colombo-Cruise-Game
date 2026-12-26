"""Furniture, appliances, lighting and decoration for the player's homes.
Origin is the middle of the footprint on the floor, front faces +Z. Wall pieces
have their back at z = 0 and their origin at the height they hang from."""
import os, sys, math, json, numpy as np
from meshlib import Mesh, write_glb
from build_vehicles import loft, tube
from bikes import ell, curve
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "home"); os.makedirs(OUT, exist_ok=True)
pi, sin, cos = math.pi, math.sin, math.cos; I = {}; R = np.random.default_rng(11)
def it(f): I[f.__name__] = f; return f
def pu(m, *a): m.push(*a)
def pad(m, mat, x, y, z, w, h, d, r=.05, p=6):   # soft edged cushion
    loft(m, mat, [(z-d/2,x,y+h/2,w/2-r,h/2-r*.8),(z-d/2+r*.35,x,y+h/2,w/2-r*.3,h/2-r*.25),(z-d/2+r,x,y+h/2,w/2,h/2),(z+d/2-r,x,y+h/2,w/2,h/2),(z+d/2-r*.35,x,y+h/2,w/2-r*.3,h/2-r*.25),(z+d/2,x,y+h/2,w/2-r,h/2-r*.8)], 28, p)
def legs(m, mat, w, d, h, r=.022, in_=.07, y=0): [m.cyl(mat, sx*(w/2-in_), y, sz*(d/2-in_), r*.7, h, 12, r) for sx in (-1,1) for sz in (-1,1)]
def screen(m, x, y, z, w, h, mat="tv_on"): m.quad(mat, (x-w/2,y,z),(x+w/2,y,z),(x+w/2,y+h,z),(x-w/2,y+h,z), uv=[(0,1),(1,1),(1,0),(0,0)])
def sofa_(m, w, seats, fab="fabric", d=.92):
    pad(m, fab, 0, .12, 0, w, .22, d, .05, 9); pad(m, fab, 0, .30, -d/2+.12, w, .50, .22, .07, 6); [pad(m, fab, sx*(w/2-.10), .16, .02, .20, .46, d-.04, .06, 5) for sx in (-1,1)]; iw = (w-.42)/seats
    for i in range(seats): x = -w/2+.21+iw*(i+.5); pad(m, fab, x, .33, .09, iw-.015, .15, d-.30, .05, 5); m.push(x, .47, -d/2+.30, 0, -14); pad(m, fab, 0, 0, 0, iw-.04, .42, .16, .06, 4); m.stack.pop()
    legs(m, "wood_dark", w, d, .13, .025)
@it
def sofa(m): sofa_(m, 2.15, 3); [pu(m, x, .50, .05, a, -24) or pad(m, "fabric2", 0, 0, 0, .42, .40, .13, .07, 3.2) or m.stack.pop() for x, a in ((-.72, 18), (.74, -16))]
@it
def armchair(m): sofa_(m, .95, 1, "fabric", .88)
@it
def corner_sofa(m):
    m.push(-.25, 0, -.35); sofa_(m, 2.5, 3); m.stack.pop(); m.push(1.12-.0, 0, .55); pad(m, "fabric", 0, .12, 0, .95, .22, 1.35, .05, 9); pad(m, "fabric", 0, .33, .02, .88, .15, 1.28, .05, 5); legs(m, "wood_dark", .95, 1.35, .13); m.stack.pop(); m.push(-1.0, .5, -.3, 18, -24); pad(m, "fabric2", 0, 0, 0, .42, .4, .13, .07, 3.2); m.stack.pop()
@it
def coffee_table(m): loft(m, "wood_warm", [(-.32,0,.40,.58,.018),(-.30,0,.40,.60,.02),(.30,0,.40,.60,.02),(.32,0,.40,.58,.018)], 24, 5); legs(m, "wood_dark", 1.1, .56, .385, .022); m.box("wood_warm", 0, .15, 0, .96, .018, .42); [m.box(c, -.22, .42+i*.025, .02, .24-.01*i, .024, .17) for i, c in enumerate(("cloth_d","cloth_f","cloth_b"))]; m.lathe("ceramic", [(.05,.42),(.09,.46),(.07,.56),(.04,.60)], 18, cx=.3)
@it
def dining_set(m):
    loft(m, "wood_warm", [(-.45,0,.745,.82,.018),(-.43,0,.745,.85,.02),(.43,0,.745,.85,.02),(.45,0,.745,.82,.018)], 24, 6); [tube(m, "metal_black", [(sx*.7,0,sz*.34),(sx*.62,.73,sz*.28)], .02) for sx in (-1,1) for sz in (-1,1)]
    for x, z, a in ((-.42,-.72,0),(.42,-.72,0),(-.42,.72,180),(.42,.72,180)):
        with m.push(x, 0, z, a): pad(m, "fabric2", 0, .43, 0, .44, .06, .43, .03, 4); [tube(m, "wood_dark", [(sx*.19,0,sz*.18),(sx*.17,.44,sz*.16)], .014) for sx in (-1,1) for sz in (-1,1)]; [tube(m, "wood_dark", [(sx*.17,.44,-.17),(sx*.18,.86,-.24)], .013) for sx in (-1,1)]; m.push(0, .62, -.225, 0, -8); pad(m, "fabric2", 0, 0, 0, .42, .26, .035, .016, 4); m.stack.pop()
    [m.lathe("ceramic", [(.02,.766),(.10,.77),(.13,.785)], 22, cx=x, cz=z) for x in (-.42,.42) for z in (-.24,.24)]; m.lathe("glass_clear", [(.05,.766),(.07,.80),(.05,.95),(.035,.98)], 16)
def bed_(m, w, l=2.05):
    m.box("wood_warm", 0, .10, 0, w+.08, .22, l); m.push(0, .10, -l/2-.03); pad(m, "fabric2", 0, 0, 0, w+.16, 1.02, .10, .04, 9); m.stack.pop(); pad(m, "linen", 0, .30, .02, w, .24, l-.10, .06, 8); pad(m, "fabric", 0, .47, .32, w+.05, .10, l*.62, .05, 9); pad(m, "linen", 0, .50, -.33, w+.05, .085, .28, .04, 9); n = 2 if w > 1.2 else 1
    for i in range(n): x = (i-(n-1)/2)*w*.5; m.push(x, .55, -l/2+.32, 0, -28); pad(m, "linen", 0, 0, 0, w/n*.82, .16, .42, .07, 3); m.stack.pop()
    legs(m, "wood_dark", w, l, .12, .03)
@it
def bed_double(m): bed_(m, 1.62)
@it
def bed_single(m): bed_(m, .98, 1.98)
@it
def night_table(m): m.box("wood_warm", 0, .16, 0, .46, .36, .38); [m.box("wood_dark", 0, .19+i*.17, .192, .42, .145, .012) or m.box("brass", 0, .255+i*.17, .20, .12, .014, .014) for i in (0,1)]; legs(m, "wood_dark", .46, .38, .17, .018, .05)
@it
def wardrobe(m):
    m.box("wood_warm", 0, .05, 0, 1.8, 2.12, .60); m.box("wood_dark", 0, 0, -.02, 1.74, .06, .54); m.box("wood_dark", 0, 2.17, 0, 1.86, .04, .64)
    for i in range(4): x = -.675+i*.45; m.box("mirror" if i in (1,2) else "wood_light2", x, .09, .305, .435, 2.04, .018); m.box("brass", x+(.18 if i % 2 == 0 else -.18), .95, .325, .014, .28, .018)
@it
def bookshelf(m):
    [m.box("wood_warm", sx*.58, 0, 0, .03, 2.0, .32) for sx in (-1,1)]; m.box("wood_dark", 0, 0, -.15, 1.16, 2.0, .015)
    for lv in range(6):
        m.box("wood_warm", 0, lv*.385+.03, 0, 1.16, .028, .31)
        if lv == 5: break
        q = -.52
        while q < .42 if lv != 2 else q < -.05: t = R.uniform(.022,.05); m.box(["cloth_a","cloth_b","cloth_c","cloth_d","cloth_e","cloth_f","fig_a","fig_d"][int(R.integers(8))], q, lv*.385+.058, .0, t, R.uniform(.20,.30), .2); q += t+.003
    m.lathe("ceramic", [(.05,.83),(.10,.90),(.08,1.0),(.04,1.06)], 16, cx=.28)
@it
def desk(m): m.box("wood_warm", 0, .72, 0, 1.4, .035, .66); [m.box("metal_black", sx*.66, 0, 0, .04, .72, .60) for sx in (-1,1)]; m.box("wood_dark", .42, .50, .02, .42, .21, .54); [m.box("brass", .42, .59, .30, .14, .014, .014)]; m.box("metal_black", 0, .755, -.18, .24, .012, .18); m.box("metal_black", 0, .76, -.22, .04, .16, .03); m.box("metal_black", 0, .90, -.20, .66, .39, .03); screen(m, 0, .91, -.184, .64, .37); m.box("trim_dark", -.02, .757, .10, .42, .018, .14); m.box("trim_dark", .30, .757, .12, .06, .025, .10)
@it
def office_chair(m): [tube(m, "metal_black", [(0,.10,0),(sin(a)*.30,.06,cos(a)*.30)], .018) or m.cyl("trim_dark", sin(a)*.30, 0, cos(a)*.30, .028, .055, 10) for a in np.linspace(0,2*pi,6)[:-1]]; m.cyl("chrome", 0, .08, 0, .028, .34, 12); pad(m, "seat", 0, .42, .02, .50, .09, .50, .04, 4); m.push(0, .54, -.22, 0, -9); pad(m, "seat", 0, 0, 0, .46, .60, .07, .03, 4); m.stack.pop(); [tube(m, "metal_black", curve([(sx*.24,.45,-.1),(sx*.30,.55,-.08),(sx*.30,.66,-.02)]), .014) or m.box("trim_dark", sx*.30, .66, .02, .07, .03, .26) for sx in (-1,1)]
def counter(m, w, x=0): m.box("lacquer", x, .10, 0, w, .76, .58); m.box("trim_dark", x, 0, -.03, w, .10, .50); m.box("marble", x, .86, .01, w+.01, .035, .62); n = max(1, round(w/.6)); [m.box("lacquer", x-w/2+w*(i+.5)/n, .12, .292, w/n-.012, .72, .018) or m.box("brass", x-w/2+w*(i+.5)/n, .77, .308, w/n*.5, .014, .016) for i in range(n)]
@it
def kitchen(m):
    counter(m, 2.4); m.box("trim_dark", -.62, .893, 0, .56, .008, .48); [m.lathe("metal", [(.085,.902),(.07,.905),(.03,.903)], 20, cx=-.62+dx, cz=dz) for dx in (-.13,.13) for dz in (-.11,.11)]; m.box("chrome", .55, .89, 0, .52, .010, .40); m.box("metal", .55, .80, 0, .44, .10, .32, top="metal"); m.box("trim_dark", .55, .896, 0, .42, .004, .30); tube(m, "chrome", curve([(.55,.9,-.18),(.55,1.18,-.18),(.55,1.24,-.10),(.55,1.18,-.03)]), .013)
    m.box("tile_floor", 0, .895, -.285, 2.4, .56, .012); [m.box("lacquer", x, 1.50, -.12, w-.01, .68, .34) or m.box("light", x, 1.488, -.10, w*.8, .010, .03, bottom=True) for x, w in ((-1.03+.0,.34),(.0,.62),(.61,.60),(1.05,.30))]; m.box("metal", -.62, 1.55, -.10, .50, .08, .40, bottom=True); m.box("metal", -.62, 1.63, -.2, .24, .55, .2)
@it
def kitchen_island(m): counter(m, 1.8); [pu(m, x, 0, .62) or m.cyl("metal_black", 0, 0, 0, .18, .02, 22) or m.cyl("metal_black", 0, 0, 0, .022, .64, 10) or pad(m, "fabric2", 0, .64, 0, .38, .07, .38, .03, 3) or m.stack.pop() for x in (-.5,.5)]; m.lathe("ceramic", [(.05,.895),(.17,.93),(.19,.98),(.17,.975),(.05,.92)], 24, cx=.4); [ell(m, c, (.4+dx,.99,dz), .045,.045,.045, 12, 6) for c, dx, dz in (("fig_d",-.06,.02),("red",.05,.04),("fig_c",.0,-.06))]
@it
def bath_tub(m): m.lathe("ceramic", [(.30,.06),(.36,.30),(.40,.56),(.42,.58),(.40,.585),(.36,.54),(.30,.20),(0,.16)], 40, lambda a, t: 1/math.sqrt((sin(a)/2.0)**2+cos(a)**2)); tube(m, "chrome", curve([(0,0,-.50),(0,.78,-.50),(0,.86,-.42),(0,.82,-.30)]), .016); [m.cyl("brass", sx*.55, 0, sz*.18, .03, .08, 10) for sx in (-1,1) for sz in (-1,1)]
@it
def rug(m): m.lathe("rug", [(1.35,.0),(1.36,.012),(0,.014)], 4, lambda a, t: 1.0) if 0 else m.box("rug", 0, 0, 0, 2.6, .014, 1.8); [m.box("rug2", 0, .0145, sz*z, 2.6-.2*k, .001, .05) for k, z in enumerate((.82,.70)) for sz in (-1,1)]; [m.box("rug2", sx*x, .0145, 0, .05, .001, 1.69) for x in (1.22,1.10) for sx in (-1,1)]; [m.cyl("rug2", (i-1.5)*.55, .013, 0, .20, .0028, 4) for i in range(4)]
@it
def round_rug(m): [m.cyl(c, 0, 0, 0, r, h, 48) for c, r, h in (("rug",1.1,.012),("rug2",.92,.0135),("rug",.80,.015),("rug2",.40,.0165),("rug",.30,.018))]
@it
def side_board(m): m.box("wood_warm", 0, .16, 0, 1.8, .52, .42); [m.box("wood_light2", -.675+i*.45, .19, .213, .435, .46, .014) or m.box("brass", -.675+i*.45, .59, .224, .16, .012, .014) for i in range(4)]; legs(m, "metal_black", 1.8, .42, .17, .016)
@it
def juice_bar(m):
    m.box("juice_green", 0, 0, 0, 1.6, 1.02, .5); m.box("marble", 0, 1.02, .02, 1.72, .04, .62); [m.box("wood_warm", -.7+i*.2, .06, .256, .15, .9, .02) for i in range(8)]; m.lathe("glass_clear", [(.07,1.17),(.10,1.42)], 18, cx=-.5); m.lathe("fig_d", [(.065,1.18),(.088,1.33),(0,1.33)], 18, cx=-.5); m.box("metal", -.5, 1.06, 0, .20, .11, .20); [m.cyl(["fig_d","red","fig_c","fig_e"][i], .05+i*.16, 1.06, .02, .033, .115, 14) or m.cyl("chrome", .05+i*.16, 1.175, .02, .031, .006, 14) for i in range(4)]
# electrical, from CT Electronics
@it
def floor_lamp(m): m.cyl("metal_black", 0, 0, 0, .16, .02, 28); m.cyl("metal_black", 0, .02, 0, .012, 1.42, 10); m.lathe("lamp_shade", [(.23,1.30),(.17,1.62)], 32); m.lathe("lamp_shade", [(.165,1.62),(.225,1.30)], 32); m.dome("lamp_core", 0, 1.42, 0, .05, .07, 14, 6)
@it
def table_lamp(m): m.lathe("ceramic", [(.07,0),(.09,.06),(.05,.20),(.02,.26)], 22); m.lathe("lamp_shade", [(.15,.24),(.10,.42)], 26); m.lathe("lamp_shade", [(.098,.42),(.148,.24)], 26); m.dome("lamp_core", 0, .30, 0, .035, .05, 12, 5)
@it
def chandelier(m):   # origin at the ceiling
    m.cyl("brass", 0, -.04, 0, .09, .04, 24); m.cyl("brass", 0, -.62, 0, .012, .6, 8); m.lathe("brass", [(.02,-.74),(.06,-.70),(.04,-.62)], 18)
    for i in range(8): a = 2*pi*i/8; tube(m, "brass", curve([(0,-.68,0),(sin(a)*.22,-.78,cos(a)*.22),(sin(a)*.42,-.66,cos(a)*.42)]), .010); m.cyl("ceramic", sin(a)*.42, -.66, cos(a)*.42, .022, .08, 10); m.dome("lamp_core", sin(a)*.42, -.58, cos(a)*.42, .032, .06, 12, 5)
@it
def pendant(m): m.cyl("metal_black", 0, -.03, 0, .06, .03, 20); [m.cyl("metal_black", x, -l, 0, .005, l, 6) or m.lathe("metal_black", [(.03,-l),(.10,-l-.06),(.16,-l-.16)], 26, cx=x) or m.lathe("brass", [(.155,-l-.16),(.095,-l-.062),(.02,-l-.01)], 26, cx=x) or ell(m, "lamp_core", (x,-l-.12,0), .045,.05,.045, 14, 6) for x, l in ((-.4,.75),(0,.95),(.4,.75))]; m.box("metal_black", 0, -.03, 0, .95, .03, .05)
@it
def ceiling_fan(m): m.cyl("brass", 0, -.05, 0, .07, .05, 20); m.cyl("brass", 0, -.26, 0, .014, .22, 8); m.lathe("wood_dark", [(0,-.40),(.09,-.39),(.13,-.33),(.11,-.27),(.03,-.25)], 28); m.dome("lamp_core", 0, -.42, 0, .07, .03, 18, 4)
@it
def fan_blades(m):
    for i in range(5):
        with m.push(0, 0, 0, i*72): tube(m, "brass", [(0,0,.10),(0,0,.20)], .012); m.push(0, 0, .42, 0, 0, 10); loft(m, "wood_warm", [(-.24,0,0,.045,.005),(-.10,0,0,.065,.006),(.20,0,0,.070,.006),(.28,0,0,.05,.004)], 14, 4); m.stack.pop()
@it
def wall_light(m): m.box("brass", 0, -.06, .012, .07, .22, .024, bottom=True); tube(m, "brass", [(0,.02,.02),(0,.02,.10)], .010); m.lathe("lamp_shade", [(.05,-.02),(.075,.14)], 22, cz=.11); m.lathe("lamp_shade", [(.074,.14),(.049,-.02)], 22, cz=.11); m.dome("lamp_core", 0, .03, .11, .025, .05, 10, 5)
@it
def smart_panel(m): m.box("metal_black", 0, 0, .009, .26, .17, .018, bottom=True); screen(m, 0, .008, .0185, .244, .154, "screen"); [m.box("panel_light", .24, .0+i*.09, .007, .08, .08, .014, bottom=True) for i in (0,1)]
@it
def solar_battery(m): m.box("panel_light", 0, .12, .10, .62, 1.05, .20, bottom=True); m.box("accent_glow", 0, .95, .202, .30, .02, .006); m.box("metal_black", 0, .04, .09, .5, .08, .14); m.box("panel_dark", 0, 1.32, .08, .42, .34, .16, bottom=True); screen(m, 0, 1.44, .162, .2, .1, "screen"); tube(m, "trim_dark", [(0,1.17,.08),(0,1.32,.08)], .015)
# appliances, from EWOWE
@it
def tv(m): m.box("metal_black", 0, 0, .03, 1.24, .72, .04, bottom=True); screen(m, 0, .012, .0515, 1.215, .69); m.box("metal_black", 0, .3, .005, .3, .2, .02)
@it
def tv_wall(m): m.box("metal_black", 0, 0, .025, 1.92, 1.09, .03, bottom=True); screen(m, 0, .008, .041, 1.905, 1.072); m.box("trim_dark", 0, -.16, .05, 1.2, .08, .10, bottom=True)
@it
def fridge(m): m.box("steel", 0, .03, 0, .90, 1.80, .68); m.box("trim_dark", 0, 0, 0, .86, .03, .64); [m.box("steel", sx*.225, .74, .355, .442, 1.08, .03) or m.box("chrome", sx*.03, .95, .385, .018, .62, .022) for sx in (-1,1)]; [m.box("steel", 0, .05+i*.34, .355, .89, .33, .03) or m.box("chrome", 0, .33+i*.34, .385, .62, .018, .022) for i in (0,1)]; screen(m, .23, 1.22, .3712, .26, .40, "screen")
@it
def washer(m): m.box("panel_light", 0, .02, 0, .60, .83, .58); m.box("trim_dark", 0, .73, .292, .58, .10, .012); screen(m, .12, .75, .299, .18, .06, "screen"); m.push(0, .38, .292, 0, 90); m.lathe("chrome", [(.235,0),(.225,.03),(.185,.035)], 40); m.lathe("glass_dark", [(.185,.034),(.12,.02),(0,.012)], 36); m.stack.pop(); m.cyl("chrome", 0,0,0,.001,.001,3)
@it
def microwave(m): m.box("metal_black", 0, 0, 0, .52, .30, .38); m.box("glass_dark", -.06, .03, .192, .36, .24, .01); m.box("chrome", .13, .04, .205, .014, .22, .018); screen(m, .195, .21, .1915, .09, .05, "screen"); [m.cyl("chrome", 0,0,0,.001,.001,3)]
@it
def aircon(m): loft(m, "panel_light", [(.0,0,.14,.46,.135),(.12,0,.145,.46,.14),(.19,0,.155,.455,.115),(.215,0,.165,.44,.075)], 26, 6); m.box("trim_dark", 0, .012, .15, .78, .014, .10, bottom=True); screen(m, .30, .17, .2165, .07, .03, "screen")
@it
def speaker(m): pad(m, "metal_black", 0, 0, 0, .32, .95, .30, .03, 9); [pu(m, 0, y, .150, 0, 90) or m.lathe("trim_dark", [(r,.0),(r*.95,.012),(r*.55,-.012),(r*.3,.004),(0,.01)], 32) or m.lathe("accent_glow", [(r*1.06,.0),(r*1.10,.006),(r*1.04,.007)], 36) or m.stack.pop() for y, r in ((.26,.115),(.55,.115),(.80,.045))]
@it
def console(m): m.box("panel_light", 0, 0, 0, .34, .07, .26); m.box("accent_glow", 0, .032, .131, .30, .006, .004); [pu(m, sx*.13, .02, .24, sx*10) or loft(m, "trim_dark", [(-.04,0,.02,.055,.016),(0,0,.022,.075,.02),(.04,0,.018,.06,.014)], 14, 2.6) or m.stack.pop() for sx in (-1,1)]
@it
def laptop(m): m.box("steel", 0, 0, 0, .33, .014, .23); m.box("trim_dark", 0, .0145, -.02, .28, .001, .11); m.push(0, .012, -.115, 0, -18); m.box("steel", 0, 0, 0, .33, .22, .008); screen(m, 0, .01, .0045, .312, .198, "screen"); m.stack.pop()
@it
def vacuum(m): m.lathe("trim_dark", [(.165,.0),(.172,.03),(.168,.07),(.15,.085),(0,.088)], 40); m.lathe("accent_glow", [(.06,.0885),(.066,.091),(.06,.092)], 24); m.cyl("chrome", 0, .086, -.09, .03, .02, 16)
# plants, art, robot
def leafs(m, n, r, h, y, seed, droop=.5, w=.08, mat="leaf_home"):
    q = np.random.default_rng(seed)
    for i in range(n):
        a = i*2.4+q.uniform(-.2,.2); L = r*q.uniform(.7,1.1); H = h*q.uniform(.55,1.1); u = np.array([sin(a),0,cos(a)]); s = np.array([cos(a),0,-sin(a)]); prev = None
        for t in np.linspace(0, 1, 7):
            p = np.array([0,y,0])+u*L*t**.8+np.array([0,H*(t-droop*t*t*1.4),0]); wd = w*sin(pi*min(1,t*.92+.06))**.8; e = (p-s*wd, p+np.array([0,-wd*.25,0]), p+s*wd)
            if prev: [(m.quad(mat, prev[k], prev[k+1], e[k+1], e[k]), m.quad(mat, prev[k+1], prev[k], e[k], e[k+1])) for k in (0,1)]
            prev = e
def pot(m, r, h, mat="ceramic"): m.lathe(mat, [(r*.72,0),(r*.95,h*.5),(r,h),(r*.9,h),(r*.86,h*.9),(0,h*.88)], 28)
@it
def plant_big(m): pot(m, .20, .36); [tube(m, "wood_dark", curve([(dx*.2,.3,dz*.2),(dx,.7+.1*k,dz)]), .010) for k,(dx,dz) in enumerate(((.04,.05),(-.06,.03),(.02,-.07)))]; leafs(m, 26, .52, 1.15, .32, 3, .42, .075)
@it
def plant_palm(m): pot(m, .22, .40, "pot"); leafs(m, 14, .75, 1.7, .36, 5, .55, .05); leafs(m, 14, .60, 1.3, .36, 9, .6, .045)
@it
def plant_small(m): pot(m, .075, .12); leafs(m, 16, .16, .24, .10, 7, .5, .028)
@it
def garden_shelf(m): [m.box("wood_warm", sx*.55, 0, 0, .04, 1.3, .30) for sx in (-1,1)]; [m.box("wood_warm", 0, y, 0, 1.1, .03, .30) for y in (.25,.70,1.15)]; [pu(m, -.36+i*.36, y+.03, 0) or pot(m, .075, .12, ["pot","ceramic"][(i+j)%2]) or leafs(m, 14, .15, .22, .10, i*3+j, .5, .026) or m.stack.pop() for j, y in enumerate((.25,.70,1.15)) for i in range(3)]
def frame(m, w, h, mat): m.box("wood_dark", 0, 0, .015, w+.05, h+.05, .03, bottom=True); m.quad(mat, (-w/2,.025,.031),(w/2,.025,.031),(w/2,h+.025,.031),(-w/2,h+.025,.031), uv=[(0,1),(1,1),(1,0),(0,0)])
@it
def art_sunset(m): frame(m, 1.2, .8, "art_a")
@it
def art_lotus(m): frame(m, .8, 1.0, "art_b")
@it
def art_city(m): frame(m, 1.5, .75, "art_c")
@it
def wall_flag(m): frame(m, 1.0, .5, "flag_lk")
@it
def wall_mirror(m): m.push(0, .5, 0, 0, 90); m.lathe("brass", [(.42,0),(.43,.02),(.40,.03),(.385,.022)], 48); m.lathe("mirror", [(.387,.02),(0,.02)], 48); m.stack.pop()
@it
def wall_clock(m): m.push(0, .17, 0, 0, 90); m.lathe("metal_black", [(.17,0),(.175,.025),(.155,.03)], 40); m.lathe("panel_light", [(.156,.02),(0,.02)], 40); m.stack.pop(); m.box("dark", 0, .17, .026, .008, .10, .004); m.box("dark", .035, .166, .026, .075, .008, .004)
@it
def helper_robot(m): m.lathe("panel_light", [(.17,.05),(.22,.12),(.21,.45),(.16,.72),(.06,.78)], 32); m.lathe("trim_dark", [(.18,0),(.20,.05),(.17,.07)], 32); m.cyl("trim_dark", 0, .77, 0, .05, .05, 16); ell(m, "panel_light", (0,.96,0), .17, .14, .15, 28, 14); ell(m, "glass_dark", (0,.965,.035), .145, .10, .125, 26, 12); [ell(m, "accent_glow", (sx*.05,.98,.155), .018, .026, .008, 12, 6) for sx in (-1,1)]; m.box("accent_glow", 0, .45, .212, .10, .012, .006); [tube(m, "panel_light", curve([(sx*.19,.64,0),(sx*.28,.50,.04),(sx*.25,.34,.14)]), .032, 12) or ell(m, "trim_dark", (sx*.25,.32,.15), .035, .04, .035, 12, 6) for sx in (-1,1)]
if __name__ == "__main__":
    S = {}
    for n, f in I.items():
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        m = Mesh(); f(m); a = m.arrays(); V = np.concatenate([v[0] for v in a.values()]); S[n] = [round(float(x), 3) for x in (*V.min(0), *V.max(0))]; t = write_glb(f"{OUT}/{n}.glb", [(n, a, (0,0,0))]); print(n, t, end="  ")
    if not sys.argv[1:]: json.dump(S, open(f"{OUT}/home.json", "w"))
