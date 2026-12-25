"""Authored geometry for west Bell Market's Silk Court, metres.
Export first, then attach linked photographic maps to editable Blender source.
Exact game physics are the separately reviewed prisms in silk_plan.py.
"""
import bpy, math, random, sys
from pathlib import Path
from collections import defaultdict
from mathutils import Vector
from math import sin, cos, pi, sqrt
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from silk_plan import stand
random.seed(86)
out=root.parent
ref=Path(sys.argv[-1]).resolve() if '--' in sys.argv else root.parents[3]
P={
'Woven_Brick':('#a5826d',.82,0,'assets/cinema/surfaces/brick',2.2),
'Cut_Brick':('#58362c',.81,0,'',.7),
'Coal_Brick':('#958f7f',.87,0,'assets/cinema/surfaces/grey',1.05),
'Limewash':('#a69e8a',.86,0,'assets/materials/concrete_floor_02',2.35),
'Stone_plinth':('#8d887d',.87,0,'assets/materials/cliff_side',2.1),
'Stone_nosing':('#b7b0a0',.79,0,'assets/materials/concrete_floor_02',1.64),
'Sett_pavement':('#a6a198',.79,0,'assets/cinema/surfaces/cobble',2.5),
'Yard_patches':('#747570',.91,0,'assets/materials/concrete_floor_02',2.58),
'Wood_gray':('#65564a',.78,0,'assets/materials/weathered_planks',1.5),
'Wood_end':('#74614f',.82,0,'assets/materials/weathered_planks',1.1),
'Shutters':('#5c6b66',.83,0,'assets/materials/weathered_planks',1.35),
'Rusted_iron':('#64635e',.58,.64,'assets/cinema/surfaces/oxide',1.5),
'Zinc':('#747876',.46,.65,'',1.),
'Paper_panels':('#8e7f60',.75,0,'assets/materials/concrete_floor_02',2.40),
'Window_back':('#53463a',.38,.10,'',1.),
'Thin_glass':('#73878b',.44,.15,'',1.),
'Glaze_inner':('#8ba6a7',.28,.06,'',1.),
'Warm_glass':('#918460',.46,.06,'',1.),
'Workshop_spool':('#756044',.78,0,'assets/materials/weathered_planks',1.1),
'Slate_tile':('#454c50',.82,0,'assets/materials/concrete_floor_02',1.),
'Lead_tiles':('#565c5e',.52,.27,'',1.),
'Earth':('#615b43',.97,0,'assets/materials/cliff_side',2.1),
'Moss':('#4b563c',.97,0,'assets/materials/concrete_floor_02',1.1),
'Indigo_cloth':('#414f57',.96,0,'assets/materials/concrete_floor_02',.63),
'Lamps':('#c0874d',.55,0,'',1.),
}
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
db=defaultdict(lambda:[[],[],[]])
zone='court'
def dst(p):u,v,h=p;return (-u,-v,h)
def stitch(m,v,faces,shade=None):
    a,b,c=db[(zone,m)];ln=len(a)
    # Keep closed faces consistently outward, regardless of sweep direction.
    d=[Vector(p) for p in v]; pivot=d[0]; d=[p-pivot for p in d]
    volume=sum(d[f[0]].dot(d[f[j]].cross(d[f[j+1]])) for f in faces for j in range(1,len(f)-1))
    if volume<0: faces=[tuple(reversed(f)) for f in faces]
    a.extend(map(dst,v));b.extend(tuple(i+ln for i in f) for f in faces)
    q=random.uniform(.82,1.12) if shade is None else shade
    c.extend([q]*len(faces))
def solid(m,box,shade=None):
    x,X,y,Y,z,Z=box
    if X-x<.0002 or Y-y<.0002 or Z-z<.0002:return
    stitch(m,[(x,y,z),(X,y,z),(X,Y,z),(x,Y,z),(x,y,Z),(X,y,Z),(X,Y,Z),(x,Y,Z)],
        [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],shade)
def pbox(m,u,v,y,w,d,h,shade=None):solid(m,(u-w/2,u+w/2,v-d/2,v+d/2,y,y+h),shade)
def prism(m,p,t,shade=None):
    N=len(p);stitch(m,p+[(i+t[0],j+t[1],k+t[2]) for i,j,k in p],
        [tuple(reversed(range(N))),tuple(range(N,N*2))]+[(j,(j+1)%N,(j+1)%N+N,j+N) for j in range(N)],shade)
def beam(m,p,q,width,depth=None,shade=None):
    if depth is None:depth=width
    a,b=Vector(p),Vector(q);w=(b-a).normalized()
    v=w.cross(Vector((0,0,1)))
    if v.length<.01:v=w.cross(Vector((1,0,0)))
    v=v.normalized()*width*.5
    t=v.cross(w).normalized()*depth*.5
    prism(m,[tuple(a+v+t),tuple(a-v+t),tuple(a-v-t),tuple(a+v-t)],tuple(b-a),shade)
def pipe(m,path,r,n=10,shade=None):
    rings=[]
    for i,p in enumerate(path):
        w=Vector(path[min(i+1,len(path)-1)])-Vector(path[max(i-1,0)])
        w.normalize()
        v=w.cross(Vector((1,0,0)))
        if v.length<.01:v=w.cross(Vector((0,1,0)))
        v.normalize();t=w.cross(v)
        rings.extend(tuple(Vector(p)+r*(v*cos(a*2*pi/n)+t*sin(a*2*pi/n))) for a in range(n))
    f=[tuple(reversed(range(n))),tuple(range((len(path)-1)*n,len(path)*n))]
    for i in range(len(path)-1):
        f.extend((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for k in range(n))
    stitch(m,rings,f,shade)
def wall(u0,u1,va,vb,y0,y1,m,openings=(),axis=0):
    def s(a,b,c,d):
        if axis==1:solid(m,(a,b,u0,u1,c,d))
        else:solid(m,(u0,u1,a,b,c,d))
    t=va
    for a,b,c,d in sorted(openings):
        s(t,a,y0,y1);s(a,b,y0,c);s(a,b,d,y1);t=b
    s(t,vb,y0,y1)
def bands(m,u0,u1,v0,v1,lo,hi,n=3):
    for i in range(n):
        l=lo+(hi-lo)/n*i
        solid(m,(u0+.027*(n-i),u1,v0,v1,l,l+(hi-lo)/n-.003))
def arch(span, C, top, y, D0, D1, count, lip=.24, rise=.51):
    # Voussoirs are separate tapered bricks. A backing spandrel closes above ring.
    a=span*.5; b=rise
    for i in range(count):
        A=(i+.023)*pi/count; B=(i+.976)*pi/count
        y0=lambda t:a*cos(t)+C; h=lambda t:y+b*sin(t)
        v=[(D0,y0(A),h(A)),(D0,y0(B),h(B)),
           (D0,(a+lip)*cos(B)+C,y+(b+lip)*sin(B)),
           (D0,(a+lip)*cos(A)+C,y+(b+lip)*sin(A))]
        prism('Cut_Brick' if i%3==0 else 'Woven_Brick',v,(D1-D0,0,0))
        prism('Woven_Brick',[(D0+.052,C+(a+lip)*cos(t),y+(b+lip)*sin(t)) for t in (A,B)]+[(D0+.052,C+(a+lip)*cos(t),top) for t in (B,A)],(D1-D0-.052,0,0))
    if top>y+b+lip+.045:solid('Woven_Brick',(D0+.07,D1,C-a-.14,C+a+.14,y+b+lip+.042,top))
def window_front(u,c,y,w,h,version=0):
    # Sill is stone-faced on all sides; window surface recessed 19 cm.
    outer0,outer1=c-w*.5,c+w*.5
    solid('Stone_nosing',(u-.192,u+.51,outer0-.14,outer1+.14,y-.11,y+.006))
    solid('Zinc',(u-.204,u+.24,outer0-.13,outer1+.13,y-.082,y-.055))
    if u>26.6:
        # Open 43 cm-deep frame: optical layer not coplanar with linen and back.
        solid('Window_back',(u+.492,u+.516,outer0,outer1,y,y+h))
        pbox('Wood_gray',u+.368,c,y+.458,.222,w-.124,.043,.85)
        for j in range(7):
            av=outer0+.235+j*(w-.42)/6.
            hh=.095+.019*(j%4)
            cloth='Paper_panels' if (j+version)%4==0 else 'Indigo_cloth'
            for ly in range(2+j%3):
                pbox(cloth,u+.375,av,y+.507+ly*.061,.161,.183,.057,.79+.067*ly)
            pipe('Workshop_spool',[(u+.401,av,y+.023),(u+.401,av,y+.129+hh)],.077+j%3*.015,8,.78+.07*(j%4))
            pipe(cloth,[(u+.401,av,y+.041),(u+.401,av,y+.107+hh)],.062+j%3*.015,8,.82+.045*(j%4))
        for oy in (y+.07,y+h-.055):
            pbox('Wood_end',u+.275,c,oy,.417,w-.113,.039,.93)
        for av in (outer0+.065,outer1-.065):
            pbox('Wood_end',u+.309,av,y+.057,.403,.077,h-.105,.91)
    else:
        solid('Window_back',(u+.255,u+.28,outer0,outer1,y,y+h))
    for v in (outer0,outer1):
        pbox('Wood_end',u+.113,v,y,.258,.163,h+.05)
        pbox('Zinc',u-.009,v,y+.084,.018,.035,h-.13,1.0)
    for ty in (y+.028,y+h*.57,y+h-.05):
        pbox('Wood_gray',u+.092,c,ty,.23,w+.12,.110)
    for i in range(4):
        av=outer0+i*(w/4.)
        pbox('Wood_end',u+.102,av,y+.06,.148,.065,h-.10)
        color='Warm_glass' if version%3==1 and i<2 else 'Thin_glass'
        if u>26.6:color='Glaze_inner'
        for j,(k,jt) in enumerate([(y+.15,y+h*.54),(y+h*.63,y+h-.056)]):
            if u>26.6:
                # Visible from the arcade, actual glass plane over geometric contents.
                stitch(color,[(u+.177,av+.040,k),(u+.177,av+.040,jt),(u+.177,av+w/4-.038,jt),(u+.177,av+w/4-.038,k)],[(0,1,2,3)],.89-.052*((i+j)%3))
                pbox('Zinc',u+.172,av+.041,k,.008,.021,jt-k,.73)
                pbox('Zinc',u+.171,av+w/8,k,.008,w/4-.074,.017,.79)
            else:
                solid(color,(u+.184,u+.198,av+.039,av+w/4-.038,k,jt),random.uniform(.76,1.17))
    if version%3==0:
        for sign in (-1,1):
            edge=c+sign*(w*.5+.13)
            beam('Shutters',(u-.05,edge,y),(u-.15,edge,y+h),.27,.081)
            for i in range(8):
                pbox('Shutters',u+.001,edge,y+i*h/8,.052,.40,.099)
            for k in (y+.25,y+h-.24):
                pbox('Zinc',u-.048,edge,k,.02,.18,.06)
def stone_steps(n):
    for v in range(n):
        lo=v*.53-9.79; hi=min(lo+.53,28.84)
        if hi>lo:pbox('Stone_nosing',39.78,(lo+hi)/2,1.113,.51,hi-lo-.014,.087)
# Courtyard constructed as granite retaining head and worn sett surface.
solid('Stone_plinth',(.001,40,-10,29,-5.,-.087),.98)
solid('Sett_pavement',(0,39.61,-9.57,28.57,-.093,-.002),1.12)
for v in (-9.78,28.78):
    pbox('Stone_plinth',19.78,v,0,39.56,.45,1.12)
    for i in range(54):
        u=39.56/54*i
        solid('Stone_nosing',(u+.013,u+39.56/54-.012,v-.27,v+.27,1.115,1.2))
pbox('Stone_plinth',39.78,9.5,0,.438,39,1.111)
stone_steps(74)
for vi in (-7.1,8.0,23.8):
    pbox('Stone_plinth',39.81,vi,-4.8,.874,2.05,6.14,.84)
    pbox('Stone_nosing',39.83,vi,1.20,1.05,2.21,.18,1.08)
# Narrow storm runnel with square throats and removable iron grates. Flush borders.
for i in range(36):
    v=-9.56+i*1.057
    if v+1.02>28.6:break
    pbox('Stone_nosing',21.2,v+.517,-.024,.22,1.04,.025)
    pbox('Yard_patches',21.52,v+.517,-.028,.29,1.04,.027)
    if i%5==3:
        pbox('Window_back',21.52,v+.515,-.020,.232,.63,.021)
        for t in range(10):pbox('Rusted_iron',21.52,v+.218+t*.061,.001,.254,.021,.013)
for u in [16.1,16.42]:
    for i in range(7):
        v=-6.92+i*4.35
        pbox('Stone_nosing',u,v,-.019,.108,3.99,.020,random.uniform(.75,1.13))
# Apron grading reads as two paths to the mill, not one unbroken texture plate.
# The top surface rises at most 6 mm above the unioned original floor.
zone='yard_joinery'
lanes=[(0.,15.8,-.94,1.84),(0.,15.8,20.14,22.91),(14.47,16.90,1.84,20.14),(16.90,21.06,5.08,7.87),(16.90,21.06,14.92,17.69)]
for u0,u1,v0,v1 in lanes:
    for i in range(math.ceil((u1-u0)/1.113)):
        for j in range(math.ceil((v1-v0)/.687)):
            a=u0+i*1.113; b=min(a+1.113,u1)
            c=v0+j*.687; d=min(c+.687,v1)
            if b-a<.067 or d-c<.052:continue
            solid('Stone_nosing',(a+.016,b-.014,c+.012,d-.017,-.012,.0035),random.uniform(.73,.99))
# Darker patched freight rectangle edged in hand-set blocks rather than paint.
for i in range(9):
    u=5.7+i*.97;d=5.69+(.205 if i%2==0 else 0.)
    for j in range(16):
        v=d+j*.68
        if 14.79<v<16.50 and i>5:continue
        solid('Yard_patches',(u+.009,u+.948,v+.011,v+.654,-.013,.0004),random.uniform(.79,1.02))
# Drain junctions, slot lines and recessed bronze drain covers for puddled yard.
for j in range(29):
    v=2.2+j*.632
    pbox('Yard_patches',17.07,v,-.017,.251,.619,.018)
    if j%6 in (0,1):
        for k in range(4):
            pbox('Rusted_iron',17.07,v-.205+k*.134,.002,.213,.049,.007,.93)
for u,v in ((15.69,5.53),(15.62,16.29),(16.96,11.98)):
    pbox('Stone_nosing',u,v,-.014,.704,.708,.020,.89)
    pbox('Window_back',u,v,.002,.574,.568,.012,.72)
    for ir in range(8):pbox('Rusted_iron',u-.251+ir*.07,v,.010,.033,.549,.015)
# Two low built-in working niches ride the existing stone coping and preserve
# both main passage widths: nothing projects into the parkour line.
zone='coping_work'
for u in (10.25,14.12):
    v=-9.78
    pbox('Stone_nosing',u,v,1.106,1.56,.451,.168,.91)
    pbox('Wood_gray',u,v,1.273,1.49,.456,.132,.90)
    for av in (u-.58,u+.55):
        pbox('Rusted_iron',av,v,1.405,.074,.431,.035,1.1)
    for ii in range(3):
        tx=u-.48+ii*.424
        z=1.407
        pipe('Workshop_spool',[(tx,v-.17,z+.079),(tx,v+.148,z+.081)],.093,12,.86)
        pipe('Indigo_cloth' if ii!=1 else 'Paper_panels',[(tx,v-.123,z+.079),(tx,v+.104,z+.081)],.107,12,.92-.044*ii)
for u in (8.16,11.40):
    v=28.78
    pbox('Stone_nosing',u,v,1.197,1.36,.441,.128,.82)
    pbox('Rusted_iron',u,v,1.320,1.28,.440,.081,.79)
    for i in range(11):
        a=u-.546+i*.095
        pbox('Zinc',a,v,1.40,.021,.388,.024,.87)
    pipe('Rusted_iron',[(u+.46,v+.161,1.40),(u+.46,v+.161,1.64),(u+.46,v-.05,1.71)],.032,10,.93)
    pbox('Stone_nosing',u-.542,v,1.396,.087,.364,.039,.89)

# Stone plinth, loadbearing front piers, supporting brick arches and timber floor.
zone='arcade'
centers=[-3.88,1.18,6.25,11.32,16.39,21.45]
for i,v in enumerate(centers):
    pbox('Stone_plinth',23.078,v,0,.615,.72,.56)
    pbox('Woven_Brick',23.10,v,.56,.514,.509,2.05)
    bands('Stone_nosing',22.799,23.365,v-.278,v+.278,2.55,2.70,2)
    beam('Wood_end',(23.01,v,2.69),(26.88,v,2.69),.265,.24,1.04)
    beam('Rusted_iron',(23.11,v,2.45),(24.0,v,2.7),.027,.074)
for a,b in zip(centers[:-1],centers[1:]):
    arch(b-a-.524,(a+b)*.5,3.428,2.243,22.97,23.365,19,.171,.708)
    # Shallow cross-jack arches run between the transverse floor beams.
    mid=(a+b)*.5
    for start in range(5):
        u=23.24+start*.76
        for i in range(13):
            k=i/13; n=(i+.973)/13
            z0=2.78+.126*sin(k*pi);z1=2.78+.126*sin(n*pi)
            v0=a+(b-a)*k;v1=a+(b-a)*n
            prism('Coal_Brick',[(u,v0,z0),(u,v1,z1),(u,v1,z1+.09),(u,v0,z0+.09)],(.735,0,0),.91+(.03*start))
# Wall and warehouse joinery behind the arcade, floor level independently usable.
wall(27.09,27.59,-4,21.7,0,3.19,'Coal_Brick',[(v-1.40,v+1.40,.82,2.20) for v in (-1.35,3.72,8.79,13.85,18.92)])
for i,v in enumerate((-1.35,3.72,8.79,13.85,18.92)):
    window_front(27.09,v,.823,2.80,1.375,i+1)
    if i not in (0,4):continue
    pbox('Window_back',27.325,v,.01,.105,1.03,2.08)
    pbox('Wood_gray',27.02,v,.01,.115,1.23,.075)
    for k in range(7):
        pbox('Shutters',27.015,v+.17*k-.51,.078,.13,.164,1.95)
    for offset in (-.49,.49):
        pbox('Wood_end',26.952,v+offset,.058,.185,.064,2.035)
solid('Wood_gray',(22.20,27.10,-4,22.25,2.926,3.123))
for i in range(22):
    v=-4+i*26.25/22
    solid('Wood_gray',(22.20,27.10,v+.008,v+26.25/22-.004,3.12,3.18),random.uniform(.80,1.04))
pbox('Rusted_iron',22.221,9.13,3.028,.106,26.25,.103,.95)
for v in centers:
    for h in (2.773,3.107):pbox('Zinc',22.112,v,h,.071,.058,.054)
    beam('Wood_end',(23.21,v,2.201),(22.23,v,2.912),.14,.143,1.13)
# Upper main factory facade: secondary daylight openings, brick and timber frames.
zone='envelope'
for v in (21.49,-3.79):
    solid('Woven_Brick',(23.29,37.003,v-.21,v+.21,0,7.432))
    for u in (24.2,28.45,33.7,36.7):
        pbox('Wood_end',u,v,2.97,.174,.499,4.48,.93)
    pbox('Wood_end',30.12,v,3.03,13.82,.478,.233,.92)
    pbox('Wood_end',30.12,v,7.217,13.91,.47,.231,.88)
solid('Stone_plinth',(36.641,36.999,-4,21.7,0,1.026))
wall(36.64,37.002,-4,21.7,1.027,7.49,'Coal_Brick',[])
for i,a in enumerate(centers):
    pbox('Wood_end',23.026,a,3.18,.451,.238,4.27,.91+.018*i)
    for y in (3.378,6.92):
        beam('Rusted_iron',(22.786,a-.089,y),(22.786,a+.088,y),.037,.018,1.)
for i in range(5):
    a,b=centers[i],centers[i+1];c=(a+b)*.5
    width=[2.14,2.32,2.18,2.01,2.55][i]
    low=[4.08,4.09,4.26,4.08,4.08][i]
    high=[6.05,6.22,6.15,6.20,6.05][i]
    wall(22.91,23.51,a+.092,b-.093,3.18,7.38,'Woven_Brick',[(c-width/2,c+width/2,low,high)])
    window_front(22.909,c,low,width,high-low,i)
    for j in range(15):
        v=c-width/2-.12+j*(width+.24)/15
        ht=.208*sin((j+.5)*pi/15)+.25
        tilt=(j-7)*.013
        prism('Cut_Brick',[(22.824,v,high+.034),(22.824,v+(width+.24)/15-.011,high+.034),
            (22.824,v+(width+.24)/15-.011+tilt,high+ht),(22.824,v+tilt,high+ht)],(.148,0,0))
    beam('Wood_end',(22.85,a+.19,6.70),(22.85,a+.80,7.26),.110,.13,.83)
    beam('Wood_end',(22.85,b-.19,6.70),(22.85,b-.87,7.26),.110,.13,.94)
for h in (3.291,6.731,7.067):pbox('Wood_end',22.927,8.79,h,.332,25.81,.199,.99)
# East catwalk has an accessible loading end, roof standing height 7.56m.
solid('Wood_end',(22.46,27.10,-4,16.35,7.29,7.495),.90)
for i in range(57):
    v=-4+20.35*i/57
    solid('Wood_gray',(22.46,27.10,v+.004,v+20.35/57-.005,7.493,7.56),random.uniform(.84,1.1))
for h in (7.611,8.296):
    beam('Wood_end',(22.486,-4,h),(22.486,13.65,h),.096)
    beam('Rusted_iron',(22.51,-3.9,h),(27.05,-3.9,h),.096)
for v in [-3.92+i*1.169 for i in range(16)]:
    pipe('Rusted_iron',[(22.50,v,7.585),(22.50,v,8.375)],.031,8)
    pbox('Zinc',22.50,v,7.56,.109,.118,.037)
for i in range(1,41):
    v=-3.96+i*.418
    beam('Rusted_iron',(22.486,v,7.65),(22.486,v,8.31),.021,.023,.89)
for v in (-4.,13.65,16.35):
    pbox('Wood_end',22.43,v,7.54,.150,.191,.87) if v!=16.35 else None
solid('Woven_Brick',(27.10,27.45,-4,16.35,7.48,8.55),.88)
solid('Stone_nosing',(26.991,27.542,-4,16.35,8.55,8.625),1.0)
# Structural southeast loading apron, iron service platform and winding card.
zone='loading'
solid('Stone_plinth',(24,26.65,22.2,24.45,0,.789))
for i in range(8):
    v=22.2+(i+.5)*2.25/8
    pbox('Wood_gray',25.325,v,.790,2.65,2.25/8-.012,.290)
solid('Rusted_iron',(23.976,26.67,24.43,24.455,.931,1.038))
for u in (24.14,26.53):
    beam('Zinc',(u,22.2,.892),(u,24.45,.892),.087)
solid('Rusted_iron',(24,26.97,16.65,20.25,5.081,5.25),1.)
for i in range(23):
    pbox('Zinc',25.485,16.65+(i+.5)*3.6/23,5.25,2.97,3.6/23-.007,.100,.88+(i%5)*.08)
for v in (16.67,20.26):
    pipe('Zinc',[(24.05,v,5.256),(26.93,v,5.256)],.032,8)
    for u in (24.23,26.77):pbox('Rusted_iron',u,v,5.258,.157,.126,.089)
for v in (16.73,17.84,18.94,20.08):
    for u in (23.78,27.03):
        pipe('Rusted_iron',[(u,v,5.154),(u,v,6.13)],.035,8)
    beam('Rusted_iron',(23.81,v,4.88),(23.06,v,4.11),.085,.088)
for u in (23.78,27.03):
    for h in (5.50,6.12):pipe('Rusted_iron',[(u,16.71,h),(u,20.13,h)],.049,10)
for v in (18.81,20.02):
    beam('Wood_end',(23.13,v,6.66),(26.83,v,6.66),.197,.248,1.1)
    beam('Rusted_iron',(23.21,v,6.02),(24.59,v,6.6),.08,.072)
    pipe('Rusted_iron',[(23.1,v,5.19),(23.1,v,7.01)],.042,12)
# Hoist sheave and suspended cable kept beside, not on, traversable deck.
for i in range(16):
    t=i*pi/8
    beam('Rusted_iron',(26.75,19.14,6.56),(26.75,19.14+.287*cos(t),6.56+.287*sin(t)),.025)
pipe('Lead_tiles',[(26.75,19.14+.302*cos(i*pi/16),6.56+.302*sin(i*pi/16)) for i in range(33)],.031,10)
pipe('Wood_end',[(26.75,19.441,6.59),(26.75,19.445,3.40)],.018,8)
for v in (-3.64,1.11,6.18,11.25,16.32,21.39):
    # surface-mounted storm drainage soldered into socketed, bracketed tubes.
    pipe('Rusted_iron',[(22.59,v,.31),(22.54,v,.53),(22.727,v,.83),(22.727,v,6.76),(22.48,v,7.068)],.067,10)
    for h in (1.04,2.52,4.77,6.45):
        pipe('Zinc',[(22.726,v,h-.035),(22.726,v,h+.041)],.083,10)
        pbox('Zinc',22.826,v,h,.106,.179,.07)
    # Warm cage lamps mounted to piers.
    if v>20:continue
    beam('Rusted_iron',(22.81,v,2.13),(22.48,v,2.13),.039)
    pipe('Zinc',[(22.49,v,1.82),(22.49,v,1.863)],.115,8)
    pipe('Zinc',[(22.49,v,2.062),(22.49,v,2.121)],.125,8)
    pipe('Lamps',[(22.49,v,1.86),(22.49,v,2.065)],.092,8)
    for k in range(6):
        u=22.49+.102*cos(k*pi/3);l=v+.102*sin(k*pi/3)
        pipe('Rusted_iron',[(u,l,1.827),(u,l,2.094)],.011,6)
# Clay ridge over the inaccessible west half; authored roof sections, stone end walls.
zone='roof'
def shell(v0,v1,u0,ridge,u1,y0,yr):
    for start,stop in ((u0,ridge),(u1,ridge)):
        for i in range(12):
            u=start+(stop-start)*i/12
            uu=start+(stop-start)*(i+1)/12
            p=y0+(yr-y0)*i/12.;q=y0+(yr-y0)*(i+1)/12.
            prism('Slate_tile',[(u,v0,p),(uu,v0,q),(uu,v1,q),(u,v1,p)],(0,0,-.12),.89+(.03*(i%4)))
            for j in range(int((v1-v0)*4.7)):
                v=v0+.223*j+(.111 if i%2 else 0.)
                if v+.207>v1:break
                r=random.uniform(-.006,.006)
                prism('Slate_tile',[(u,v+.010,p+.036+r),(uu+.007,v+.010,q+.014+r),
                    (uu+.007,v+.212,q+.014+r),(u,v+.212,p+.036+r)],(0,0,-.036),random.uniform(.76,1.2))
        pipe('Lead_tiles',[(start,v0-.08,y0-.042),(start,v1+.08,y0-.067)],.092,12)
        for i in range(int((v1-v0)/.70)):
            v=v0+.70*i+.132
            beam('Wood_end',(start,v,y0-.20),(start+(stop-start)*.092,v,y0+.024),.115,.127)
    for v in (v0+.091,v1-.091):
        prism('Woven_Brick',[(u0+.26,v,7.44),(u1-.29,v,7.44),(u1-.29,v,y0-.09),(ridge,v,yr-.18),(u0+.26,v,y0-.09)],(0,.208,0))
        for u,y in ((u0,y0),(u1,y0)):
            beam('Wood_end',(u,v,y-.076),(ridge,v,yr-.033),.107,.192)
    pipe('Lead_tiles',[(ridge,v0-.099,yr),(ridge,v1+.101,yr)],.117,12)
shell(-4.45,22.19,27.21,32.12,37.56,8.36,11.25)
for v in (-2.61,10.5,17.03):
    pbox('Coal_Brick',34.2,v,10.1,.65,.91,2.254,.90)
    pbox('Stone_nosing',34.20,v,12.293,.782,1.05,.083)
    pbox('Window_back',34.2,v,12.374,.42,.59,.022)
# Long raised inspection monitor on west roof. The rake ends are actual structures.
for v in (2.15,8.91):
    pbox('Wood_end',31.92,v,11.01,2.31,.209,.88)
for u in (30.98,32.84):
    for i in range(9):
        v=2.3+i*.737
        pbox('Wood_gray',u,v,11.18,.161,.125,.782)
        pbox('Thin_glass',u,v+.32,11.27,.093,.59,.52,random.uniform(.69,1.05))
    pbox('Wood_end',u,5.56,11.193,.209,6.88,.076)
    pbox('Wood_end',u,5.56,11.804,.209,6.88,.076)
for u in (30.51,33.31):
    prism('Slate_tile',[(u,1.899,11.911),(31.92,1.899,12.49),(31.92,9.171,12.49),(u,9.171,11.911)],(0,0,-.088))
    pipe('Lead_tiles',[(u,1.873,11.894),(u,9.20,11.88)],.072,10)
pipe('Lead_tiles',[(31.92,1.88,12.50),(31.92,9.20,12.50)],.084,12)
# A few restrained signs of work under the arcade; no detail substitutes for enclosure.
zone='fittings'
for v in (6.45,14.88):
    for u in (26.57,26.84):
        pbox('Wood_gray',u,v-.77,.018,.096,.10,.84)
        pbox('Wood_gray',u,v+.77,.018,.096,.10,.84)
        beam('Rusted_iron',(u,v-.71,.236),(u,v+.71,.72),.02)
    for j in range(5):pbox('Wood_gray',26.48+.126*j,v,.819,.116,1.67,.065)
    for j in range(4):
        L=.7-j*.12
        pbox('Indigo_cloth',26.65,v+.19,.886+j*.082,.46,L,.077,random.uniform(.83,1.09))
for v in (21.91,22.27):
    pbox('Stone_nosing',38.27,v,.002,.84,.24,.439)
    pbox('Earth',38.26,v,.21,.62,.29,.231)
# Dampen wall bases and softened drain scars with broad nondistracting moss stones.
for i in range(58):
    v=random.uniform(-9.25,28.)
    u=random.uniform(39.31,39.56)
    if u>39.46:
        pbox('Moss',u,v,.004,random.uniform(.07,.13),random.uniform(.2,.48),.004,random.uniform(.71,1.0))
# Construct official Blender GLB with explicit texture coordinates and smooth chamfered edges.
def linear(h):
    q=[int(h[k:k+2],16)/255. for k in (1,3,5)]
    return tuple((x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4) for x in q)+(1.,)
mats={}
for key,(h,r,m,tex,repeat) in P.items():
    mat=bpy.data.materials.new(key);mat.diffuse_color=linear(h);mat.use_nodes=True
    bs=mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Base Color'].default_value=linear(h);bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=m
    mats[key]=mat
colls={}
for (sect,m),(vs,fs,sh) in db.items():
    if sect not in colls:
        c=bpy.data.collections.new(sect);bpy.context.scene.collection.children.link(c);colls[sect]=c
    mesh=bpy.data.meshes.new(sect+'_'+m);mesh.from_pydata(vs,[],fs);mesh.update()
    obj=bpy.data.objects.new(sect+'_'+m,mesh);colls[sect].objects.link(obj);obj.data.materials.append(mats[m])
    mesh.uv_layers.new(name='UVMap')
    mesh.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
    uv=mesh.uv_layers['UVMap']
    rgb=mesh.color_attributes['COLOR_0']
    repeat=P[m][4]
    for i,f in enumerate(mesh.polygons):
        n=f.normal;axis=max(range(3),key=lambda a:abs(n[a]))
        for j in f.loop_indices:
            x,y,z=vs[mesh.loops[j].vertex_index]
            uv.data[j].uv=((y/repeat,z/repeat) if axis==0 else ((x/repeat,z/repeat) if axis==1 else (x/repeat,y/repeat)))
            # Keep the shade range genuine and mostly subtle to avoid confetti.
            q=min(1.,sh[i]/1.19);rgb.data[j].color=(q,q,q,1.)
    if sect in ('envelope','loading','arcade') and m not in ('Thin_glass','Warm_glass','Window_back','Zinc','Lamps'):
        mod=obj.modifiers.new('3.5 mm soft edge','BEVEL');mod.width=.0035;mod.segments=1;mod.limit_method='ANGLE'
        mod=obj.modifiers.new('Area weighted plane normals','WEIGHTED_NORMAL');mod.weight=50
    tri=obj.modifiers.new('Triangulate for exact GLTF tangent space','TRIANGULATE')
    tri.keep_custom_normals=True
bpy.context.scene.unit_settings.system='METRIC'
for key,(_,_,_,tex,_) in P.items():
    if not tex:continue
    mat=mats[key]; n=mat.node_tree.nodes; l=mat.node_tree.links; bs=n.get('Principled BSDF')
    for suffix,pin,is_data in [('diff','Base Color',False),('nor_gl','Normal',True),('rough','Roughness',True)]:
        p=ref/(tex+'_'+suffix+'.jpg')
        if not p.exists():continue
        im=bpy.data.images.load(str(p),check_existing=True)
        if is_data:im.colorspace_settings.name='Non-Color'
        nt=n.new('ShaderNodeTexImage');nt.image=im
        if pin=='Normal':
            b=n.new('ShaderNodeNormalMap');b.inputs['Strength'].default_value=.74
            l.new(nt.outputs['Color'],b.inputs['Color']);l.new(b.outputs['Normal'],bs.inputs[pin])
        else:l.new(nt.outputs['Color'],bs.inputs[pin])
bpy.context.preferences.filepaths.save_version = 0
# Paths relative to the *delivered* source file within the project.
from os.path import relpath
future_source=ref/'assets/cinema/silk/source'
for im in bpy.data.images:
    if im.source=='FILE' and im.filepath.startswith('/'):
        im.filepath='//'+relpath(im.filepath,future_source)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'silk_court.blend'),compress=True,relative_remap=False)
for mat in mats.values():
    for node in list(mat.node_tree.nodes):
        if node.type in ('TEX_IMAGE','NORMAL_MAP'):mat.node_tree.nodes.remove(node)
bpy.ops.export_scene.gltf(filepath=str(out/'silk_court.glb'),export_apply=True,export_tangents=True,
    export_vertex_color='ACTIVE',export_image_format='NONE',export_materials='EXPORT',export_cameras=False,export_lights=False)

print('SILK_MODELED',len(db),sum(len(x[1]) for x in db.values()),len(stand))
