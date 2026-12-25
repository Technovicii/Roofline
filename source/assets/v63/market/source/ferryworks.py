"""Tidewater freight, shelters, tree lines and the island skyline."""
from quay_art import *
from silkhouse import crown,finial

def lighter(prefix,tone):
    # Low enough to miss when airborne, high enough to pull up from the slip.
    tag,p,w,d,h,kind=row_info(MAP[prefix+'Lighter'])
    a=p+Z*h;new(tag+'_Hull',a)
    # Wide flat working deck matches the game's foot volume. Only the tapered
    # gunwale dips below it; the real recovery edge faces the north shore.
    shape=[(-.383,-.5),(.383,-.5),(.5,-.46),(.5,.458),(.398,.5),(-.398,.5),(-.5,.458),(-.5,-.46)]
    for start,stop,s1,s2,c in [(-1.82,-.643,.697,.94,INK),(-.643,-.322,.94,.976,tone),(-.322,-.212,.976,.989,PAP),(-.212,-.019,.989,1.02,tone)]:
        loft(a,[[(x*w*r,y*d*(.82+r*.18),z) for x,y in shape] for r,z in [(s1,start),(s2,stop)]],c)
    box(a-Z*.052,(w,d,.11),PLANK)
    for k in range(17):
        u=a+Y*(d*((k+1)/18-.5))+Z*.009
        flat(u,w-.214,.029,WALNUT)
    for s in (-1,1):
        flat(a+X*s*(w*.5-.144)+Z*.013,.156,d-.13,tone)
        p=a+V((s*(w*.5-.43),d*.5-.384,.017))
        cyl(p,.13,.218,INK);cyl(p+Z*.139,.176,.041,BRASS)
        span(p+Z*.17,p+V((.6*s,4.1,.476)),.781,.039,BAM,11)
        for k in range(4):
            u=a+V(((w*.5+.055)*s,d*(.298-.221*k),-.49))
            ring(u,.456,.193,.217,INK,15,ry(pi/2))
            pole(u+Z*.381,u-X*s*.146+Z*.529,.043,SILK)
    c=a-Y*(d*.5-1.766)
    box(c+Z*1.036,(w*.756,2.972,2.072),tone)
    col('PilotHouse',c+Z*1.036,(w*.756,2.972,2.072))
    box(c+Z*1.453,(w*.772,3.024,.787),POOL)
    for i in range(5):
        box(c+X*((i-2)*w*.178)+Z*1.443,(.091,3.092,.815),BAM)
    box(c+Z*2.113,(w*.896,3.336,.208),PAP)
    box(c+Z*2.223,(w*.879,3.317,.133),INK)
    col('CabinEave',c+Z*2.122,(w*.896,3.322,.313))
    plaque(c+Y*1.594+Z*.674,'船 工  |  归 航',2.38,.49,INK,WHITE,pi)
    u=c+X*(w*.249)+Z*2.276
    pole(u,u+Z*2.697,.055,BRASS);pole(u+Z*2.461,u+Z*2.461-X*1.745,.047,BAM)
    piece(u+Z*2.43-X*.897,Q,1.488,.876,BLUE if prefix=='Tea' else CORAL)
    pearl(u+Z*2.819)
    finish()
    tag,p,w,d,h,kind=row_info(MAP[prefix+'Cleat'])
    a=p+Z*h;new(tag+'_Slip',a)
    box(a-Z*.225,(w,d,.45),WALNUT)
    for s in (-1,1):
        box(a+X*(w*.5-.271)*s-Z*1.878,(.345,d-.172,3.54),INK)
        cyl(a+X*(w*.5-.268)*s-Z*.229,.286,.252,COP,9)
    for j in range(6):
        box(a+Y*(d*((j+.5)/6-.5))-Z*.043,(w-.044,d/6-.022,.093),BAM)
    box(a-Y*(d*.5-.067)-Z*.046,(w,.174,.136),JADE)
    finish()

def spanway(x,n,l,half,shade,name):
    a=V((x,n,0)); new('CoveredBridge_'+str(x),a)
    for side in [-1,1]:
        for back in [-1,1]:
            b=a+X*side*half+Y*back*4.93
            lathe(b,[(0,.321),(.198,.258),(.63,.193),(l-.68,.139),(l-.261,.25),(l,.259)],WALNUT,8)
            col('BridgePillar',b+Z*l*.5,(.339,.339,l))
            beam(b+Z*(l-1.474),b-X*side*1.439+Z*(l-.197),.147,COP)
            pearl(b+V((side*.13,back*.19,l-.815)))
        beam(a+V((side*half,-5.266,l-.194)),a+V((side*half,5.266,l-.194)),.247,WALNUT)
        beam(a+V((-half-.297,side*4.93,l-.178)),a+V((half+.297,side*4.93,l-.178)),.279,WALNUT)
        plaque(a+V((0,5.771*side,l-.199)),name,3.221,.686,TEA,WHITE,pi if side==1 else 0)
    # A traversable, flat ceramic canopy, with shadow cut into the eaves.
    width=2*half+1.1
    box(a+Z*(l-.011),(width,11.44,.388),shade)
    col('CrossingRoof',a+Z*l,(width,11.44,.41))
    for k in range(1,int(width/.492)):
        x=(k/int(width/.492)-.5)*width
        box(a+V((x,0,l+.19)),(.079,11.438,.023),INK)
    for s in [-1,1]:box(a+Y*s*5.573+Z*(l+.198),(width,.183,.037),COP)
    finish()
def hut(p,w,d,height,roof,wall,sign='',yaw=0.):
    a=V(p); q=rz(yaw);u=trans(a,q); new('RestHouse_'+str(int(a.x))+'_'+str(int(a.y)),a)
    box(u(0,0,height*.5),(w,d,height),wall,q)
    P.hit('RestHouse',u(0,0,height*.5),(w,d,height),q)
    for i in range(2):
        aft=(2*i-1)*d*.5
        box(u(0,aft,height*.531),(w,.146,height*.382),POOL,q)
        for k in range(6):
            box(u(w*(k*.19-.475),aft,height*.5),(.145,.21,height),WALNUT,q)
        for level in (.121,.312,.732,.876):
            box(u(0,aft,height*level),(w,.189,.12),COP if level==.732 else WALNUT,q)
    box(u(0,0,height+.093),(w+.71,d+.69,.188),WALNUT,q)
    P.hit('RoofEaves',u(0,0,height+.095),(w+.71,d+.69,.19),q)
    P.gable(a+Z*(height+.188),w+.845,d+.83,min(1.237,w*.196),roof,COP,yaw)
    if sign:plaque(u(0,-d*.5-.143,height*.754),sign,w*.893,.557,INK,WHITE,yaw)
    for side in (-1,1):
        pearl(u(side*w*.437,-d*.5-.259,height*.666))
    finish()

def shelters():
    hut((55.7,152,7.1),5.22,3.4,2.58,RUS,'cf3dcad','茶 舟')
    hut((108.38,145,7.85),2.23,2.73,2.29,TEA,'cbb7d4d','守 塔 人')
    for j,tag in enumerate(['Apples','Lime1','Ember0','NorthEnd8','NorthEnd9','Thread0','Yarn1',
            'Berry','WaterShop','PastaMill','BookPages','WormLoft','JasperLoft','OrchardPost','Waffle',
            'Waffle2','SaltG','GearLeft','Chili','Pavilion','SeedBank','SaltC','InkStone','WormHouse',
            'EastInn','Cane','SpiceHouse','WaterPath2','Stock','Waffle4','Waffle5']):
        if tag not in MAP:continue
        tag,p,w,d,h,kind=row_info(MAP[tag])
        xoffset=(w*.5-3.226)*(1 if j%2 else -1); noffset=d*.5-2.783
        if tag=='WaterPath2':xoffset=-5.774
        if tag=='WaterShop' or tag=='GearLeft':xoffset=w*.5-2.908
        if tag=='Pavilion':noffset=-4.124
        if tag=='Stock':xoffset=2.667;noffset=-3.967
        if tag=='Cane':xoffset=4.125;noffset=-2.904
        if tag=='SpiceHouse':noffset=-3.023;xoffset=-2.266
        if tag=='PastaMill':xoffset=4.247;noffset=5.224
        hut(p+V((xoffset,noffset,h)),3.793 if j%4 else 4.345,3.159,2.24+.147*(j%4),[TEA,RUS,SLATE][j%3],['cf2deb1','cb57a54','ce9d3a6'][j%3])
    for i,(x,n,z,yaw,label) in enumerate([
        (154,201,-3.96,-1.1,'Mountains'),(-200,58,-3.96,1.426,'Greenway'),
        (201,-169,-3.96,2.49,'Circle'),(-81,-198,-3.96,.131,'Stack'),
        (-35,195,-3.96,.38,'Passengers'),(205,44,-3.96,1.7,'Letters')]):
        if label=='Greenway':
            # Soft, weathered varnish on the morning ferry, not a blown-out
            # cabin. No permanent change to common scenery swatches.
            saved=P.BONE,P.PAPER,P.GLAZE
            try:
                P.BONE,P.PAPER,P.GLAZE='c49c72','cfab75','g1b5258'
                P.ferry((x,n,z),label,yaw,TEA)
            finally:P.BONE,P.PAPER,P.GLAZE=saved
        else:P.ferry((x,n,z),label,yaw,TEA if i%2 else RUS)

def gardens():
    for j,(x,n) in enumerate([
        (110,34),(110,65),(108,92),(95,34),(61,69),(42,69),(8,68),(-14,69),(-39,69),
        (-69,61),(-89,16),(-86,-4),(-108,-29),(-109,-54),(-104,-97),(-88,-100),
        (36,-71),(55,-70),(84,-85),(88,-65),(106.12,-90.57),(110,-33),(88,2),
        (-154,83),(-149,43),(-169,17),(-137,17),(-129,-11),(-147,-49),(-146,-100),
        (-178,-149),(-91,-139),(-111,-174),(-86,-167),(-17,-148),(-5,-142),(69,-136),(135,-173),
        (154,-137),(139.13,-82.34),(178,-44),(148,24),(162,51),(166,68),(172,96),
        (170,151),(144,153),(120,146),(64,158),(34,141),(7,155),(-10,146),(-29,141),(-59,144),
        (-79,151),(-118,146),(-148,142),(-173,149)]):
        # Reject intersections with occupied footprints and circulation.
        if any(x>l-1 and x<r+1 and n>s-1 and n<t+1 and kind not in ('ground','low') for _,l,r,s,t,b,z,kind in LOTS):continue
        if any(x>min(x0,x1)-w*.52-.96 and x<max(x0,x1)+w*.52+.96 and n>min(n0,n1)-w*.52-.96 and n<max(n0,n1)+w*.52+.96 for x0,n0,z0,x1,n1,z1,w in RAMPS):continue
        if any(hypot(x-u,n-v)<r+1 for u,v,z,r,h,b in LIFTS):continue
        if not any(x>=l+.72 and x<=r-.72 and n>=s+.72 and n<=t-.72 and kind=='ground' for _,l,r,s,t,b,z,kind in LOTS):continue
        a=V((x,n,0));new('MarketPlane_%02d'%j,a)
        P.treebox(a,.883+(j%4)*.116,j,TEA if j%3 else RUS)
        if x==139.13 and n==-82.34:
            # The canopy is trained away from the press. At full height an
            # untrimmed 5 m bough reaches past the wall into the 1.28 m slit.
            # Shape the branch and its leaves together; do not move the tree
            # planter or change its footprint or trunk collider.
            for v in T.verts:
                if v.z<=2.81:continue
                t=min(1.,(v.z-2.81)/2.4)
                v.y-=t*t*(3.-2.*t)*1.14
                if v.y>.55:v.y=.55+1.168*math.tanh((v.y-.55)/1.168)
            assert max(v.y for v in T.verts)<1.72
        finish()
def build(market):
    section('06  /  Canal craft • boatmen and the long way back')
    lighter('Tea',TEA);lighter('Mill',RUS)
    spanway(77,124,5.12,8.11,TEA,'花 桥')
    spanway(-69,123,4.79,2.63,RUS,'菜 桥')
    spanway(0,-120,5.48,4.91,TEA,'南 桥')
    spanway(147,-119,5.08,2.91,RUS,'灯 桥')
    gardens()
    shelters()
