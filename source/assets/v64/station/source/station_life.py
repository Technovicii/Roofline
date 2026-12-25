"""Two different lifts: the cage shows the medicine moving. The platform
next to it is solid, has room to ride, and opens onto the upper gallery."""
from ring_kit import *

def hoists():
    section("05 | Freed tracks")
    n=-22.52;x=-7.82
    new('MedicalWorks',(x,n,3.55))
    take('SafetyCage',(x,n,3.695),(2.73,2.58,7.39))
    for s in S:
        for t in S:
            box((x+1.271*s,n+1.19*t,3.695),(.187,.185,7.39),BLUE,b=.022)
        for z in (.38,2.6,4.82):
            for t in S:
                beam((x+1.27*s,n+1.177*t,z),(x+1.27*s,n-1.177*t,z+2.22),.073,DRAB)
                beam((x+1.27*t,n+1.19*s,z),(x-1.27*t,n+1.19*s,z+2.22),.069,DRAB)
    for h in (.33,2.6,4.82,7.14):
        for t in S:
            box((x+1.26*t,n,h),(.206,2.53,.129),PINE)
            box((x,n+1.184*t,h),(2.69,.185,.129),PINE)
    box((x,n,7.219),(2.73,2.58,.342),BLUE)
    bent_sign(x,n-1.334,6.64,2.677,.862,'运 药 梯',BLUE,0,HALO)
    footbridge((-12,n,3.6),(-9.185,n,4.075),2.61,OLD,PINE)
    finish()
    new('Moving_Freight',(x,n,0))
    box((x,n,.311),(2.188,2.071,.214),CLAY,b=.039)
    for s in S:
        for t in S:
            cx=x+.507*s;cy=n+.471*t
            box((cx,cy,.961),(.992,.915,1.11),MILK,b=.04)
            box((cx,cy,1.237),(.997,.921,.131),PINE)
            for w,h in ((.38,.112),(.112,.38)):box((cx,cy+.466*t,.858),(w,.018,h),SIENNA)
            pole((x+1.035*s,n+.978*t,.311),(x+1.035*s,n+.978*t,1.961),.037,BELL)
            pole((x+1.035*s,n+.978*t,1.96),(x,n,2.61),.031,BLUE)
    finish()
    for tag,col in [('Locked',SUN),('Powered',SEA)]:
        new('Moving_'+tag,(x,n,5.85))
        for t in S:
            box((x,n+t*1.32,5.85),(2.47,.094,.111),col)
            for dy in (-.8,0,.8):
                cyl((x+t*1.366,n+dy,6.817),.128,.091,col,12,ry(pi/2))
        finish()
    x=7.82
    new('EastTransfer',(x,n,2.45))
    for s in S:
        for t in S:
            cx=x+s*1.924;cy=n+t*1.887
            block('Rail',(cx,cy,2.97),(.29,.29,5.94),BLUE,b=.028)
            for hi in (.05,.463,3.6,5.85):box((cx,cy,hi),(.351,.348,.127),BELL)
            beam((cx,cy,5.91),(cx-s*3.844,cy,5.91),.153,PINE)
            beam((cx,cy,5.91),(cx,cy-t*3.774,5.91),.154,PINE)
    block('Header',(x,-24.39,6.738),(4.127,.324,1.156),PINE)
    letters((x,-24.555,6.74),'东 口   客 梯',3.64,.813,HALO)
    footbridge((9.64,n,3.6),(12,n,3.6),2.765,OLD,PINE)
    footbridge((17.5,-24,3.6),(19.85,-26,4.95),2.439,OLD,PINE)
    finish()
    new('Live_EastHoist',(x,n,4.3))
    for s in S:
        for t in S:
            box((x+1.924*s,n+1.887*t,4.3),(.299,.299,.717),SEA)
        box((x+1.51*s,-24.57,6.738),(.11,.013,.752),SEA)
    finish()
    new('Moving_Deck',(x,n,0.))
    box((x,n,-.121),(3.559,3.528,.241),'p437678',b=.037)
    for s in S:
        box((x+s*1.633,n,.006),(.093,3.241,.012),STRAW)
        box((x,n+s*1.598,.006),(3.28,.115,.012),STRAW)
        for z in (-.37,.28):
            line((x+s*.62,n+z-.17,.008),(x,n+z+.23,.008),.136,HALO)
    finish()

