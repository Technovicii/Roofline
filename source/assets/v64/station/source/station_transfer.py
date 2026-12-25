"""Two high approaches start inside the older station footprint, so a
roof runner need not retrace either street after the first repair."""
from ring_kit import *
def transfer():
    section('10 | Upper connections')
    new('Overpass01',(-100,28,10.1))
    ramp((-92.5,25.,8.2),(-98.,25.,10.9),4.21,'p946353',CLAY,True)
    bent_sign(-96.,23.03,7.74,5.07,.817,"01   高 廊",CLAY)
    wing(-110.32,32.,10.949,pi/2,1.22)
    edge((-111.943,29.79,10.913),(-111.943,34.77,10.913),TANGERINE)
    finish()
    new('Overpass02',(107,45,11.6))
    ramp((96.5,45.,7.3),(107.,45.,13.55),4.83,'p608782',PINE,True)
    deck(111.,45.,13.55,8.,6.75,'p4b777f',PINE,.61)
    for s in S:
        for t in S:cast_post(111+s*3.178,45+t*2.677,12.94,r=.288)
    wing(113.6,45.,13.55,-pi/2,1.197)
    edge((114.98,42.46,13.569),(114.98,47.54,13.569),TANGERINE)
    finish()
def directions():
    section('11 | Station livery')
    new('CentralDirections',(0.,-15.,4.8))
    for s in S:
        x=s*2.58
        bent_sign(x,-14.938,4.802,4.974,.742,"← 01  红炉厂" if s<0 else "青钟厅  02 →",CLAY if s<0 else PINE,0,HALO)
        letters((x,-14.845,4.814),'运药梯 →' if s<0 else '← 东口客梯',3.88,.509,CHALK,pi)
        take('Direction',(x,-14.938,4.802),(4.974,.153,.742))
    finish()
    specs=[
        (-27.77,-11.371,2.7,pi/2,'01 红炉厂 →'),(-33.377,3.735,3.36,0,'← 01 西门'),
        (-47.776,.817,2.76,pi/2,'01 右转 →'),(-88,9.24,3.43,0,'← 01 南门'),
        (24.704,-8.63,2.899,-pi/2,'← 02 青钟厅'),(29.884,6.69,3.087,0,'02 东门 →'),
        (58.47,9.77,3.65,0,'02 青钟厅 →'),(84.31,8.74,3.42,0,'02 翼台 →'),
        (119,8.52,2.76,0,'02 青钟厅 →')]
    for j,(x,n,z,yaw,txt) in enumerate(specs):
        new("ServiceSign%02d"%j,(x,n,z))
        bent_sign(x,n,z,4.54,1.018,txt,CLAY if x<0 else PINE,yaw,HALO)
        q=rz(yaw)
        for side in S:
            box(V((x,n,z))+q@V((side*1.594,.165,.029)),(.164,.411,.643),DRAB,q)
            for dz in (-.32,.32):cyl(V((x,n,z))+q@V((side*2.087,-.091,dz)),.039,.029,BELL,6,q@rx(pi/2))
        finish()
    for j,(x,n,a) in enumerate([(-22.,-11.5,0),(-26,.32,pi/2),(-46,4.183,0),(-57,6.45,pi/2),(-105,1.54,pi/2),(-143.,1.61,0),(22.,-10.,0),(26.,3.89,-pi/2),(50.,7.63,-pi/2),(83.,4.41,-pi/2),(117.,.13,-pi/2),(132.,-.798,0)]):
        new('Setts%d'%j,(x,n,.04))
        q=rz(a)
        for t in S:
            for k in range(2):
                p=V((x,n,.051))+q@V((0,k*.732,0))
                line(p+q@V((t*.857,-.44,0)),p,.137,TANGERINE if x<0 else MINT)
        finish()
    new('ReturnToExit',(0.,-16.,4.59))
    letters((7.82,-24.212,6.739),'东口   客梯',3.438,.725,HALO,pi)
    bent_sign(-7.82,-21.206,6.641,2.677,.862,'运 药 梯',BLUE,pi,HALO)
    for side in S:
        # Mechanical position markers on the gate faces.
        for j in range(2):
            x=side*(2.169+j*1.407)
            box((x,-13.869,.709),(.231,.036,.088),MINT)
            box((x,-13.847,.308),(.232,.028,.013),BELL)
    finish()
def orrery():
    section('12 | Meridian')
    for j in range(3):
        for s in S:
            x=133.+s*14.5;n=27.1+j*20.2;z=26.8
            new('Meridian%d_%d'%(s,j),(x,n,z))
            p=V((x,n,z))
            ring(p,3.6,.117,.15,BELL,32,rx(pi/2))
            ring(p,2.97,.063,.09,HALO,32,rz(.75*s)@rx(pi/3))
            ring(p,2.48,.095,.096,BELL,32,rz(-.48*s)@rx(pi/2-.323))
            lathe(p,[(sin(pi*a/8)*.762,max(.013,cos(pi*a/8)*.762)) for a in range(-4,5)],SUN,12,smooth=True)
            pole((x,n,26.8),(x,n,32.21),.05,BELL)
            finish()
    new('NorthDial',(-6.,150.52,23.636))
    for j in range(24):
        v=V((cos(j*pi/12),sin(j*pi/12),0))
        p=V((-6.,150.52,23.661))
        line(p+v*2.442,p+v*(1.891 if j%3==0 else 2.16),.056,BELL if j%3 else HALO)
    finish()
    new('Slipway',(132.,63.,15.18))
    for t in S:
        x=132+t*4.641
        for offset in (-.163,.163):box((x+offset,63.,15.213),(.097,13.721,.046),DRAB)
        for j in range(16):box((x,56.48+j*.848,15.208),(.734,.163,.017),BELL if j%4==0 else BLUE)
    finish()

