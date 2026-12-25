"""Raised transit / smokestacks / winter gardens. 
Stone voussoirs, service teeth and power catenaries share a survey curve. 
All are scenic, beyond the island's shoreline and the moving coach envelope."""
slate2=mix(LIME,.367); pale=mix(ZINC,.522)
def vline(side,tag,interval,spanx,y0,curve,h0,sag,spring,ph=0.):
    # Arch centred at u=0. End bays disappear inside the canyon walls.
    half=(interval-1)//2
    def path(u,dy=0.,dz=0.):
        y=y0+curve*sin(.227*u+ph)+.994*cos(.812*u+.414)
        z=h0+sag*sin(.215*u+ph)
        return V((spanx*u,y+dy,z+dz))
    rise0=spanx*.421
    for j in range(-half,half+1):
        if not (j+half)%4:
            begin('Estuary_'+tag+'_%02d'%(j+half),ori(side)@path(j+1))
            local((0,0,0),ori(side))
        radius=.417
        # Piers and projecting river footings
        for k in ([j-.5,j+.5] if j==half else [j-.5]):
            x,y,z=path(k)
            h=z-3.7-rise0
            frusta(x,y,-10.,spanx*.227,12.22,h+10.2,spanx*.174,10.48,slate2)
            rim(x,y,h-.197,spanx*.211,11.629,.941,pale)
            rim(x,y,h-1.29,spanx*.203,11.,.362,slate)
            if h>8.:
                rim(x,y,1.2,spanx*.266,12.84,2.884,slate)
                rim(x,y,2.733,spanx*.28,13.61,.67,slate2)
        points=[(j-.5,-3.7-rise0)]+[(j-radius*cos(i*pi/12),-3.7-rise0*(1-sin(i*pi/12))) for i in range(13)]+[(j+.5,-3.7-rise0)]
        for k,((u,a),(v,b)) in enumerate(zip(points,points[1:])):
            # South and north facades in local bridge space.
            quad(path(u,-5.,a),path(v,-5.,b),path(v,-5.,-.9),path(u,-5.,-.9),slate2)
            quad(path(v,5.,b),path(u,5.,a),path(u,5.,-.9),path(v,5.,-.9),slate2)
            quad(path(u,5.,a),path(v,5.,b),path(v,-5.,b),path(u,-5.,a),slate)
            quad(path(u,-5.,-.9),path(v,-5.,-.9),path(v,5.,-.9),path(u,5.,-.9),night)
            if 1<=k<=12:
                def vous(index,expand):
                    theta=index*pi/12
                    return path(j-(radius+expand/spanx)*cos(theta),-5.18,-3.7-rise0+(rise0+expand)*sin(theta))
                quad(vous(k-1,0),vous(k,0),vous(k,1.39),vous(k-1,1.39),pale if k%2 else mix(LIME,.745))
        for off,d,width,t in [(-.79,.421,10.918,slate),(-.41,.262,11.47,bronze),(-.173,.316,10.97,slate2)]:
            beam(path(j-.5,0,off),path(j+.5,0,off),width,t,d)
        for sign in S:
            beam(path(j-.501,sign*4.86,.54),path(j+.501,sign*4.86,.54),.26,cold,.92)
            beam(path(j-.5,sign*4.86,1.08),path(j+.5,sign*4.86,1.08),.31,bronze,.17)
            beam(path(j-.5,sign*2.144,.15),path(j+.5,sign*2.144,.15),.19,slate,.246)
            beam(path(j-.5,sign*4.36,0),path(j-.5,sign*4.36,7.46),.249,slate)
        beam(path(j-.5,-4.86,7.38),path(j-.5,4.86,7.38),.28,night)
        beam(path(j-.5,-4.26,5.),path(j-.5,-2.22,7.43),.145,cold)
        beam(path(j-.5,4.26,5.),path(j-.5,2.22,7.43),.145,cold)
        beam(path(j-.5,0,6.785),path(j+.5,0,6.785),.112,night)
        box(path(j,-5.24,-2.355),(1.587,.883,.963),LIT)
        for k in range(4):box(path(j+(k-1.5)/4,-5.401,.316),(1.52,.229,.271),ICE if k%2 else LIT)
        if j==half or not (j+half+1)%4:
            local(); finish()
section("08 • The Ribbon / east and south interurbans")
vline(2,'Limestone',17,32.,262.,14.,27.1,2.66,11.,ph=.54)
vline(0,'Ridge',13,31.,323.,-18.6,45.8,3.17,21.,ph=-1.49)
# Domestic ridge structures and landmarks. Silhouette is authored in metres.
section('09 • Copper gardens and the rail institute')
def refuge(x,y,z,r,s):
    # Stepped cooling lantern with cast jambs and lapped standing seams.
    lathe((x,y,z),[(0,r),(r*.21,r),(.256*r,r*1.047),(.371*r,r*1.047),(.386*r,r),(.74*r,r)], [slate,patina,bronze,green,PANE],16)
    for i in range(16):
        a=i*pi/8
        rim(x+cos(a)*r,y+sin(a)*r,z+.559*r,r*.072,r*.072,.37*r,bronze)
    lathe((x,y,z),[(r*.73,r*1.071),(.778*r,r*1.069),(.976*r,r*.947),(1.176*r,r*.796),(1.343*r,r*.536),(1.431*r,r*.251),(1.475*r,r*.242),(1.628*r,.236*r),(1.811*r,r*.043)],[bronze,patina,cold,green,patina,GOLD,LIT,night],16)
    post((x,y,z+2.047*r),r*.021,.486*r,bronze,8)
    for i in range(12):
        a=i*pi/6
        def rib(f,h):return (x+cos(a)*f*r,y+sin(a)*f*r,z+h*r)
        for p,q in zip([(1.068,.76),(.956,.986),(.811,1.182),(.537,1.345)],[(.956,.986),(.811,1.182),(.537,1.345),(.219,1.457)]):
            beam(rib(*p),rib(*q),max(.11,r*.021),bronze)
def beacon(x,y,z,w,h,salt):
    frusta(x,y,z-23.,w*1.335,w*1.397,32.,w,w,slate2)
    curtain(x,y,z+9.,w,w,h-9.,hue(salt),salt)
    for i in S:
        for j in S:
            rim(x+i*.461*w,y+j*.461*w,z+h*.49,.143*w,.143*w,h+2.,slate2)
    for r in (.426,.921,1.):
        rim(x,y,z+h*r,w+.82,w+.82,.846,slate)
    for side in S:
        trim(x+w*.339*side,z+h*.58,.09*w,h*.69,bronze,.293,y-w*.501)
    rim(x,y,z+h+3.154,.82*w,.82*w,5.477,night)
    for i in range(5):
        row(y-.414*w,x+(i-2)*.149*w-.038*w,x+(i-2)*.149*w+.038*w,z+h+.879,z+h+4.86,LIT)
    rim(x,y,z+h+5.96,.941*w,.941*w,.542,bronze)
    frusta(x,y,z+h+6.23,.857*w,.857*w,7.245,w*.657,w*.657,patina)
    refuge(x,y,z+h+13.41,.347*w,salt)
def landmark(side,t,d,title):
    p=point0(side,t,d)
    begin('Palace_'+title,p)
    local(p,ori(side))
def close_lot():
    local();finish()
landmark(0,-.461,.631,'Institute')
slab(0,0,-6,74,29,30,slate2)
rim(0,0,8.877,75.8,30.33,.75,bronze)
for side in S:
    curtain(side*19.,0,9.15,23.,24.,16.45,hue(1),4)
    frusta(side*19,0,25.58,24,25,4.,23.,1.88,cold)
    beacon(31.*side,0.,0.,10.,30.,4)
    for i in range(6):
        x=(8.5+i*3.62)*side
        trim(x,17.9,1.05,17.5,slate2,1.67,-12.)
        trim(x,25.88,1.32,1.23,bronze,1.79,-12.)
beacon(0,-2.,0.,18.2,49.,3)
close_lot()
landmark(1,-.179,.401,'MusicHall')
rim(0,0,-6.,76.,33.,31.,slate2)
curtain(0,0,9.,73.,31.,15.7,hue(3),4)
rim(0,0,24.85,74.,31.8,.749,bronze)
for side in S:
    rim(28.49*side,-8.,16.,15.87,16.6,27.1,slate)
    refuge(28.49*side,-8.,29.4,7.945,1)
    frusta(16.8*side,1,25.,10.6,29.,3.19,1.03,28.,cold)
    for j in range(3):
        x=(9.6+j*4.7)*side
        rim(x,-15.96,16.5,1.08,1.77,15.3,mix(LIME,.679))
refuge(0.,2.,25.,15.94,1)
close_lot()
landmark(3,-.18,.237,'MaltWorks')
frusta(0,0,-25,89.,38.,31.36,84.,36.,mix(BRICK,.4))
for i in range(4):
    x=i*17.63-26.55
    curtain(x,-6.,6.,17.6,23.,17.2,hue(5),i)
    frusta(x,-6.,23.1,17.63,23.8,5.33,.6,23.8,mix(FIRE,.31))
    rim(x-8.34,-17.84,15.7,1.32,1.7,19.1,mix(BRICK,.32))
for j,height in enumerate([52.,66.,36.]):
    x=-27.+j*14.1
    lathe((x,11.,6.),[(0,5.33),(.12*height,5.07),(.14*height,4.2),(.83*height,2.83),(.91*height,2.72),(.94*height,2.89),(.99*height,2.87),(height,2.884),(height,2.29)],[slate,FIRE,mix(BRICK,.494),FIRE,bronze,slate2,bronze,iron],12)
    for f in (.19,.46,.68,.79,.91):ring((x,11.,6.+f*height),4.5-1.78*f,.26,.48,slate,12)
close_lot()
landmark(2,.332,.74,'Weather')
beacon(0.,0.,0.,13.5,27.,1)
close_lot()
