"""Reopen the lane below the old east tea gallery. Do not move the
existing road, bridge abutments, roof, stairs or loading ledges.
Blender east/north/up, metres. The gallery is southern.garden()'s
original 6.6 m deck, not a new floor stacked on a blocked house.
"""
from ring_kit import *

JADE='m28635a'
BRASS='mb47d4c'
VERDE='m418275'
RED='m9b4938'
CREMA='dfd6b0'
WASH='cbeccb2'
TIN='m3b5053'

def main():
    new('TeaCourt_Arcade',(-67.,-101.5,5.))
    # Two old jumps, same takeoff distance, elevation, vertical stop
    # and overhang as the former house. Pass between the double bays.
    for y in (-94.,-109.):
        floorbox('TeaGrille',-74.787,y,.426,6.2,6.6,9.244,JADE)
        for z in (6.734,8.908,9.168):
            box((-75.009,y,z),(.061,6.2,.121),BRASS)
        for i in range(-2,3):
            n=y+1.165*i
            box((-75.017,n,7.83),(.056,1.062,1.914),GLASS)
            box((-74.558,n,7.83),(.056,1.062,1.914),VERDE)
            for z in (7.368,8.287):
                box((-75.058,n,z),(.046,1.089,.051),BELL)
                box((-74.521,n,z),(.046,1.089,.051),BRASS)
        edge((-75.,y-2.151,9.733),(-75.,y+2.151,9.733))
        for s in S:
            n=y+s*2.884
            cast_post(-74.689,n,6.05,r=.258,mat=JADE)
            box((-74.657,n,7.879),(.252,.211,2.501),RED)
        # The former hidden posts stay where they are under the deck.
        # Posts and headers carry the upper storey to the street.
    for y in (-90.,-114.17):
        cast_post(-65.089,y,2.644,6.6,.342,JADE)
        cast_post(-56.008,y,9.244,r=.317,mat=JADE)
        box((-65.,y,9.132),(19.05,.389,.24),JADE)
        for x in (-65.089,-56.008):
            for k in S:
                beam((x,y,8.46),(x+1.14*k,y,9.121),.137,BRASS)
    # East roof supports and timber capitals. Leave the original west
    # approach stair entirely untouched, including its underside.
    for y in (-96.95,-106.04):
        cast_post(-56.008,y,9.244,r=.284,mat=JADE)
        for s in S:
            beam((-56.008,y,7.873),(-56.008,y+1.516*s,9.13),.178,BRASS)
        box((-55.823,y,4.179),(.248,.689,.516),BRASS)
    for y in (-88.637,-117.354):
        box((-65.,y,9.071),(20.113,.296,.388),JADE)
        box((-65.,y,8.829),(20.117,.159,.071),BELL)
    # Cross street. Real traffic stripes under the arcade; no UI.
    for s in S:
        for x,w in [(-62.04,10.23),(-80.147,14.41)]:
            box((x,-101.5+s*2.034,.053),(w,.114,.011),CREMA)
            for k in range(3):
                box((x+w*(k-1)/3.,-101.5+s*1.659,.058),(.66,.1,.011),WARM)
    for y in (-115.925,-87.709):
        for i in range(-2,3):
            box((-69.83+.812*i,y,.059),(.347,1.027,.014),CREMA)
    # Three warm lamps hanging from each truss, both ends visible
    # when looking down the long old tramway.
    for y in (-94.,-101.5,-109.):
        box((-69.8,y,5.915),(9.335,.213,.319),JADE)
        for t in (-1,0,1):
            x=-69.829+t*3.198
            for z,r,h,m in [(5.508,.073,.528,BRASS),(5.309,.413,.086,RED),(4.634,.292,.102,RED)]:
                cyl((x,y,z),r,h,m,10)
            lathe((x,y,4.667),[(0.,.243),(.106,.356),(.521,.356),(.631,.293)],HALO if t==0 else CREMA,10)
            for s in S:
                pole((x+s*.257,y,4.658),(x+s*.323,y,5.303),.033,BRASS,6)
    finish()

def landings():
    new('TeaCourt_Stair',(-58.,-103.,5.))
    # The original upstairs deck ends at x=-63.64. Its new landing
    # wraps OUTSIDE the east wall, leaving the full old roof intact.
    ramp((-60.42,-91.,0.),(-60.42,-110.12,6.6),4.234,WASH,JADE,True)
    deck(-57.951,-112.363,6.6,11.378,4.486,WASH,JADE,.43)
    ramp((-53.63,-110.12,6.6),(-53.63,-103.02,9.7),2.74,WASH,JADE,True)
    deck(-53.63,-101.29,9.7,2.74,3.46,WASH,JADE,.456)
    for x in (-62.986,-55.61):
        cast_post(x,-113.738,6.17,r=.216,mat=TIN)
    for y in (-112.837,-106.516,-99.959):
        top=6.17 if y< -110. else (9.244 if y> -103. else 7.61)
        cast_post(-52.585,y,top,r=.18,mat=RED)
        beam((-52.585,y,top-1.472),(-54.71,y,top-.046),.14,BRASS)
    # Metal nosings on both turnings and a muted double strip on the
    # correct outside wall. No arrows, waypoint, trigger or new light.
    for z,y,x,w in [(6.6,-110.21,-60.42,3.63),(6.6,-110.21,-53.63,2.117),(9.7,-102.893,-53.63,2.117)]:
        for t in range(2):
            box((x,y+t*(.097 if z>7 else -.097),z+.031),(w,.041,.015),BRASS if t==0 else CREMA)
    for x in (-62.415,-58.421):
        for n in (-99.4,-105.22):
            h=(-n-91.)*6.6/19.12-.39
            cast_post(x,n,h,r=.149,mat=JADE)
    # Translucent-looking fluted shingle trim along the eastern eave,
    # outside either stair's headroom.
    for n in (-112.565,-93.446):
        for z,m,w in [(9.044,JADE,.379),(8.813,BRASS,.057)]:
            box((-55.364,n,z),(.452,6.747,w),m)
    finish()

def canteen():
    new('TeaCourt_Stalls',(-71.,-101.,1.1))
    # Glazed tea urns with short curved taps face the open north-south
    # aisle. The bronze counters are physical: an apron on either side,
    # not a prop sticking through the carriageway.
    for x,y,k in [(-73.982,-94.,1),(-65.588,-109.,-1)]:
        block('TeaService',(x,y,.484),(1.51,5.756,.968),JADE,b=.041)
        for z,col in [(.119,BRASS),(.863,RED),(.958,BRASS)]:
            box((x,y,z),(1.53,5.767,.046),col)
        for i in range(-2,3):
            n=y+i*1.073
            box((x+k*.756,n,.496),(.071,.981,.56),VERDE)
            box((x+k*.805,n,.583),(.092,.207,.046),BELL)
        for t in S:
            n=y+t*1.679
            # Use one small trunk as the material tap's solid body.
            take('TeaUrn',(x,n,1.683),(.813,.838,1.427))
            lathe((x,n,.968),[(0,.431),(.139,.459),(.192,.357),(.625,.519),(1.021,.516),(1.201,.293)],RED if t<0 else TIN,14)
            for z,r,h,m in [(1.083,.479,.086,BRASS),(1.602,.539,.136,BELL),(2.123,.335,.051,BELL),(2.214,.349,.077,BRASS),(2.381,.082,.122,BRASS)]:
                cyl((x,n,z),r,h,m,14)
            lathe((x,n,2.204),[(0,.332),(.091,.156),(.134,.086)],JADE,14)
            cyl((x+k*.553,n,1.448),.052,.389,BELL,9,ry(pi*.5))
            cyl((x+k*.728,n,1.381),.052,.143,BELL,8)
            cyl((x+k*.652,n,1.509),.042,.152,RED,8)
        for i in (-1,0,1):
            n=y+.462*i
            lathe((x+k*.446,n,.982),[(0.,.069),(.047,.071),(.172,.136),(.172,.117),(.144,.113)],MILK,10)
            cyl((x+k*.446,n,1.131),.112,.009,BRASS,10)
    finish()

def build():
    section('25 | Ginkgo arcade • the open lane')
    main()
    landings()
    canteen()
