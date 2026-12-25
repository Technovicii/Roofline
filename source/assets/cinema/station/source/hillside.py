"""Gull's Reach: four distinct districts in a hanging city. 
Each local frame faces the island. All nonplayable treads begin beyond the 216 m survey.
The grading profile is shared between the rail beds, farms, lanterns and architectural plinths.
"""
from math import exp,atan2
rh=random.Random(428172)
def bump(t,c,b):return exp(-((t-c)/b)**2)
def profile(side,v,d):
    # Continuous winding waterline at the four corners; turn about the 
    # north valley and leave the mast's silhouette free.
    a=side*pi/2+math.atan(v)
    taper=(1-v*v)
    near=266+7*cos(5*a)+5*sin(9*a)+4*cos(17*a)
    if side==2:near+=taper*24.
    if side==0:near+=taper*11.
    if d<0: return (near-6,-12.)
    far=465/math.sqrt(1+v*v)
    r=near+(far-near)*d
    shape=(31+13*cos(9*a+.44)+9*sin(15*a)+3*sin(49*a)+1.5*cos(97*a))
    if side==0:
        shoulder=79*bump(v,-.396,.285)+93*bump(v,.536,.236)-23*bump(v,0,.174)
    elif side==1:
        shoulder=83*bump(v,-.26,.44)+37*bump(v,.53,.21)
    elif side==2:
        shoulder=65*bump(v,-.55,.26)+54*bump(v,.52,.281)-5*bump(v,.05,.23)
    else:
        shoulder=44*bump(v,.586,.52)+33*bump(v,-.48,.22)
    shape+=taper*shoulder
    h=.91+max(11.,shape)*(.65*d+.54*d*d)
    h+=min(1,d*8.)*(2.2*sin(33*a+14*d)+.99*cos(69*a-41*d)+.81*sin(101*a+23*d))
    return (r,h)
def cliff(side,v,d):
    r,h=profile(side,v,d)
    if d>=1.08:h=-21.
    return V((r*v,r,h))
def ori(side):return R(-pi*.5*side)
def section0(side,step):
    return ori(side)@cliff(side,(-.75+step*.5),.475)
def point0(side,v,d):return ori(side)@cliff(side,v,d)
section("05 • Gneiss terraces / municipal steps")
for side in range(4):
    for k in range(4):
        begin("Moraine_%s_%d"%('NESW'[side],k),section0(side,k))
        local((0,0,0),ori(side))
        strips=[-.16,0,.032,.082,.148,.236,.309,.413,.529,.627,.728,.833,.964,1.,1.11]
        for j in range(40):
            v=-1+k*.5+j/80.
            for p,q in zip(strips,strips[1:]):
                corners=(cliff(side,v,p),cliff(side,v+.0125,p),cliff(side,v+.0125,q),cliff(side,v,q))
                # Godot material uses world-space rock projection and tuft cover;
                # keep a normal material and UVs also available in the source.
                shade=rh.uniform(.8,1.) if p>=0. else .52
                quad(*corners,mix(LIME,shade))
        local();finish()
def frusta(x,y,z,w,d,h,w2,d2,t,cap=True):
    p=[V((x+s*w*.5,y+j*d*.5,z)) for s,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    q=[V((x+s*w2*.5,y+j*d2*.5,z+h)) for s,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    for i in range(4):quad(p[i-1],p[i],q[i],q[i-1],t)
    if cap:quad(*q,t)
def rim(x,y,z,w,d,h,t):box((x,y,z),(w,d,h),t,limit=(0,1,2,3,4))
def slab(x,y,z,w,d,h,t):box((x,y,z),(w,d,h),t,limit=(0,1,2,3))
def hue(n):return mix(CITY,['bcac9e','c2b699','92afbf','b6b4a9','8d867d','bd998a','728691','9f9184','d1c9ac'][n%9])
def curtain(x,y,z,w,d,h,t,salt):
    # Window rows run on a 3.3 m vertical cadence throughout.
    total=max(1,round(h/3.35)); segments=max(1,(total+7)//8)
    for level in range(segments):
        a=z+h*level/segments; b=z+h*(level+1)/segments
        corners=[(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]
        nv=max(1,round((b-a)/3.35))
        for j in range(4):
            nw=max(1,round((w,d)[j%2]/3.02))
            f,g=corners[j],corners[(j+1)%4]
            u=(salt+j)%(max(1,7-nw));v=(salt+level+j)%max(1,9-nv)
            quad((*f,a),(*g,a),(*g,b),(*f,b),t,(u/6,v/8,min(u+nw,6)/6,min(v+nv,8)/8))
def gabled(salt,w,d,h,kind):
    # Stone and copper alternation with a stepped plinth cut into the hill.
    body=[mix(BRICK,.56),mix(FIRE,.29),mix(LIME,.49),mix(LIME,.26),mix(LIME,.33)][salt%5]
    roof=[iron,patina,bronze,night,mix(FIRE,.37)][salt%5]
    slab(0,0,-10.,w+.26,d+.48,21.7,body)
    rim(0,0,.857,w+.39,d+.51,.286,slate)
    curtain(0,0,1.,w,d,h-1,hue(salt),salt)
    rim(0,0,h+.17,w+.59,d+.672,.41,body)
    if kind==0:
        # Lowland silk factories, double pitched iron.
        for side in S:
            x=.252*w*side
            frusta(x,0,h+.355,w*.54,d+.92,2.57,.38,d*.978,roof)
    elif kind==1:
        # Farm house; broad overhang with a single croft chimney.
        frusta(0,0,h+.368,w+1.28,d+1.39,2.51,w*.6,.56,roof)
        rim(w*.32,0,h+2.33,.71,1.07,3.34,body)
    elif kind==2:
        # Ridgeline hôtel with mansard, dormer box and narrow frieze.
        frusta(0,0,h+.34,w+.876,d+1.046,3.89,w-.61,d-3.44,roof)
        rim(0,-.48*d,h+1.2,w*.44,1.13,1.47,body)
        row(-.48*d-.594,-w*.194,w*.194,h+.971,h+1.69,ICE if salt%3 else LIT)
        rim(0.,d*.31,h+5.48,w*.317,1.72,2.59,slate)
    elif kind==3:
        # Small vertical water towers on the hospital ridges.
        rim(w*.173,0,h+1.72,w*.532,d*.723,3.,iron)
        lathe((-w*.21,.0,h+.4),[(0.,1.15),(1.73,1.19),(2.,2.15),(5.42,2.17),(5.58,2.24),(6.4,.063)],roof,7)
    elif kind==4:
        # Walled urban house: deep vertical circulation bay and low lantern.
        w1=w*.384
        rim(-.317*w,-d*.48,h*.499,w1,1.375,h+1.39,body)
        rim(w*.19,0,h+1.72,w*.53,d*.618,2.941,roof)
    else:
        # Bell courtyards and a tapered village spire.
        frusta(0,0,h+.35,w+.67,d+.87,2.23,w*.673,.32,slate)
        x=-.235*w
        rim(x,-d*.44,h+2.3,3.,3.4,6.81,body)
        rim(x,-d*.44,h+6.88,2.714,2.897,2.57,LIT)
        frusta(x,-d*.44,h+8.09,3.755,3.825,5.61,.157,.157,roof)
    # Doors of the canal-facing workshops.
    if salt%2:
        trim((-.24 if salt%4==1 else .24)*w,h*.5,1.13,h,body,.46,-d*.5)
    if salt%7==0:
        row(-d*.5-.236,-w*.412,w*.381,h-.66,h-.213,LIT)
section("06 • Upper boroughs / alpine commercial, malt works and staff homes")
# The four zones have separate street widths, functions and setbacks.
density=[[.8,.87,.75,.67,.68],[.77,.7,.8,.86,.54],[.74,.46,.73,.71,.38],[.84,.85,.81,.52,.67]]
program=[[2,4,2,0,1,2,1,4,5],[2,0,3,4,0,2,4,1,5],[1,1,5,4,2,1,0,3,4],[0,3,0,2,4,0,1,4,3]]
lots=0
for side in range(4):
    for k in range(4):
        begin("Borough_%s_%d"%('NESW'[side],k),section0(side,k))
        for layer,rmin in enumerate([.154,.366,.539,.748,.913]):
            cnt=[7,7,8,9,9][layer]
            for i in range(cnt):
                v=-1+.5*k+(i+.5+rh.uniform(-.095,.095))*.5/cnt
                if rh.random()>density[side][layer]:continue
                if side in (1,3) and abs(v)>.665 and layer==0:continue
                if side==0 and -.231<v<.128 and layer<4:continue
                if side==0 and layer==0:continue
                if side==2 and layer==0 and abs(v)>.718:continue
                if abs(v)>.83 and layer in (1,3):continue
                if abs(v)>.94 and layer not in (0,4):continue
                if side==1 and -.32<v<-.04 and layer in (0,1,2):continue
                if side==3 and -.32<v<-.046 and layer in (0,1):continue
                if side==0 and -.532<v<-.369 and layer in (2,3):continue
                hue_idx=rh.randrange(39)
                lot=program[side][rh.randrange(len(program[side]))]
                v0=rmin+rh.uniform(-.029,.041)
                x,y,z=point0(side,v,v0)
                if abs(x)>223 and abs(x)<330 and 203<y<261:continue
                yaw=-pi*.5*side-rh.uniform(-.089,.089)
                local((x,y,z-.22),R(yaw))
                w=min(rh.uniform(10.18,20.667),.413*math.hypot(x,y)/cnt)
                d=min(rh.uniform(8.21,15.92),9.75 if abs(v)>.744 else 15.62)
                if layer==4 and abs(v)>.76:lot=1
                floors=rh.randint(2,4) if lot in (0,1,3) else rh.randint(3,7)
                if layer==4:floors=max(2,floors-2)
                gabled(hue_idx,w,d,3.27*floors,lot)
                lots+=1
        local();finish()
print("Independent house lots",lots)
# Tree clumps stand behind the river wall and on the high moor. No face cards.
section("07 • Cypress breaks")
for side in range(4):
    for k in range(2):
        begin("Spruce_%s_%d"%('NESW'[side],k),section0(side,1+k))
        for i in range(40):
            v=-.978+k+.956*rh.random()
            d=rh.choice([.063,.097,.275,.44,.63,.823,.952])
            if side==0 and d<.17: d=.311
            if side in (1,3) and abs(v)>.63 and d<.39:continue
            tone=rh.choice([mix(ZINC,'273835'),mix(ZINC,'2d4444'),mix(ZINC,'243436'),mix(ZINC,'1d3941')])
            for n in range(rh.randint(2,5)):
                delta=rh.uniform(-.021,.021)
                x,y,z=point0(side,v+delta,d+rh.uniform(-.041,.047))
                if 217<y<252 and abs(x)>220 and abs(x)<317:continue
                ht=rh.uniform(3.8,10.4);r=ht*rh.uniform(.119,.245)
                q=rh.uniform(-.41,.41)
                for j in range(4):
                    a=tau*j/4+q;b=a+pi/2
                    def cord(a,base):return (x+cos(a)*r*base,y+sin(a)*r*base,z+(-2.5 if base==1. else ht))
                    quad(cord(a,1.),cord(b,1.),cord(b,.047),cord(a,.047),tone)
        finish()
