"""Occupied street trim: canopy backs, a plastered skylight behind real racks, 
countersunk steps and boarded lintels. World survey in metres, never exported as solids."""
# Roof edge. The paint remains unmistakable on every district; nibs are 23mm
# above the existing walkable surface. Fillet + glazed arris face the camera.
o=Part('ShopLip',51,40,1)
o.box(0,.058,-.044,2.683,.133,.109,CAST)
o.box(0,.071,.009,2.681,.126,.014,COPPER)
o.quad((-1.34,.002,.0185),(1.34,.002,.0185),(1.34,.018,.0185),(-1.34,.018,.0185),BRASS)
o.panel(0,-.015,-.042,2.68,.066,CHESTNUT)
# The original green/red active stripe sits between the two courses.
o.box(0,.309,.01,2.68,.073,.013,BLACKWOOD)
o.quad((-1.34,.2765,.02),(1.34,.2765,.02),(1.34,.3115,.02),(-1.34,.3115,.02),OAK)
for x in (-1.24,-.469,.524,1.243):
    o.box(x,.177,.014,.069,.35,.014,BRONZE)
    o.face([(x+.024*cos(i*pi/3),.071+.024*sin(i*pi/3),.024) for i in range(6)],SILVER)
# Blue-grey fish-scale tile front. Individual shell lips with dark seams
# receive a fixed occlusion ramp. All tilework remains below the safety lip.
for key,tone,trim,sweep in [('ShopPotter',FELT,JADE,.03),('ShopAlum',CHESTNUT,'2946c48',.119)]:
    o=Part(key,76,59,1)
    o.box(0,-.017,-.119,3.216,.175,.125,BLACKWOOD)
    o.box(0,-.087,-.169,3.21,.149,.062,trim)
    n=14
    for k in range(n):
        x=3.215*((k+.5)/n-.5)
        z0=-.178-sweep*(1.-(x/1.51)**2)
        # concave ceramic lip: each ray projects below the outer fascia
        for j in (-1,1):
            u=x+j*.1142
            o.quad((x,-.106,-.055),(u,-.106,-.055),(u,-.207,z0-.039),(x,-.205,z0),tone,(.72,.84,.76,1.12))
        o.quad((x-.115,-.205,z0-.04),(x+.115,-.205,z0-.04),(x+.115,-.205,z0-.073),(x-.115,-.205,z0-.073),trim)
        if k in (1,5,8,12):
            o.lathe((x,-.204,z0+.006),[(0,.063),(.043,.041)],BRONZE,6,rx(pi*.5))
    for x in (-1.037,0,1.037):
        o.box(x,-.074,-.531,.149,.291,.114,trim)
        o.beam((x,.03,-.824),(x,-.189,-.395),.075,.094,TEAK)
        o.box(x,-.086,-.421,.259,.256,.148,CHESTNUT)
# Intermediate courses on the two- and three-storey blocks. Paired
# lantern windows, shutter braces and slate sills on occupied faces.
o=Part('ShopBay',57,47,1)
for s in (-1,1):
    x=s*1.193
    o.box(x,-.038,-.98,.092,.155,2.28,BLACKWOOD)
    o.box(x,-.122,-1.101,.047,.053,1.608,CHESTNUT)
    for z in (-.612,-1.864):o.box(x,-.131,z,.12,.069,.068,BRONZE)
o.box(0,-.078,-2.042,2.563,.254,.149,TEAK,.012)
o.box(0,-.206,-1.993,2.576,.042,.057,COPPER)
# Folded paper shutters set diagonally, braced at right and left. The
# manuscript-red returns differ from destination signs and pale ramp starters.
for i in range(5):
    x=(i-2)*.465
    o.box(x,-.077,-2.242,.321,.169,.249,'4794732')
    o.box(x,-.191,-2.21,.267,.067,.229,INK)
    o.box(x,-.235,-2.228,.167,.023,.11,TEAK)
o.box(0,-.139,-2.356,2.486,.193,.054,CHESTNUT)
# Original survey keeps the nearest approach and all destination captions
# outside these glazings. Reuse the geographic occupancy filter on V6.4 art.
exec(compile((base.parent/'seating.py').read_text(),'seating.py','exec'),globals())
def can_face(pt):
    x,y,z=pt
    for _,x0,x1,y0,y1,h0,h1,_ in envelopes:
        if x0-.07<x<x1+.07 and y0-.07<y<y1+.07 and h0-.07<z<h1-.015:return False
    return True
envelopes=[r for r in LOTS+QUAYS if r[-1]!='ground']
inner={'cream','teal','rose','ochre','copper','stall'}
outer={'teal','court','brick','lacquer','ink','indigo'}
important=('Bell','Kite','Ledger','TeaTrim','Plaited','Paper','Lantern','Launch','Wind','Ledger','Kiln','Salt','Glass')
for index,(tag,x0,x1,y0,y1,b,t,kind) in enumerate(LOTS+QUAYS):
    core=index<len(LOTS)
    if kind not in (inner if core else outer|{'hall','deck','dock'}):continue
    if not core and kind in {'hall','deck','dock'} and tag not in ('BellLanding','Launch','IndigoArcade','BleachingRack'):continue
    w=x1-x0;d=y1-y0;h=t-b
    if min(w,d)<2.51 or t<2.9:continue
    key='ShopPotter' if kind in {'teal','cream','indigo','court','ink'} else 'ShopAlum'
    anchor=V(((x0+x1)/2,(y0+y1)/2,t))
    for j in range(4):
        a,g=(d,w) if j%2 else (w,d)
        q=rz(j*pi/2.)
        wall=anchor-q@Y*(g*.5)
        count=max(1,round((a-.68)/2.68));step=(a-.68)/count
        for k in range(count):
            site=wall+q@X*((k-(count-1)*.5)*step)
            if can_face(site-q@Y*.15-Z*.086):put('ShopLip',site,q,(step/2.69,1.,1.))
        if kind in ('hall','deck','dock','stall') or h<4.7:continue
        taken=footprint(tag,j,wall-Z*h,a,h,core)
        n=max(2,round((a-.11)/2.745)) if not core else max(2,int(a/3.18))
        for k in range(n):
            dx=(k-(n-1)*.5)*(a/n)
            site=wall+q@X*dx
            exposed=can_face(site-q@Y*.193-Z*.481)
            if exposed and not taken(dx,h-.427,a/n,.699,'fascia'):
                put(key,site,q,((a-.03)/n/3.217,1.,1.))
            if not core and h>5.28 and (tag.startswith(important) or (index+j)%3==0):
                dx=(k-(n-1)*.5)*(a-.11)/n
                site=wall+q@X*dx
                if can_face(site-q@Y*.202-Z*2.0) and not taken(dx,h-2.48,(a-.11)/n*.88,2.622,'shutter'):
                    put('ShopBay',site-.44*Z-3.287*.5*Z+Z*1.052,q,((a-.11)/n/2.745,1.,1.))
del clouds
# Forged anti-slip ribs on actual ramp boards. A hammered pin appears
# every three slats, separate from the right- and left-hand safety tracks.
o=Part('ShopFerrule',43,48,1)
o.box(0,0,.009,1.998,.059,.008,BLACKWOOD)
for s in [-1,1]:
    o.box(0,.023*s,.012,1.991,.009,.007,BRONZE)
    o.box(.952*s,.0,.011,.079,.121,.014,VERDIGRIS,.004)
    o.lathe((.952*s,0,.016),[(0,.023),(.006,.017)],BRASS,6)
for i,(x1,y1,h1,x2,y2,h2,w) in enumerate(RAMPS):
    start=V((x1,y1,h1));stop=V((x2,y2,h2))
    l=(stop-start).length
    a=rz(-atan2(x2-x1,y2-y1))@rx(atan2(h2-h1,math.hypot(x2-x1,y2-y1)))
    for k in range(1,round(l/1.372)):
        p=start.lerp(stop,k/round(l/1.372))
        put(o.label,p,a,((w-.951)/1.998,1.,1.))
# Slotted junction boards and brass gauges around the existing telegraph.
# All flush inlays within the deck. Northbound centre unchanged.
o=Part('ShopTerminal',58,91,1)
for s in [-1,1]:
    x=2.156*s
    for z,c,t,w in [(.01,BLACKWOOD,.008,.617),(.014,BRONZE,.009,.565),(.018,CAST,.007,.493)]:
        o.box(x,.0,z,w,3.72,t,c)
    for k in range(12):
        yy=(k-5.5)*.304
        o.box(x,yy,.021,.412,.284,.005,FIR)
        for d in (-1,1):
            o.box(x+d*.15,yy,.024,.008,.262,.003,BRONZE)
    for k in (-1,1):
        for a in range(9):
            o.lathe((x+k*.26,(a-4)*.42,.018),[(0,.018),(.006,.023)],BRASS,6)
    for k in range(3):
        y=(k-1)*1.386
        o.box(s*3.5,y,.008,1.82,.096,.007,'25e5540')
        o.box(s*3.5,y,.014,1.811,.022,.007,BRASS)
    for k in [-1,1]:
        x=s*1.635
        o.box(x,1.567*k,.015,.288,.465,.012,COPPER,.003)
        for a in range(4):
            o.box(x,1.567*k+(a-1.5)*.091,.021,.161,.06,.006,CAST)
        o.ring((x,1.567*k,.025),.18,.016,BRASS,n=24)
put(o.label,(80,161.521,17.4))
put(o.label,(71.05,106.51,20.))
put(o.label,(80.,148.11,13.6))
put(o.label,(74.789,87.65,14.5))
