"""茶埠 / Bell Market · Blender 4.3
Usage from project root: blender -b -t 2 --python-exit-code 1 -P assets/cinema/market/source/teabank.py -- .
Coordinates are metres east/north/up. Uses the existing Blender art tools and PBR atlas.
"""
import sys, pathlib, runpy
from math import exp
file=pathlib.Path(__file__).resolve();outdir=file.parents[1];source=file.parent
project=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv else file.parents[4]
base=project/'assets/v7/market/source/bellwork.py'
tools=runpy.run_path(str(base),run_name='kit')
globals().update({k:v for k,v in tools.items() if not k.startswith('__')})
# Additive: generate only this district's new meshes, leave existing PBR maps alone.
R.seed(28461)
rand=R.uniform
def build(fn):exec(compile((source/fn).read_text(),str(source/fn),'exec'),globals())
FRENCH='3dbd1b9';DUST='3b7ab94';FELT='4333b43';OLIVE='457663f';BRONZE='28e7354';IVY='43a5847'
RIVERSTONE='37d807c';JASPER='3a1917f';ARECA='3756760';MALACHITE='2487670';MARS='4983f2e'
def eaves(o,z,w,d,rise,slate,over=.65,curve=.53,fine=False):
    """Curved clipped hip roof; mitred silk ridges with deep shadow reveal and weighted end tiles."""
    a=w/2+over;b=d/2+over;crest=max(w*.12,a-b*.86)
    def line(x,y):
        return z+rise*y*(.63+.37*y)+curve*(1-y)*x**4
    # roof slopes to x ridge, ascending courses form convex flared lap
    def p(s,x,y):
        return ((a+(crest-a)*y)*x*s, b*(y-1)*s,line(x,y))
    for s in (-1,1):
        N=8 if fine else 4;K=4 if fine else 2
        for i in range(N):
            x=-1+2*i/N;r=x+2/N
            for j in range(K):
                y=j/K;v=(j+1)/K
                o.quad(p(s,x,y),p(s,r,y),p(s,r,v),p(s,x,v),slate,shade=.73 if j==0 else .99)
            l=V(p(s,x,0));g=V(p(s,r,0))
            o.quad(l-.31*Z,g-.31*Z,g,l,BLACKWOOD)
            o.quad(g-.31*Z,l-.31*Z,V((l.x*.80,l.y*.72,z-.48)),V((g.x*.80,g.y*.72,z-.48)),CHESTNUT,.62)
            if fine:
                o.beam(l,g,.11,.135,BRONZE)
                for v in [0,.5]:
                    k=x+(r-x)*v
                    for t in range(2):o.beam(p(s,k,t/2),p(s,k,(t+1)/2),.13,.143,slate,shade=1.17)
        for j in range(K):
            y=j/K;v=(j+1)/K
            f=[p(s,1,y),p(-s,-1,y),p(-s,-1,v),p(s,1,v)]
            if j==K-1:f=f[:3]
            o.face(f,slate)
            if fine:
                o.beam(p(s,1,y),p(s,1,v),.30,.30,BRONZE)
                o.beam(p(-s,-1,y),p(-s,-1,v),.30,.30,BRONZE)
        a1=V(p(s,1,0));b1=V(p(-s,-1,0));a2=V((a*s,0,z))
        for l,g in [(a1,a2),(a2,b1)]:
            o.quad(l-.31*Z,g-.31*Z,g,l,BLACKWOOD)
            if fine:o.beam(l,g,.12,.12,BRONZE)
        if fine:
            for side in (-1,1):
                c=V(p(s,side,0));o.beam(c-.22*Z,c+V((.58*s*side,-.58*s,1.1)),.26,.30,BRONZE)
    o.box(0,0,z+rise,crest*2+.6,.42,.43,slate)
    if fine:
        for s in [-1,1]:o.lathe((s*crest,0,z+rise),[(0,.33),(.35,.44),(.8,.2),(1.16,.05)],BRONZE,n=7)

def facade(o,w,d,h,main,accent,stories,deluxe=False):
    # No separate walls hidden under a generic cube: recessed glazing and wall sections share datum.
    o.box(0,0,h-.32,w+.58,d+.58,.48,BLACKWOOD)
    for s in range(4):
        l,b=(w,d) if s%2==0 else (d,w);b*=-.5
        prior=o.q;o.q=prior@rz(s*pi/2)
        floor=h/stories
        for i in range(stories):
            z=i*floor
            if i==0:o.panel(0,b,z+floor*.5,l,floor,main,(.41,.47,.78,.63))
            else:o.panel(0,b,z+floor*.5,l,floor,main,(.82,.94,.56,.61))
            if not s%2 or deluxe:
                o.panel(0,b-.14,z+.13,l+.45,.30,accent) if not deluxe else o.box(0,b-.12,z+.13,l+.45,.51,.30,accent)
                if i!=0 and deluxe:o.box(0,b-.3,z+.21,l+.42,.84,.12,BLACKWOOD)
                n=max(2,int(l/3.4))
                for k in range(n):
                    x=l*((k+.5)/n-.5)
                    dye=R.choice([INK,NIGHT,NIGHT,SLATE,'6eeaf60' if s%2==0 else INK,BLUE])
                    if deluxe:o.panel(x,b-.05,z+floor*.54,l/n*.70,1.94,BLACKWOOD)
                    o.panel(x,b-.08,z+floor*.55,l/n*.60,1.55,dye,(.86,.81,.5,.52))
                    if deluxe:
                        o.box(x,b-.17,z+floor*.54,.16,.31,1.94,accent)
                        o.box(x,b-.15,z+floor*.54+.34,l/n*.74,.32,.17,accent)
                        o.box(x,b-.32,z+floor*.54-.97,l/n*.79,.68,.16,accent)
            else:o.panel(0,b-.03,z+floor*.54,l*.74,1.35,INK)
        n=max(2,int(l/3.4)) if (deluxe or s==0) else 1
        for k in range(n+1):
            x=l*(k/n-.5)
            if deluxe:o.box(x,b-.15,h*.5,.32,.42,h,accent)
            else:o.panel(x,b-.12,h*.5,.32,h,accent)
        if deluxe:
            o.box(0,b-.34,h-.50,l+.44,.67,.42,TEAK)
            o.box(0,b-.44,h-.63,l+.54,.85,.13,BRASS)
            for x in [-l*.46,l*.46]:
                o.beam((x,b-.1,h-1.77),(x,b-1.46,h-.37),.31,.43,accent)
        o.q=prior

def pad(o,w,d,h):
    o.box(0,0,h-24,w,d,48,RIVERSTONE)
    o.box(0,0,h-.44,w+.43,d+.43,.82,JASPER)
    for s in range(4):
        l,n=(w,d) if s%2==0 else (d,w)
        o.q=rz(s*pi*.5)
        for i in range(3):
            x=l*(i-1)*.31
            o.panel(x,-n*.5-.021,h-2.53,l*.218,2.47,ARECA)
            o.panel(x,-n*.5-.04,h-2.64,l*.173,2.13,INK)
        o.panel(0,-n*.5-.12,h-4.35,l,.31,DUST)
    o.q=I
    for x in (-.46,.46):
        o.box(w*x,-d*.5-.2,h-7,.68,.59,13.32,ARECA)
def roofhouse(id,w,d,n,c,roof):
    o=Part(id,0,305,0)
    pad(o,w+.14,d+.22,0)
    facade(o,w,d,n*3.63,c,R.choice([CHESTNUT,BLACKWOOD,FELT]),n)
    t=n*3.63
    variant=int(id[-1])
    # Kiln, fire-wall, timber gable, archivist's balcony, turf-tiled wing.
    if variant in [3,6]:
        # sawtooth pottery kiln. A glazed long clerestory, independent flue shafts
        for j in range(2):
            y0=d*(j*.5-.5)
            o.quad((-w*.53,y0,t),(w*.53,y0,t),(w*.53,y0+d*.49,t+2.1),(-w*.53,y0+d*.49,t+2.1),roof)
            o.quad((-w*.53,y0+d*.49,t+2.1),(w*.53,y0+d*.49,t+2.1),(w*.53,y0+d*.49,t),(-w*.53,y0+d*.49,t),SLATE)
            for a in (-w*.529,w*.529):
                o.face([(a,y0,t),(a,y0+d*.49,t+2.1),(a,y0+d*.49,t)],c)
        o.lathe((w*.25,.86,t),[(-.4,.79),(3.2,.59),(5.44 if variant==3 else 3.93,.52),(5.61 if variant==3 else 4.1,.66)],'18b6453',6)
    elif variant in (0,4):
        # Horse-head stepped fire wall, horizontal clay caps. Upper level glazed balcony.
        for k in [-1,1]:
            o.quad((-w*.51,k*d*.61,t-.27),(w*.51,k*d*.61,t-.27),(w*.51,0,t+d*.305),(-w*.51,0,t+d*.305),roof)
            for a in [-1,1]:
                x=k*w*.5
                for j in range(3):
                    y0=a*j*d/6; y1=a*(j+1)*d/6;h=t+(.365-.089*j)*d
                    o.quad((x,y0,t-.36),(x,y1,t-.36),(x,y1,h),(x,y0,h),c)
                    o.quad((x-.28,y0,h),(x+.28,y0,h),(x+.28,y1,h),(x-.28,y1,h),roof)
                    o.quad((x+k*.27,y0,h),(x+k*.27,y1,h),(x+k*.27,y1,h-.19),(x+k*.27,y0,h-.19),roof)
    else:
        eaves(o,t,w,d,d*.38,roof,1.09,.48)
    if variant in [1,2,4,5]:
        b=-d*.5;h=t-3.26
        o.box(0,b-.39,h-.16,w*.89,.97,.36,CHESTNUT)
        for i in (-1,1):
            o.panel(w*.34*i,b-.89,h+.32,w*.19,.69,IVY if i>0 else INK)
        o.panel(0,b-.88,h+.68,w*.91,.22,BLACKWOOD)
        for i in range(7):o.panel((i-3)*w*.143,b-.893,h+.41,.139,.87,BLACKWOOD)
    if variant in [2,7]:
        o.quad((-w*.53,-d*.5,3.7),(w*.53,-d*.5,3.7),(w*.53,-d*.5-1.03,3.11),(-w*.53,-d*.5-1.03,3.11),roof)
        o.panel(0,-d*.5-1.03,3.,w*1.06,.24,BRONZE)
    if variant==5:
        o.at((w*.26,d*.16,t+1.47))
        o.box(0,0,1.04,3.13,2.66,2.75,c)
        o.panel(0,-1.38,1.87,2.64,.62,BLACKWOOD)
        eaves(o,2.41,3.13,2.66,1.67,roof,.61,.28)

def pagoda(id,stories,floors=6.,b=13.,shade=FELT):
    o=Part(id,0,480,0)
    pad(o,b+4,b+4,0)
    o.box(0,0,.50,b+3.4,b+3.4,1.1,JASPER)
    for i in range(stories):
        z=i*floors+1;d=b*(1-.41*i/stories)
        o.at((0,0,z))
        if i:o.box(0,0,-.8,d,d,1.7,MARS)
        facade(o,d,d,floors-.87, FRENCH if i%3==1 else MARS,CHESTNUT,1,stories>2)
        eaves(o,floors-1,d,d,1.98 if i+1<stories else 4.62,shade,2.49,1.24,True)
        if i:
            for j in range(4):
                o.q=rz(j*pi/2)
                for k in (0,.79):o.box(0,-d*.5-.46,k,d+1.38,.32,.26,TEAK)
                for k in range(6):o.box((d+1.01)*(k/5-.5),-d*.5-.46,.49,.24,.25,1.22,CINNAMON)
            o.q=I
    o.at((0,0,stories*floors+4.4));o.lathe((0,0,0),[(-.53,.82),(1,1.2),(1.53,.57),(6,.1)],BRASS)
    for k in range(4):o.lathe((0,0,1.85+k*.65),[(0,1.19-.16*k),(.19,.76-.11*k)],BRONZE)
def waterway():
    """Pier, A-frame arch ring and secondary brick barrel share a 26 m datum."""
    o=Part('SleevedAqueduct',0,430,0)
    # unit centred on its high crown; one pillar on the left
    o.box(-13,0,8,5.45,8.1,31.32,JASPER)
    o.box(-13,0,3.5,6.11,9.45,17.8,RIVERSTONE)
    o.box(-13,0,11.26,6.68,10.12,1.11,ARECA,.085)
    o.box(-13,0,13.12,6.,9.2,.54,JASPER)
    o.box(-13,0,14.11,6.89,10.45,1.48,RIVERSTONE,.16)
    o.box(-13,0,16.54,6.29,9.96,1.18,ARECA,.06)
    o.box(-13,0,21.42,3.16,8.92,9.62,ARECA)
    o.box(-13,0,25.92,4.1,9.36,1.21,JASPER,.14)
    o.box(-13,0,27.84,3.2,7.3,3.62,RIVERSTONE)
    for i in range(19):
        def curve(t,r,y):
            a=pi*(t/19)
            return V((-r*cos(a),y,15.+r*sin(a)))
        for s in (1,-1):
            f=curve(i,10.44,4.13*s);g=curve(i+1,10.44,4.13*s)
            f2=curve(i,11.89,4.13*s);g2=curve(i+1,11.89,4.13*s)
            o.quad(f,g,g2,f2, [JASPER,DUST,ARECA,JASPER][i%4])
            o.quad(f2,g2,(g2.x,g2.y,27.28),(f2.x,f2.y,27.28),RIVERSTONE)
            o.beam(f2,g2,.43,.39,DUST)
        o.quad(curve(i,10.44,4.13),curve(i+1,10.44,4.13),curve(i+1,10.44,-4.13),curve(i,10.44,-4.13),ARECA,.49)
    o.box(0,0,27.69,26.,9.28,.91,ARECA)
    o.box(0,0,28.33,26.,9.71,.35,DUST)
    o.box(0,0,29.04,26.,9.01,1.15,JASPER)
    for y in (-4.29,4.29):
        for i in range(9):o.box(i*26/9-13,y,30.09,.43,.49,1.12,JASPER)
        o.box(0,y,30.43,26.,.37,.37,JASPER)
    for j in range(-3,4):put('SleevedAqueduct',(80+j*26.,258.,0.))
for i,(w,d,n,c,colr) in enumerate([(11,8,2,FRENCH,FELT),(8,9,2,DUST,INK),(13,10,3,DUST,BLUE),(12,9,2,'3c78360',FELT),(14,11,3,FRENCH,BLUE),(13,8,2,FRENCH,IVY),(9,8,2,'3dec094',FELT),(10,11,3,'38e7166',INK)]):
    roofhouse('Quarter'+str(i),w,d,n,c,colr)
pagoda('HallOfRain',7,6.95,15.14)
pagoda('BellNeedle',4,5.93,10.55,'4455650')
pagoda('PineSchool',2,6.95,18.5,'4634941')
waterway()
build('terrain.py')
build('street.py')
build('river.py')
build('threshold.py')
build('canopy.py')
build('crossing.py')
build('pavilion.py')
for part in parts.values():
    if hasattr(part,'v'):part.finish()
# shared survey transfer from the Bellwork rig, resolved against original project
_,tail=base.read_text().split('    stats=[];table=bytearray();desc=[]')
OUT=outdir;HERE=source
tail=tail.replace('bellwork.','teabank.').replace('assets/v7/market','assets/cinema/market').replace('v7_market_layout','cinema_teabank_layout')
# For overlay construction as well as rebuilding in the final project: atlas links
# must be anchored at the same project root as the exported Blender source.
tail=tail.replace('    import bmesh', '''    for im in bpy.data.images:
        if im.source=='FILE' and im.filepath:
            im.filepath='//../../../v7/market/'+Path(im.filepath).name
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'teabank.blend'),compress=True)
    import bmesh''')
exec('if True:\n    stats=[];table=bytearray();desc=[]'+tail,globals())
