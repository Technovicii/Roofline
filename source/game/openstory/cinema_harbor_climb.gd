extends RefCounted
## 北堤悬吊检修架. Independent static member; no retired district shape is touched.
const SCENE:="res://assets/cinema/harbor/NorthRack.glb"
const PHOTO:="res://assets/cinema/surfaces/"
const COATS:="res://assets/v7/harbor/HarbourCoats_"
const LEDGES:=[Vector3(-62.415,3.10,-109.54),Vector3(-58.04,5.33,-109.54),Vector3(-53.15,7.57,-109.54)]
const WIDTH:=[2.77,3.0,2.74]
const THICKNESS:=.44
const DEPTH:=2.44
static func install(w:Node3D)->void:
 if w.has_node("HarborFreightWall"):return
 var asset:=load(SCENE) as PackedScene
 if asset==null:return
 var sculpture:=asset.instantiate() as Node3D
 if sculpture==null:return
 var support:=StaticBody3D.new()
 support.name="HarborFreightWall"
 support.collision_layer=1
 support.collision_mask=0
 w.add_child(support)
 support.add_child(sculpture)
 for part in sculpture.find_children("*","MeshInstance3D",true,false):
  var mat:BaseMaterial3D
  if part.name==&"Rack_Trim":
   var coating:=ORMMaterial3D.new()
   coating.albedo_texture=load(COATS+"Base.png")
   coating.orm_texture=load(COATS+"ORM.png")
   coating.normal_texture=load(COATS+"Normal.png")
   coating.normal_enabled=true
   coating.normal_scale=.73
   mat=coating
  elif part.name==&"Rack_Lamps":
   mat=StandardMaterial3D.new()
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.albedo_color=Color(1.57,1.33,1.126)
  else:
   var brick:bool=part.name==&"Rack_Brick"
   var prefix:=PHOTO+("brick_" if brick else "oxide_")
   var paint:=StandardMaterial3D.new()
   paint.metallic=0. if brick else .37
   paint.albedo_texture=load(prefix+"diff.jpg")
   paint.normal_texture=load(prefix+"nor_gl.jpg")
   paint.roughness_texture=load(prefix+"rough.jpg")
   paint.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
   paint.normal_enabled=true
   paint.normal_scale=.81 if brick else .694
   mat=paint
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=false
  part.material_override=mat
  if part.name==&"Rack_Lamps" or part.name==&"Rack_Brick":
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in LEDGES.size():
  var shape:=CollisionShape3D.new()
  var box:=BoxShape3D.new()
  box.size=Vector3(WIDTH[i],THICKNESS,DEPTH)
  shape.shape=box
  shape.position=LEDGES[i]-Vector3.UP*(THICKNESS*.5)
  shape.name="Girder%d"%(i+1)
  shape.set_meta(&"v64_footstep",3)
  support.add_child(shape)
