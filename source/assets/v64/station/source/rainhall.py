"""The rain arcade shares the clock tower's existing west stair and wing
balcony. There are no gates here: use either side of the glass vault, the
public stair or the original east approach. Units east, north, up in m.
"""
from ring_kit import *

BRONZE='mbe8157'
MOSS='m456e71'
AZURE='m365e71'
LIME='bdc8ad'
LAPIS='m466c79'
MIDNIGHT='m293e4d'
SHEET='p78949c'
SLIP='p946957'
TEAL='g467b86'
PEARL='g79a1aa'
SAND='cbeae83'
X=154.42
GROUND=7.46
PARADE=9.96
WING=18.32
YAW=math.radians(24.)
TIP=V((154.4,30.2,WING))

def pad(x,n,z,w,d,m=SHEET,trim=PEACOCK,th=.51):
    deck(x,n,z,w,d,m,trim,th,"RainShelf")

def feed():
    section('21 | Blue clock rainwalk')
    new('Raincourt_Feed',(164.,16.,5.6))
    # Keep public east promenade x=180 and the street through the
    # arch at n=0 open. A missed jump can be recovered without a reset.
    ramp((176.586,36.23,0.),(176.586,18.338,6.601),3.945,'cb2c5bf',LAPIS,True)
    pad(176.586,15.736,6.601,4.346,5.204)
    ramp((174.413,15.736,6.601),(156.451,15.736,PARADE),3.364,'cb2c5bf',PEACOCK,True)
    for x,n,z in [(176.586,28.763,2.303),(176.586,21.719,4.873),(176.586,15.736,6.124),(164.838,15.736,7.987)]:
        cast_post(x,n,z,r=.245,mat=AZURE)
        for s in S:
            beam((x,n,z-1.066),(x+1.183*s,n,z-.027),.162,PEACOCK)
    # Pillars visible on the public street. At eye level the two sides
    # give the lower exit first, the crossing into the arch second.
    for s in S:
        x=176.586+s*2.313
        cast_post(x,35.162,4.76,r=.173,mat=PEACOCK)
        for h in (2.51,3.76):box((x,35.391,h),(.177,.059,.727),MINT)
    plaque((176.586,35.162,4.334),"雨 廊    ／    青 钟 厅",4.992,.817,AZURE,HALO,pi)
    take('Header',(176.586,35.162,4.334),(4.992,.158,.817))
    plaque((176.586,35.082,4.334),"东    ／    湖   堤",4.992,.817,AZURE,CHALK)
    finish()

def wintergarden():
    new('Raincourt_Gate',(X,0.,7.))
    # From dormitory to the new gallery: a broad lower landing. The
    # covered portal is tall enough to jump at the dormitory lip.
    pad(X,-.512,GROUND,5.674,5.014)
    edge((X-2.661,-3.016,GROUND+.012),(X+2.661,-3.016,GROUND+.012))
    edge((X-2.618,-8.524,8.222),(X+2.618,-8.524,8.222))
    ramp((X,1.995,GROUND),(X,10.867,PARADE),3.965,SHEET,PEACOCK,False)
    pad(152.876,14.255,PARADE,7.15,6.776)
    for x,n,h in [(152.254,-2.81,6.997),(156.631,-2.81,6.997),(152.191,2.874,7.051),(156.649,2.874,7.051),(152.44,11.957,9.46),(154.691,16.482,9.46)]:
        cast_post(x,n,h,r=.201,mat=AZURE)
        for s in S:
            beam((x,n,h-1.926),(x+.876*s,n,h-.024),.139,MOSS)
    for sign in S:
        xx=X+sign*1.687
        box((xx,-.464,GROUND+.029),(.143,4.183,.031),NICKEL)
        for y in (-2.285,1.399):
            box((xx,y,GROUND+.041),(.284,.09,.052),BELL)
    # Earth-facing signs sit outside the launch sightline. Do not repeat
    # the roof arrows across the screen during a jump.
    plaque((X,-3.137,6.943),"雨    廊    ／    02",4.912,.712,AZURE,CHALK)
    plaque((151.793,17.783,9.154),"←    东 街    ／    南 站 房",4.347,.706,PEACOCK,CHALK,pi)
    finish()

    new("Raincourt_Oculus",(X,1.,12.936))
    # Five exposed glass folds with a grate down the spine. The tops are
    # real slopes instead of a catch-all roof collider. Segmented amber
    # gutters on the outside identify the corresponding return crossing.
    for sign in S:
        for y in (-3.028,6.271):
            x=X+sign*4.591
            cast_post(x,y,12.161,r=.198,mat=AZURE)
            box((x,y,10.062),(.561,.512,.659),BELL,b=.049)
            for k in S:
                box((x,y+k*.199,9.041),(.118,.071,1.417),HALO)
            beam((x,y,9.053),(x-sign*1.007,y,12.411),.117,BRONZE)
    seams=[(-4.789,12.167),(-3.396,13.187),(-1.669,13.754),(1.669,13.754),(3.396,13.187),(4.789,12.167)]
    for j,(a,b) in enumerate(zip(seams,seams[1:])):
        u0=V((X+a[0],1.626,a[1]));u1=V((X+b[0],1.626,b[1]))
        u0,u1,p,f,s,n,q=frame(u0,u1);length=(u1-u0).length
        if j!=2:
            block('RainGlass',p-n*.092,(9.694,length,.184),TEAL if j%2 else PEARL,q)
            for k in range(-3,4):
                box(p+s*(k*1.289)+n*.012,(.106,length+.034,.179),AZURE,q)
        else:
            # Low middle grille beside a pale strip of sky. Space between
            # slats is a drain, not a hole in a walkable roof.
            block('RainGlass',p-n*.088,(9.694,length,.176),LAPIS,q)
            for k in range(-6,7):
                box(p+s*(k*.723)+n*.016,(.347,length-.41,.046),PEARL,q)
        for side in S:
            box(p+s*(side*4.794),(.166,length+.111,.336),PEACOCK,q)
            box(p+s*(side*4.882),(.051,length-.015,.103),STRAW,q)
    for v in seams:
        box((X+v[0],1.626,v[1]-.086),(.136,9.873,.207),AZURE)
    plaque((X,-3.218,13.173),"雨 廊    ／    北 口",5.176,.889,LAPIS,HALO)
    for s in S:
        x=X+s*4.727
        pole((x,-3.25,12.016),(x,6.55,12.016),.131,BELL,9)
        pole((x,6.29,.123),(x,6.29,12.004),.107,COPPER,9)
    finish()

def low():
    new('Raincourt_Return',(151.,27.,8.))
    ramp((151.682,17.643,PARADE),(151.682,29.064,11.33),3.617,SHEET,AZURE,False)
    pad(151.714,32.261,11.33,6.168,6.394)
    ramp((144.614,33.746,11.26),(148.63,33.746,11.33),3.189,SHEET,AZURE,False)
    pad(142.888,33.746,11.26,3.452,3.31,SHEET,AZURE)
    for x,y,z in [(151.625,21.145,9.89),(151.625,26.477,10.32),(152.884,32.762,10.895),(142.943,34.141,10.759)]:
        cast_post(x,y,z,r=.257,mat=PEACOCK)
        for s in S:
            beam((x,y,z-1.581),(x+1.32*s,y,z-.04),.128,AZURE)
    # A free public way under the cover: this steel beam is fascia, with
    # just over 2.18 m headroom above the long side of the old 8.55 m deck.
    # Two maintenance stripes sit between the existing column and gate.
    for x in [143.49,147.734,151.074,155.141,160.323,167.107]:
        box((x,30.637,8.564),(1.236,.062,.011),BELL)
        box((x+.316,30.423,8.565),(.6,.112,.012),STRAW)
    # Long axis of an overhead tram trough. The canopy above doubles as
    # the more demanding high approach from either roof.
    edge((141.16,32.217,11.281),(141.16,35.274,11.281))
    edge((137.959,32.01,8.59),(137.959,35.271,8.59))
    for i in (0,1):
        for side in S:
            line((151.04+i*.651,33.78+.519*side,11.366),(150.512+i*.651,33.78,11.366),.12,STRAW)
    plaque((142.841,31.998,10.891),"←   钟 厅",3.226,.621,AZURE,CHALK)
    for i in range(7):
        y=18.923+i*1.421
        z=PARADE+(y-17.643)/11.421*(11.33-PARADE)
        box((153.363,y,z-.182),(.284,.352,.488),BELL)
        if i%2==0:box((153.387,y,z+.046),(.204,.272,.053),SEA)
    finish()


def high():
    new('Raincourt_RoofWalk',(165.,-6.,11.614))
    # The old residential roof east of the quarters used to be isolated.
    # A broad packet shelf fixed to its wall leaves the lane free below.
    pad(162.601,-12.283,9.666,2.732,3.415,SLIP,AZURE)
    for side in S:
        y=-12.283+side*1.294
        beam((164.465,y,6.774),(161.67,y,9.159),.189,AZURE)
        box((164.279,y,7.061),(.331,.264,.904),PEACOCK)
    edge((161.247,-13.916,9.691),(161.247,-10.629,9.691))
    edge((164.529,-13.99,11.424),(164.529,-10.3,11.424))
    ramp((166.194,-8.,11.4),(166.194,1.66,12.09),3.24,SHEET,LAPIS,False)
    pad(165.814,3.99,12.09,4.923,4.66)
    for n in (-6.897,5.023):
        # These stand outside the marked street between x=132 and x=177.
        cast_post(166.784,n,11.594 if n>0 else 11.171,r=.251,mat=AZURE)
        for s in S:
            beam((166.784,n,9.248),(166.784+s*1.481,n,11.187),.194,PEACOCK)
    edge((163.592,6.319,12.111),(168.028,6.319,12.111))
    for z in (11.374,11.577):box((166.187,-3.344,z-.482),(.371,8.976,.186),BRONZE)
    plaque((165.863,6.413,11.755),"住  宅    ／    南",4.536,.758,LAPIS,CHALK,pi)
    finish()

    new('Raincourt_Filters',(162.,14.,13.614))
    # The water filters step around two sides of the stair void. A clean
    # load-bearing lip on each side allows a catch in both travel directions.
    cases=[
       (160.016,11.912,11.492,3.856,3.402),
       (164.337,11.912,13.073,3.271,3.505),
       (163.616,16.748,14.646,3.194,3.513),
       (160.482,18.318,16.576,2.831,3.466)]
    for i,(x,n,h,w,d) in enumerate(cases):
        pad(x,n,h,w,d,SHEET if i%2==0 else 'p7c8780',AZURE,.47)
        box((x,n,h-.695),(w-.302,d-.318,.493),MIDNIGHT)
        for side in S:
            cyl((x+side*(w*.5-.229),n,h-.719),.143,.602,BRONZE,8)
            for j in range(3):
                box((x,n+side*(d*.5-.149),h-.847+j*.137),(w-.411,.097,.053),BELL if j==2 else NICKEL)
        edge((x-w*.5,n-d*.481,h+.014),(x-w*.5,n+d*.481,h+.014))
        if i in (1,2):edge((x-w*.476,n-d*.5,h+.017),(x+w*.476,n-d*.5,h+.017))
    # Store-column anchors are outside the 3.36 m public stair beneath.
    for x,n,h in [(160.005,11.462,10.637),(164.762,11.571,12.154),(160.287,19.279,15.685)]:
        cast_post(x,n,h,r=.278,mat=AZURE)
        for off in (1.538,2.047,4.173,7.48):
            box((x,n,off),(.668,.668,.149),NICKEL if off<2.1 else BELL)
    beam((164.762,11.571,10.616),(163.634,16.65,13.743),.257,AZURE)
    beam((160.287,19.279,12.313),(163.634,16.65,13.743),.236,AZURE)
    # Wayfinding is at the actual fork. The former plaque faced the
    # ground, below a runner's sightline. These are inset in the first
    # filter, not floating above the deck or the player.
    plaque((160.016,10.261,11.158),"←  青钟厅    ／    翼台  ↗",3.598,.558,LAPIS,CHALK)
    plaque((158.138,11.912,11.168),"02    翼 台   ↑",2.893,.551,AZURE,HALO,-pi*.5)
    finish()

def shutter():
    # This last platform is oblique to the older north-south clock hall.
    # Its leading gate points at the existing inspection stair. No new
    # wind, invisible catch volume or automatic transfer.
    q=rz(YAW)
    def u(x,n,z=0.):return TIP+q@V((x,n,z))
    new('Raincourt_Spillway',u(0.,-4.766))
    block('RainShelf',u(0.,-4.863,-.397),(5.353,12.146,.794),SHEET,q)
    for side in S:
        for x,w,h,col in [(2.595,.204,.085,AZURE),(2.22,.181,.037,NICKEL),(1.927,.086,.034,BELL)]:
            box(u(side*x,-4.87,.021),(w,11.952,h),col,q)
        for i in range(8):
            box(u(side*2.174,-9.521+i*1.322,.069),(.385,.176,.042),WARM if i>4 else PINE,q)
    edge(u(-2.654,1.195,.031),u(2.654,1.195,.031),TANGERINE)
    edge(u(-2.665,-10.938,.014),u(2.665,-10.938,.014))
    launch=u(0.,-1.23,.019)
    wing(launch.x,launch.y,launch.z,YAW,1.055)
    # The two sides carry the wing graphic on a small enamel pennant,
    # not a flashing HUD. All body clearance is represented by solids.
    for side in S:
        p=u(side*2.917,.268,-.733)
        block('Upright',u(side*2.917,.268,1.905),(.397,.618,5.276),AZURE,q)
        for h in (1.811,2.335):
            box(u(side*2.917,.268,h),(.471,.725,.223),BRONZE,q)
        box(u(side*2.907,-.068,3.443),(.193,.07,1.196),HALO,q)
        box(u(side*2.907,-.094,.771),(.168,.061,1.414),TANGERINE,q)
        beam(u(side*1.217,1.214,-1.282),p,.348,PEACOCK)
    block('Header',u(.0,.268,4.627),(6.321,.677,.393),MOSS,q)
    box(u(0.,.268,4.841),(6.86,.738,.138),BRONZE,q)
    plaque(u(0.,-.103,4.563),"02   ／   东  供  电",5.32,.597,AZURE,HALO,YAW)
    # Suspended collector on one side; the other side of the deck is
    # free for low-route traffic and the north-facing survey camera.
    for v in (-3.558,-8.812):
        pt=u(1.768,v,-.798)
        cast_post(pt.x,pt.y,pt.z,r=.336,mat=PEACOCK)
        beam((pt.x,pt.y,pt.z-4.272),u(-1.943,v,-.859),.313,AZURE)
        box(u(1.768,v,-1.035),(1.116,1.211,.532),NICKEL,q)
    for side in S:
        beam(u(side*1.744,-10.734,-.966),u(side*1.744,.981,-.966),.283,LAPIS)
    plaque(u(-.066,-10.962,-.55),"回 翼    ／    雨 廊",4.545,.642,AZURE,CHALK,YAW)
    finish()

def setup():
    feed()
    wintergarden()
    low()
    high()
    shutter()

