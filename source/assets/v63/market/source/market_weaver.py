"""织衣 · 窗中的秋天 — relief display, Bell Market / Roofline 6.4.

Run with Blender 4.3 in background. Authoring-specific pieces remain separate
in market_weaver.blend. Only the selected joined copy is exported to the
adjacent market_weaver.glb. No linked textures, lamps, fonts or collisions.
This is a shallow bas-relief inside the north shop window, not a doorway.
The centre mullion, transom and glass of the underlying building stay intact.
Coordinates: relative to shop (42, -15, 0), +X east, +Y streetward, +Z up.
"""
from math import pi,tau,sin,cos,radians,floor
from pathlib import Path
from mathutils import Vector as V
import bpy

DIR=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.name='染坊街 · 织衣手作橱窗'
scene.unit_settings.system='METRIC'
anchor=(42.,-15.,0.)
material=bpy.data.materials.new('Indigo, maple and thread')
material.use_nodes=True
material.use_backface_culling=True
nodes=material.node_tree.nodes
bsdf=nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.716
bsdf.inputs['Metallic'].default_value=.048
ink=nodes.new('ShaderNodeVertexColor')
ink.layer_name='COLOR'
ink.location=(-485,190)
material.node_tree.links.new(ink.outputs['Color'],bsdf.inputs['Base Color'])

umber='653e2d'; shade='372423'; oiled='9b5a35'; maple='db9957'; copper='b16a35'
ochre='e9ad57'; barley='f4cb82'; pale='ffecc2'; ecru='e1be8a'
indigo='28588a'; navy='203c5d'; haze='72aeb3'; turquoise='318887'
claret='aa493f'; clay='cf6043'; poppy='e7764b'; coral='f19665'; spruce='375349'

verts=[]; faces=[]; colors=[]; pieces=[]
# Clamp only the pale silk and gilded edge dyes in the actual vertex paint.
# A shoulder here keeps their colour in direct sun. The original indigo,
# fan, glass and frame shadow are untouched. No scene-level grading.
coated={maple,ochre,barley,pale,ecru}
subdue_metal=True
def tint(hex_color,f=1.):
    def encode(i):
        c=int(hex_color[i:i+2],16)/255.
        value=min(1.,(c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4)*f)
        if subdue_metal and hex_color in coated and value>.24:
            slope=(.543,.319,.314)[i//2]
            peak=value-.24
            return .24+peak*slope/(peak+slope)
        return value
    return (encode(0),encode(2),encode(4),1.)
def polygon(pts,c,light=1.):
    if len(pts)==4:
        # Keep the pattern stable across GLB import triangulation.
        seq=[[0,1,2],[2,3,0]]
    else:seq=[range(len(pts))]
    at=len(verts)
    verts.extend(tuple(p) for p in pts)
    for row in seq:
        a,b,d=[V(pts[i]) for i in row]
        if (b-a).cross(d-a).length<1e-7:continue
        faces.append([at+i for i in row])
        for i in row:colors.append(tint(c,light[i] if isinstance(light,(tuple,list)) else light))
def patch(xa,xb,za,zb,d,c,f=1.):
    polygon([(xa,d,za),(xa,d,zb),(xb,d,zb),(xb,d,za)],c,f)
def timber(xa,xb,za,zb,low,high,c,scale=1.):
    # All six faces, with a cooler lower lip. No full-screen light.
    a,b=xa,xb
    p=[(a,low,za),(b,low,za),(b,high,za),(a,high,za),
       (a,low,zb),(b,low,zb),(b,high,zb),(a,high,zb)]
    for ids,light in [((0,3,2,1),.45),((4,5,6,7),1.08),((0,1,5,4),.69),((3,7,6,2),.97),((0,4,7,3),.78),((1,2,6,5),.86)]:
        polygon([p[i] for i in ids],c,scale*light)
def ribbon(x0,z0,x1,z1,width,d,c,light=1.):
    x=x1-x0;z=z1-z0;r=width*.5/max(1e-5,(x*x+z*z)**.5)
    polygon([(x0+z*r,d,z0-x*r),(x0-z*r,d,z0+x*r),(x1-z*r,d,z1+x*r),(x1+z*r,d,z1-x*r)],c,light)
def button(x,z,d,r,c,n=10,f=1.):
    for i in range(n):
        a=i*tau/n;b=(i+1)*tau/n
        polygon([(x,d,z),(x+cos(b)*r,d,z+sin(b)*r),(x+cos(a)*r,d,z+sin(a)*r)],c,f)
def rail(xa,xb,z,r,d,c):
    for j in range(8):
        a,b=(j*pi/8)-pi*.5,((j+1)*pi/8)-pi*.5
        polygon([(xa,d+r*cos(a),z+r*sin(a)),(xa,d+r*cos(b),z+r*sin(b)),(xb,d+r*cos(b),z+r*sin(b)),(xb,d+r*cos(a),z+r*sin(a))],c,.67+.3*cos(a-.6))
def commit(title):
    mesh=bpy.data.meshes.new(title)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(material)
    mesh.validate(verbose=False)
    attr=mesh.color_attributes.new(name='COLOR',type='BYTE_COLOR',domain='CORNER')
    mesh.color_attributes.active_color=attr
    assert len(attr.data)==len(colors)
    for elem,c in zip(attr.data,colors):elem.color=c
    mesh.update()
    obj=bpy.data.objects.new(title,mesh)
    obj.location=anchor
    scene.collection.objects.link(obj)
    pieces.append(obj)
    verts.clear();faces.clear();colors.clear()

# The upper grille admits daylight. The backing is the game's existing glass.
for lo,hi in [(-1.34,-.062),(.062,1.261)]:
    x0=lo+.026;x1=hi-.026
    patch(lo,hi,.506,2.115,.052,shade,(.58,.88,.91,.64))
    patch(x0,x1,.575,2.086,.054,navy,(.6,.95,.87,.55))
    for x in [lo,hi-.03]:
        timber(x,x+.03,.55,2.068,.056,.105,maple)
        timber(x,x+.03,2.265,2.611,.056,.093,copper)
    timber(lo,hi,.479,.55,.053,.113,umber)
    timber(lo+.014,hi-.014,.539,.553,.105,.115,ochre)
    timber(lo,hi,2.068,2.116,.056,.107,oiled)
    timber(lo,hi,2.234,2.265,.056,.098,umber)
    timber(lo,hi,2.611,2.66,.056,.092,copper)
    for i in range(4):
        west=x0+(x1-x0)*i*.25
        east=x0+(x1-x0)*(i+1)*.25
        mid=(west+east)*.5
        ribbon(west,2.438,mid,2.612,.019,.079,maple)
        ribbon(mid,2.612,east,2.438,.019,.079,maple)
        ribbon(west,2.438,mid,2.263,.019,.079,maple)
        ribbon(mid,2.263,east,2.438,.019,.079,maple)
        button(mid,2.438,.081,.045,copper,8)
        button(mid,2.438,.085,.026,barley,8)
    for z in [2.306,2.57]:
        rail(x0,x1,z,.008,.078,ochre)
commit('01 · Maple transom and cabinet')

# Indigo tapestry: stitches follow the valleys and crests of the actual drape.
mid=-.70
def drape(x,z):
    return .076+.008*sin(21.*(x+.048*z))+.0027*cos(42*x+2*z)
def depth(x,z):
    # Anchor embroidery to the actual triangles of the hanging cotton.
    # Using the analytic curve here would sometimes put a seam on its back.
    xa,xb=-1.191,-.209
    za,zb=.857,1.961
    u=(x-xa)*36/(xb-xa)
    span=max(0,min(35,floor(u)))
    v=(z-za)/(zb-za)
    u-=span
    x0=xa+(xb-xa)*span/36
    x1=xa+(xb-xa)*(span+1)/36
    if v>=u:
        return (1-v)*drape(x0,za)+(v-u)*drape(x0,zb)+u*drape(x1,zb)
    return (1-u)*drape(x0,za)+(u-v)*drape(x1,za)+v*drape(x1,zb)
def cloth(xa,xb,za,zb,c,off=0.):
    samples=[xa]+[x for x in [-1.191+.982*j/36 for j in range(1,36)] if xa<x<xb]+[xb]
    for x0,x1 in zip(samples,samples[1:]):
        pts=[(x0,za),(x0,zb),(x1,zb),(x1,za)]
        polygon([(x,depth(x,z)+off,z) for x,z in pts],c,[.84+.15*cos(21.*(x+.048*z)-.8) for x,z in pts])
rail(-1.287,-.119,2.014,.016,.088,ochre)
for j in range(5):
    xx=mid+(j-2)*.218
    timber(xx-.023,xx+.023,1.919,2.032,.085,.109,barley)
cloth(-1.191,-.209,.857,1.961,indigo)
for xa,xb,za,zb,c in [(-1.171,-1.131,.863,1.96,haze),(-.269,-.229,.863,1.96,haze),
                         (-1.187,-.213,.874,.937,claret),(-1.187,-.213,.951,.967,ochre),
                         (-1.187,-.213,1.905,1.939,ochre)]:cloth(xa,xb,za,zb,c,.004 if xb-xa<.10 else .009)
for j in range(18):
    x=mid+(j-8.5)*.053
    ribbon(x,.865,x+.007,.805+.012*cos(j*1.43),.021,.092,barley if j%3 else coral)
# Hand-pieced six-lobed camellia, with inset petals and a woven seed.
def stitch(points,color,offset):
    for i in range(len(points)-1):
        l0,r0=points[i];l1,r1=points[i+1]
        rows=[l0,r0,r1,l1]
        gleam=[.841+.138*cos(21.*(x+.048*z)-.8) for x,z in rows] if color in coated else 1.
        polygon([(x,depth(x,z)+offset,z) for x,z in rows],color,gleam)
def leaf(a,base,span,r,c,offset):
    points=[]
    for i in range(8):
        t=i/7
        rr=base+span*t
        cut=r*(sin(t*pi)**.69)*(.86+.23*t)
        def loc(d):
            return mid+rr*cos(a)-d*sin(a),1.445+rr*sin(a)+d*cos(a)
        points.append((loc(-cut),loc(cut)))
    stitch(points,c,offset)
for i in range(6):
    a=i*tau/6
    leaf(a,.057,.321,.098,pale,.0095)
    leaf(a,.092,.183,.043,ochre,.017)
    leaf(a+pi/6,.207,.127,.038,haze,.0153)
button(mid,1.445,.106,.087,clay,16)
button(mid,1.445,.111,.045,barley,12)
for i in range(2):
    for x in [-1.095,-.306]:
        button(x,1.06+i*.757,.099,.033,coral,8)
commit('02 · Woven camellia and copper rail')

# A fan of wooden battens with graduated amber gores, two contrasting bands,
# alternating pleats and hand-carved ribs. Wedges do not intrude on trim.
subdue_metal=False
hx,hz=.66,1.449
radius=.523
def point(a,r,high):
    return hx+r*sin(a),.073+.009*high+.007*r,hz+r*cos(a)
for i in range(18):
    a=radians(-78+i*156/18.);b=radians(-78+(i+1)*156/18.)
    even=i%2==0
    for r0,r1,c in [(.114,.225,claret),(.225,.341,clay),(.341,.421,coral),(.421,.483,barley),(.483,.512,clay),(.512,radius,ochre)]:
        polygon([point(a,r0,even),point(a,r1,even),point(b,r1,not even),point(b,r0,not even)],c,.97 if even else .72)
    if even:
        ribbon(hx,hz,hx+.488*sin(a),hz+.488*cos(a),.009,.093,maple)
button(hx,hz,.095,.064,copper,12)
button(hx,hz,.099,.031,pale,10)
for s in [-1,1]:
    ribbon(hx+s*.018,hz-.043,hx+s*.023,1.35,.011,.091,barley)
    for k in range(3):ribbon(hx+s*(.024+.009*k),1.364,hx+s*(.031+k*.017),1.319,.014,.093,clay)
commit('03 · Autumn folding fan')
subdue_metal=True

# Scaled display samples: six reels secured on pins and two stacks of folded
# brocade. The timber lip is still recessed behind the structural mullion.
for a,b,h in [(.079,1.247,1.268),(.079,1.247,.872),(-1.311,-.095,.778)]:
    timber(a,b,h-.053,h,.061,.112,umber)
    timber(a+.023,b-.023,h-.018,h,.106,.114,maple)
for j,col in enumerate([turquoise,ochre,clay,haze,claret,pale]):
    x=.186+j*.19
    top=1.206-.049*(j%3)
    rail(x-.019,x+.019,top+.019,.01,.071,copper)
    for h in [.895,top]:
        timber(x-.078,x+.078,h-.02,h+.01,.063,.103,maple)
    for i in range(6):
        u=x-.062+.124*i/6;v=x-.062+.124*(i+1)/6
        ya=.078+.025*sin(pi*i/6);yb=.078+.025*sin(pi*(i+1)/6)
        polygon([(u,ya,.906),(u,ya,top-.021),(v,yb,top-.021),(v,yb,.906)],col,.52+.48*sin(pi*(i+.5)/6))
    patch(x-.059,x+.059,.96,.982,.106,ecru)
    ribbon(x-.054,top-.033,x+.055,top-.065,.008,.105,pale)
for left,right,arr in [(-1.284,-.753,[claret,pale]),(-.709,-.153,[turquoise,ochre]),
                       (.122,.63,[indigo,haze,clay]),(.691,1.209,[claret,barley,spruce])]:
    for i,c in enumerate(arr):
        x=left+.016*sin(i*2+right)
        z=.558+i*.099
        timber(x,right-.07*(i%2),z,z+.088,.065,.104,c)
        patch(x+.08,x+.118,z+.002,z+.085,.108,ecru)
        patch(x+.136,x+.148,z+.002,z+.085,.108,ecru)
        patch(x+.235,right-.093,z+.017,z+.025,.108,umber)
commit('04 · Reels and folded swatches')

for obj in pieces:
    obj.select_set(True)
bpy.context.view_layer.objects.active=pieces[0]
scene['North pane']= 'Only the recessed display. Backing glass and frame are in market.glb.'
scene['Front plane limit']= 'Keep the ornament at Y 0.115 m or less, inside the 0.1175 m mullion.'
bpy.ops.wm.save_as_mainfile(filepath=str(DIR/'market_weaver.blend'),compress=True)
# One storefront; one draw. Merge the copy after the editable groups are saved.
bpy.ops.object.join()
batch=bpy.context.active_object
batch.name='WeaversWindow'
assert len(batch.data.materials)==1
print("WINDOW",len(batch.data.polygons),"faces",len(batch.data.vertices),"vertices")
bpy.ops.export_scene.gltf(filepath=str(DIR.parent/'market_weaver.glb'),export_format='GLB',
    use_selection=True,export_normals=True,export_materials='EXPORT',
    export_vertex_color='ACTIVE',export_yup=True,export_animations=False)
