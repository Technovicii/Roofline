"""Street signals / service faces. Blender 4.3.2, Cycles CPU.
blender -t 2 -b --factory-startup --python faceplates.py -- <post-dir>
By default, render and preserve all three instruments. Optionally append
Receiver, Fresnel or Switch for a single test plate in a new output folder.
Place next to instruments.py and Yanhui-post.blend. Actual parts from the
playable world are laid out as a legible, accessible service illustration.
No text, switch values, success or gameplay state are baked into these plates.
"""
import pathlib,sys,bpy,bmesh,math
from mathutils import Vector as V
here=pathlib.Path(__file__).resolve().parent
sys.path.insert(0,str(here))
import instruments as i
args=sys.argv[sys.argv.index('--')+1:]
out=pathlib.Path(args[0]).resolve()
(out/'art').mkdir(parents=True,exist_ok=True)
requested=[k for k in args[1:] if k!='--keep'] or ['Receiver','Fresnel','Switch']
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=18
scene.cycles.use_denoising=False
scene.cycles.max_bounces=3
scene.cycles.transparent_max_bounces=3
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=.07
scene.render.film_transparent=True
scene.render.resolution_x=854
scene.render.resolution_y=640
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.image_settings.compression=68
scene.render.use_file_extension=True
scene.world=bpy.data.worlds.new("Window")
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get("Background")
bg.inputs[0].default_value=(.71,.83,1.,1.)
bg.inputs[1].default_value=.42
S=.00060
P=lambda x,y,z=0:V(((x-377)*S,-z*S,(212-y)*S))
def make(name,item,at,power=0.,col=None,width=.6):
    ob=bpy.data.objects.new(name,item)
    scene.collection.objects.link(ob)
    ob.location=V(at)
    ob.rotation_euler=(-V(at)).to_track_quat('-Z','Y').to_euler()
    if col:
        item.energy=power
        item.color=col
        item.shape='DISK'
        item.size=width
    return ob
make("Main",bpy.data.lights.new("Dawn",'AREA'),(-.45,-.27,.47),7.8,(1.,.87,.64),.47)
make("River",bpy.data.lights.new("Water",'AREA'),(.51,-.36,.19),4.35,(.6,.82,1.),.47)
make("Sunrise",bpy.data.lights.new("Sunrise",'AREA'),(-.28,.14,.43),8.7,(1.,.84,.63),.46)
lens=bpy.data.cameras.new("Instrument orthographic")
lens.type="ORTHO";lens.ortho_scale=S*854;lens.clip_start=.02
scene.camera=make("Lens",lens,(0,-1.,0))
F=i.X(math.pi/2.)
def disk(x,y,z,r,thick,m,n=32):
    i.cyl(P(x,y,z),r*S,thick*S,m,rot=F,n=n)
def ring(x,y,z,r,thick,m):
    i.hoop(P(x,y,z),r*S,thick*S,m,rot=F,n=max(32,int(1.4*r)),sub=8)
def block(x,y,z,w,h,t,m,tilt=0.,bevel=.004):
    i.box(P(x,y,z),V((w,t,h))*S,m,i.Y(tilt),b=bevel)
def finish_trim(name):
    mesh=bpy.data.meshes.new(name)
    i.bm.to_mesh(mesh)
    i.bm.free()
    mesh.update()
    mesh.materials.append(i.MAT)
    mesh.color_attributes.active_color=mesh.color_attributes["Enamel"]
    ob=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(ob)
    return ob

class Parts:
    def __init__(self,which):
        with bpy.data.libraries.load(str(here/'Yanhui-post.blend'),link=False) as (_,src):
            src.objects=[which]
        ob=src.objects[0]
        ob.location=(0,0,0)
        scene.collection.objects.link(ob)
        self.ob=ob
        self.b=bmesh.new();self.b.from_mesh(ob.data);self.b.verts.ensure_lookup_table()
        # Ordered solid islands keep each original face colour and bevel.
        self.components=[]
        self.used=set()
        free=set(self.b.verts)
        while free:
            v=free.pop()
            group={v};stack=[v]
            while stack:
                for edge in stack.pop().link_edges:
                    for w in edge.verts:
                        if w in free:free.remove(w);stack.append(w);group.add(w)
            self.components.append(group)
        self.components.sort(key=lambda vs:min(v.index for v in vs))
    def fit(self,j,x,y,z,w,h,t):
        vs=self.components[j]
        self.used.update(vs)
        lo=V([min(v.co[k] for v in vs) for k in range(3)])
        hi=V([max(v.co[k] for v in vs) for k in range(3)])
        center=(lo+hi)*.5
        gain=V([S*a/b for a,b in zip((w,t,h),hi-lo)])
        for v in vs:
            delta=v.co-center
            v.co=P(x,y,z)+V([a*b for a,b in zip(delta,gain)])
    def finish(self):
        bmesh.ops.delete(self.b,geom=[v for v in self.b.verts if v not in self.used],context="VERTS")
        self.b.normal_update()
        self.b.to_mesh(self.ob.data);self.b.free()
        return self.ob

def receiver():
    parts=Parts("Receiver")
    assert len(parts.components)==69
    parts.fit(19,377,244,0,804,533,96)       # blue-grey enamel casing
    parts.fit(20,377,244,52,756,483,16)      # charcoal face
    parts.fit(21,377,238,72,648,95,15)       # glass bezel
    for n,x in enumerate((214,471)):
        parts.fit(33+2*n,x,433,72,58,58,16)
        parts.fit(34+2*n,x,433,83,42,42,11)
    for n in range(4):parts.fit(37+n,343,451-12*n,65,146,3.,6.)
    for n,x in enumerate((52,702)):parts.fit(62+n,x,-20,0,44,21,83)
    parts.fit(64,85,-50,-25,73,75,11)
    parts.fit(65,50,-86,-25,23,23,24)
    for n,x in enumerate((248,506)):parts.fit(66+n,x,-42,0,27,54,28)
    parts.fit(68,377,-69,0,282,26,28)
    casing=parts.finish()
    i.begin("Crafted trim")
    # Inset service windows, speaker grille and an unlit central lamp.
    block(377,226,63,673,232,5,"102432")
    block(377,238,83,642,89,10,"294554")
    block(377,238,87,636,84,5,"102532")
    for x in (214,471):
        disk(x,433,62,34,4,"14242b")
        ring(x,433,66,31,1.4,"7e9293")
        ring(x,433,86,21,1.3,"edbc6f")
    for row in range(4):
        y=448-12*row
        block(343,y,64,149,6.,7,"0b161e")
        for n in range(17):
            x=275+8.5*n
            disk(x,y,68,1.75,2,"020c13",10)
    for x in (16,738):
        for y in (24,240,464):
            disk(x,y,61,7.,3.,"0b171f")
            disk(x,y,64,5.,2.,"73878c",12)
            block(x,y,66,7,1.7,1.4,"1c303a",tilt=math.sin(x*y))
    for x in (248,506):
        block(x,-25,0,41,11,37,"coal")
        block(x,-30,0,36,5,33,"gold")
    block(377,-68,-.5,156,33,37,"ink")
    for d in range(11): block(307+14*d,-68,18,5,30,3,"293c40")
    disk(95,-33,-25,8.,6.,"gold")
    return [casing,finish_trim("Receiver | ribs and vents")]

def anchors():
    for x in (16,738):
        for y in (24,240,464):
            disk(x,y,61,7.,3.,"0b171f")
            disk(x,y,64,5.,2.,"73878c",12)
            block(x,y,66,7,1.7,1.4,"1c303a",tilt=math.sin(x*y))
def fresnel():
    parts=Parts("Fresnel")
    assert len(parts.components)==45
    # The harbor switchboard is bolted behind the beacon's actual Fresnel
    # assembly, facing the operator; the reflected rings remain under glass.
    parts.fit(2,377,244,0,804,533,96)
    parts.fit(18,377,244,46,765,493,10)
    parts.fit(17,377,244,56,756,483,10)
    for row in range(5):parts.fit(19+row,184,-29-10*row,8,175,10.6,88)
    for j,x in enumerate((68,300)):
        parts.fit(24+j*2,x,226,78,14,101,14)
        parts.fit(25+j*2,x,226,85,26,47,18)
    for j in range(5):
        parts.fit(28+j,184,226,84-j*3,216,216,5)
    parts.fit(33,184,226,90,216,216,15)
    parts.fit(34,184,226,92,184,184,7)
    for j in range(3):
        size=62*(j+1)+5
        parts.fit(35+j,184,226,95.5+j*.5,size,size,3)
    parts.fit(38,184,226,98,26,26,5)
    casing=parts.finish()
    i.begin("Port trim")
    anchors()
    block(377,226,64,673,232,5,"0c2532")
    ring(184,226,82,114,2.7,"11232d")
    ring(184,226,92,107.8,1.8,"804c26")
    for v in range(16):
        a=math.pi*v/8
        disk(184+102*math.sin(a),226-102*math.cos(a),99,2.4,3,"6f4937",10)
    # Twin inlet ducts and the seven small brass pips of Ferry 07.
    for side in (-1,1):
        x=342+side*115
        for n in range(4):
            block(x,421+8*n,63,50,3,4,"0c1820")
            block(x,423+8*n,65,52,1.3,4,"4f5e5d")
    for n in range(7):
        x=342+(n-3)*21
        disk(x,434,63,7,4,"131e26")
        disk(x,434,66,4.5,3,"cf884b",12)
    return [casing,finish_trim("Fresnel | compass roses and ferrule")]

def switchboard():
    parts=Parts("Switch")
    assert len(parts.components)==63
    parts.fit(19,377,244,0,804,533,96)
    parts.fit(20,377,244,52,756,483,16)
    for n,x in enumerate((52,702)):parts.fit(58+n,x,-20,0,44,21,83)
    for col in range(3):
        j=21+6*col
        x=152+205*col
        parts.fit(j,x,196,71,158,72,9)
        for row in range(3):
            parts.fit(j+1+row,x+65,177+19*row,78,14,3,9)
        parts.fit(j+4,x-9,196,82,117,56,20)
        parts.fit(j+5,x+57,138,75,15,15,9)
        parts.fit(60+col,x+10,-51,-3,47,57,45)
    casing=parts.finish()
    i.begin("Switch trim")
    anchors()
    block(358,197,62,611,173,4,"102432")
    for col in range(3):
        x=152+205*col
        for row in range(3):
            block(x+10,-35-row*14,-1,58,6,56,"cfdfdd")
        disk(x+57,138,72,11,3,"0a1824",16)
        block(x-9,196,92,67,39,6,"18313b")
        for sign in (-1,1):
            for rib in range(3):
                block(x-9+sign*(40+rib*6),196,92,3,36,3,"644733")
        disk(x-9,241,65,2,3,"b4cfd4",16)
        disk(342+(col-1)*25,432,65,8,5,"0a1925",16)
    for sign in (-1,1):
        for row in range(3):
            block(342+sign*91,420+12*row,65,68,4,8,"657f7f")
            block(342+sign*91,423+12*row,65,68,2,8,"10242e")
    return [casing,finish_trim("Switch | insulated sliders")]

modes={"Receiver":receiver,"Fresnel":fresnel,"Switch":switchboard}
sets={}
for index,name in enumerate(requested):
    for ob in scene.objects:
        if ob.type=="MESH":ob.hide_render=True
    props=modes[name]()
    sets[name]=props
    if name=='Receiver' and '--keep' in sys.argv:continue
    scene.render.filepath=str(out/'art'/(name+'Face.png'))
    bpy.ops.render.render(write_still=True)
    print("ILLUSTRATION",name)
for k,(name,parts) in enumerate(sets.items()):
    for el in parts:
        el.hide_render=False
        el.location.x=k*.63
bpy.ops.wm.save_as_mainfile(filepath=str(out/'source'/'Yanhui-faces.blend'),compress=True)

