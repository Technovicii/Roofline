"""Bookbinders' freight basket. Single source of positions: market_ropeway.gd.
Build with Blender 4.3 --background --factory-startup --python-exit-code 13 -P ropeworks.py
after generating the main market. The basket stays local to its platform.
"""
from pathlib import Path
import sys
BASE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(BASE))
import market_model as M
from quay_art import *
survey=BASE.parents[3]/'game'/'openstory'/'market_ropeway.gd'
def values(key):
    raw=survey.read_text().split('const '+key+' := ')[1].splitlines()[0]
    points=re.findall(r'Vector3\(([^)]+)\)',raw)
    return [V((x,-n,z)) for x,z,n in [map(float,txt.split(',')) for txt in points]]
RIDGE=values('RIDGE');LAND=values('LAND')
section('01 / Steel tension cable and loading jetties')
def leaves():
    a=values('RAMP_A')[0];b=values('RAMP_B')[0]
    new('BinderyPier',b)
    pitch=atan2(b.z-a.z,b.x-a.x)
    q=ry(-pitch)
    box((a+b)*.5-q@Z*.09,((b-a).length,4.,.18),BAM,q)
    box((23.2,170,10.1),(1.6,4,.6),WALNUT)
    for i in range(9):
        flat(a.lerp(b,(i+.5)/9)+q@Z*.008,.032,3.97,COP,q)
    for s in [-1,1]:
        flat((a+b)*.5+Y*1.889*s+q@Z*.012,(b-a).length,.179,CIN,q)
        box((23.2,170+1.889*s,10.422),(1.6,.171,.049),COP)
    finish()
    for i in range(2):
        p=LAND[i];sgn=1 if i==0 else -1
        new('CableHub_%s'%i,p)
        for j in [-1,1]:
            x=p+Y*(2.24*j)
            box(x+Z*2.74,(.34,.349,5.48),TEA)
            for h,b in [(.221,.476),(.771,.133),(3.56,.13),(4.28,.127),(5.37,.298)]:
                box(x+Z*h,(.394,.419,b),BRASS)
            beam(x+Z*3.83,x-Y*j*1.447+Z*5.32,.166,WALNUT)
            pearl(x-Y*.29*j+Z*3.961)
            cyl(x+Z*5.756,.213,.443,COP)
            # striped brass boarding plate; this is not a take-off wing color.
            box(p+Y*j*1.678-X*.148*sgn+Z*.027,(1.547,.209,.038),BAM)
        box(p+Z*5.377,(.639,5.462,.287),WALNUT)
        box(p+Z*5.543,(.697,5.5,.106),COP)
        plaque(p+X*sgn*.47+Z*4.937,['北 岸 书 屋','金 钟 塔'][i],3.42,.583,TEA,WHITE,sgn*pi/2)
        plaque(p-X*sgn*.47+Z*4.937,['金 钟 塔','北 岸 书 屋'][i],3.42,.583,WALNUT,PAP,-sgn*pi/2)
        for t in range(10):
            u=p-Y*(1.341-t*.298)+Z*.018-X*.759*sgn
            flat(u,.341,.124,CAN,rz(.321))
        for n in [-1.,1.]:
            b=RIDGE[i]+Y*n*.471
            beam(p+Z*5.37+Y*n*.471,b+Z*5.188,.09,COP)
        finish()
        new('CableOpen_%s'%i,p)
        for j in [-1,1]:
            a=p+Y*2.24*j
            box(a+Z*3.271,(.391,.401,.152),'*')
            box(a+Z*1.122,(.387,.398,.065),'*')
        finish()
    new('TwinLines',RIDGE[0])
    for s in [-1,1]:
        for j in range(24):
            def track(t):
                return RIDGE[0].lerp(RIDGE[1],t)-Z*(.27*sin(pi*t))+Z*5.16+Y*(s*.471)
            pole(track(j/24.),track((j+1)/24.),.047,INK)
    finish()

def cabin():
    section('02 / Basket and rollers')
    a=V((0,0,0));new('DriftSkiff',a)
    box((0,0,-.116),(3.18,3.55,.232),BAM)
    for i in range(11):
        flat(V((-.5*3.18+(i+.5)*3.18/11,0,.004)),.021,3.53,WALNUT)
    for s in [-1,1]:
        box((s*1.512,0,-.042),(.132,3.522,.11),COP)
        box((0,s*1.67,-.022),(3.18,.167,.078),TEA)
        for j in [-1,1]:
            p=V((s*1.415,j*1.583,0.))
            # An open-sided wooden floor. Fine ropes instead of shoulder-high
            # railings make a jump or an early dive physically unobstructed.
            cyl(p,.106,.125,COP)
            pole(p,p+Z*.77,.034,INK)
            u=V((.74*s,.471*j,4.462))
            beam(p+Z*.77,u,.055,WALNUT)
            pole(u,u+Z*.845,.066,BRASS)
            cyl(p+Z*.719,.057,.249,CAN,8)
            cyl(p+Z*.792,.060,.055,AMBER,8)
        beam(V((s*.74,-.654,4.637)),V((s*.74,.654,4.637)),.182,TEA)
    box((0,0,4.749),(2.213,.816,.227),COP)
    inlay(a+Z*.011,1.201,.098,TEA);inlay(a+Z*.013,1.099,.054,BRASS)
    swallow(a+Z*.015,.971,RUS,pi/2)
    finish()
    for j in [-1,1]:
        pos=V((j*.74,0,5.39));new('CableRoller_%s'%(j+2),pos)
        for s in [-1,1]:
            a=pos+Y*.471*s
            cyl(a,.223,.159,INK,12,rx(pi/2))
            ring(a,.184,.039,.185,COP,12,rx(pi/2))
            for i in range(3):
                arm=ry(pi*i/3)@X*.152
                beam(a-arm,a+arm,.03,BRASS,.221)
        cyl(pos,.044,1.42,COP,9,rx(pi/2))
        finish()
leaves();cabin()
out=BASE.parent/'market_ropeway.glb'
bpy.ops.file.make_paths_relative()
bpy.ops.wm.save_as_mainfile(filepath=str(BASE/'market_ropeway.blend'),compress=True,relative_remap=True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_vertex_color='ACTIVE',export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
print('EXPORTED MARKET ROPEWAY',flush=True)
