# Existing OLD pavilion has only seven metres of masonry. Only the tall
# golden clock supports the two-tier canopy; the smaller one needs its own roof.
o=Part('ShopPavilion',154,73,0)
for s in range(4):
    q=rz(s*pi*.5)
    o.at((0,0,0),q)
    g=3.07 if not s%2 else 3.56
    length=8.32 if not s%2 else 7.28
    o.box(0,-g-.202,-.171,length,.544,.188,BOTTLE,.026)
    o.box(0,-g-.49,-.092,length+.24,.142,.081,BRONZE,.012)
    for k in [-1,1]:
        x=k*(3.083 if s%2==0 else 2.641)
        o.beam((x,-g+.14,-.787),(x,-g-.644,-.109),.148,.128,CHESTNUT,.018)
        for i in range(3):
            o.box(x,-g-.048-.188*i,-.547+.115*i,.189+i*.182,.331+i*.147,.128,FIR if i%2 else COPPER,.018)
        o.lathe((x,-g-.291,-.488),[(-.084,.072),(0.,.081),(.021,.058)],BRASS,9)
    for i in range(24):
        x=length*((i+.5)/24.-.5);lift=.226*(x/(length*.5))**6
        o.beam((x,-g+.081,.153),(x,-g-.726,-.087+lift),length/24+.021,.113,'435535a')
        o.lathe((x,-g-.717,-.087+lift),[(-.067,.079),(.053,.098),(.084,.057)],COPPER,8,rx(pi/2))
    for i in range(15):
        x=(i-7)*length/16.
        o.box(x,-g-.103,-.302,.104,.253,.133,TEAK,.012)
put('ShopPavilion',(0.,44.,15.05))
