"""Platforms one does not have to visit: an older staff laundry west of
the main hall, and its neighbour on the day shift across the tracks.
Do not put order gates or collectible checklists inside these buildings.
Positive Y is north. Roof plates and returned cuts use the old eaves."""
from ring_kit import *
def plate(tag,x0,x1,y0,y1,z,d=.354,paint='p768682',rim=None):
    assert x1>x0 and y1>y0
    x=(x0+x1)*.5;y=(y0+y1)*.5
    block(tag,(x,y,z-d*.5),(x1-x0,y1-y0,d),paint)
    if rim:
        for s in S:
            box((x+s*(x1-x0)*.5,y,z-d*.5),(.063,y1-y0,.62*d),rim)
            box((x,y+s*(y1-y0)*.5,z-d*.5),(x1-x0,.063,.62*d),rim)
def wall(latitude,a,b,z,doorway,out=1,side=False,material=MILK,trim=PINE,skirt=CLAY):
    """Use actual door-shaped gaps rather than alpha portals or invisible walls.
    a,b are the real extents of that side, not local offsets."""
    def part(u0,u1,z0,z1,width,offset,col,solid=False):
        if u1<=u0 or z1<=z0:return
        x=(u1+u0)*.5;y=latitude+out*offset;h=(z1+z0)*.5
        p=(y,x,h) if side else (x,y,h)
        dims=(width,u1-u0,z1-z0) if side else (u1-u0,width,z1-z0)
        if solid:block("Partition",p,dims,col)
        else:box(p,dims,col)
    def jamb(u0,u1,z0):
        part(u0,u1,z0,z,.302,0.,material,True)
        for s in S:
            if z0==0:
                part(u0,u1,0,1.17,.06,.162*s,skirt)
                part(u0,u1,1.122,1.217,.048,.191*s,COPPER)
                part(u0,u1,.061,.209,.051,.175*s,trim)
            part(u0,u1,z-.302,z-.179,.111,.169*s,trim)
    last=a
    for left,right,top in doorway:
        jamb(last,left,0.)
        jamb(left,right,top)
        for s in S:
            for u in (left-.144,right+.144):
                part(u-.14,u+.14,0.,top+.421,.123,s*.2,trim)
                for level in (.38,top-.18):part(u-.16,u+.16,level-.035,level+.035,.149,s*.199,BELL)
            part(left-.315,right+.315,top,top+.407,.102,s*.184,trim)
            part(left+.233,right-.233,top+.038,top+.116,.063,s*.246,HALO)
        last=right
    jamb(last,b,0.)
def vents(x,y,z,width,height,yaw,trim=BLUE,pane=GLASS,div=3):
    # Side scales keep the lit proportion small; the tall interior still
    # reads clearly at dusk in the unshadowed compatibility renderer.
    q=rz(yaw);p=V((x,y,z))
    box(p,(width,.096,height),trim,q)
    for i in range(div):
        u=width*(i+.5)/div-width*.5
        box(p+q@V((u,-.051,0)),(width/div-.116,.045,height-.185),pane,q)
        if i%3==1:box(p+q@V((u,-.083,height*.29)),(width/div-.118,.028,.072),SUN,q)
        box(p+q@V((u,-.088,-.091)),(width/div-.062,.031,.051),DRAB,q)
    box(p+q@V((0,-.06,-height*.5)),(width+.087,.217,.073),trim,q)
def stripe(a,b,r,m=STRAW,dashed=False):
    a=V(a);b=V(b)
    length=max(.12,(b-a).length)
    intervals=int(length/.548) if dashed else 1
    for i in range(intervals):
        u=i/intervals;v=(i+(.53 if dashed else 1))/intervals
        line(a.lerp(b,u),a.lerp(b,v),r,m)
def vent_stack(x,y,z=0):
    # Ceramic sockets and over-centre catch. The drum is recessed; only
    # the roughly quarter-metre ring projects into its maintenance bay.
    block("Washer",(x,y,z+1.613),(2.58,3.613,3.226),'c6c9391',b=.061)
    q=ry(pi/2.)
    box((x+1.291,y,z+1.512),(.133,3.214,2.622),BLUE,b=.044)
    for dz,thick,col in [(2.95,.32,CANVAS),(.161,.161,PEACOCK)]:
        box((x+1.33,y,z+dz),(.122,3.426,thick),col)
    for h,r,d,w,pigment in [(1.41,1.191,.122,.181,NICKEL),(1.477,1.033,.157,.211,COPPER),(1.516,.914,.117,.083,BELL)]:
        ring((x+h,y,z+1.49),r,w,d,pigment,20,q)
    cyl((x+1.443,y,z+1.49),.857,.058,'g496979',20,q)
    for k in range(8):
        a=k*pi*.25
        cyl((x+1.534,y+1.116*cos(a),z+1.49+1.116*sin(a)),.041,.063,BLUE,6,q)
    for k in range(4):
        box((x+1.404,y-.95+k*.243,z+2.96),(.043,.119,.102),PINE if k else SEA)
    box((x+1.405,y+.88,z+2.96),(.062,.391,.146),BLUE)
    box((x+1.481,y+1.188,z+1.491),(.221,.273,.49),DRAB,b=.036)
    pole((x+1.611,y+1.188,z+1.627),(x+1.611,y+1.188,z+1.93),.072,BELL,7)
    for s in S:pole((x-s*.732,y,3.21),(x-s*.732,y,4.263),.114,COPPER,8)
def trolley(x,n,w,d,h,number=1):
    block("DryRack",(x,n,h*.5),(w,d,h),'p637783')
    box((x,n,h-.228),(w+.113,d+.113,.249),'mbd774b')
    for s in S:
        for j in S:
            box((x+s*w*.439,n+j*d*.416,h*.47),(.127,d*.168,h*.87),DRAB)
            cyl((x+s*w*.392,n+j*(d*.5+.074),.271),.228,.118,BLUE,8,rx(pi*.5))
        box((x,n+s*d*.501,h*.5),(w-.372,.109,h*.541),LARCH)
        plaque((x,n+s*(d*.5+.082),h*.5),' 0'+str(number)+' ',.873,.45,PINE,CHALK,pi if s>0 else 0.)
    for j in range(5):
        stripe((x-w*.5+.099,n+(j-2)*.422,h+.016),(x+w*.5-.099,n+(j-2)*.422,h+.016),.044,DRAB)
    edge((x-w*.5,n+d*.5,h+.008),(x+w*.5,n+d*.5,h+.008))
def western():
    section("17 | Boiler wash and ash gallery")
    new("Laundry_Front",(-139.,-31.,4.9))
    wall(-21.151,-153.,-125.,9.84,[(-149.37,-142.38,5.22),(-133.37,-126.06,4.151)],1,False,'tbad2cc',CLAY,PINE)
    wall(-42.849,-153.,-125.,9.84,[(-149.7,-142.21,3.66),(-130.7,-126.44,3.55)],-1,False,'t9cc7bf',CLAY,PINE)
    wall(-152.849,-42.698,-21.302,9.84,[(-36.451,-28.49,3.79)],-1,True,'ta1c7cc',PEACOCK,CLAY)
    wall(-125.151,-42.698,-21.302,9.84,[(-40.572,-34.85,3.27)],1,True,'ta1c7cc',PEACOCK,CLAY)
    for u in (-148.42,-143.36,-134.822,-129.226):
        w=4.326
        vents(u,-20.921,8.167,w,1.87,pi,CLAY,'g516471')
        vents(u,-21.382,8.167,w,1.89,0.,CLAY,'g976c4a')
    for y in (-38.641,-32.2,-25.173):
        for x,a in ((-153.076,-pi*.5),(-124.924,pi*.5)):
            vents(x,y,6.75,5.668,2.828,a,PINE,'g417276')
    for s in S:
        n=-32+10.738*s
        box((-139.,n,9.757),(28.31,.659,.321),PEACOCK)
    # Porcelain sign lettering below an old truss: two legitimate entrances.
    plaque((-145.862,-20.841,6.201),'站 服   ·   洗 灰 房',7.51,1.18,CLAY,HALO,pi)
    plaque((-129.784,-20.821,4.993),'换 班 梯   ↑',6.482,.892,PINE,CHALK,pi)
    plaque((-153.143,-32.71,5.02),'西 出 口   ／   炉 厂',6.281,1.127,CLAY,CHALK,-pi*.5)
    for x in (-149.764,-142.013,-133.721,-125.787):
        for y,h in ((-20.892,4.481),(-21.374,4.024)):
            cyl((x,y,h),.129,.766,HALO,8)
            for t in S:cyl((x,y,h+t*.406),.174,.095,BELL,8)
    # Keep the public north-south aisle open even under the moving canopy.
    plate("Eave",-153.,-125.,-24.6,-21.,10.2,.36,'p96816e',CLAY)
    plate("Eave",-153.,-125.,-43.,-34.8,10.2,.36,'p96816e',CLAY)
    for x0,x1 in [(-153.,-151.84),(-139.14,-136.),(-129.,-125.)]:
        plate("Eave",x0,x1,-34.8,-24.6,10.2,.36,'p96816e',CLAY)
    for x in (-151.358,-141.52,-135.344,-126.156):
        for y in (-40.96,-22.741):
            cyl((x,y,9.704),.418,.119,BLUE,10)
            cyl((x,y,9.626),.371,.051,HALO,10)
    for n in (-34.84,-24.55):
        for x0,x1 in [(-151.79,-139.24),(-135.95,-129.11)]:
            stripe((x0,n,10.236),(x1,n,10.236),.111,NICKEL,True)
    finish()
    west_machinery()
    west_gallery()

def west_machinery():
    new("Laundry_Line",(-141.,-31.25,3.362))
    # A glazed repair floor with expansion joints around the hoppers.
    box((-138.863,-32.,.021),(26.88,21.027,.041),'m637f80')
    for i in range(19):
        x=-152.153+1.442*i
        box((x,-32.,.044),(.026,20.967,.007),'3f5660')
    for j in range(15):
        n=-42.231+1.442*j
        box((-138.863,n,.044),(26.84,.027,.007),'3f5660')
    for x in [-149.711,-142.894]:
        box((x,-32.,.05),(.527,20.943,.013),BLUE)
        for j in range(41):box((x,-42.241+j*.512,.06),(.469,.128,.011),DRAB)
    for x in (-148.483,-143.517):
        stripe((x,-16.5,.076),(x,-44.,.076),.072,BELL)
        stripe((x+.131,-17.91,.076),(x+.131,-42.52,.076),.081,STRAW,True)
    for y in (-26.224,-39.152):
        vent_stack(-151.313,y,0.)
    # Deep ducts follow the west wall. The sky stair is independent.
    for s in S:
        x=-151.313-s*.732
        beam((x,-39.252,4.232),(x,-26.174,4.232),.221,COPPER)
        for n in (-37.129,-34.119,-30.44,-28.313):ring((x,n,4.226),.195,.061,.091,NICKEL,8,rx(pi/2))
    # The barrel union is deliberately off-centre: there is space next to
    # it for a street crossing without touching a single climbable object.
    trolley(-146.,-26.625,3.341,2.94,1.219)
    trolley(-146.,-32.471,3.622,4.28,2.581,2)
    # A narrow side desk carries a stack of folded work jackets.
    block("Press",(-135.168,-22.824,.597),(2.841,1.283,1.193),VARNISH)
    box((-135.168,-22.824,1.184),(2.979,1.36,.061),LARCH)
    for j in S:
        for k in range(3):
            box((-135.168+j*.643+k*.048,-22.84,1.298+k*.158),(.927,.72,.157),['c9d6e1','83989a','b98e68'][int(j+k)%3],rz(k*.086),.052)
    # Air and shade. Big enamel plaques remain on the inside, not in the HUD.
    plaque((-135.37,-21.427,2.97),'领 取 处',3.054,.746,PINE,CHALK,0.)
    plaque((-145.96,-21.399,6.098),'出 口   ／   红 炉 厂',6.717,.814,CLAY,CHALK,0.)
    plaque((-146.19,-42.611,6.61),'←   低 管      楼 梯   →',6.142,.811,PINE,HALO,pi)
    finish()

def west_gallery():
    new("Laundry_Galleries",(-135.,-31.25,6.2))
    # Two tiers, two ways up. The front stair is visible directly from
    # the street; the intermediate gallery is reachable via the washers.
    plate("Laundry",-152.698,-125.302,-42.698,-37.,4.42,.322,'p816755',PINE)
    ramp((-128.628,-24.56,0.),(-128.628,-37.,4.42),3.076,'p65858c',PINE,True)
    ramp((-150.034,-37.,4.42),(-150.034,-30.07,6.72),3.42,'p65858c',PINE,True)
    plate("Laundry",-151.744,-148.324,-30.07,-24.714,6.72,.29,'p65858c',PINE)
    ramp((-148.324,-27.151,6.72),(-139.14,-27.151,10.2),3.464,'p65858c',PINE,True)
    for sign in S:
        x=-150.034+1.389*sign
        beam((x,-37.,4.36),(x,-30.07,6.347),.125,PEACOCK)
        x=-128.628+1.104*sign
        beam((x,-27.,.563),(x,-37.,4.021),.125,PEACOCK)
    # Railings are not used over useful jumps. Cast legs never traverse
    # the open door clearances.
    for x in (-141.63,-135.68):
        for y in (-42.14,-37.52):cast_post(x,y,4.09,r=.149,mat=PEACOCK)
    for y in (-24.97,-28.414):cast_post(-148.912,y,6.431,r=.132,mat=CLAY)
    cast_post(-130.036,-32.177,2.276,r=.154,mat=PEACOCK)
    for i in (-1,1):
        y=-39.671+i*2.116
        cast_post(-139.471,y,2.67,4.42,.166,PINE)
        for x in (-138.171,-140.771):
            box((x,y,4.437),(2.2,.109,.027),STRAW)
    block('Shutter',(-139.471,-39.671,6.406),(.634,4.342,1.341),CLAY)
    for x,a in [(-139.823,-pi*.5),(-139.118,pi*.5)]:plaque((x,-39.671,6.427),'低  管',3.612,.706,CLAY,CHALK,a)
    for z in (5.784,6.881):pole((-139.47,-41.932,z),(-139.47,-37.435,z),.128,BELL,10)
    for v in (-1,1):
        box((-139.471+v*.319,-39.671,5.802),(.039,3.643,.088),SUN)
    edge((-147.873,-36.994,4.447),(-144.127,-36.994,4.447))
    # Heat baffles stagger toward the open roof hatch. They are physical
    # landing blocks, not painted route markers.
    for j,(x,n,z,w,d) in enumerate([
      (-132.694,-33.107,5.147,3.49,3.573),
      (-132.694,-29.634,6.639,3.181,2.519),
      (-132.694,-26.709,8.23,3.477,2.669)]):
        deck(x,n,z,w,d,'p7c8880',PINE,.516,'Laundry')
        for s in S:
            xx=x+s*(w*.5-.137)
            cast_post(xx,n,z-.516,r=.127,mat=DRAB)
            cyl((xx,n,z-.77),.242,.109,COPPER,8)
            beam((xx,n+.108,z-.971),(xx,n+.843,z-.541),.097,DRAB)
        edge((x-w*.5,n-d*.5,z+.019),(x+w*.5,n-d*.5,z+.019))
    edge((-134.668,-24.612,10.24),(-130.774,-24.612,10.24))
    # Broad front-facing kiln chimneys, clear of the existing north ramp.
    for y in (-41.651,-38.43):
        x=-126.699
        take("Chimney",(x,y,12.244),(1.374,1.374,4.088))
        lathe((x,y,10.2),[(0,.807),(.441,.724),(.622,.581),(3.443,.582),(3.502,.682),(3.597,.71),(4.059,.733),(4.069,.641),(3.788,.594)],CLAY,12)
        for z in [11.075,13.568,14.22]:ring((x,y,z),.751,.152,.133,BELL,12)
    finish()

def eastern():
    section('18 | Common room, night-shift quarters')
    new('Bunk_Outer',(149.,-18.,3.61))
    wall(-8.651,138.,160.,7.879,[(140.11,145.24,3.12),(153.1,156.671,3.04)],1,False,'teedfb5',BLUE,PEACOCK)
    wall(-27.349,138.,160.,7.879,[(145.36,149.135,3.108)],-1,False,'te7b279',BLUE,PEACOCK)
    wall(138.151,-27.198,-8.802,7.879,[(-16.23,-11.536,3.23)],-1,True,'teedfb5',BLUE,PEACOCK)
    wall(159.849,-27.198,-8.802,7.879,[(-14.643,-10.23,2.999)],1,True,'te7b279',BLUE,PEACOCK)
    for x in (141.81,146.595,151.371,156.154):
        vents(x,-8.431,5.869,3.694,2.012,pi,PINE,'g9b7156')
        vents(x,-27.595,5.869,3.694,2.012,0.,PINE,'g616484')
        vents(x,-27.118,5.869,3.694,2.012,pi,PEACOCK,'g98735a')
    for y in (-23.529,-18.,-12.471):
        for x,a in ((137.931,-pi*.5),(160.069,pi*.5)):
            vents(x,y,6.07,4.238,1.788,a,PEACOCK,'g677687')
    plaque((142.651,-8.349,4.122),'站 工 宿 舍',5.856,.953,BLUE,HALO,pi)
    plaque((154.91,-8.35,4.046),'夜 班 室',4.366,.967,BLUE,HALO,pi)
    plaque((137.836,-13.918,4.096),'东 厅   ／   宿 舍',5.402,.936,PEACOCK,HALO,-pi*.5)
    plaque((147.228,-27.634,3.989),'南 门   ／   夜 班 梯',4.566,.735,BLUE,CHALK,0.)
    for y in (-25.379,-10.151):
        for x in (137.795,160.205):
            cyl((x,y,2.79),.262,1.341,SUN,8)
            for z in (2.051,3.529):cyl((x,y,z),.29,.156,PINE,8)
    # Interlocking roof slabs surround one daylight void. No climb is
    # irreversible: both upper galleries return to the street by stairs.
    for x0,x1,n0,n1 in [(138.,160.,-27.5,-23.141),(138.,160.,-14.389,-8.5),(138.,146.474,-23.141,-14.389),(157.062,160.,-23.141,-14.389)]:
        plate('Quarters',x0,x1,n0,n1,8.2,.321,'pb48868',BLUE)
    for x in (146.46,157.075):
        stripe((x,-23.04,8.231),(x,-14.53,8.231),.121,BELL,True)
    for y in (-23.132,-14.398):
        stripe((146.61,y,8.231),(156.94,y,8.231),.116,BELL,True)
    for x in (142.,149.,156.):
        for y in (-12.23,-25.445):
            cyl((x,y,7.787),.442,.193,PEACOCK,12)
            cyl((x,y,7.665),.369,.092,HALO,12)
    finish()
    new('Bunk_Transfer',(148.4,-17.775,4.281))
    # North wall line: an honest 8.1 metre wall-run across the reading hall.
    plate("Quarters",138.302,145.46,-13.64,-8.802,3.79,.31,LARCH,PINE)
    plate("Quarters",153.56,159.698,-22.934,-8.802,3.79,.31,LARCH,PINE)
    plate("Quarters",157.062,159.698,-27.198,-22.934,3.79,.31,LARCH,PINE)
    ramp((141.89,-24.257,0.),(141.89,-13.64,3.79),3.124,OLD,PEACOCK,True)
    ramp((149.101,-24.9,0.),(157.062,-24.9,3.79),3.634,OLD,PEACOCK,True)
    ramp((157.062,-21.136,3.79),(146.474,-21.136,8.2),3.081,'p888f80',PINE,True)
    for y in (-26.322,-23.517):cast_post(157.547,y,3.48,r=.169,mat=BLUE)
    for x in (145.117,153.974):
        cast_post(x,-13.16,3.48,r=.163,mat=PINE)
    for x in (145.456,153.583):edge((x,-8.924,3.816),(x,-11.742,3.816))
    stripe((144.436,-10.126,3.828),(139.832,-10.126,3.828),.124,BELL,True)
    stripe((154.498,-10.126,3.828),(158.943,-10.126,3.828),.124,BELL,True)
    # Inlaid chevrons do not interrupt the side-wall raycasts or hand paths.
    box((149.52,-8.819,4.748),(10.293,.038,.362),PINE)
    for i in range(5):
        x=146.237+i*1.658
        for s in S:beam((x-.263,-8.845,4.748+s*.122),(x+.06,-8.845,4.748),.059,MINT)
    plaque((149.54,-8.849,6.463),'沿  墙    ／    8.1  m',4.989,.886,PEACOCK,CHALK,0.)
    for x,n,w,d,z in [(155.336,-17.062,3.461,3.487,5.126),(150.99,-17.041,3.036,3.695,6.57)]:
        floorbox("Store",x,n,w,d,3.79 if x>154. else z-.584,z,'p748b8c')
        for y in (-1.,1.):
            box((x,n+y*(d*.5-.168),z+.019),(w-.346,.12,.029),BELL)
        edge((x+w*.5,n+d*.45,z+.018),(x+w*.5,n-d*.45,z+.018))
    edge((146.474,-15.357,8.21),(146.474,-18.655,8.21))
    for x in (149.787,152.193):
        cast_post(x,-18.411,5.986,r=.109,mat=PEACOCK)
        beam((x,-18.411,4.53),(x,-15.921,5.982),.173,BLUE)
    for j in range(6):
        n=-15.022
        box((154.029+j*.504,n,4.548),(.451,.094,.945),BELL if j in (0,5) else DRAB)
    finish()
    bunk_detail()


def bunk_detail():
    new('Bunk_PostRoom',(149.,-18.,1.982))
    box((149.,-18.,.018),(21.392,18.386,.035),LARCH)
    for j in range(15):box((138.574+j*1.492,-18.,.041),(.018,18.382,.016),VARNISH)
    for n in (-16.44,-11.512):
        stripe((137.61,n,.063),(146.238,n,.063),.104,BELL,True)
    for s in S:
        x=145.531 if s<0 else 152.644
        for z in (2.9,3.276):box((x,-18.128,z),(.477,.059,.184),BELL)
    # The old night-shift timeboard: envelopes settle at different angles;
    # lower boxes and upper hatches are deliberately not repeated sprites.
    block('Mailroom',(148.42,-18.036,1.612),(5.341,.746,3.219),VARNISH,b=.064)
    for j in range(8):
        x=146.196+j*.631
        for i in range(5):
            z=.557+i*.461
            box((x,-17.665,z),(.547,.034,.368),BLUE)
            box((x,-17.608,z-.119),(.447,.041,.073),BELL)
            if (i+j*3)%5 in (0,1):
                box((x,-17.541,z+.039),(.461,.102,.238),CANVAS if (i+j)%2 else 'e8af6f',ry((j-3.5)*.043))
                box((x+.109,-17.48,z+.053),(.089,.015,.092),CLAY)
    plaque((148.42,-17.55,2.821),'一 班    ／    二 班    ／    零 点 班',4.686,.494,PINE,HALO,pi)
    block('Reception',(148.339,-14.928,.556),(4.42,1.121,1.113),PEACOCK,b=.051)
    box((148.339,-14.928,1.12),(4.563,1.271,.097),LARCH,b=.038)
    for x in (146.79,149.884):
        box((x,-14.321,.5),(.183,.062,.816),BELL)
    for j in range(7):
        box((148.041,-14.997,1.212+j*.025),(.779,.488,.023),CANVAS if j%2 else VARNISH,rz(j*.062))
    cyl((149.117,-14.864,1.225),.178,.103,BELL)
    cyl((149.117,-14.864,1.563),.026,.713,BLUE)
    lathe((149.117,-14.864,1.889),[(-.163,.299),(.076,.147)],SUN,10)
    for x in (139.619,144.336,154.506,158.37):
        cyl((x,-12.617,3.394),.298,.147,BLUE,10)
        cyl((x,-12.617,3.314),.221,.038,HALO,10)
    plaque((140.954,-27.128,3.849),'换 班 后    请 轻 声',4.065,.53,PEACOCK,CHALK,pi)
    for x in (140.074,143.447):
        n=-26.357
        take("RestCot",(x,n,1.151),(2.579,1.361,2.304))
        for side in S:
            for t in S:
                box((x+side*1.204,n+t*.627,1.161),(.079,.079,2.326),PINE)
        for z in (.389,1.772):
            box((x,n,z),(2.591,1.345,.143),VARNISH)
            box((x,n,z+.146),(2.44,1.269,.141),CANVAS,b=.048)
            box((x+.244,n,z+.286),(1.868,1.288,.143),MINT if x<141 else 'a06d5b',b=.049)
            box((x-.857,n,z+.328),(.463,.986,.227),'efeac8',b=.101)
            for offset in (.621,.71,.829):
                box((x+offset,n,z+.364),(.044,1.266,.019),CHALK)
        for j in range(4):box((x+1.036,n+.712,.534+j*.37),(.446,.056,.085),BELL)
    # Brass brackets are intentionally kept away from the climbing faces.
    plaque((159.565,-15.697,5.432),'屋 顶   ↗',3.347,.79,PINE,HALO,-pi*.5)
    plaque((138.388,-19.844,3.326),'二 楼    楼 梯   ↑',4.325,.781,PEACOCK,HALO,pi*.5)
    finish()


def detail():
    section('18b | Working buildings')
    new('Laundry_Drive',(-148.7,-27.,2.37))
    for i,n in enumerate((-26.224,-39.152)):
        x=-149.815
        # Opaque tinted porthole; the lifters on its face rotate around
        # a genuine side-mounted axle once power is restored.
        cyl((x-.011,n,1.497),.803,.049,'g40566c',18,ry(pi/2))
        for sign in S:
            pole((-151.989,n+1.506*sign,3.309),(-151.989,n+1.506*sign,5.141),.109,DRAB,8)
            pole((-151.989,n+1.506*sign,5.141),(-152.7,n+1.506*sign,5.141),.099,DRAB,8)
        plaque((-152.533,n,4.857),'漂 洗' if not i else '脱 水',2.442,.634,PINE,CHALK,pi*.5)
    finish()
    for i,n in enumerate((-26.224,-39.152)):
        x=-149.752
        new("Moving_Laundry"+str(i),(x,n,1.497))
        for j in range(3):
            a=tau*j/3.
            q=rx(a)
            box(V((x,n,1.497))+q@V((0.,0.,.578)),(.052,.204,.262),NICKEL,q,.024)
            box(V((x,n,1.497))+q@V((.033,0.,.575)),(.023,.114,.188),MINT,q)
        ring((x,n,1.497),.751,.041,.067,DRAB,18,ry(pi/2))
        finish()
    new("Live_DrumLights",(-149.877,-26.224,2.871))
    for n in (-26.224,-39.152):
        for j in range(3):box((-149.837,n+.733+.116*j,2.961),(.044,.069,.083),SEA)
    for x in (-148.654,-143.059):
        for j in range(3):box((x,-20.829,1.641+.326*j),(.145,.088,.176),SUN)
    finish()
    # The street ramp belongs to the workshop: copper-flashed stringers,
    # dry masonry legs and a transverse beam occupying no usable headroom.
    new("Laundry_Truss",(-139.,-13.,5.1))
    for x in (-140.384,-137.616):
        support=8.923
        cast_post(x,-19.701,support,r=.188,mat=PEACOCK)
        beam((x,-19.702,6.648),(x,-17.871,7.661),.162,DRAB)
        beam((x,-19.844,9.108),(x,-7.94,1.516),.224,PINE)
        for t in (0.213,0.554,0.826):
            n=-5.-16.*t
            box((x,n,10.2*t-.462),(.322,.136,.34),COPPER)
    beam((-140.384,-19.697,8.86),(-137.616,-19.697,8.86),.173,PINE)
    for k in range(4):
        stripe((-149.43,-44.3-.57*k,.04),(-148.61,-44.3-.57*k,.04),.262,STRAW)
    finish()
    new("Dorm_Rooms",(147.,-23.,2.2))
    # Keep the dormitory distinct from the shop. Numbered room alcoves,
    # a strip of brass key pegs, a bedside alarm and a framed shift board.
    for x in (140.074,143.447):
        box((x,-27.138,1.517),(2.871,.087,2.72),'m6e5150')
        for i in range(9):box((x+(i-4)*.312,-27.039,1.55),(.261,.083,2.512),VARNISH)
        for s in S:box((x+s*1.219,-25.644,1.9),(.121,.104,.254),BELL)
        box((x-.791,-26.954,2.932),(.736,.241,.166),BLUE,b=.026)
        box((x-.791,-26.811,2.925),(.561,.089,.082),HALO)
        x1=x+.623
        cyl((x1,-26.941,2.89),.261,.124,PEACOCK,12,rx(pi/2))
        cyl((x1,-26.853,2.89),.234,.065,CANVAS,12,rx(pi/2))
        for u,v in [(-.082,.175),(.112,.041)]:
            beam((x1,-26.811,2.89),(x1+u,-26.811,2.89+v),.021,BLUE)
    box((138.401,-22.418,1.863),(.146,3.783,1.614),PINE)
    for j in range(7):
        n=-23.973+j*.511
        box((138.479,n,2.125),(.112,.351,.197),BELL)
        pole((138.489,n,1.871),(138.671,n,1.871),.036,COPPER,6)
        if j in [0,3,4]:
            ring((138.613,n,1.778),.115,.019,.039,BELL,9,ry(pi/2))
            box((138.62,n,1.521),(.056,.173,.336),CANVAS,rx(j*.071))
    # Inlaid rose makes the wall-run face recognizable in both directions.
    for x in (139.862,158.282):
        for k in range(3):
            for s in S:
                sign=1 if x<147. else -1
                line((x+k*.665*sign,-9.454+s*.259,3.824),(x+(k*.665+.215)*sign,-9.454,3.824),.072,MINT)
    finish()


def shore_wires():
    # A glider arrives from either roof. Only the far rear band carries
    # solid posts; the clear centre stays free for diagonal approaches.
    new('Sill_SaltSpray',(73.,-162.,11.24))
    for j,(x,n,z,w,d) in enumerate([(84.,-162.,12.9,18.,21.),(61.,-162.,10.8,19.,24.)]):
        x0=x-w*.5;x1=x+w*.5;n0=n-d*.5;n1=n+d*.5
        for direction in S:
            # Profiled gutters and brass braces are below the landing lip.
            u=x+direction*(w*.5-.342)
            for a,h,m in ((.044,.138,DRAB),(.027,.051,COPPER)):
                box((u+a*direction,n,z+.031),(h,d-.37,.01),m)
            for k in range(8):
                y=n+(k-3.5)*d*.118
                box((u,y,z+.039),(.227,.124,.018),PINE)
                box((x+(w*.5+.136)*direction,y,z-.49),(.169,.093,.552),PEACOCK)
            pole((x+(w*.5+.174)*direction,n0+.09,z-.389),(x+(w*.5+.174)*direction,n1-.09,z-.389),.104,PINE,7)
            for y in [n0+.458,n1-.458]:
                box((u-direction*.141,y,z+.051),(.65,.65,.036),BELL)
                for i in range(5):box((u-direction*.141+(i-2)*.099,y,z+.073),(.07,.474,.017),INK)
        for k in range(1,7):
            y=n0+k*d/7.
            box((x,y,z+.025),(w-1.21,.039,.011),'776f62')
        # A chipped western turn and drain lines take the eye toward the
        # linked promenade, with no holographic arrows at eye height.
        for k in range(3):
            u=x-1.036-.968*k
            for t in S:
                line((u,n+t*1.389,z+.067),(u-.818,n,z+.067),.154,STRAW if k<2 else CHALK)
        for y in (n-2.428,n+2.428):
            for k in range(9):
                u=x0+.887+k*.964
                box((u,y,z+.073),(.531,.082,.014),TANGERINE if k in (1,3) else 'bda48d')
        # Two passive heat grates at the *far* edge, well away from the
        # timed crossing from the lantern canopy.
        for u in (x-5.97,x+6.24):
            plate('Louver',u-1.302,u+1.302,n1-2.893,n1-.712,z+.572,.552,'m637d7e',PINE)
            for k in range(9):
                box((u,n1-1.815+k*.216-.876,z+.591),(2.266,.125,.033),DRAB)
                box((u,n1-1.815+k*.216-.842,z+.611),(1.942,.037,.011),BELL)
        # Cable rollers and an off-white wind pennant, per roof.
        y=n1-1.168
        for s in S:
            u=x+3.553*s
            cast_post(u,y,2.772,z,.145,PINE)
            cyl((u,y,z+2.852),.272,.111,BELL,9)
            cyl((u,y,z+3.027),.136,.207,HALO,8)
        pts=span((x-3.55,y,z+2.68),(x+3.55,y,z+2.68),.476,.042,DRAB,12)
        for index,m in [(2,STRAW),(4,CHALK),(6,SIENNA),(8,STRAW),(10,CHALK)]:
            p=pts[index]
            pennon=[p+V((-.187,0,0)),p+V((.187,0,0)),p+V((.133,.179,-.561))]
            pennon+=[point+V((0,.012,.004)) for point in pennon]
            mesh(pennon,[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],m)
        # Notches on each approach are visible even in unrepaired light.
        for y in (n-1.67,n+1.67):
            box((x0+.56,y,z+.037),(.823,.163,.038),TANGERINE)
        for k in (1,2,3,4):
            box((x-1.39+.561*k,n1-.486,z+.086),(.367,.144,.021),BELL)
    # The westward tram icon and wing pairing are painted components of the
    # second roof. The strip is kept outside the clear glide-wing arcs.
    edge((70.51,-164.259,10.849),(70.51,-159.749,10.849))
    edge((75.01,-159.956,12.944),(75.01,-164.145,12.944),TANGERINE)
    finish()

