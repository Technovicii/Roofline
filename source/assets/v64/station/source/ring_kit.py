"""Real metre-scaled Blender survey. Geometry in east, north, up; the
matching Godot transform of each COL_ empty is its physical solid."""
from pathlib import Path
import sys,os,random,math,bpy
from math import tau,pi,cos,sin,ceil,sqrt,atan2
from mathutils import Vector as V, Matrix
import mill as B
from mill import section,new,finish,box,cyl,beam,pole,flex,lathe,ring,rx,ry,rz,mesh,letters,plaque,span,ortho
INK='202e40'; BLUE='m263f56'; GLASS='g385769'; MIST='g708892'; NICKEL='m8a989c'
DRAB='m556e83'; VARNISH='835746'; CANVAS='e2d8be'; CHALK='f4eed6'
PINE='m245560'; PEACOCK='m367883'; SKY='67c9d5'; MINT='9cd6cd'; FADE='9eabb3'
BAY='c949c9e'; OLD='cb9b9af'; MILK='cd1c4b3'; CREAM='cdbd5c5'; TAUPE='aabb1b5'
PATH='ad7cfc2'; SLATE='a747e8c'; STONE='ca4acb6'; LARCH='wffdaa5'
BELL='mcf864c'; COPPER='mb4684d'; TANGERINE='ef8155'; SIENNA='b8533c'; VERMILION='c54538'
CLAY='m9c4d3c'; BORDEAUX='71353b'; WARM='ffb652'; STRAW='e3b659'
SUN='!'; HALO='~'; SEA='*'; SIGNAL='+'; Q=Matrix.Identity(3)
S=(-1,1)
def take(tag,p,d,q=Q):
    assert min(d)>0,(tag,p,d)
    obj=B.col(tag,p,d)
    if q!=Q:obj.rotation_euler=q.to_euler()
    return obj
def block(tag,p,d,m,q=Q,b=0.):
    take(tag,p,d,q);box(p,d,m,q,b)
def floorbox(tag,x,y,w,d,b,h,m):
    block(tag,(x,y,(b+h)/2),(w,d,h-b),m)
def line(a,b,w,m):
    a=V(a);b=V(b)
    s=V((b.y-a.y,a.x-b.x,0)).normalized()*w*.5
    mesh([a+s,b+s,b-s,a-s],[(0,1,2,3)],m)
def frame(a,b):
    a=V(a);b=V(b);f=(b-a).normalized()
    side=V((f.y,-f.x,0.)).normalized()
    n=side.cross(f)
    return a,b,(a+b)*.5,f,side,n,Matrix((side,f,n)).transposed()
def ramp(a,b,w,mat=OLD,trim=PINE,steps=False,rim=True,tag='Stair',th=.36):
    a,b,p,f,s,n,q=frame(a,b);l=(b-a).length
    assert abs(f.z)<.718
    block(tag,p-n*th*.5,(w,l,th),mat,q)
    for u in S:
        box(p+s*u*(w*.5-.04)-n*th*.77,(.091,l,.117),trim,q)
        if rim:
            box(p+s*u*(.5*w-.118)+n*.012,(.236,l,.008),trim,q)
            box(p+s*u*(.5*w-.195)+n*.018,(.037,l,.008),NICKEL,q)
    if steps:
        count=ceil(abs(b.z-a.z)/.189)
        run=l*sqrt(1.-f.z**2)/count;dz=abs(b.z-a.z)/count
        rot=rz(atan2(-f.x,f.y))
        for j in range(count):
            v=a.lerp(b,(j+.5)/count)
            box(v,(w-.52,run+.004,dz+.005),mat,rot)
            if j%4==0:box(v+V((0,0,dz*.5+.006)),(w-.65,.037,.008),WARM if j in [0,count-1] else FADE,rot)
    else:
        for j in range(max(1,int(l/2.25))):
            box(a.lerp(b,(j+.5)/max(1,int(l/2.25)))+n*.006,(w-.53,.026,.007),DRAB,q)
def deck(x,y,z,w,d,mat=OLD,trim=PINE,th=.55,tag='Apron'):
    floorbox(tag,x,y,w,d,z-th,z,mat)
    for k in S:
        for u,v,tw,td in [(x+k*(w/2-.031),y,.082,d-.057),(x,y+k*(d/2-.031),w,.082)]:
            box((u,v,z-.184),(tw,td,.279),trim)
        box((x+k*(w/2-.226),y,z+.006),(.073,d-.4,.009),BELL)
        box((x,y+k*(d/2-.226),z+.006),(w-.4,.073,.009),BELL)
def footbridge(a,b,w,mat=OLD,trim=PINE,tag='Link',th=.58):
    a,b,p,f,s,n,q=frame(a,b);l=(b-a).length
    block(tag,p-n*th*.5,(w,l,th),mat,q)
    for u in S:
        box(p+s*u*(w*.5-.035)-n*.295,(.092,l,.393),trim,q)
        box(p+s*u*(w*.5-.255)+n*.013,(.077,l,.013),DRAB,q)
        box(p+s*u*(w*.5-.552)-n*(th+.1),(.344,l,.239),trim,q)
    for j in range(max(1,int(l/3.2))):
        v=a.lerp(b,(j+.5)/max(1,int(l/3.2)))
        box(v-n*(th+.06),(w-.4,.22,.12),trim,q)
        box(v+n*.007,(w-.67,.024,.01),DRAB,q)
def edge(a,b,c=MINT):
    a,b,p,f,s,n,q=frame(a,b);l=(b-a).length
    box(p-n*.044,(.127,l,.13),c,q)
    for i in range(max(1,int(l/1.8))):
        box(a.lerp(b,(i+.5)/max(1,int(l/1.8)))+n*.031,(.138,.235,.023),CHALK,q)
def landing(x,y,z,r,m=WARM):
    for i in range(4):
        a=i*pi/2
        def pt(t):return x+cos(a+t)*r,y+sin(a+t)*r,z+.043
        for j in range(5):line(pt(.063+.282*j),pt(.063+.282*(j+1)),.119,m)
def wing(x,y,z,yaw=0,r=1.):
    q=rz(yaw);p=V((x,y,z+.041))
    for s in S:
        for j in [0,1]:
            def pt(t):return p+q@V(((.079+1.79*t-.23*j*t)*r*s,(.73*t+.22*sin(pi*t)-.41*j)*r,0))
            for i in range(6):line(pt(i/6),pt((i+1)/6),(.142-.065*i/6)*r,TANGERINE)
        line(p+q@V((s*.54*r,-.65*r,0)),p+q@V((0.,-.41*r,0)),.078,HALO)
def bent_sign(x,y,z,w,h,txt,base=PINE,yaw=0,color=CHALK):plaque((x,y,z),txt,w,h,base,color,yaw)
def cast_post(x,y,h,base=0,r=.41,mat=BLUE):
    block('Column',(x,y,base+h*.5),(2*r,2*r,h),mat)
    o=min(.28,h*.125)
    for z in [base+o/2,base+h-o/2]:box((x,y,z),(r*2+.103,r*2+.103,o),DRAB,b=.026)
    box((x,y,base+o+.282),(r*2+.021,r*2+.021,.074),BELL)
    box((x,y,base+o+.365),(r*2+.015,r*2+.015,.035),STRAW)
def bench(x,y,z,yaw=0):
    q=rz(yaw);p=V((x,y,z))
    take('Bench',p+V((0,0,.232)),(2.436,.61,.464),q)
    for i in range(5):box(p+q@V((0,(i-2)*.125,.436)),(2.43,.111,.057),LARCH,q,.01)
    for s in S:
        box(p+q@V((s*.982,0,.222)),(.146,.58,.406),BLUE,q)
        box(p+q@V((s*.982,0,.066)),(.231,.61,.127),COPPER,q)
def flat(x,y,w,d,h,m=OLD,metal=PEACOCK,base=0,tag='Terrace',linework=True):
    floorbox(tag,x,y,w,d,base,h,m)
    for u in S:
        box((x+u*(w*.5-.206),y,(h+base)*.5),(.309,d+.08,h-base-.069),metal)
        box((x,y+u*(d*.5-.206),(h+base)*.5),(w+.04,.309,h-base-.069),metal)
        if linework:
            box((x+u*w*.5,y,h-.34),(.171,d,.4),metal)
            box((x,y+u*d*.5,h-.34),(w,.171,.4),metal)
            box((x+u*w*.5,y,h-.51),(.183,d,.07),BELL)
            box((x,y+u*d*.5,h-.51),(w,.183,.07),BELL)
    if linework:box((x,y,h-.012),(w+.05,d+.05,.057),OLD)
def transom(x,y,z,w,h,q=Q,mat=BLUE,glow=GLASS,aprons=False):
    p=V((x,y,z))
    box(p,(w,.201,h),glow,q)
    for s in S:
        box(p+q@V((s*(w/2-.056),-.02,0)),(.117,.244,h),mat,q)
        box(p+q@V((0,-.02,s*(h/2-.062))),(w,.251,.139),mat,q)
    for i in range(1,ceil(w/2.2)):
        box(p+q@V((w*(i/ceil(w/2.2)-.5),-.121,0)),(.098,.118,h-.2),mat,q)
    if aprons:box(p+q@V((0,-.27,-h*.5)),(w+.12,.36,.102),BELL,q)
    box(p+q@V((0,-.121,h*.18)),(w-.2,.118,.11),mat,q)
def clock(x,y,h,r):
    q=rx(pi/2)
    cyl((x,y,h),r*1.097,.421,BLUE,48,q);cyl((x,y-.227,h),r,.151,HALO,48,q)
    ring((x,y-.315,h),r*1.035,.064*r,.067,BELL,48,q)
    ring((x,y-.324,h),r*.954,.029*r,.051,PINE,48,q)
    for j in range(60):
        a=j*pi/30
        xx=x+.816*r*cos(a);zz=h+.816*r*sin(a)
        box((xx,y-.328,zz),(.134*r if j%5==0 else .053*r,.047,.047*r if j%5==0 else .024*r),BLUE,ry(-a))
    for t,a,w,m in [(.545,2.22,.066,PINE),(.736,3.845,.048,INK)]:
        v=V((t*r*cos(a),0,t*r*sin(a)));p=V((x,y-.361,h))
        beam(p-v*.161,p+v,w*r,m)
    cyl((x,y-.41,h),r*.068,.141,CLAY,18,q)
def thermostat(x,y,z,r):
    cyl((x,y,z+.011),r,.018,BLUE,28)
    for k in (1.,.839,.611):ring((x,y,z+.026),r*k,.058,.022,SEA,28)
    for j in range(12):
        def at(t,u):
            a=j*pi/6+t*.52+u*.296
            return V((x+r*(.177+.613*t)*cos(a),y+r*(.177+.613*t)*sin(a),z+.046))
        for k in range(4):mesh([at(k/4,0),at((k+1)/4,0),at((k+1)/4,1),at(k/4,1)],[(0,1,2,3)],MINT if j%2 else PEACOCK)
    cyl((x,y,z+.039),r*.18,.033,BELL,16)
def save(name):
    for scr in bpy.data.screens:
        for a in scr.areas:
            if a.type=='VIEW_3D':
                a.spaces.active.shading.color_type='VERTEX'
                a.spaces.active.region_3d.view_location=(0.,0.,10.)
                a.spaces.active.region_3d.view_distance=325.
    for img in bpy.data.images:
        if img.source=='FILE' and img.filepath and not img.packed_file:
            img.filepath=bpy.path.relpath(bpy.path.abspath(img.filepath),start=str(B.BASE))
    bpy.ops.wm.save_as_mainfile(filepath=str(B.BASE/(name+'.blend')),compress=True,relative_remap=False)
    bpy.ops.export_scene.gltf(filepath=str(B.DIST/(name+'.glb')),export_format='GLB',export_vertex_color='ACTIVE',
        export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
    print('STATION BUNDLE',name,'objects',B.objects,'triangles',B.triangles,'colliders',B.ncol,flush=True)
