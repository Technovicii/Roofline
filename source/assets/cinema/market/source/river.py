"""Creek lights. Same profile as the scene's lantern pass, grouped by elevation.
Two stone abutments + roofed navigation lodges at either end of the viaduct.
No new live lights or callbacks; the same cloth of bulbs responds to the final call.
"""
o=Part('BargeHearth',0,445,0)
o.box(0,0,13.,11.75,11.48,34.72,RIVERSTONE)
for x in (-4.8,4.8):
    o.box(x,-5.91,12.,1.36,1.23,33.,ARECA)
for z in (7.,16.,23.,29.):
    o.box(0,0,z,12.,12.16,.97,DUST)
for j in (-1,0,1):
    o.panel(j*2.96,-5.819,19.5,1.79,4.13,INK)
    for i in range(4):o.panel(j*2.96,-5.94,17.669+i*1.09,1.96,.14,FIR)
o.at((0,0,30.))
facade(o,10.,8.,4.17,MARS,CHESTNUT,1,True)
eaves(o,4.05,10.,8.,2.53,'443565c',1.75,.91,True)
for j in (-1,1):
    put('BargeHearth',(80.+j*91.,258.,.0))
# Model a stone lamp foot and baffle, plus a mouth bound to the existing reply.
o=Part('GabionLantern',0,450,0)
o.lathe((0,0,0),[(-.35,.31),(.19,.41),(.28,.21),(.78,.21),(.85,.455)],'3877e6f',8)
o.lathe((0,0,0),[(1.55,.57),(1.72,.32),(1.88,.094)],BLACKWOOD,8)
lit=Part('RidgeRiverLantern',0,450,0)
lit.lathe((0,0,0),[(.71,.28),(.84,.388),(1.45,.388),(1.61,.28)],GLOBE,8)
# Godot UV.v = 1-Blender.v. The fold shader uses x=[1.40..1.49] for reply energy.
lit.uv=[(1.421+u*.061,.01+.079*v) for u,v in lit.uv]
for k in range(-11,12):
    if abs(k)%4==2:continue
    point=(80+6.5*k,253.71,30.54)
    put('GabionLantern',point)
    put('RidgeRiverLantern',point)
# A coherent quay at each bank. No road or pad crosses back into the playable island.
o=Part('TeaEscarpmentWharf',0,270,0)
o.box(0,0,-2.85,18.35,8.46,8.5,RIVERSTONE)
for z,c in [(1.32,JASPER),(1.51,CREPE),(.70,ARECA),(-2.72,BLACKWOOD)]:
    o.box(0,-4.15,z,18.49,.63,.22,c)
for i in range(-3,4):
    x=i*2.73
    o.box(x,-4.23,-.83,.65,.56,5.93,ARECA)
    o.box(x,-4.23,1.92,.71,.65,.34,JASPER)
o.box(0,-3.99,1.78,18.38,.39,.23,BLACKWOOD)
for j in [-1,1]:
    o.box(j*8.05,-4.59,-1.2,.76,.71,5.98,BLACKWOOD)
    o.box(j*8.05,-4.57,.59,.81,.76,.48,BRONZE)
for j in range(-1,2):
    o.panel(j*5.46,-4.532,-.74,2.61,1.79,INK)
for p0,turn,count in [((-84,215,0),0.,4),((166,215,0),0.,4),((216,7,0),-pi*.5,5),((-216,124,0),pi*.5,4),((-216,-147,0),pi*.5,3),((54,-215,0),pi,4)]:
    for i in range(count):
        p=V(p0)+rz(turn)@X*((i-(count-1)*.5)*18.35)
        put('TeaEscarpmentWharf',p,rz(turn))
        if i%3!=2:
            put('Quarter'+str([2,5,7,0,4][(i+count+int(turn))%5]),p+Z*1.6+rz(turn)@Y*.97,rz(turn),(.976,.853,.94))
