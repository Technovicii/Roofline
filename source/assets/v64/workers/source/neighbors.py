"""Working hands / neighbours of Yanhui. Blender 4.3.
blender -b --factory-startup -t 2 -P neighbors.py
Uses the V7 ensemble millimetre pattern library. Each held prop
belongs to the existing animated body, with no extra colliders or draw calls.
Install next to roles.py or set YH_ENSEMBLE to the full path of ensemble.py.
"""
import os, sys, importlib.util, pathlib, math, random, bpy
from math import sin,cos,tau,pi
from mathutils import Vector as V, Euler
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
sys.dont_write_bytecode=True
source=pathlib.Path(os.environ.get('YH_ENSEMBLE',str(HERE.parents[2]/'v6/people/source/ensemble.py')))
spec=importlib.util.spec_from_file_location('workshop',str(source))
W=importlib.util.module_from_spec(spec)
spec.loader.exec_module(W)
W.ROOT=ROOT
original_hand=W.prop
original_hair=W.hairdo
cream='f8e8c2'; gold='e3ad55'; navy='1e2d3f'
# Skin, hair, iris, jacket, piping, trousers, shoes, accent, face width, jaw.
people={
'Meng':('boss','bf896e','292e33','51352c','367d82','16334a','324353','513528','e4bd74',1.036,1.044),
'Bao':('gubo','bd8c69','ede3cd','574435','ab5330','efbc65','354857','462b22','f2c077',.978,1.064),
'Deng':('mother','eab499','543d2e','523625','1e7472','dcaf75','2f4446','69352c','f2cb75',1.022,1.007),
'He':('florist','c98b66','5c4645','482923','ad5540','ddbf83','47313a','3d2c2e','f8af58',.987,1.025),
}
def ring(C,p,xr,yr,width,col,n=24):
    C.tube([V(p)+V((xr*cos(a*tau/n),yr*sin(a*tau/n),0)) for a in range(n+1)],width,col,7)
def fish_box(C,pt):
    # Fish from the ice box: a slatted crate with reflective scales,
    # pale lower flank, forked tail and three exposed ice chips.
    C.box(pt(64,55,39),(282,149,17),'7c4b2b',5)
    for side in (-1,1):
        for k in (0,1):
            C.box(pt(64,55+side*71,53+22*k),(280,9,18),['bd7946','d99f67'][k],2.)
        C.box(pt(64+side*132,55,65),(12,148,62),'a87145',3)
        for r in (0,1): C.disc(pt(64+side*132,132,54+21*r),4.2,4,navy,8)
    for x,y,ang in [(-45,88,.25),(75,102,.21),(145,61,.35),(120,16,.4)]:
        C.box(pt(x,y,74),(51,32,44),'b0d6e3',7,r=(.17,ang,-.12))
    # Counter-rotate the upper fins. More pronounced than a natural
    # glint so that the sea bream is legible at a five-metre approach.
    C.ball(pt(44,72,114),(109,36,44),'6696a9',24,13,r=(0,.035,0))
    C.ball(pt(45,74,105),(105,37,34),'dce5dd',22,11)
    C.ball(pt(54,75,134),(87,27,23),'3c6a7e',19,10)
    for sign in (-1,1):
        C.ball(pt(169,72,111+sign*19),(45,12,14),'bd684a',14,9,r=(0,-sign*.53,0))
    C.ball(pt(96,72,154),(36,8,11),'314f61',14,6,r=(0,-.24,0))
    C.ball(pt(27,109,111),(35,5,12),'ab673f',13,6,r=(0,.25,0))
    C.disc(pt(-31,101,124),10,8,cream,16)
    C.disc(pt(-31,106,124),6,5,navy,14)
    C.disc(pt(-33,109,126),2.4,3,'ffffff',8)
    for j in range(6):
        x=15+16*j
        C.cord([pt(x,107,138),pt(x+11,115,133),pt(x+8,112,123)],1.6,'b0dace',6,steps=5)
def rope(C,pt):
    # Four turns and a wrapped whipping, a loose tail run back under
    # the hand. Unlike the accountant's radio it reads hollow in silhouette.
    C.tube([pt(2,65,-56),pt(2,65,36)],14,'b28248',12)
    for j in range(4):
        xr,rz=127-9*j,139-10*j
        y=67+10*j
        pts=[pt(3+xr*cos(tau*a/40),y+3*cos(tau*a/10),-120+rz*sin(tau*a/40)) for a in range(41)]
        C.tube(pts,8.8,['d7a05a','f1c47d','dbac67','f4cf94'][j],9)
    for dx in (-22,-11,0,11,22):
        C.tube([pt(dx,33,23),pt(dx,53,37),pt(dx,99,30),pt(dx,109,-11),pt(dx,64,-27),pt(dx,34,-17)],6.2,'76482e',7)
    C.cord([pt(17,79,-16),pt(87,147,-98),pt(-87,142,-162),pt(51,142,-234),pt(20,151,-311)],8.7,cream,9,steps=32)
    C.tube([pt(22,151,-303),pt(20,151,-322)],10,'b94e36',10)
    for j in range(4):
        C.tube([pt(20,151,-320),pt(20+6*j-10,155-3*j,-343+j)],2.2,cream,6)
    # Loop work belt and side shoulder scarf.
    for side in (-1,1):
        C.cord([(side*58,-12+W.lean,1431),(side*137,108+W.lean,1406),(side*52,179+W.lean,1351),(0,156+W.lean,1336)],16,'383455',10,steps=15)
def tiffin(C,pt):
    # Dark handle, two stacked enameled tins, central brass clasp.
    C.tube([pt(-91,60,-87),pt(-91,60,-15),pt(-70,60,5),pt(66,60,5),pt(91,60,-15),pt(91,60,-87)],9,navy,10)
    for i in (0,1):
        z=-204+72*i
        C.loft([(z,76,76),(z+6,88,88),(z+68,88,88),(z+72,86,86)],'a5442b' if i==0 else 'bd5c33',24,center=pt(0,60,0))
        ring(C,pt(0,60,z+62),87,87,5,cream)
    C.loft([(-62,88,88),(-58,94,94),(-51,94,94),(-44,85,85),(-44,4,4)],'e2ba83',24,center=pt(0,60,0))
    C.box(pt(0,151,-122),(19,7,154),navy,3)
    C.box(pt(0,158,-87),(31,9,38),gold,3)
    C.disc(pt(0,166,-91),6,4,'854c33')
def hand(C,wrist):
    def pt(x,y,z):return wrist+V((x,y,z))
    C.ball(pt(8,34,3),(34,46,28),W.skin,15,10)
    if role=='Meng':
        for j in range(4):
            x=-25+j*17
            C.tube([pt(x,36,0),pt(x+6,86,3),pt(x+12,105,11)],[11,10,6],W.skin)
        C.tube([pt(25,22,9),pt(50,31,19),pt(58,51,27)],[13,10,7],W.skin)
        fish_box(C,pt)
    else:
        for j in range(4):
            z=-21+15*j
            C.tube([pt(-15,39,z),pt(-18,72,z+2),pt(-9,90,z+3),pt(14,93,z+2),pt(19,89,z+3)],[10,9,9,8,5],W.skin)
        C.tube([pt(15,29,1),pt(41,39,20),pt(42,65,28),pt(32,77,30)],[14,13,11,7],W.skin)
        if role=='Bao':rope(C,pt)
        else:tiffin(C,pt)
def tea(C):
    # Basket follows both elbows; stagger the bottom by 42 mm so the
    # right palm supports the base and the other closes around the rim.
    c=V((0,201,0))
    C.loft([(1011,143,60),(1018,162,68),(1144,203,96),(1155,208,99)],'734d33',28,center=c)
    for j in range(9):
        ring(C,c+V((0,0,1020+15*j)),164+5*j,69+3.4*j,6.5,'d79a59' if j%2 else 'b9783d',28)
    for i in range(20):
        a=tau*i/20
        C.tube([(166*cos(a),201+73*sin(a),1016),(207*cos(a),201+101*sin(a),1153)],4.2,'993e2c',7)
    # Green canister, gold leaf and two cups.
    p=V((-71,205,0))
    C.loft([(1141,50,50),(1151,61,61),(1261,61,61),(1270,54,54)],'164747',24,center=p)
    for z in (1161,1241,1266):ring(C,p+V((0,0,z)),61,61,3,gold)
    C.disc((-70,269,1205),24,5,cream)
    C.ball((-69,273,1206),(9,3,16),'398076',13,6,r=(0,.54,0))
    C.ball((-84,273,1201),(6,3,10),'328856',11,6,r=(0,-.55,0))
    for i in range(2):
        p=V((29+i*73,202,0))
        C.loft([(1140,24,24),(1150,25,25),(1197,36,36),(1202,37,37)],cream,17,center=p)
        ring(C,p+V((0,0,1192)),36,36,3,'355869')
    C.cord([(-178,209,1124),(-217,183,1403),(217,183,1403),(178,209,1124)],6.,'9b5e38',8,steps=34)
    for k in range(5):
        a=k*tau/5
        C.ball((38+15*cos(a),298,1103+15*sin(a)),(11,6,12),'e5ac55',11,6)
    C.disc((38,305,1103),9,6,'6d3530')
def hair(P,ell,path,line):
    original_hair(P,ell,path,line)
    if role=='Deng':
        for k in range(5):
            a=k*tau/5
            ell((68+11*cos(a),63,150+11*sin(a)),(10,5,9),cream,10,7)
        ell((68,68,150),(6,3,6),gold,10,6)
    elif role=='He':
        path([(-79,10,151),(-87,98,243),(94,106,238),(84,-4,146)],9,'af4531',9,steps=24)
        for k in (-1,1):ell((86+13*k,48,165+6*k),(18,8,7),cream,10,7)
    elif role=='Meng':
        ell((0,-6,201),(104,116,61),'263e56',24,11,(-.16,.10,0))
        ell((0,1,169),(98,112,36),'26465b',24,10)
        ell((0,88,149),(94,72,8),'245065',24,9,(-.18,0,0))
        path([(-71,62,166),(0,142,163),(71,62,166)],3,gold,steps=16)
        ell((0,115,183),(21,4,11),cream,14,7)
        ell((-16,118,184),(3,2,3),navy,9,5)
        ell((20,116,185),(6,2,10),gold,11,6)
def build(name,row,i):
    global role
    role=name
    W.id,W.skin,W.hair,W.iris,W.coat,W.trim,W.pants,W.shoe,W.accent,W.fw,W.jaw=row
    W.height,W.build=W.DATA[W.id][:2]
    W.scale=W.height/1700.
    W.index=i+3.
    W.man=W.id in ('boss','gubo')
    W.old=W.id in ('gubo','florist')
    W.lean=37 if W.old else (11 if W.id=='mother' else 0)
    W.runner=False;W.child=False
    W.cast=[]
    W.collection=bpy.data.collections.new('After the rain / '+name)
    bpy.context.scene.collection.children.link(W.collection)
    W.prop=hand;W.hairdo=hair
    W.body=W.Part('Base');W.chest=W.Part('Chest',(0,0,947),W.body)
    random.seed(2640+i)
    W.face()
    C=W.chest
    if role=='Deng':
        # Record the split before the old carriage, retaining fitted collar.
        class ReplaceWrap(Exception):pass
        ball=C.ball
        def omit(p,*args,**kwargs):
            if tuple(p)==(6,191,1147):raise ReplaceWrap()
            ball(p,*args,**kwargs)
        C.ball=omit
        try:W.torso()
        except ReplaceWrap:pass
        else:raise ValueError('Base pose changed')
        C.ball=ball
        tea(C)
    else: W.torso()
    if role=='Meng': W.sleeve='246779'
    if role=='Bao': W.sleeve='a04b27'
    if role=='He': W.sleeve='943936'
    W.legs();W.arms()
    W.bake_cast()
    (ROOT/(W.id+'.glb')).replace(ROOT/(role+'.glb'))
if __name__=='__main__':
    for i,(name,row) in enumerate(people.items()):build(name,row,i)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.shading.color_type='VERTEX'
            area.spaces.active.region_3d.view_location=(0,0,.94)
            area.spaces.active.region_3d.view_distance=4.2
            area.spaces.active.region_3d.view_rotation=Euler((pi/2,0,pi)).to_quaternion()
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Yanhui-FourHands.blend'),compress=True)
