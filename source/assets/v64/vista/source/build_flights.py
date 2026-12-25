"""A broom-tailed swallow and a silvery herring gull for ROOFLINE.
The shader moves feather tips from the shoulder outwards; nothing is rigged.
blender -b --factory-startup --python build_flights.py -- [output path]
"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_vistas import *
def bird(gull):
    mat=start();m=Mesh()
    length=.54 if gull else .38
    span=.88 if gull else .53
    # Shape in local Y-up, beak toward -Z. Bright belly, ink cape, ochre brow.
    def xyz(x,y,z):return V((x*span,y*length,z*length))
    sections=[(-.72,.008,.008,.13),(-.53,.086,.082,.122),(-.36,.136,.152,.079),
              (-.06,.175,.191,.012),(.31,.129,.119,-.023),(.63,.037,.045,-.015)]
    prev=[]
    for j,(z,rx,ry,cy) in enumerate(sections):
        row=[xyz(cos(i*pi/3)*rx,cy+sin(i*pi/3)*ry,z) for i in range(6)]
        if j>0:
            for i,x in enumerate(row):
                material=6 if j==1 else (4 if i>=4 or i==0 else 1)
                m.face(material,prev[i-1],prev[i],x,row[i-1])
        prev=row
    for side in (-1,1):
        def pt(x,y,z):return xyz(x*side,y,z)
        root=pt(.065,.098,.01);elbow=pt(.411,.197,-.196)
        wrist=pt(.72,.115,-.04 if gull else -.32)
        back=pt(.48,.167,.33)
        m.face(1,root,elbow,wrist,back);m.face(2,back,pt(.055,.04,.36),root)
        m.face(3,back,pt(.27,.122,.5),pt(.055,.06,.35))
        # Thumb and narrow split primaries. The inner edge overlaps a little.
        primaries=7 if gull else 5
        for i in range(primaries):
            t=i/(primaries-1)
            vx=.99-.34*t;vz=.14+.56*t if gull else .52+.06*t
            vy=.028-.077*t
            a=wrist.lerp(back,t);b=wrist.lerp(back,min(1.,t+.23))
            tip=pt(vx,vy,vz);rear=pt(vx-.052,vy-.03,vz+.1)
            if i==primaries-1:b=pt(.37,.133,.43)
            m.face(2 if i>1 else 0,a,tip,rear,b)
        tail=pt(.227 if gull else .262,.034,.906 if gull else 1.49)
        m.face(5,pt(.09,.046,.42),tail,pt(.008,-.013,.83),pt(0,0,.511))
    name="foam_gull" if gull else "needle_tail"
    m.put("Wings",mat);export(name)
for gull in (False,True): bird(gull)
