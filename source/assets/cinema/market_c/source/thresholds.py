"""Bell Market walk sequence: original Blender architecture/trim and measured PBR survey.
All authored wall planes match original boxes. The actual game keeps those boxes.
"""
import bpy,math,sys,random,re,json,os
from pathlib import Path
from mathutils import Vector,Matrix
from collections import defaultdict
R=random.Random(91204)
source=Path(__file__).resolve().parent
base=Path(sys.argv[-1]).resolve()
lots=json.loads(re.search(r'const LOTS := (\[.*?\n\])',(base/'game/openstory/market.gd').read_text(),re.S)[1])
lots={r[0]:r[1:] for r in lots}
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
M={
'ApothBrick':('#9a9485','grey',1.05,.77),'WarehouseBrick':('#aa8270','brick',2.15,.79),'PittedLime':('#acaa9c','concrete_floor_02',2.1,.88),
'DarkLime':('#8d8880','concrete_floor_02',2.1,.84),'WarmLime':('#b3a38f','concrete_floor_02',1.45,.84),'Ashlar':('#8b887e','cliff_side',1.35,.84),
'Threshold':('#a69e90','concrete_floor_02',1.8,.75),'ShadedOak':('#635043','weathered_planks',1.17,.79),'SilverOak':('#81716a','weathered_planks',1.47,.81),
'SagePaint':('#526961','weathered_planks',1.48,.75),'Oxblood':('#704739','weathered_planks',1.28,.72),'IndigoPaint':('#43555c','weathered_planks',1.24,.77),
'Paper':('#a69b80','concrete_floor_02',1.48,.86),'Linen':('#9b8c74','concrete_floor_02',1.04,.88),'Textile':('#756e64','concrete_floor_02',.8,.83),
'Iron':('#666a65','oxide',1.46,.62),'GreenCopper':('#667365','oxide',1.55,.57),'Brass':('#958266','oxide',1.87,.57),
'Slate':('#626967','concrete_floor_02',.96,.71),'Blackened':('#342f2a','',1,.8),'Glazing':('#a3aba0','',1,.26),
'WindowPaper':('#777d71','',1,.67),'Letter':('#ded0ad','',1,.80),'Petal':('#9d856e','',1,.71),
'Clay':('#aa7c5c','concrete_floor_02',1.14,.75),'Leaf':('#67735b','',1,.91),
'FloorHearth':('#b0a798','paving',2,.82),'FloorSetts':('#a39987','cobble',2.5,.81),'FloorVerge':('#928a7c','concrete_floor_02',2.07,.85),
}
data=defaultdict(lambda:[[],[],[]]);section='Plaza'; P=Vector((0.,0.,0.)); U=Vector((1.,0.,0.)); D=Vector((0.,0.,1.))
Y=Vector((0.,1.,0.))
def bcoords(w):return (w[0],-w[2],w[1])
def world(v):return P+U*v[0]+D*v[1]+Y*v[2]
def place(p,d):
    global P,D,U
    P=Vector(p);D=Vector((d[0],0,d[1]));U=Vector((-d[1],0,d[0]))
def draw(m,v,f,q=None):
    pv=[Vector(bcoords(world(t))) for t in v]
    rel=[w-pv[0] for w in pv]
    vol=sum(rel[a[0]].dot(rel[a[j]].cross(rel[a[j+1]])) for a in f for j in range(1,len(a)-1))
    if vol<0:f=[tuple(reversed(a)) for a in f]
    A,B,C=data[(section,m)];i=len(A);A.extend(pv);B.extend(tuple(i+k for k in a) for a in f)
    C.extend([R.uniform(.81,.999) if q is None else q]*len(f))
def box(m,a,b,c,d,e,f,q=None):
    if min(b-a,d-c,f-e)<.0006:return
    draw(m,[(a,c,e),(b,c,e),(b,d,e),(a,d,e),(a,c,f),(b,c,f),(b,d,f),(a,d,f)],
       [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],q)
def B(m,u,d,y,w,dep,h,q=None):box(m,u-w/2,u+w/2,d-dep/2,d+dep/2,y,y+h,q)
def prism(m,p,ext,q=None):
    n=len(p);v=Vector(ext);draw(m,p+[tuple(Vector(t)+v) for t in p],[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],q)
def rod(m,p0,p1,r,n=9,q=None):
    P0,P1=Vector(p0),Vector(p1);a=(P1-P0).normalized()
    v=a.cross(Vector((0.,0.,1.)))
    if v.length<.001:v=a.cross(Vector((1.,0.,0.)))
    v.normalize();w=a.cross(v)
    pts=[tuple(P0+v*r*math.cos(2*math.pi*i/n)+w*r*math.sin(2*math.pi*i/n)) for i in range(n)]
    prism(m,pts,P1-P0,q)
def timber(m,p,q,w,d,col=None):
    a,b=Vector(p),Vector(q);z=(b-a).normalized()
    v=z.cross(Vector((0.,0.,1.)))
    if v.length<.01:v=z.cross(Vector((1.,0.,0.)))
    v=v.normalized()*w*.5;t=v.cross(z).normalized()*d*.5
    prism(m,[tuple(a+s*v+k*t) for s,k in ((-1,-1),(1,-1),(1,1),(-1,1))],b-a,col)
def swell(m,u,d,z,r,h):
    for n1,n2,r1,r2 in [(0,.16,.64,.91),(.16,.62,.91,1),(.62,.88,1,.78),(.88,1,.78,.68)]:
        v=[(u+rr*r*math.cos(i*math.tau/10),d+rr*r*math.sin(i*math.tau/10),z+zz*h)
            for rr,zz in ((r1,n1),(r2,n2)) for i in range(10)]
        fs=[tuple(range(9,-1,-1)),tuple(range(10,20))]+[(i,(i+1)%10,(i+1)%10+10,i+10) for i in range(10)]
        draw(m,v,fs,.90)
def slabs(x0,x1,z0,z1,m,y=.007,w=1.1,d=.73):
    global P,D,U
    P=Vector((0.,0.,0.));U=Vector((1.,0.,0.));D=Vector((0.,0.,1.))
    for i in range(math.ceil((x1-x0)/w)):
        for j in range(math.ceil((z1-z0)/d)):
            a=x0+i*w+(.009+R.uniform(0,.011));b=min(x0+(i+1)*w,x1)-.011
            c=z0+j*d+(.015+R.uniform(0,.01));f=min(z0+(j+1)*d,z1)-.012
            box(m,a,b,c,f,y-.012,y,R.uniform(.80,1.))
def strip_wall(w,a,b,low,high,m,holes):
    x=a
    for l,r,lo,hi in sorted(holes):
        box(m,x,l,.002,.338,low,high)
        box(m,l,r,.002,.338,low,lo);box(m,l,r,.002,.338,hi,high)
        x=r
    box(m,x,b,.002,.338,low,high)
def mullions(u,y,w,h,frame,paper=False,count=3,screen=False):
    e=u-w/2; f=u+w/2
    B('Threshold',u,.037,y-.072,w+.18,.203,.071,.92)
    B('ShadedOak',u,.218,y,.092+w,.176,.073,.81)
    for s in (e,f):B(frame,s,.118,y-.08,.084,.213,h+.155,.92)
    for k in (0.,h*.51,h):
        B(frame,u,.123,y+k,w,.207,.077,.90)
    for k in range(count+1):
        x=e+(f-e)*k/count
        B(frame,x,.129,y,.054,.188,h,.88)
    for i in range(count):
        a=e+i*w/count+.043;b=e+(i+1)*w/count-.035
        for m,n in ((y+.082,y+h*.494),(y+h*.583,y+h-.006)):
            if not paper:
                # Closed glazings in formerly painted opaque surfaces.
                draw('Glazing',[(a,.142,m),(a,.142,n),(b,.142,n),(b,.142,m)],[(3,2,1,0)],.86)
                box('Blackened',a,b,.305,.322,m,n,.74)
            else:
                box('WindowPaper',a,b,.176,.197,m,n,.89)
                if screen:
                    for j in range(7):
                        t=a+(j+.5)*(b-a)/7
                        B(frame,t,.105,m,.016,.059,n-m,.81)
    if not paper:
        for i in range(5):
            k=e+.17+(w-.34)*i/4
            swell('Clay' if i%2 else 'Textile',k,.248,y+.071,.09,.252+.041*(i%3))
        B('SilverOak',u,.257,y+.565,w-.097,.115,.043,.88)
        for i in range(4):
            swell('Petal',e+.17+i*(w-.34)/3,.248,y+.61,.075,.222+.034*(i%3))
def closed_door(u,w,h,frame,arch=False,freight=False):
    # Keep the physical original facade. Recessed, visibly closed.
    e,f=u-w/2,u+w/2
    B('Threshold',u,.058,.009,w+.19,.244,.104,.94)
    for s in (e-.004,f+.004):
        B('Ashlar' if freight else frame,s,.116,.10,.158,.214,h-.032,.9)
    B('ShadedOak',u,.125,h,w+.214,.196,.153,.91)
    for j in range(9 if freight else 6):
        n=9 if freight else 6;a=e+(j+.5)*w/n
        B(frame,a,.213,.104,w/n-.009,.078,h-.121,.82+.022*(j%4))
        for y in ([.448,1.349,h-.308] if freight else [.418,1.067]):
            B('SilverOak',a,.146,y,w/n-.027,.052,.138,.82)
    for s in (-1,1):
        if freight:
            timber('Iron',(u+s*(w*.44),.127,.26),(u+s*.033,.126,h-.268),.064,.076,.81)
        else:
            B('ShadedOak',u+s*(w*.23),.132,.327,w*.42,.060,1.257,.84)
        rod('Brass',(u+s*.115,.111,1.245),(u+s*.115,.111,1.372),.027,8,.84)
        for y in [.382,h-.315]:B('Iron',u+s*w*.362,.118,y,.204,.048,.06,.89)
    if arch:
        for j in range(17):
            A=math.pi*(j+.038)/17; C=math.pi*(j+.961)/17
            b=[(u+r*math.cos(t),-.011,h+.078+rr*math.sin(t))for r,rr,t in ((w*.534,.11,A),(w*.534,.11,C),(w*.534+.135,.265,C),(w*.534+.135,.265,A))]
            prism('WarehouseBrick',b,(0.,.134,0.),.85+.031*(j%3))
def fascia(w,y,frame,D=.34):
    B('ShadedOak',0,.030,y-.053,w-.025,.138,.161,.87)
    B('Slate',0,D*.5-.046,y+.082,w-.024,D+.17,.091,.90)
    for i in range(max(3,round(w/.34))):
        n=max(3,round(w/.34));a=(i+.5)*w/n-w/2
        B('Slate',a,-.104,y+.051,w/n-.01,.137,.124,.82+.024*(i%5))
    for j in range(max(3,round(w/1.4))):
        n=max(3,round(w/1.4));u=w*((j+.5)/n-.5)
        timber(frame,(u,.112,y-.247),(u,-.246,y+.071),.083,.102,.88)
def pipe(u,y0,y1,m='GreenCopper'):
    rod(m,(u,-.09,y0+.13),(u,-.08,y1-.166),.044,11,.93)
    rod(m,(u,-.08,y1-.166),(u,-.194,y1-.041),.045,11,.88)
    rod(m,(u,-.09,y0+.142),(u,-.161,y0+.033),.048,10,.88)
    for k in (1,2,3):
        y=y0+(y1-y0)*k/4
        rod('Iron',(u,-.081,y),(u,-.081,y+.047),.056,9,.90)
        B('Iron',u,-.022,y,.117,.096,.038,.88)
def sign(u,h,text,w,frame):
    B(frame,u,-.063,h,w,.137,.412,.86)
    B('ShadedOak',u,-.112,h+.044,w-.122,.057,.325,.92)
    label=bpy.data.curves.new(section+'Sign','FONT')
    label.body=text;label.align_x='CENTER';label.align_y='CENTER';label.size=min(.281,w/max(3,len(text))*.82)
    label.resolution_u=3;label.render_resolution_u=3;label.extrude=0.;label.bevel_depth=0.;label.bevel_resolution=0
    font=base/'assets/ui-font.otf'
    if font.exists():label.font=bpy.data.fonts.load(str(font),check_existing=True)
    ob=bpy.data.objects.new(section+'Sign',label);bpy.context.scene.collection.objects.link(ob)
    ob.location=Vector(bcoords(world((u,-.149,h+.205))))
    axes=[Vector(bcoords(U)),Vector(bcoords(Y)),Vector(bcoords(-D))]
    ob.rotation_euler=Matrix(axes).transposed().to_euler()
    sign_jobs.append(ob)
sign_jobs=[]
STYLE={
'W_Garden':('ApothBrick','PittedLime','SagePaint','药房','apoth'),
'W_Loom':('DarkLime','PittedLime','IndigoPaint','织院','loom'),
'W_Bath':('Ashlar','WarmLime','SilverOak','西池','bath'),
'W_Roastery':('WarehouseBrick','WarehouseBrick','Oxblood','烘房','warehouse'),
}
for name,(low,high,frame,title,use) in STYLE.items():
    section=name
    x0,x1,n0,n1,bot,H,kind=lots[name]
    z0,z1=-n1,-n0
    for j,(p,d,w) in enumerate([
        (((x0+x1)/2,0,z1),(0,-1),x1-x0),
        ((x1,0,(z0+z1)/2),(-1,0),z1-z0),
        (((x0+x1)/2,0,z0),(0,1),x1-x0),
        ((x0,0,(z0+z1)/2),(1,0),z1-z0),
    ]):
        place(p,d); a,b=-w/2,w/2
        if use=='warehouse':
            main=j in (0,1); doors=[(-w*.23,2.52,2.18),(w*.217,2.49,2.25)] if main else [(0,1.62,2.08)]
            ws=[(u,.97,.79,.58,True,2) for u in (-w*.41,0,w*.413)] if main else [(-w*.23,1.19,.79,.54,True,2),(w*.228,1.19,.79,.54,True,2)]
            us=[(u,1.20,3.67,1.12,True,3) for u in (-w*.385,0,w*.371)]
            belt=3.09
        elif use=='loom':
            main=j in (0,3); doors=[(-w*.268,1.76,2.18)] if main else [(w*.319,1.22,2.12)]
            ws=[(u,1.90,.76,1.57,True,4) for u in ((-w*.04,w*.259) if main else (-w*.298,-w*.011))]
            us=[(u,1.80,3.73,1.69,True,4) for u in (-w*.288,0,w*.294)]
            if j==3:us=[(-.85,1.88,4.11,1.265,True,4),(.99,1.40,3.78,1.62,True,4),(-3.72,1.62,3.78,1.62,True,4)]
            belt=3.31
        elif use=='bath':
            doors=[(0,1.55,2.14)] if j in (1,0) else [(-w*.265,1.25,2.01)]
            ws=[(u,1.29,1.449,1.11,True,7) for u in ((-w*.31,w*.31) if j in (1,0) else (0,w*.31))]
            us=[(u,1.376,3.925,1.32,True,7) for u in (-w*.273,w*.273)]
            belt=3.17
        else:
            main=j in (0,1);doors=[(-w*.292,1.57,2.18)] if main else [(w*.318,1.11,2.10)]
            ws=[(u,1.61,.79,1.507,not main,3) for u in ((-.01,w*.329) if main else (-w*.266,-w*.033))]
            us=[(u,1.22,3.79,1.54,False,3) for u in (-w*.301,0,w*.308)]
            if j==1:
                # Clear the already existing real glass transom; repeat its datum
                # with a backing opening, not an additional grippable trim.
                ws=[(-.70,2.11,.78,1.31,False,4),(w*.36,1.47,.79,1.46,False,3)]
                us=[(-w*.292,1.32,3.56,1.85,False,3),(w*.29,1.36,3.83,1.67,True,4)]
            belt=3.16
        openings=[(u-dw/2,u+dw/2,.09,hg+.10) for u,dw,hg in doors]
        windows=[(u-dw/2,u+dw/2,y,y+hg+.04) for u,dw,y,hg,k,n in ws]
        windows2=[(u-dw/2,u+dw/2,y,y+hg+.04) for u,dw,y,hg,k,n in us]
        strip_wall(w,a,b,0,belt,low,openings+windows)
        strip_wall(w,a,b,belt,H-.106,high,windows2)
        for u,dw,hg in doors:closed_door(u,dw,hg,frame,use=='warehouse',use=='warehouse')
        for u,dw,y,hg,k,n in ws+us:mullions(u,y,dw,hg,frame,k,n,use in ('bath','loom'))
        # Independent structural rhythm: masonry quoin on warehouse, wood frame
        # half-bays on the loom, short ashlar foot on the lime-rendered pharmacy.
        for s in (-1,1):
            u=s*(w*.5-.094)
            B('Ashlar' if use!='warehouse' else low,u,.048,0,.225,.185,.555,.89)
            if use in ('loom','apoth'):
                B(frame,u,.032,.557,.20,.143,H-.777,.96)
                timber(frame,(u,.002,belt+.27),(u-s*.73,.013,belt+.95),.094,.077,.88)
            elif use=='warehouse':
                for k in range(round(H/.31)):
                    B(low,u,.012,k*.31,.169 if k%2 else .235,.131,.287,.94)
        if use=='loom':
            for u in (-w*.169,w*.184):B('SilverOak',u,.027,belt,.121,.138,H-belt-.112,.89)
            B('SilverOak',0,.03,H-.57,w,.124,.122,.94)
        if use=='warehouse':
            for h in (belt,5.43):
                for n in range(9):
                    B(low,(n-4)*w/9,.053,h,w/9-.014,.203,.12,.87+.013*n)
        if j in (0,1) or (use=='loom' and j==3):
            fascia(w,belt-.11,frame,.164 if use=='warehouse' else .43)
            if j in (0,1):sign(0,belt-.64,title,min(w*.44,3.7),frame)
        if j in (0,2) and w>6:pipe(w*.445,.17,H-.212)
        # Refinished strip ends at preserved original collision lip. Upper 14 cm kept.
        B('Slate' if use in ('bath','apoth') else frame,0,.041,H-.268,w-.03,.16,.151,.92)
# The plaza's active tea/shelf and florist fixtures remain separate original
# workshop objects. Replace only underlying repetitive wooden kiosks here.
for key,frame,name,central in (('ShopTea','Oxblood','春茗',True),('ShopWest','SagePaint','花婆婆',False)):
    x0,x1,n0,n1,_,H,_=lots[key];z0,z1=-n1,-n0;w=z1-z0
    section=key; place((x1,0,(z0+z1)/2),(-1,0))
    back='DarkLime' if central else 'PittedLime'
    B(back,0,2.77,0,w,3.61,H-.112,.92)
    B('ShadedOak',0,.435,.04,w-.097,1.06,.822,.92)
    B('Threshold',0,.57,0,w-.012,1.18,.149,.86)
    for j in range(4 if central else 6):
        n=4 if central else 6;a=(j+.5)*w/n-w/2
        B(frame,a,.017,.198,w/n-.089,.065,.577,.91+.015*(j%4))
        B('SilverOak',a,.055,.316,w/n-.176,.056,.096,.87)
    for s in (-1,1):
        B('ShadedOak',s*(w/2-.12),.511,.09,.235,1.079,3.38,.88)
        timber(frame,(s*(w/2-.09),.038,2.243),(s*(w/2-.09),-.552,2.873),.092,.11,.91)
        if not central:
            for j in range(4):
                u=s*((j+.5)*.2+.579)
                B('SilverOak',u,.75,.889,.192,.632,.111,.88)
    B('SilverOak',0,.40,.843,w-.102,.881,.059,.92)
    for j in range(4):
        u=(j-1.5)*w/4.
        if central and u>.0:continue # physical scale shelf, tea device and hand space
        for i in range(3):
            d=.467+i*.143
            if central:swell('Clay' if i%2 else 'SagePaint',u+.296*(i%2),d,.923,.123,.344)
            else:
                swell('Clay',u,d,.915,.116,.239)
                for k in range(10):
                    v=k*2.2;h=R.uniform(.14,.446)
                    rod('Leaf',(u,d,1.111),(u+.12*math.cos(v),d+.095*math.sin(v),1.111+h),.01,5,.91)
    for s in (-1,1):
        B(frame,s*(w*.49),.17,1.114,.208,.278,2.577,.94)
        B('Blackened',s*(w*.49),.057,3.26,.236,.064,.244,.9)
    for t in range(10):
        u=(t-4.5)*w/10
        lo=2.925+(.056*u*u/(w*.5)**2)
        prism('Slate' if central else 'Linen',[(u-w/20,-.741,lo),(u+w/20,-.741,lo),(u+w/20,.342,3.131),(u-w/20,.342,3.131)],(0.,0.,-.063),.876)
    fascia(w,3.481,frame,.23)
    sign(0,3.234,name,w*.55,frame)
    for s in (-1,1):
        place(((x1+x0)/2,0,z1 if s>0 else z0),(0,-s))
        strip_wall(x1-x0,-(x1-x0)/2,(x1-x0)/2,0,H-.11,back,[])
        for k in (-1.61,-.427,.867,1.67):B(frame,k,.028,.114,.127,.135,H-.361,.91)
        for k in (.526,3.07):B('SilverOak',0,.06,k,x1-x0-.08,.166,.079,.89)
    place((x0,0,(z0+z1)/2),(1,0))
    strip_wall(w,-w/2,w/2,0,H-.11,back,[])
    B('SilverOak',0,.014,1.47,w*.55,.14,.93,.89)
# Same physical plane, 7–11 mm overlay above prior paint. Gray limestone
# paths are narrower than the old grid, with a separate quiet work verge.
section='Paving'
slabs(-26.96,10.87,-2.12,2.51,'FloorSetts',.010,1.3,.95)
slabs(-10.62,9.97,2.48,9.14,'FloorHearth',.012,1.8,1.06)
slabs(-12.03,-10.58,-8.62,9.44,'FloorVerge',.010,1.12,.78)
slabs(-9.95,9.66,-9.23,-2.08,'FloorHearth',.013,1.38,.91)
slabs(-31.93,-30.53,-31.19,-13.67,'FloorSetts',.013,.55,1.1)
slabs(-30.51,-28.35,-31.39,-12.19,'FloorVerge',.012,1.25,1.41)
slabs(-27.77,-10.36,-31.34,-28.32,'FloorSetts',.011,1.65,.82)
slabs(-11.38,-9.36,-49.6,-31.13,'FloorHearth',.009,1.02,1.2)
slabs(-10.28,9.6,-53.85,-49.04,'FloorSetts',.012,1.62,.93)
# Flush covered channels. On existing collision ground, with no step above
# ordinary capsule tolerance. A genuine enamel dark slot is not an arrow.
P=Vector((0,0,0));U=Vector((1,0,0));D=Vector((0,0,1))
for i in range(41):
    x=-27.01+i*.896
    B('Threshold',x,-2.28,.003,.872,.26,.015,.8+.028*(i%5))
    B('Blackened',x,-2.28,.011,.836,.095,.008,.88)
    for k in range(7):B('GreenCopper',x+(k-3)*.105,-2.28,.018,.034,.134,.013,.79)
for j in range(19):
    z=-29.95+j*.874
    B('Threshold',-30.801,z,.001,.225,.846,.018,.78+.041*(j%4))
    B('Blackened',-30.801,z,.014,.099,.817,.007,.82)
    for k in range(7):B('Iron',-30.801,z+(k-3)*.105,.020,.151,.028,.011,.86)
for x,z in ((-11.89,7.72),(-11.76,3.694),(-24.64,-2.26),(-30.48,-14.68)):
    B('Threshold',x,z,.005,.599,.58,.026,.94)
    B('Blackened',x,z,.012,.469,.448,.023,.84)
    for j in range(8):B('GreenCopper',x-.196+j*.056,z,.035,.031,.431,.013,.9)
def color(h):
    c=[int(h[i:i+2],16)/255 for i in (1,3,5)]
    return tuple(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1.,)
mats={}
for m,(h,t,r,q) in M.items():
    material=bpy.data.materials.new(m);material.use_nodes=True
    bs=material.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Base Color'].default_value=material.diffuse_color=color(h)
    bs.inputs['Roughness'].default_value=q
    if m in ('Brass','GreenCopper','Iron'):bs.inputs['Metallic'].default_value=.59
    mats[m]=material
for ob in sign_jobs:
    ob.data.materials.append(mats['Letter'])
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.convert(target='MESH')
for (cat,m),(vs,fs,values) in data.items():
    key=cat+'_'+m
    g=bpy.data.meshes.new(key);g.from_pydata(vs,[],fs);g.update()
    ob=bpy.data.objects.new(key,g);bpy.context.scene.collection.objects.link(ob);g.materials.append(mats[m])
    g.uv_layers.new(name='UVMap');g.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
    uv=g.uv_layers['UVMap'];colors=g.color_attributes['COLOR_0'];scale=M[m][2]
    for i,f in enumerate(g.polygons):
        axes=sorted(range(3),key=lambda j:abs(f.normal[j]))
        for loop in f.loop_indices:
            v=vs[g.loops[loop].vertex_index]
            uv.data[loop].uv=(v[axes[0]]/scale,v[axes[1]]/scale)
            q=values[i];colors.data[loop].color=(q,q,q,1.)
    if cat=='W_Garden' and m in ('Slate','Threshold','SagePaint','ShadedOak') and len(vs)<12000:
        mod=ob.modifiers.new('6 mm bevel','BEVEL');mod.width=.0055;mod.segments=1;mod.limit_method='ANGLE'
        mod=ob.modifiers.new('Surface-weighted corner normal','WEIGHTED_NORMAL');mod.weight=47
    tri=ob.modifiers.new('Exact GL tangent normals','TRIANGULATE');tri.keep_custom_normals=True
# Paths are relative to the released Blender source, not to the workspace.
from os.path import relpath
texdir=source.parent
bs_src=base/'assets/cinema/market_c/source'
for m,(_,t,_,_) in M.items():
    if not t:continue
    mat=mats[m];nodes=mat.node_tree.nodes;links=mat.node_tree.links;bs=nodes.get('Principled BSDF')
    for suffix,pin,is_data in [('diff','Base Color',False),('nor_gl','Normal',True),('rough','Roughness',True)]:
        file=texdir/f'paving_{suffix}.jpg' if t=='paving' else base/('assets/cinema/surfaces/' if t in ('grey','brick','oxide','cobble') else 'assets/materials/')/(t+'_'+suffix+'.jpg')
        if not file.exists():continue
        im=bpy.data.images.load(str(file),check_existing=True)
        future=base/'assets/cinema/market_c'/file.name if t=='paving' else file
        im.filepath='//'+relpath(future,bs_src)
        if is_data:im.colorspace_settings.name='Non-Color'
        tex=nodes.new('ShaderNodeTexImage');tex.image=im
        if pin=='Normal':
            normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.52
            links.new(tex.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],bs.inputs[pin])
        else:links.new(tex.outputs['Color'],bs.inputs[pin])
bpy.context.scene.unit_settings.system='METRIC'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source/'thresholds.blend'),compress=True,relative_remap=False)
for mat in mats.values():
    for node in list(mat.node_tree.nodes):
        if node.type in ('TEX_IMAGE','NORMAL_MAP'):mat.node_tree.nodes.remove(node)
bpy.ops.export_scene.gltf(filepath=os.environ.get('MARKET_C_EXPORT',str(texdir/'thresholds.glb')),export_apply=True,export_tangents=False,
    export_vertex_color='ACTIVE',export_image_format='NONE',export_materials='EXPORT',export_cameras=False,export_lights=False)
print('MARKET_C',len(data),sum(len(v[1]) for v in data.values()),'authored surfaces; labels',len(sign_jobs))
