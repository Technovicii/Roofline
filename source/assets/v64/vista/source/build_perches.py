"""ROOFLINE - two local, near-ground species. Geometry by hand.
Y up, local -Z forward, both claws on Y=0. UV encodes material keys
and the full-open pose, not textures. Blender 4.3, no add-ons required.
"""
import sys
sys.dont_write_bytecode=True
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_vistas import *

class Folded(Mesh):
    def __init__(self):
        super().__init__()
        self.second=[]
    def face(self,k,*p,ink=.8,to=None):
        super().face(k,*p)
        deployed=to if to else p
        for j,(begin,end) in enumerate(zip(p,deployed)):
            dx,dy,dz=V(end)-V(begin)
            assert abs(dx)<1. and abs(dy)<.41 and abs(dz)<1.
            self.uv[-len(p)+j]=((k+.5)/10,.5-dy*1.16)
            self.second.append((.5+dx*.48,.5-dz*.48))
    def put(self,name,mat):
        thing=super().put(name,mat)
        uv=thing.data.uv_layers.new(name="Spread")
        for corner,key in zip(uv.data,self.second): corner.uv=key
        return thing

def make(gull):
    mat=start()
    m=Folded()
    scale=1. if gull else .49
    def pt(x,y,z):return V((x,y,z))*scale
    # Barrel, pale neck, tapered tail. Static contour; head is a separate
    # volume to keep the beak-to-forehead profile intact from the side.
    def loft(stations,steps,key):
        prev=None
        for n,(z,y,w,h) in enumerate(stations):
            row=[pt(w*cos(q*TAU/steps),y+h*sin(q*TAU/steps),z) for q in range(steps)]
            if prev is not None:
                for j in range(steps):m.face(key(n,j),prev[j],prev[j-1],row[j-1],row[j])
            else:m.face(key(n,0),*row[::-1])
            prev=row
        m.face(key(n,0),*row)
    loft([(-.194,.24,.021,.03),(-.119,.186,.083,.094),(-.022,.174,.103,.101),
          (.101,.177,.083,.066),(.257,.196,.029,.033)],8,
          lambda n,j:4 if j in (0,5,6,7) or (gull and n==1) else 1)
    loft([(-.238,.298,.023,.032),(-.209,.298,.055,.061),(-.147,.292,.064,.069),
          (-.102,.25,.057,.067),(-.081,.214,.034,.036)],8,
          lambda n,j:(4 if gull else 8) if j in (0,5,6,7) or (gull and n<4) else 1)
    loft([(-.331 if gull else -.279,.282,.003,.005),(-.295 if gull else -.254,.291,.012,.014),
          (-.206,.291,.027,.023)],5,lambda n,j:6)
    for side in (-1,1):
        def q(x,y,z):return pt(x*side,y,z)
        c=q(.059,.304,-.191)
        e=[c+pt(0,.013*cos(j*TAU/7),.011*sin(j*TAU/7)) for j in range(7)]
        m.face(0,*e)
        m.face(9,q(.061,.309,-.193),q(.061,.303,-.198),q(.061,.312,-.198))
        # Legs have separate ankle and toe forks. Shader tucks them after lift.
        ankle=q(.041,.008,.018);knee=q(.049,.052,.046)
        m.strut(7,q(.055,.112,-.019),knee,.015*scale)
        m.strut(7,knee,ankle,.011*scale)
        for i in (-1,0,1):
            m.strut(7,ankle,q(.045+i*.025,.006,-.047+abs(i)*.018),.009*scale)
        # Tail, split streamers for the swallows.
        last=.336 if gull else .52
        m.face(5,q(.04,.19,.146),q(.082,.181,last),q(.012,.20,.286),q(.0,.2,.147))
        # Each row: folded leading and trailing edges, then open equivalents.
        # The root is kept in the body so the seam never detaches.
        rows=[(.036,.25,-.12, .067,.184,.054, .036,.25,-.12, .067,.184,.054),
              (.096,.247,-.047, .106,.155,.078, .236,.304,-.091, .207,.278,.112),
              (.098,.22,.071, .084,.157,.168, .432,.319,-.156, .389,.276,.132),
              (.078,.201,.155, .068,.162,.216, .553,.298,-.13, .424,.267,.139)]
        if not gull:rows[-1]=(*rows[-1][:6],.458,.307,-.224,.389,.266,.087)
        for i,rowspec in enumerate(rows):
            a,b,u,v=[q(*rowspec[j:j+3]) for j in (0,3,6,9)]
            if i:m.face(3 if i==1 else 2,aa,a,b,bb,to=(uu,u,v,vv))
            aa,bb,uu,vv=a,b,u,v
        for i in range(6):
            t=i/6.;t1=(i+1)/6.
            pa=a.lerp(b,t);pb=a.lerp(b,t1)
            ea=u.lerp(v,t);eb=u.lerp(v,t1)
            tip=q(.065-.019*t,.189-.031*t,.32-.055*t)
            finish=q(.803-.285*t,.23+.018*t,.007+.303*t) if gull else q(.645-.22*t,.271,.081+.064*t)
            inset=tip+q(-.009,-.003,-.031)
            tail=finish+q(-.041,-.002,.018)
            m.face(0 if i<2 else 2,pa,tip,inset,pb,to=(ea,finish,tail,eb))
    m.put("Shorebird",mat)
    export("quay_gull" if gull else "bank_swallow")

for g in (False,True):make(g)
