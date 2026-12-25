"""Five additional trade-specific silhouettes on the unmodified V6 rig.
Blender 4.3: blender -b --factory-startup -t 2 -P second_shift.py
Keep next to neighbors.py in assets/v64/workers/source/.
"""
import os,sys,pathlib,math,random
from math import pi,tau,sin,cos
from mathutils import Vector as V,Euler
import bpy
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE))
from neighbors import W,ring,cream,gold,navy,original_hair
people={
 'Tao':('father','c68355','45312a','6b4137','824030','f2b25c','453445','462b29','eaa853',1.053,1.121),
 'Guo':('gubo','d3a786','766863','3a3135','4c455b','d0aa6d','383345','5a4433','e5b760',.964,.993),
 'Fang':('xuyao','e8b6a4','302737','4d3949','edeee1','4f9e96','306773','efdecc','cd7851',1.044,.993),
 'Su':('zhou','d09772','63362c','613f34','24526e','ffd06d','202c3f','75392b','ecab4a',1.038,.973),
 'Yi':('worker','c2946d','582f2d','503927','23394c','82664a','2b3945','603c2c','dba849',.99,1.017)}
def palm(C,w):
    def t(x,y,z):return w+V((x,y,z))
    C.ball(t(8,34,3),(34,46,28),W.skin,15,10)
    for j in range(4):
        z=15*j-21
        C.tube([t(-15,39,z),t(-18,72,z+2),t(-9,90,z+3),t(14,93,z+2),t(19,89,z+3)],[10,9,9,8,5],W.skin)
    C.tube([t(15,29,1),t(41,39,20),t(42,65,28),t(32,77,30)],[14,13,11,7],W.skin)
    if role=='Guo':
        # An open counting frame with uneven columns, a folded dispatch
        # underneath and a short binding of red cotton cord at the top.
        C.box(t(2,69,-55),(208,28,259),'413635',10)
        C.box(t(2,89,-55),(200,12,248),cream,3)
        for i in range(5):
            C.box(t(-83,101,55-i*31),(28,6,13),'a83225',2)
            C.box(t(-83,103,55-i*31),(4,6,6),gold,1)
        C.box(t(16,102,-49),(149,13,199),'773f26',5)
        C.box(t(16,111,-49),(134,9,179),'352121',3)
        for k in range(6):
            x=-38+21*k
            C.tube([t(x,116,-143),t(x,116,43)],2.3,gold,7)
            C.ball(t(x,119,24 if k in (1,3) else 3),(9,7,8),'f9dc9e',10,7)
            for j in range(4):
                y=-129+21*j+(32 if j>=(2*k+1)%5 else 0)
                C.ball(t(x,119,y),(9,7,8),'d19458' if k%2 else 'dda257',10,7)
        C.box(t(16,121,-15),(145,13,12),'a35c34',2)
        C.tube([t(27,99,79),t(51,99,118),t(71,99,78)],4,'863d31',7)
    else:
        # Clinic carrier, first-aid markings are turquoise on ivory.
        C.tube([t(-67,61,-64),t(-67,61,-12),t(-53,61,1),t(49,61,1),t(65,61,-12),t(65,61,-65)],7,navy,9)
        C.box(t(0,61,-157),(222,142,193),'206465',16)
        C.box(t(0,61,-72),(223,143,57),'76b3ab',12)
        C.box(t(0,134,-162),(154,12,136),cream,8)
        for a,b in [(23,85),(85,23)]:C.box(t(0,143,-161),(a,7,b),'1e857d',3)
        for x in (-77,77):C.box(t(x,133,-86),(17,9,38),gold,4)
def hat(P,ell,path,line):
    class NewHat(Exception):pass
    def save_eyes(p,*args):
        if (role=='Guo' and p==(0,-7,205)) or (role=='Yi' and p==(0,-3,184)):raise NewHat()
        ell(p,*args)
    try:original_hair(P,save_eyes,path,line)
    except NewHat:pass
    if role=='Guo':
        ell((-9,-12,200),(104,118,47),'7d674e',24,10,(.03,.11,0))
        ell((0,1,165),(93,104,21),'443127',22,9)
        ell((-7,88,158),(80,48,10),'8f7657',22,7,(-.19,0,0))
        for j in (-1,1):path([(j*79,53,175),(j*42,42,258),(j*22,-48,252),(j*54,-97,194)],2,cream,7)
        line([(82,53,97),(91,-8,185)],4,'dc9238',7)
    elif role=='Yi':
        ell((0,-5,206),(111,118,53),'172939',23,12,(-.12,0,0))
        ell((0,-5,171),(95,109,31),'253749',22,9)
        ell((0,83,144),(92,67,9),'151c29',20,8,(-.15,0,0))
        path([(-88,41,170),(0,155,157),(88,41,170)],5,gold,steps=23)
        ell((0,117,194),(21,4,19),gold,18,8)
        for s in (-1,1):line([(s*5,122,194),(s*43,110,202)],3,cream)
    elif role=='Fang':
        ell((0,-19,202),(99,104,42),'fbfaed',24,11)
        W.head.box(P(0,58,209),(157,34,57),'fcfbee',9,r=(-.24,0,0))
        for x,z in ((8,27),(27,8)):W.head.box(P(0,84,211),(x,9,z),'2a938b',1)
        line([(-73,85,195),(73,85,195)],2.5,'318c8c')
    elif role=='Su':
        # Twin round rain goggles on the brow; belt lamp is carried low.
        for s in (-1,1):
            ell((s*37,85,167),(33,14,26),navy,18,10)
            ell((s*37,95,167),(29,9,23),gold,18,9)
            ell((s*37,102,167),(23,6,17),'396173',16,9)
            ell((s*37-8,109,171),(5,2,9),'cbebea',10,6,(0,-.56,0))
            line([(s*65,90,167),(s*93,24,166),(s*69,-62,169)],6,navy,9)
        line([(-11,105,166),(11,105,166)],6,navy)
def work():
    C=W.chest;F=W.torso_surface
    if role=='Tao':
        # Folded pleats are formed around a ferrule rather than drawn on
        # the cloth. The curved handle passes through the relaxed left hand.
        p=V((-W.shoulder-21,65,741))
        def pt(x,y,z):return p+V((x,y,z))
        C.tube([pt(0,0,-538),pt(0,0,74)],9,'8f573a',10)
        C.cord([pt(0,0,68),pt(0,0,166),pt(-92,0,163),pt(-69,0,91)],10,'532e27',9,steps=21)
        C.loft([(-525,6,6),(-491,10,10),(-458,21,21),(-229,44,44),(-135,53,53),(-101,61,61)],'143951',25,center=p)
        for i in range(10):
            a=tau*i/10
            C.tube([pt(r*cos(a),r*sin(a),z) for r,z in [(10,-477),(43,-230),(56,-117),(63,-91-15*(i%2))]],[3,8,15,6],['1c7694','4a97a4'][i%2],7)
        C.loft([(-215,54,54),(-189,55,55)],gold,20,center=p)
        C.disc(pt(0,56,-201),7,6,'ae4b2a',11)
        C.tube([pt(1,21,48),pt(-23,77,74),pt(-56,72,-76)],3,'a23529',7)
        C.tube([pt(-56,72,-75),pt(-56,75,-114)],[6,14],'ca553e',9)
        C.cord([(-121,14,1395),(-54,186,1379),(79,188,1372),(106,19,1398)],21,'d38a45',11,steps=22)
    elif role=='Su':
        # A rounded caged work light. It is part of the original moving
        # forearm and adds neither a dynamic lamp nor a shadow pass.
        C=next(p for p in W.cast if p.id.endswith('_LForearm'))
        p=V((-W.shoulder-31,46,742))
        def t(x,y,z):return p+V((x,y,z))
        C.tube([t(0,-78,-77),t(0,-78,-11),t(0,-61,4),t(0,61,4),t(0,78,-11),t(0,78,-77)],7,navy,9)
        C.loft([(-258,69,69),(-251,78,78),(-227,76,76),(-213,59,59),(-106,59,59),(-92,80,80),(-63,71,71),(-45,31,31)],'d68431',22,center=p)
        C.loft([(-214,61,61),(-195,63,63),(-131,63,63),(-106,61,61)],'ffefaf',22,center=p)
        for j in range(7):
            a=tau*j/7
            C.tube([t(69*cos(a),69*sin(a),-221),t(69*cos(a),69*sin(a),-95)],4,navy,7)
        for z in (-228,-93):ring(C,t(0,0,z),75,75,5,navy)
        C.disc(t(1,75,-237),8,5,'a32b25')
    elif role=='Yi':
        # Fan of punched tickets and visible roll carrier at the hip.
        p=V((-W.shoulder-21,64+W.lean*.35,742))
        for j in range(4):
            a=-.54+j*.33
            C.box(p+V((78*sin(a),34+j*4,78*cos(a))),(70,4,139),[cream,'8bbebd','de916b','d6c290'][j],2,r=(0,a,0))
            for dh in (98,119):
                C.box(p+V((dh*sin(a),39+j*4,dh*cos(a))),(49,2,6),navy,1,r=(0,a,0))
            C.disc(p+V((126*sin(a),39+j*4,129*cos(a))),5,3,'693831')
        C.box(F(80,942,12),(120,48,123),'592f22',10)
        C.disc(F(80,942,38),43,9,cream,22)
        C.disc(F(80,942,44),18,6,'70462e',15)
        C.box(F(116,876,38),(26,8,95),cream,2)
    elif role=='Fang':
        C.cord([(-63,45,1406),(-131,211,1124),(120,199,1079),(76,25,1415)],5,'245761',8,steps=24)
        C.tube([F(-33,1144,32),F(-36,1042,41)],6,'225359')
        C.disc(F(-38,1032,55),24,14,'adbbc1')
        C.disc(F(-38,1032,64),19,6,navy)
def build(r,config,i):
    global role
    role=r
    W.id,W.skin,W.hair,W.iris,W.coat,W.trim,W.pants,W.shoe,W.accent,W.fw,W.jaw=config
    W.height,W.build=W.DATA[W.id][:2]
    W.scale=W.height/1700.;W.index=i+3
    W.man=W.id in ('gubo','father','worker','zhou')
    W.old=W.id=='gubo';W.child=False;W.runner=W.id=='zhou'
    W.lean=37 if W.old else (11 if W.id in ('worker','xuyao') else 0)
    W.cast=[];random.seed(9610+i)
    W.collection=bpy.data.collections.new('Second shift / '+r)
    bpy.context.scene.collection.children.link(W.collection)
    W.body=W.Part('Base');W.chest=W.Part('Chest',(0,0,947),W.body)
    W.hairdo=hat;W.prop=palm
    W.face();W.torso()
    W.sleeve={'Yi':'1c3247','Guo':'45394d','Fang':'d3e9e3','Tao':'714235','Su':'1b435e'}[r]
    W.legs();W.arms();work()
    W.bake_cast()
    (ROOT/(W.id+'.glb')).replace(ROOT/(role+'.glb'))
if __name__=='__main__':
    for i,entry in enumerate(people.items()):build(*entry,i)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.shading.color_type='VERTEX'
            area.spaces.active.region_3d.view_location=(0,0,.94)
            area.spaces.active.region_3d.view_distance=5.2
            area.spaces.active.region_3d.view_rotation=Euler((pi/2,0,pi)).to_quaternion()
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Yanhui-SecondShift.blend'),compress=True)
