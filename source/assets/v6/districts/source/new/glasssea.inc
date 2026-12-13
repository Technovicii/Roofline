"""Violet salt. Curved electrical curtains frame a ruined estuary at the last low sun."""
def shard(x,y,z,r,h,lean=0,reef=False):
    if zone=="glasssea" and not reef and -24<x<-.1 and abs(y-119)<max(7.,h*.32+5.):x-=13.7
    # A six-sided single crystal with asymmetric growth, twins, cleavage bands and a pointed cap.
    n=6 if h>2.7 else 5
    theta=R(0,TW);dx=h*lean;dy=h*R(-.29,.29)
    tint=choice([
        ['23425F','3086A0','5DBFD2','AEE5DD','5387BB','3E5C8C','A1D2DF'],
        ['49396B','5F498A','9674BD','D7ADE0','8A84CD','54568A','DBC2DA'],
        ['654865','BF7065','ECAA7A','FFD79B','B98AAD','774E7D','FFDBAF'],
        ['343868','25608D','5CA0C6','B5D3E8','7088BA','554B82','D9F8F4']])
    A=[];B=[]
    for k in range(n):
        a=k*TW/n+theta
        t=.83+.095*cos(a*2);u=.89+.085*sin(a)
        A.append(V((x+r*cos(a),y+r*sin(a),z)))
        B.append(V((x+t*dx+r*u*cos(a),y+t*dy+r*u*sin(a),z+t*h)))
    tip=V((x+dx+r*.19,y+dy,z+h))
    for k in range(n):
        q=(k+1)%n;a=A[k];b=A[q];d=B[k];c=B[q]
        # Contrasting long refraction bands rather than perfectly uniform prisms.
        face([a,b,c],tint[k],'polar');face([a,c,d],tint[(k+1)%6],'polar')
        face([d,c,tip],tint[6] if k%2 else tint[3],'polar')
        if h>3.5 and k%2==0:
            tube(d,tip,.012,white,'frost' if k==2 else 'alloy',4)
            if h>6:
                A1=a.lerp(d,.55);B1=b.lerp(c,.43)
                tube(A1+(d-tip)*.014,B1+(c-tip)*.014,.019,tint[3],'alloy',4)
                tube(a,d,.018,tint[3],'alloy',4)
def wreckage(x,y,h,w,shear):
    # Skeletal skyscrapers driven into the flats at irregular angles.
    z=sea-.7
    u=V((1,0,-shear));v=V((0,1,R(-.13,.13)));t=V((shear,R(-.40,.40),1));off=V((x,y,z))
    def P(a,b,c):return off+u*(w*a)+v*(w*.87*b)+t*c
    d=R(.16,.29)
    shape=[(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]
    heights=[h*R(.57,1.05) for k in range(4)]
    for k,(a,b) in enumerate(shape):
        index=(k+1)%4;e,f=shape[index]
        ah,bh=heights[k],heights[index]
        beam(P(a,b,0),P(a,b,ah+2.1),.51,slate,'alloy')
        for j in range(4):
            i=j/4;l=(j+1)/4
            a0=P(a+(e-a)*i,b+(f-b)*i,0);b0=P(a+(e-a)*l,b+(f-b)*l,0)
            a1=a0+t*(ah*(1-i)+bh*i+R(-2,2));b1=b0+t*(ah*(1-l)+bh*l+R(-2,2))
            if j!=k or k==1:
                face([a0,b0,b1,a1],'FFFFFF','curtain',rectuv(.194,h/29,j*.194,.29),True)
            beam(a0,a1+t*R(.6,3.5),.146,ash,'alloy')
            if j%2==0:beam(a1,a1+t*2+v*.34,.062,bronze)
        for floor_z in range(2,int(min(ah,bh)),4):
            beam(P(a,b,floor_z),P(e,f,floor_z),.31,aluminum)
            if floor_z%8==2:
                beam(P(a,b,floor_z),P(e,f,floor_z+4),.095,iron)
    for floor_z in range(3,int(h*.78),7):
        p=[P(a,b,floor_z) for a,b in shape]
        prism(p,[a+t*.36 for a in p],slate)
    for j in range(4):
        a,b=shape[j]
        p=P(a,b,heights[j]-.98)
        shard(*p,R(.5,1.4),R(2.2,7.1),shear)
def halo(x,y,height,r,phase=0):
    # The glow is contained in a folded, baked mesh. Each ribbon is independently editable.
    n=39
    for j in range(n):
        def vert(k,t):
            u=k/n
            a=phase+u*4*pi
            return (x+r*(.45*sin(a)+.28*cos(a*.5)+.41*t),y+r*5*(u-.5)+r*.35*cos(a),
                    height+r*(.26*sin(a*.73)+.12*cos(a*2))+(t-.5)*r*1.37)
        face([vert(j,0),vert(j+1,0),vert(j+1,1),vert(j,1)],'FFFFFF','veil',rectuv(1/n,1,j/n,0))
def glasssea():
    layer('A · drowned horizons')
    tide(sea)
    skyline(59)
    # Stranded service buildings and tectonic plates, no geometric walls around the player.
    for j in range(120):
        s=choice(S);x=s*R(12,76);y=R(-31,320);r=R(1,9)
        p=[(x+cos(a)*r*R(.78,1.),y+sin(a)*r*R(.72,1.),sea-.04) for a in (TW*k/6 for k in range(6))]
        q=[(a,b,z+R(.21,1.87)) for a,b,z in p]
        prism(p,q,choice(['45618A','6785A2','698CAA','7890B7','80658F']),'polar')
    layer('B · drowned skyscrapers')
    for j,(x,y,h,w,t) in enumerate([(-27,8,33,11,.19),(22,28,39,10,.49),(-34,52,39,16,.51),
                            (-28,89,53,11,-.41),(39,101,44,14,-.52),(23,138,22,12,.62),
                            (-29,153,43,12,.32),(29,182,37,11,-.39),(-19,203,26,10,-.4),
                            (34,226,51,17,-.26),(-37,258,44,16,.41),(21,281,35,10,.55)]):
        wreckage(x,y,h,w,t)
    layer('C · deposits and salt chimneys')
    for j in range(57):
        s=choice(S);x=R(13,52)*s;y=R(-16,294);height=R(5,29);w=R(.9,3.8)
        shard(x,y,sea,w,height,s*R(-.19,.36))
        for k in range(4):
            shard(x+R(-4,4),y+R(-4,4),sea,R(.41,w),R(2.7,height*.8),R(-.47,.47))
    # Low foreground masses leave a clean silhouette on either side of the lane.
    for s in S:
        for k in range(28):
            y=-3+k*9.6+R(-2,2);x=R(7.75,10.8)*s
            shutter=R(1.,4.)
            shard(x,y,sea,2.24,shutter+5.92,s*R(.13,.61))
            for l in range(5):
                shard(x+R(-1.1,1.1),y+R(-1.9,1.9),-2.,R(.39,1.09),R(1.7,4.),s*R(.13,.66))
    layer('D · open survey')
    for j,y in enumerate([6,40,80,120,160,200,240]):
        s=(-1)**j
        # Old enamel signs, sitting on basalt and crossed signal rods.
        x=5.96*s
        if j==3:y=113.72
        box(x,y,-2.99,1.24,1.2,6.33,slate,'alloy',.14)
        sign(x,y-.28,2.01,3.04,.76,j,-s*.55,True)
        cyl(x,y,1.91,.09,4.75,iron,'alloy',n=7)
        cyl(x,y,4.32,.135,.45,ice,'frost',n=7)
        for k in range(3):tube((x,y,2.77+k*.31),(x+s*(.93-.21*k),y,2.77+k*.31),.043,aluminum,'alloy')
    # Cracked edges creeping into the maintenance causeway.
    for i in range(79):
        s=choice(S);y=R(-8,250)
        if any(abs(y-k)<2.9 for k in (20,60,100,140,180,220)):continue
        a=V((4.94*s,y,.009))
        for k in range(rng.randint(2,5)):
            b=a+V((-s*R(.17,.56),R(-.45,.51),0))
            face([a,b,a+V((0,-.028*s,0))],choice(['B1DEE2','AABED8']),'polar',two=True)
            a=b
    layer('E · drift and discharge')
    for j in range(1010):
        s=choice(S);x=R(5.7,27)*s;y=R(-9,273);z=R(-.96,11.6)
        w=R(.009,.067)
        if j%53==0:w*=2
        p=[(x-w,y,z),(x,y-w,z+.48*w),(x+w,y,z),(x,y+w,z-.48*w)]
        g.shape(p+[(x,y,z+w*1.64),(x,y,z-w*1.64)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,5,1),(1,5,2),(2,5,3),(3,5,0)],choice([ice,white,brass]),'filament' if j%6==0 else 'frost')
    for s in S:
        for j in range(4):
            layer('F · electrostatic curtain '+('E' if s>0 else 'W')+str(j+1))
            halo(s*R(17,24),20+66*j,R(4,11),R(11,17),R(0,TW))
    layer('G · last light')
    for i in range(52):
        def F(j,t):
            u=j/52; r=u*2*pi
            return ((u-.5)*185,267+15*cos(2.5*r),2.81*sin(3*r)+6*sin(r)+4+t*33)
        face([F(i,0),F(i+1,0),F(i+1,1),F(i,1)],'FFFFFF','veil',rectuv(1/52,1,i/52,0))

    crystal_inlet()

def crystal_inlet():
    layer('H · the listening reef / tape 03')
    slab(-9.1,115.45,122.75,7.8,'Tape')
    for j in range(13):
        y=115.58+j*.57
        x=-12.88+.4*sin(j*.9)
        # Local prisms are deliberately beyond the listening platform.
        shard(x,y,-2.4,.68,3.62+1.3*sin(.7*j),-.12,True)
    for s in S:
        for j in range(5):
            x=-6.63-j*1.28
            yy=119+s*3.57
            shard(x,yy,-1.2,.59,2.24+.75*cos(j*.66),-.19,True)
        hit(-9.31,119+s*3.49,.49,6.14,.68,.99,'Ice')
    hit(-12.55,119,.89,.95,7.3,1.77,'Ice')
    for j in range(2):
        ring(-9.4,119,.013,.74+j*.17,.035,ice,'frost' if j else 'alloy')
    for j in range(4):
        box(-5.84-j*.57,119,.009,.094,1.21,.01,'B9E7E9','alloy')
    # Delicate, polished salt lamellae and a geologist's abandoned dial.
    box(-11.48,117.79,.37,.83,.73,.74,'335477','alloy',.08,'Meter')
    cyl(-11.48,117.79,.83,.31,.22,bronze,'alloy',16)
    cyl(-11.48,117.79,.946,.277,.021,ice,'frost',16)
    tube((-11.48,117.79,.969),(-11.62,117.91,.969),.013,navy,n=5)
    for k in range(8):
        ring(-11.48,117.79,.973,.197,.05,iron,'alloy',1,k*pi/4,k*pi/4+.12)
