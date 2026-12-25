"""Geographic authoring pass; coordinates are derived from the old wall survey.
Never widen the playable mesh, place decor on the thermals, or write back
to the map. All new masts/vents are relief on existing physical casings."""
inner=('teal','cream','ochre','rose','copper')
outer=('court','brick','lacquer','teal','ink','indigo')
# Original shop names and old pilot landmarks: preserve all changing props.
active=['PlaitedRise','TeaTrim','Ledger','KilnStrip','KilnStrip2','BellApproach','BellSpire','PoolStep','Reservoir',
    'BluePool','TrellisA','TrellisB','TrellisC','Ferns','PaperVat','Parasols','UmbrellaReeds','Seaglass',
    'Warehouse','Hops','PastaRack','PastaMill','PastaHall','GearLeft','BookArc','WindLibrary','PressHall','WashLift']
near=('Kite','Lantern','Glass','Bell','Wash','Orchard','Salt','Paper')
stock={'W_Garden':'TeaArchive','W_Water':'TeaArchive','W_Bath':'TeaShutter','W_Loom':'Weft',
 'BellApproach':'Ledgers','BelfryHouse':'Ledgers','E_Mint':'Ledgers','E_Ledger':'TeaArchive','E_Bath':'TeaShutter',
 'SE_Parasol':'Weft','SE_Silk':'Weft','E_Braids':'Weft','E_Press':'Ledgers','W_Roastery':'TeaArchive','SW_Sun':'TeaArchive'}
# Name keyed sequence keeps a new artwork elsewhere from randomising the district.
def stream(name,s):
    return random.Random(int.from_bytes(hashlib.sha256(('v7'+name+str(s)).encode()).digest()[:8],'little'))
def approach(p,width=0.):
    x,y,z=p
    for x1,y1,h1,x2,y2,h2,w in RAMPS:
        d=(x2-x1)**2+(y2-y1)**2
        t=max(0.,min(1.,((x-x1)*(x2-x1)+(y-y1)*(y2-y1))/max(.0001,d)))
        if (x-x1-t*(x2-x1))**2+(y-y1-t*(y2-y1))**2<(w*.5+width+.24)**2 and abs(z-h1-t*(h2-h1))<2.11:
            return True
    return False
def clear(p,r):
    x,y,z=p
    return not any(a-r < x < b+r and c-r < y < d+r and h1-.12<z<h2-.014 for name,a,b,c,d,h1,h2,kind in LOTS+QUAYS)
def safe_drain(p,r):
    x,y,z=p
    if any((x-x1)**2+(y-y1)**2 < (r+size+.41)**2 for x1,y1,h1,size,*_ in LIFTS):return False
    if any((x-x1)**2+(y-y1)**2 < (r+4.45)**2 for x1,y1 in protected):return False
    return clear(p,r) and not approach(p,r)
anchors=(ROOT/'game/openstory/market.gd').read_text(encoding='utf-8').split('const PLACES := {',1)[1].split('}',1)[0]
protected=[(float(x),-float(z)) for x,_,z in re.findall(r'Vector3\(([^,]+),([^,]+),([^\)]+)\)',anchors)]
protected.extend([(80,167),(74.853,85.724),(0,44),(29,160),(-171,-151),(154,-15),(111,-47)])
coverage=collections.defaultdict(int)
def row_work(row,is_core):
    name,x1,x2,y1,y2,z1,z2,kind=row
    if kind not in (inner if is_core else outer) or z2-z1<2.83:return
    h=z2-z1;w=x2-x1;d=y2-y1
    if min(w,d)<3.408:return
    hero=name in active or name.startswith(near) or is_core
    marked=False
    center=V(((x1+x2)/2,(y1+y2)/2,z1));drains=0
    for s in range(4):
        length,other=(w,d) if not s%2 else (d,w)
        q=rz(s*pi/2)
        def pos(x,y,z):return center+q@V((x,y-other*.5,z))
        def free(x,z):return clear(pos(x,-.22,z),.1)
        rng=stream(name,s)
        taken=footprint(name,s,pos(0,0,0),length,h,is_core)
        if is_core:
            count=max(2,int(length/3.18)); bay=(length-.6)/count
            shop=stock.get(name,rng.choice(('TeaArchive','Ledgers','Weft','TeaShutter')))
            displays={
                'TeaArchive':['TeaArchive','Draper','Fanlight','TeaShutter','TeaArchive','Fanlight'],
                'Ledgers':['Ledgers','TeaShutter','BronzeChest','Fanlight','Ledgers','TeaShutter'],
                'Weft':['Weft','Draper','Fanlight','TeaShutter','Draper','Weft'],
                'TeaShutter':['TeaShutter','Draper','TeaArchive','Fanlight','TeaShutter','Fanlight']}
            assortment=displays[shop].copy()
            rng.shuffle(assortment)
            if (name,s)==('E_Mint',0):assortment=['Fanlight','TeaShutter','BronzeChest','Ledgers']
            if (name,s)==('E_Ledger',0):assortment=['TeaArchive','Fanlight','Draper','TeaShutter']
            for i in range(count):
                u=(i-(count-1)/2)*bay
                # Existing three-way cabinet faces the north street; never fill it.
                if name=='SE_Parasol' and s==2 and abs(u)<3.02: continue
                if free(u,1.56) and not taken(u,1.51,bay*.918,2.381,"ground"):
                    put('SaffronBay',pos(u,0,0),q,(bay/3.45,1,1))
                    marked=True
                    if not approach(pos(u,0,1.45),bay*.37):
                        panel=assortment[i%len(assortment)]
                        chance=.84 if s in (0,2) else .54
                        if rng.random()<chance or name in ('E_Mint','W_Loom','E_Ledger','BellApproach'):
                            put(panel,pos(u,0,0),q,(bay/3.45,1,1))
                if h>4.65 and free(u,h-1.14) and not taken(u,(h+2.71)*.5,bay*.82,h-3.94,"upper"):
                    a=pos(u,0,(h-.61+3.32)/2);scale=V((bay/3.45,1.,(h-.61-3.32)/2.068))
                    put('MoonCasement',a,q,scale);marked=True
                    if (name,s,i) in (('E_Mint',0,3),('E_Ledger',0,1)) or rng.random()<.298:put('SundialBlind',a-q@Y*.039,q,scale)
                    elif rng.random()<.576:put('CloudLattice',a,q,scale)
                    elif s in (0,1,3) and rng.random()<.52:
                        put('ReedShade',a+q@X*(.6 if rng.randrange(2) else -.6),q,(1.14,.94,min(1.54,scale.z)))
        else:
            count=max(2,round((length-.11)/2.745));bay=(length-.11)/count
            door=((s==0 or hero and s==2) and h>=3.48)
            u0=length*(.19 if int(h)%2 else -.19)
            for i in range(count):
                u=(i-(count-1)/2)*bay
                for floor_id in range(0,ceil(h/3.287)):
                    mid=h-.44-3.287*(floor_id+.5)
                    if mid<1.46 or (door and abs(u-u0)<bay*.38+1.47 and mid<4.26):continue
                    if not free(u,mid) or not free(u,mid-.475) or taken(u,mid,bay*.88,2.191,"shutter"):continue
                    if floor_id==0 and approach(pos(u,0.,mid),.27):continue
                    a=pos(u,.0,mid);scale=(bay/2.745,1.,1.)
                    put('DockWindow',a,q,scale);marked=True
                    if (hero or rng.random()<.331) and mid>1.97:put('DockLace',a,q,scale)
                    if rng.random() < (.234 if kind in ('brick','ink','lacquer') else .142):
                        zdim=rng.uniform(.721,1.279)
                        put('ReedShade',a+q@V((bay*.181*rng.choice((-1,1)),.003,.91-.57*zdim)),q,(bay/2.745,.921,zdim))
        # Only walls exposed below the true roof edge get shallow weatherwork.
        for i in range(count):
            x=length*((i+.5)/count-.5)
            if free(x,h-.43) and not approach(pos(x,0,h-.42),.04) and not taken(x,h-.411,length/count,.577,"fascia"):
                put('RainHeader',pos(x,0,h),q,(length/count/3.311,.94,1.))
                marked=True
            f=pos(x,.405,h)
            if (name not in ('BellApproach','BellSpire','Ledger','TrellisC') and free(x,h-.31)
                and safe_drain(f,1.48) and length/count>2.28 and (s==0 or s==1 or rng.random()<.22)):
                put('LeadFold',f,q,(length/count/3.101,1.,1.))
        x=-length*.5+(.16 if is_core else .265)
        if (s in (0,2) or rng.random()<.53) and h>=3.16 and all(free(x,z) for z in (.56,h*.46,h-.8)):
            if not approach(pos(x,0,h-.68),.34) and not taken(x,h*.5,.21,h-.7,"gutter"):
                put('DropPipe',pos(x,-.006,.12),q,(1.,1.,(h-.439)/3.21))
        # Flush roof hatch rests inside the edge clearances. No overlapping
        # active platform/symbol; primary route lead and grab edges are clear.
        x=(length*.5-.962)*rng.choice((-1,1));u=pos(x,.819,h)
        if drains<2 and length>5.135 and other>5.039 and safe_drain(u,.409) and rng.random()<.778:
            put('Scupper',u,q);drains+=1
        if s==2 and hero:
            a=pos(-x+.21,1.391,h)
            if length>5.88 and other>6.29 and safe_drain(a,.911):put('Clearway',a,q)
    if marked:coverage['central' if is_core else 'quay']+=1
for r in LOTS:row_work(r,True)
for r in QUAYS:row_work(r,False)
for c in [(6.2,-5.7,0),(-5.139,-6.37,0)]:put('TeaCircle',c)
print('SHOP_COVERAGE',dict(coverage))

print('RESERVATIONS',sum(reservations.values()),list(reservations.items())[:18])
