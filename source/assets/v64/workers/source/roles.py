"""Seven neighbourhood characters for ROOFLINE V6.4.
In Blender 4.3: blender -b -t 2 --factory-startup --python roles.py
Reuses the shared hand-built character rig in assets/v6/people/source/ensemble.py.
The pose and product variants are made here; no source asset is overwritten.
To regenerate only one model, append -- Qing or any of the seven identifiers.
All lengths in the pattern room are millimetres before stature scaling.
"""
import bpy
import importlib.util
import math,os,pathlib,random,sys
from math import pi,cos,sin,tau
from mathutils import Vector as V, Euler
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
library=pathlib.Path(os.getenv("YH_ENSEMBLE",str(HERE.parents[2]/"v6/people/source/ensemble.py")))
assert library.is_file(),library
spec=importlib.util.spec_from_file_location("workshop",str(library))
W=importlib.util.module_from_spec(spec)
sys.dont_write_bytecode=True
spec.loader.exec_module(W)
W.ROOT=ROOT
Part=W.Part
ink,brass,white=W.ink,W.brass,W.white
# rig, stature, torso, facial width, jaw, skin, hair, eyes, outer garment,
# binding, trousers, shoes, occupation colour
PATTERNS={
 "Qing":("zhou",1722,.973,1.036,1.09,"c58c72","272746","5d3a36","34759b","b2e0da","423a59","283453","faf3cc"),
 "Man":("linran",1625,.941,1.004,.95,"f1b58d","5d3022","684135","c77635","fcc966","204d54","5c3933","30676c"),
 "Ruan":("florist",1578,1.015,.994,1.03,"d29c7d","777982","5d4b45","344a7c","e99a52","32304c","703e32","ffc173"),
 "Lu":("xuyao",1670,.97,1.025,.962,"e6b18e","463c36","483038","957786","e4eac9","494356","4e353b","f7be70"),
 "Jiang":("shenheng",1820,1.083,1.041,1.063,"be8869","60473c","4e4534","43576d","acbbbc","2b3b4d","8c4f35","f5ba64"),
 "Qin":("boss",1720,1.102,1.026,1.021,"e8b792","564236","4f433c","cedad9","304960","3c4159","3c292f","ffd068"),
 "Xie":("father",1785,1.086,1.042,1.081,"be896e","4c4850","4d3a2f","28535b","ebd296","344351","363434","ffaf53")}
def hand(C,Wrist):
    # A four-finger curl facing the handle. The held accessory remains on
    # the same animated forearm as the hand, including the dialogue lift.
    def pt(x,y,z):return Wrist+V((x,y,z))
    color=W.skin
    C.ball(pt(5,33,1),(35,43,32),color,15,10)
    if role=="Qin":
        for j in range(4):
            x=-25+17*j
            C.tube([pt(x,34,-1),pt(x+6,83,3),pt(x+12,106,13)],[11,10,6],color)
        C.tube([pt(19,27,7),pt(46,29,19),pt(45,54,22)],[14,11,7],color)
    else:
        for j in range(4):
            z=-21+15*j
            C.tube([pt(-16,38,z),pt(-18,72,z),pt(-7,90,z+3),pt(14,93,z+2),pt(19,89,z)],[10,9,9,8,5],color)
            C.ball(pt(12,99,z+2),(6.5,2.1,4.),W.tint(color,white,.26),8,5)
        C.tube([pt(14,29,1),pt(40,39,21),pt(43,65,29),pt(32,77,31)],[14,13,11,7],color)
    if role=="Ruan":
        # Winding spindle, segmented drum, indigo thread and brass winder.
        C.tube([pt(11,68,-66),pt(11,68,184)],12,"6b4226",10)
        C.loft([(59,71,71),(67,71,71),(78,62,62)],"9e4927",20,center=pt(11,68,0))
        C.loft([(148,62,62),(157,71,71),(164,71,71)],"9e4927",20,center=pt(11,68,0))
        C.loft([(70,48,48),(149,48,48)],"c9d8e3",22,center=pt(11,68,0))
        for i in range(8):
            C.tube([pt(11+49*cos(tau*j/18),68+49*sin(tau*j/18),76+9*i+6*j/18) for j in range(19)],2.8,"778dba" if i%2 else "e5e6dc",6)
        C.tube([pt(11,68,178),pt(66,68,178),pt(66,68,208)],6,brass,8)
        C.ball(pt(66,68,208),(11,11,18),"9f3b2a")
        C.cord([pt(11,117,100),pt(100,118,20),pt(87,102,-54),pt(45,86,-132)],1.8,"d7e5ec",6,steps=14)
        for i in range(2):
            C.ball(pt(49+i*15,91,-128),(10,8,21),["e85c42","f3b45c"][i],9,6,r=(0,.53-i*1.2,0))
    if role=="Jiang":
        # Ruler and folding square clamped in the left hand.
        C.box(pt(14,65,67),(24,26,317),"be8240",3,r=(0,-.08,0))
        C.box(pt(84,65,192),(188,27,37),"b7b7a0",3)
        C.tube([pt(12,65,79),pt(122,65,179)],8,"8b592f")
        C.disc(pt(14,84,193),11,7,"db9c54")
        for i in range(12):
            C.box(pt(41+11.7*i,80,199),(3.5,3,16 if i%3==0 else 9),ink,.8)
        C.box(pt(116,65,162),(33,26,13),"d47b45")
        for j in (-1,1):
            C.tube([pt(16,65,225),pt(16+j*39,65,260)],6,"854731",7)
    if role=="Lu":
        # Celadon teapot with a wired handle, spout, brass lid button.
        C.tube([pt(13,66,-47),pt(13,66,56),pt(66,66,79)],10,"8e5d36")
        C.cord([pt(11,66,-31),pt(0,66,-72),pt(73,65,-54)],8,"dfd7ac",8)
        C.ball(pt(89,65,27),(73,62,67),"99c4b6",20,12)
        C.loft([(-41,38,38),(-32,44,44)],"d9e6d5",20,center=pt(89,65,0))
        C.loft([(78,44,44),(87,49,49),(98,30,30)],"487879",20,center=pt(89,65,0))
        C.ball(pt(89,65,104),(12,12,13),brass)
        C.tube([pt(138,65,26),pt(170,65,54),pt(176,65,85),pt(196,65,95)],[23,17,13,14],"acd2c4",14)
        for a in (0,1,2,3,4):
            C.ball(pt(89+13*cos(a*tau/5),126,29+13*sin(a*tau/5)),(7,4,9),"faf1d2",10,6)
        C.disc(pt(89,132,29),6,5,brass)
    if role=="Qin":
        # Brass elevator inspection lamp on a square rubber base.
        C.box(pt(48,64,28),(122,99,19),ink,5)
        C.loft([(32,54,54),(46,59,59),(54,54,54)],"8a5b34",14,center=pt(48,64,0))
        C.loft([(54,44,44),(110,46,46),(151,41,41)],"ffeabc",16,center=pt(48,64,0))
        for i in range(6):
            a=i*tau/6
            C.tube([pt(48+49*cos(a),64+49*sin(a),46),pt(48+49*cos(a),64+49*sin(a),160)],5,brass,7)
        C.loft([(147,56,56),(161,56,56),(179,38,38),(186,28,28)],"935533",16,center=pt(48,64,0))
        C.cord([pt(-1,64,163),pt(-13,64,234),pt(110,64,234),pt(97,64,163)],5,ink,7,steps=15)
        C.ball(pt(48,64,184),(14,14,12),brass)
def tailored_apron(color,trim,start=810,top=1245):
    c=W.chest
    def F(x,z,a=0):
        if role=="Jiang":
            a+=21*max(0.,1.-abs(z-1175)/190)
        return W.torso_surface(x,z,31+a)
    for side in (-1,1):
        pts=[F(side*76,top-25),F(side*68,1300),F(side*63,1340),F(side*64,1373),V((side*62,76+W.lean,1407)),V((side*61,-19,1420)),V((side*80,-82,1338))]
        c.tube(pts,13,color,9,aspect=.38)
    prev=None
    for j in range(20):
        z=start+(top-start)*j/19
        half=145-(10 if role=="Jiang" else 43)*max(0,min(1,(z-990)/134))
        row=[c.vertex(F((2*i/12-1)*half,z),color) for i in range(13)]
        if prev is not None:c.join(row,prev,True,False)
        prev=row
    for z in (start+19,top-13):
        c.tube([F(194*(i/16-.5),z,3) for i in range(17)],2.2,trim,6)
    for x in (-76,76):c.disc(F(x,top-22,7),8,5,brass)
    for s in (-1,1):
        c.tube([F(s*(140-(8 if role=="Jiang" else 38)*max(0,min(1,(z-990)/134))),z,4) for z in range(start+7,top-9,20)],2.8,trim,6)
    for x in (-46,46):
        c.box(F(x,965,6),(73,13,89),W.light(color,1.22),5,r=(0,.04,-.19 if x>0 else .19))
        c.disc(F(x,996,16),4.6,5,brass,8)
def swallow(c,at,k,tint):
    x,y,z=at
    def local(a,b):return (x+k*a,y,z+k*b)
    for s in (-1,1):
        c.tube([local(0,0),local(s*19,11),local(s*37,14),local(s*61,26)],[5*k,9*k,5*k,1.3*k],tint,7)
        c.tube([local(0,1),local(s*4,-14),local(s*14,-36)],[6*k,4*k,1.1*k],tint,6)
    c.ball(local(0,8),(5*k,5*k,7*k),tint,8,6)
def embroidered_band(c,pt,axis,color):
    a=V(axis).normalized()
    c.tube([pt-a*32,pt+a*32],78,color,24)
    for s in (-1,1):c.tube([pt+a*(s*24-3),pt+a*(s*24+3)],79,brass,24)
def outfit():
    c=W.chest;F=W.torso_surface
    if role=="Qing":
        tailored_apron("23517e","f5f5d4")
        # Three rolls of dyed wax-resist cotton on a diagonal shoulder sling.
        for i in range(3):
            x=-82+80*i
            y=-153-28*(i%2)
            z=1378+38*(i%2)
            c.tube([(x+28,y,946),(x,y,z)],38,["2585ae","2c5494","2192aa"][i],18)
            for h in (1015,1219,1342):
                a=x+(z-h)*.061
                c.tube([(a,y,h-8),(a,y,h+8)],39,"f5eac8",14)
            c.tube([(x,y,z),(x,y,z+6)],33,"eedbb2",14)
            c.tube([(x,y,z+6),(x,y,z+9)],19,"3a4a5f",14)
        for s in (-1,1):
            c.tube([(s*86,-121,1291),(s*85,-155,1143),(s*69,-171,952)],7,"fbcd75")
            c.tube([F(s*32,1089,39),F(s*47,1115,39),F(s*59,1124,39)],2,white)
        swallow(c,F(0,1174,38),1.05,"faf1cf")
        for j in range(3):swallow(c,F((-1+j)*69,880,38),.45,"f6eace")
    elif role=="Man":
        # Brass-capped paper tubes rise above shoulder and stay on the backpack.
        for hand in (-1,1):
            x=hand*147
            c.tube([(x,-200,989),(x+hand*31,-208,1439)],28,"b75b3e",14)
            for h in (1030,1210,1413):
                a=x+hand*(h-990)*.069
                c.tube([(a,-203,h),(a,-203,h+13)],32,brass,14)
            c.tube([(x+hand*31,-208,1439),(x+hand*33,-208,1456)],31,"2c5b54",14)
        c.box((0,-278,1033),(167,13,97),"fff2ca",5)
        c.tube([(-78,-286,1072),(0,-286,1028),(78,-286,1072)],3,"ac7145")
        c.disc((0,-290,1028),11,8,"bc4537")
        c.box(F(60,1254,29),(87,12,57),"faf1d2",4,r=(0,.05,-.1))
        swallow(c,F(61,1254,40),.52,"254b4d")
    elif role=="Ruan":
        # Collapsible swallow kite stowed across the upper back; paper sails
        # are explicitly two-sided, spars and tassels readable at street scale.
        pts=[(0,-212,1347),(-237,-182,1485),(-176,-203,1242),(0,-233,1085),(176,-203,1242),(237,-182,1485)]
        middle=(0,-245,1266)
        for j in range(6):
            ring=[c.vertex(p,["af3a37","ffd26b","367f9a"][j%3]) for p in (pts[j],pts[(j+1)%6],middle)]
            c.face(ring,False);c.face(ring[::-1],False)
            c.tube([pts[j],pts[(j+1)%6]],4,brass,6)
            c.tube([middle,pts[j]],3,"bb8250",6)
        for s in (-1,1):
            c.cord([(0,-233,1085),(s*51,-237,1030),(s*86,-208,949),(s*125,-202,841)],3,white,6,steps=12)
            for j in range(3):c.ball((s*(54+27*j),-225+j*8,1009-67*j),(28,6,9),"f39952",8,5,r=(0,s*.54,0))
            c.tube([(s*64,-95,1350),(s*109,-200,1308),(s*76,-203,1116),(s*51,-105,979)],9,"804434",8)
        c.disc(F(0,1153,34),43,11,"363e6c",14)
        swallow(c,F(0,1153,45),.60,"ffd16c")
    elif role=="Lu":
        tailored_apron("dcd2bc","815041",820,1207)
        c.disc(F(0,1113,37),55,9,"5f7472",24)
        for i in range(5):
            a=i*tau/5
            c.ball(F(26*cos(a),1113+26*sin(a),44),(13,5,11),"eac7ac",10,8,r=(0,a,0))
        c.disc(F(0,1113,46),9,6,brass,10)
        for i in range(2):
            c.box(F(29+i*15,1015,10),(15,6,80),"774a2e",1,r=(0,-.13,0))
    elif role=="Jiang":
        tailored_apron("81412a","e09454",755,1307)
        for s in (-1,1):
            c.disc(F(74*s,1134,54),7,6,brass)
            c.box(F(68*s,966,38),(16,14,113),"c68b51",4,r=(0,s*.09,0))
        for j in range(4):
            c.box(F(-41+19*j,1034,43),(12,11,98),["c36f39","d5ac62","a7afad","cc8442"][j],3)
        c.tube([F(-65+13*i,1051,52) for i in range(11)],8,"552f2a",8)
        c.disc(F(0,1215,61),42,9,"bf7a43")
        c.tube([F(-24,1238,67),F(24,1191,67)],5,"553429",8)
        c.tube([F(24,1238,67),F(-24,1191,67)],5,"553429",8)
        for j in range(4):
            c.tube([(14+(98-5*j)*cos(i*tau/31),-155-j*12,1084+(117-6*j)*sin(i*tau/31)) for i in range(32)],6,"ccb393",8)
        for s in (-1,1):c.tube([(s*65,-118,1051),(s*68,-182,1070),(s*62,-184,1141),(s*63,-115,1167)],12,"74503c",9)
    elif role in ("Qin","Xie"):
        for s in (-1,1):
            shoulder=V((s*W.shoulder,W.lean*.57-2,1347))
            elbow=V((s*(W.shoulder+42),3+(40 if s<0 and role=="Qin" else s*11)+W.lean*.69,1085))
            embroidered_band(c,shoulder.lerp(elbow,.53),elbow-shoulder,"c54936" if role=="Qin" else "eaa344")
        if role=="Qin":
            c.disc(F(0,1152,37),49,11,"233653",16)
            for j in (-1,1):
                c.tube([F(j*24,1162,44),F(0,1180,44),F(-j*24,1162,44)],3,brass,6)
                c.tube([F(j*24,1144,44),F(0,1126,44),F(-j*24,1144,44)],3,brass,6)
            c.tube([F(x,1040,30) for x in range(-138,139,8)],8,"e29639",10)
            for q in (-1,1):
                c.tube([F(q*91,z,37) for z in range(1200,1301,14)],11,"20364b",12,aspect=.7)
                c.disc(F(q*91,1221,43),6.1,4,brass,9)
        else:
            # A real signal paddle follows the right forearm and talk cycle.
            hand=next(p for p in W.cast if p.id.endswith("_Gesture"))
            w=V((W.shoulder+42,120,842))
            hand.tube([w+V((-15,-73,-91)),w+V((-15,183,-91))],11,"be7e4f",9)
            hand.tube([w+V((-15,97,-91)),w+V((-15,178,-91))],13,white,8)
            pivot=w+V((10,238,-91))
            n=V((.64,.77,0)).normalized()
            hand.tube([w+V((-15,158,-91)),pivot],11,"cb9f56",9)
            hand.tube([pivot-n*10,pivot+n*10],92,ink,26)
            for sign in (-1,1):
                hand.tube([pivot+n*sign*9,pivot+n*sign*14],85,white,26)
                hand.tube([pivot+n*sign*14,pivot+n*sign*17],74,"cb453b" if sign>0 else "2e9071",26)
                hand.tube([pivot+n*sign*18+V((0,0,-46)),pivot+n*sign*18+V((0,0,46))],9,white,8)
            for z in (996,1009):c.tube([F(x,z,26) for x in range(-116,116,6)],6,"c2d4ad",8)
            c.tube([F(x,1087-int(x*.96),10,-1) for x in range(-138,139,6)],23,"674335",10)

            for s in (-1,1):
                c.tube([F(s*115,z,28) for z in range(932,1334,16)],17,"edb350",8,aspect=.55)
                c.tube([F(s*115,z,38) for z in range(932,1334,16)],5.6,"d2e6c1",6)
            c.tube([F(50,1210,53),F(93,1210,53)],5,"f8e7af")
def headwear(P,ell,path,line):
    ordinary_hair(P,ell,path,line)
    C=W.head
    if role in ("Man","Qin","Xie"):
        col={"Man":"285859","Qin":"1a3556","Xie":"173844"}[role]
        extra=11 if role=="Qin" else 0
        ell((0,-2,201),(106+extra,120+extra,55+extra),col,24,11,(-.11,0,0))
        ell((0,0,168),(100+extra,114+extra,25),ink,24,10)
        ell((0,78,146),(92,84,8),col,24,8,(-.14,0,0))
        for h in (158,164):line([(105*cos(a),117*sin(a)+6,h) for a in (j*pi/20 for j in range(21))],2.5,brass)
        C.disc(P(0,120+extra,191),19,7,brass,12)
        C.disc(P(0,124+extra,191),15,5,"8f402b" if role=="Xie" else col,12)
        for s in (-1,1):line([(s*4,130+extra,188),(s*12,129+extra,194)],2.35,brass)
    if role=="Qing":
        # Knotted resist-dyed head scarf above the eyebrows.
        ell((0,-2,160),(101,116,31),"245b83",25,10)
        for j in (-1,0,1):
            path([(j*12,-3,200),(22+j*17,74,214),(47+j*11,80,191)],8,"272746",7,aspect=.48)
        for i in range(10):
            a=pi*i/9
            ell((96*cos(a),110*sin(a)+3,160),(4,5,6),white,8,6)
        for i in (-1,1):
            path([(-96,14,155),(-107,10,154),(-123,0,172+i*19),(-145,-25,167+i*42)],11,"2a698c",9,aspect=.44)
        ell((-100,15,156),(18,18,13),"9ecdda")
    if role=="Jiang":
        # Goggles pushed up high, ordinary spectacles stay over the eyes.
        ell((0,-11,182),(98,116,64),"6b4128",24,12)
        for s in (-1,1):
            line([(s*59,90,171),(s*81,59,173),(s*95,-3,167),(s*84,-55,174)],11,"452d25")
            C.disc(P(s*36,108,171),35,18,"382622",16)
            C.disc(P(s*36,118,171),31,12,brass,16)
            C.disc(P(s*36,125,171),25,5,"325368",16)
            line([(s*36-14,129,172),(s*36-2,129,186)],2.7,"8ad7ce")
        line([(-11,116,172),(0,121,174),(11,116,172)],4.,brass)
    if role in ("Ruan","Lu"):
        y=92 if role=="Ruan" else 98
        x=(-69 if role=="Ruan" else 69)
        for i in range(6):
            a=tau*i/6
            ell((x+14*cos(a),y,172+14*sin(a)),(8,9,11),"ed8446" if role=="Ruan" else "f8c2b0",10,6,(0,a,0))
        ell((x,y+9,172),(9,7,9),brass,10,6)
        path([(x,y,164),(x+(25 if x>0 else -25),40,154),(x,-45,132)],3,brass,6)
ordinary_hair=W.hairdo
W.hairdo=headwear
W.prop=hand
def build(role,config,idx):
    W.index=idx+2
    W.id,W.height,W.build,W.fw,W.jaw,W.skin,W.hair,W.iris,W.coat,W.trim,W.pants,W.shoe,W.accent=config
    W.scale=W.height/1700.
    W.man=W.id in ("zhou","shenheng","father","boss")
    W.child=False;W.old=W.id=="florist";W.runner=W.id in ("zhou","linran")
    W.lean=37 if W.old else (11 if W.id=="xuyao" else 0)
    W.cast=[]
    random.seed(968+idx)
    W.collection=bpy.data.collections.new("Neighbour / %s"%role)
    bpy.context.scene.collection.children.link(W.collection)
    W.body=Part("Base")
    W.chest=Part("Chest",(0,0,947),W.body)
    W.face();W.torso();W.legs();W.arms()
    outfit()
    W.bake_cast()
    (ROOT/(W.id+'.glb')).replace(ROOT/(role+'.glb'))
if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for idx,(role,config) in enumerate(PATTERNS.items()):
        if not args or role in args:build(role,config,idx)
    if not args:
        for area in bpy.context.screen.areas:
            if area.type=="VIEW_3D":
                area.spaces.active.shading.color_type='VERTEX'
                area.spaces.active.region_3d.view_location=(0,0,.95)
                area.spaces.active.region_3d.view_distance=5.85
                area.spaces.active.region_3d.view_rotation=Euler((pi/2,0,pi)).to_quaternion()
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"Yanhui-Workers.blend"),compress=True)

