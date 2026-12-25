extends RefCounted
## A geometry-only swap of exactly one original north-bank building.
const MODEL:="res://assets/cinema/harbor/NorthParade.glb"
const PBR:="res://assets/cinema/surfaces/"
const LIMESTONE:="res://assets/materials/concrete_floor_02_"
const SHADER=preload("res://game/openstory/cinema_north_fabric.gdshader")
const CUT:=AABB(Vector3(-64.55,-.03,-109.48),Vector3(13.17,9.225,11.43))

const OLD_PARTS:={
 "NorthQuay_Gallery":1392,
 "N7_Sills_09_16":536,
 "M7_Houses_10_15":602,
 "D7_Drains_10_15":44
}

static func trim_old(p:MeshInstance3D,expected:int)->ArrayMesh:
 var fin:=ArrayMesh.new()
 var count:=0
 for surf in p.mesh.get_surface_count():
  var a:=p.mesh.surface_get_arrays(surf)
  var positions:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  if p.mesh.get_surface_count()==0 or inds.size()%3!=0 or inds.is_empty():return null
  var kept:=PackedInt32Array()
  kept.resize(inds.size())
  var write:=0
  var t:=p.global_transform
  for tri in range(0,inds.size(),3):
   var k:=inds[tri];var j:=inds[tri+1];var i:=inds[tri+2]
   if CUT.has_point(t*positions[k]) and CUT.has_point(t*positions[j]) and CUT.has_point(t*positions[i]):
    count+=1
    continue
   kept[write]=k
   kept[write+1]=j
   kept[write+2]=i
   write+=3
  if write==0:continue
  kept.resize(write)
  a[Mesh.ARRAY_INDEX]=kept
  fin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  fin.surface_set_material(surf,p.mesh.surface_get_material(surf))
 if count!=expected:return null
 fin.set_meta("shed_triangles",count)
 return fin

static func install(w:Node3D)->void:
 var g:=w.get_node_or_null("DistrictArt")
 if g==null or g.has_node("NorthTidalOffice"):return

 var kit:=load(MODEL) as PackedScene
 if kit==null:return
 var shell:=kit.instantiate() as Node3D
 if shell==null:return
 var replaced:Array=[]
 var removed:=0
 for name in OLD_PARTS:
  var old:=g.find_child(name,true,false) as MeshInstance3D
  var changed:=trim_old(old,OLD_PARTS[name]) if old and old.mesh else null
  if changed==null:
   shell.free()
   push_error("North Quay keeps its original mesh: unexpected geometry for "+name)
   return
  replaced.append([old,changed])
  removed+=OLD_PARTS[name]
 var coat:Dictionary={}
 var paint:={
  "Brick":[0,PBR+"brick_",0.,.876,.63],
  "Stone":[1,LIMESTONE,0.,.782,.52],
  "Frame":[2,PBR+"oxide_",.41,.534,.52],
  "Roof":[3,PBR+"oxide_",.48,.642,.487],
  "Glass":[4,PBR+"oxide_",.12,.284,.43],
  "Interior":[5,PBR+"oxide_",.12,.72,.43]
 }
 for m in shell.find_children("*","MeshInstance3D",true,false):
  var part:=str(m.name).trim_prefix("North_")
  if not paint.has(part):continue
  var d:Array=paint[part]
  if not coat.has(part):
   var mat:=ShaderMaterial.new()
   mat.shader=SHADER
   mat.set_shader_parameter("fabric",d[0])
   mat.set_shader_parameter("albedo_map",load(d[1]+"diff.jpg"))
   mat.set_shader_parameter("normal_map_tex",load(d[1]+"nor_gl.jpg"))
   var rough:String=d[1]+"rough.jpg"
   if not ResourceLoader.exists(rough):rough=PBR+"oxide_rough.jpg"
   mat.set_shader_parameter("rough_map",load(rough))
   mat.set_shader_parameter("metalness",d[2])
   mat.set_shader_parameter("paint_roughness",d[3])
   mat.set_shader_parameter("coat_depth",d[4])
   coat[part]=mat
  m.material_override=coat[part]
  if part in ["Glass","Interior"]:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shell.name="NorthTidalOffice"
 shell.set_meta(&"hidden_prior_triangles",removed)
 g.add_child(shell)
 for pair in replaced:
  var old:MeshInstance3D=pair[0]
  var changed:ArrayMesh=pair[1]
  var material:Array=[]
  for s in old.mesh.get_surface_count():material.append(old.get_surface_override_material(s))
  old.mesh=changed
  for s in mini(material.size(),changed.get_surface_count()):old.set_surface_override_material(s,material[s])
