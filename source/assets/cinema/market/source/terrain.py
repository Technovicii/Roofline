"""Hydrology and settlement plan: a lower river, a partially submerged ridge +
five distinct leeward communities, with separate support and terrace masks."""
def smooth(u):
    u=max(0.,min(1.,u));return u*u*(3-2*u)
def ledge(x,y):
    r=max(abs(x),abs(y))
    coast=216+4*sin(.057*x+.039*y)+5*sin(.053*y+.091*x)
    run=r-coast
    lush=smooth((run+9)/128)
    g=lambda x0,y0,a,b:exp(-((x-x0)/a)**2-((y-y0)/b)**2)
    reef=59*g(-65,357,122,105)+60*g(226,365,125,135)+24*g(8,342,69,52)
    west=99*g(-301,109,65,134)+53*g(-316,-80,86,78)+68*g(-278,-262,76,101)
    east=69*g(343,103,84,109)+133*g(317,-68,104,81)+65*g(368,-237,69,179)
    south=119*g(14,-325,107,79)+65*g(-201,-323,97,66)+76*g(170,-389,70,101)
    contour=12*sin(.041*x+.025*y+sin(.08*y))+8*sin(.073*y-.029*x)+4*sin(.12*x+.07*y)+2.75*cos(.19*y+.106*x)
    height=-9.+smooth((run+6)/39)*22+ lush*(reef+.64*(west+east+south)+.57*contour+13)
    if y>185:
        gorge=smooth((abs(x-80-7*sin(.08*y))-40.)/58.)
        height-=max(0.,height+11.)*(1-gorge)*(1.-smooth((y-274.)/108))
    if y<-203:
        height-=max(0.,height+8.)*(1.-smooth((abs(x+92)-23.)/64))*(1.-smooth((-y-260)/112))
    if x<-202:height-=max(0.,height+7.)*(1.-smooth((abs(y+24)-30.)/64))*(1.-smooth((-x-290.)/80))
    return height*(1.-.49*smooth((r-370)/58.))
def grade(x,y):return max(abs(ledge(x+5,y)-ledge(x-5,y)),abs(ledge(x,y+5)-ledge(x,y-5)))
def pos(idx,x,y):
    return [(x,y),(-y,x),(-x,-y),(y,-x)][idx]
def ground(j):
    k='Mossbank'+str(j)
    o=Part(k,0,330,0)
    steps=[200,208,214]+[219+7*i for i in range(28)]+[420,442,474]
    rows=109
    for h,d in enumerate(steps):
        for n in range(rows):
            x=d*(2*n/(rows-1)-1)
            xx,yy=pos(j,x,d)
            if n and n<rows-1:xx+=rand(-1.4,1.4);yy+=rand(-1.5,1.5)
            z=ledge(xx,yy)+(rand(-.69,.69) if n and n<rows-1 else 0)
            o.v.append(V((xx,yy,z)))
            if h*n==0:continue
            i=h*rows+n
            tri=[(i-rows-1,i-rows,i),(i-rows-1,i,i-1)] if R.random()<.5 else [(i-rows-1,i-rows,i-1),(i-1,i-rows,i)]
            for face in tri:
                o.f.append(face)
                a,b,c=[o.v[k] for k in face];nrm=(b-a).cross(c-a).normalized()
                for v in [a,b,c]:
                    u,vv,w=v.x,v.y,v.z
                    grain=.66+smooth((w+7)/22)*.34
                    stone=V((.47,.46,.41));foliage=V((.31,.392,.269))
                    color=stone.lerp(foliage,smooth((nrm.z-.45)/.4))
                    color*=grain*(1.+.08*sin(.16*u+.12*vv)+.105*sin(.055*u-.036*vv))
                    o.co.append((color.x**2.2,color.y**2.2,color.z**2.2,1.))
                    o.uv.append(((u+vv*.25)*.036,(vv*.8+w*.65)*.036))
    o.finish()
    for f in o.ob.data.polygons:f.use_smooth=True
    put(k,(0.,0.,0.))
for j in range(4):ground(j)
def crown(key,palette,conifer=False):
    o=Part(key,0,240,0)

    index=2 if conifer else (0 if key[-1]=='0' else 1)
    for i in range(3):
        q=rz(pi*i/3)
        w=5.35 if conifer else 6.47
        z=17. if conifer else 13.
        o.face([q@V(t) for t in [(-w,0,-4),(w,0,-4),(w,0,z),(-w,0,z)]],('4a4a6a4','4d39964','4859c9e')[index])
        k=3 if conifer and i==1 else index
        o.uv[-4:]=[((k%2+u)*.5,1-(k//2+v)*.5) for u,v in [(.01,.99),(.99,.99),(.99,.01),(.01,.01)]]
for i,cols in enumerate([['435624d','447603a','4425b2d'],['48d733b','4647f3e','498783e'],['4314737','431593c','43d4d35']]):
    crown('SlopeTrees'+str(i),cols,i==2)
occupied=[]
def hall(key,x,y,angle,scale):
    z=ledge(x,y)+2.1
    put(key,(x,y,z),rz(angle),(scale,)*3)
    occupied.append((x,y,15*scale))
def avenue(x,y,a,span,s=1):
    for d in range(-span,span+1):
        hall('PineSchool',x+cos(a)*d*26*s,y+sin(a)*d*26*s,a,s)
hall('HallOfRain',-31,347,-.24,.81)
hall('BellNeedle',6,283,-.35,.85)
hall('BellNeedle',-87,324,-.10,1.02)
avenue(-84,281,-.06,1,.99)
hall('PineSchool',166,284,.34,1.06)
hall('BellNeedle',207,318,.47,1.09)
hall('HallOfRain',-282,88,1.73,.9)
hall('PineSchool',-252,61,1.41,1.09)
hall('PineSchool',-292,-168,1.37,1.43)
hall('HallOfRain',346,-86,-1.37,1.31)
avenue(281,-59,-1.31,1,.81)
hall('BellNeedle',300,-23,-1.44,.88)
hall('BellNeedle',233,201,-.52,.78)
hall('PineSchool',-144,303,-.28,.9)
hall('PineSchool',-138,-284,2.89,1.24)
hall('BellNeedle',-184,-278,3.12,1.05)
avenue(44,-310,2.92,2,.93)
hall('HallOfRain',-46,-326,2.72,1.12)
hall('PineSchool',188,-321,3.34,1.42)
def occupied_at(x,y,e):
    return any((x-a)**2+(y-b)**2<(r+e)**2 for a,b,r in occupied)
def spanbed(edge):
    for row in range(10):
        d=231+row*14.2
        for col in range(-23,24):
            s=col*15.1+rand(-1.1,1.1)+7.55*(row%2)
            if abs(s)>d-8:continue
            x,y=pos(edge,s,d+rand(-2,2))
            if 250<y<266 and -49<x<202:continue
            z=ledge(x,y)
            level=grade(x,y)
            if z<-.75 or level>15.45 or occupied_at(x,y,6.7):continue
            if sin(x*.057+y*.044)+sin(x*.026-y*.061)<-1.05+rand(-.7,.32):continue
            pitch=rand(-.14,.14)+.26*sin(x*.11-y*.054)
            a=pi/2*edge+pitch
            k=R.randrange(8)
            foundation=max(ledge(x+dx,y+dy) for dx in [-5.,0.,5.] for dy in [-4.,0.,4.])
            put('Quarter'+str(k),(x,y,(z*.71+foundation*.29)+.46),rz(a),(rand(.83,.99),rand(.79,1.09),rand(.86,1.19)))
            occupied.append((x,y,6.01))
for i in range(4):spanbed(i)
for j in range(4):
    for _ in range(3628):
        d=rand(218,418);x,y=pos(j,rand(-d,d),d)
        if 251<y<266 and -43<x<201:continue
        z=ledge(x,y)
        if z<-.82 or occupied_at(x,y,.62) or grade(x,y)>26.:continue
        if .48<sin(.06*x+.18*y)+.71*cos(.095*y+.011*x):continue
        species=0 if R.random()<.55 else (1 if sin(.04*x-.06*y)+.38>.38 else 2)
        scale=rand(.39,1.18)
        put('SlopeTrees'+str(species),(x,y,z-2.2),rz(rand(0,pi)),(scale,scale,scale*rand(.74,1.15)))
