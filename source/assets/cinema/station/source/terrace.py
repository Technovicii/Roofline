"""Concourse weatherproof details; physical contact points remain the original ones."""
section('04 • Clockwork / plaza brass')
green=mix(ZINC,'375f5e')
# Stamp the tram clock with flush minute lugs and concentric brass bands.
begin('Plaza_Medallion',(0,-29,.027))
origin=V((0.,-29.,0.))
for radius,width,paint in [(9.73,.084,bronze),(9.81,.024,iron),(8.78,.034,GOLD),(7.97,.059,bronze),(7.83,.024,slate),(5.08,.039,GOLD)]:
    for i in range(104):
        def point(k,r):return origin+R(tau*k/104)@(X*r)+Z*.0266
        quad(point(i,radius-width*.5),point(i,radius+width*.5),point(i+1,radius+width*.5),point(i+1,radius-width*.5),paint)
for i in range(48):
    a=i*pi/24+pi/48
    c=V((8.43*cos(a),-29+8.43*sin(a),.026))
    q=R(a)
    box(c,(.152,.078,.018),bronze,q,limit=(4,))
    for u in S:box(c+q@V((u*.252,0,.0)),(.038,.034,.019),ZINC,q,limit=(4,))
finish()
# Lamphouse sleeves are attached to the original contact posts.
begin('Plaza_LampCuffs',(0,-27.,2.5))
for xx,y,h in ((7.6,-20.2,4.6),(13.2,-37.,4.83)):
    for s in S:
        x=xx*s
        lathe((x,y,0),[(.037,.34),(.16,.333),(.219,.294),(.401,.209),(.51,.195),(.62,.138),(.761,.12)],green,12)
        for z,r in ((.17,.348),(.73,.148),(h-1.066,.138),(h-.972,.143),(h-.431,.133)):
            ring((x,y,z),r,.036,.057,bronze,12)
        for u in S:
            lathe((x+.891*u,y,h),[(-.411,.467),(-.349,.473),(-.327,.457),(-.217,.391),(-.106,.286),(-.04,.26)],bronze,12)
            for k in range(4):
                v=V((cos(k*pi/2+.785),sin(k*pi/2+.785),.0))
                f=V((x+.891*u,y,h-.45))
                beam(f+v*.312,f+v*.185-Z*.237,.026,green)
                beam(f+v*.185-Z*.237,f-Z*.266,.019,bronze)
            ring((x+.891*u,y,h-.686),.202,.041,.027,bronze,12)
            beam((x+u*.053,y,h-.942),(x+u*.492,y,h-.374),.062,bronze)
finish()
# Dispersed late-autumn leaves swept toward the two standing gutters.
begin('Plaza_Drift',(0,-34.,0.))
for cx,cy,spread,radius,ct in [(-10.35,-35.4,1.19,5.9,71),(11.46,-32.4,1.43,6.87,75),(13.74,-37.88,2.876,2.99,84),(-5.63,-41.61,3.76,1.12,52),(3.19,-39.44,2.28,2.35,23),(-15.98,-38.94,2.,4.21,42),(-5.24,-16.23,.72,1.09,17)]:
    for i in range(ct):
        x=cx+rng.gauss(0,spread*.611);y=cy+rng.gauss(0,radius*.431)
        if abs(abs(x)-10.87)<.24 or (x*x+(y+29)**2)**.5<9.8:continue
        o=V((x,y,.021+.009*rng.random()))
        m=R(rng.uniform(0,tau))
        hue=rng.choice([mix(ZINC,'cd8945'),mix(ZINC,'96592b'),mix(ZINC,'89401a'),mix(ZINC,'ccad3d'),mix(ZINC,'70512b')])
        rr=rng.uniform(.047,.133)
        def v(a,b,z):return o+m@V((a*rr,b*rr,z*rr))
        quad(v(0,.0,.07),v(.591,.62,.18),v(.29,.96,.09),v(-.12,.858,.04),hue)
        quad(v(.0,.0,.07),v(-.12,.858,.04),v(-.624,.512,.147),v(-.59,.37,.193),hue)
finish()
