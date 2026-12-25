extends RefCounted
## Structural visuals for a surveyed and continuously walkable stretch of Old Port.
const HULL:="res://assets/cinema/harbor/FerryWorksD.glb"
const WASH=preload("res://game/openstory/cinema_ferry_weather.gdshader")
const PHOTO="res://assets/cinema/surfaces/"
const OLDWOOD="res://assets/v64/harbor/quay_weathered_planks_"
const LIMESTONE="res://assets/materials/concrete_floor_02_"
const SUBTRACTIONS:=[{"name":"SixCrossings","cut":928,"all":false,"boxes":[[-3.891,-3.487,-36.072,3.891,0.055,-23.927]]},{"name":"Old_Port_Rose","cut":188,"all":false,"boxes":[[-5.789,-0.012,7.286,5.789,0.061,17.219]]},{"name":"ClockPromenade","cut":1236,"all":false,"boxes":[[-13.281,-0.016,-8.785,-7.107,3.306,-2.026],[-7.335,-0.022,-8.839,-6.457,3.305,-2.014],[-13.667,-0.02,1.4689999999999999,-13.185,3.284,1.951],[-13.667,-0.02,-9.951,-13.185,3.284,-9.469000000000001],[-4.8149999999999995,-0.02,1.4689999999999999,-4.333,3.284,1.951],[-4.8149999999999995,-0.02,-9.951,-4.333,3.284,-9.469000000000001]]},{"name":"WaitingGallery","cut":2339,"all":false,"boxes":[[5.7,-0.012,-2.68,14.172,3.655,6.705],[6.14,2.401,6.47,13.862,2.921,8.203]]},{"name":"NewsRibbon","cut":545,"all":true,"boxes":[[-1.58,-0.02,-3.001,3.365,3.929,0.893]]},{"name":"Waterworks","cut":1958,"all":false,"boxes":[[-2.664,-0.011,-54.003,10.719,5.733,-41.925]]},{"name":"SignalTracks","cut":1654,"all":false,"boxes":[[-5.789,-0.012,7.286,5.789,0.061,17.219]]},{"name":"N7_IslandShops","cut":1458,"all":false,"boxes":[[5.7,-0.012,-2.68,14.172,3.655,6.705],[6.14,2.401,6.47,13.862,2.921,8.203],[-13.281,-0.016,-8.785,-7.107,3.306,-2.026],[-7.335,-0.022,-8.839,-6.457,3.305,-2.014]]},{"name":"N7_Sills_12_14","cut":69,"all":false,"boxes":[[-2.664,-0.011,-54.003,10.719,5.733,-41.925]]},{"name":"N7_CastPosts_11_11","cut":720,"all":true,"boxes":[[-1.58,-0.02,-3.001,3.365,3.929,0.893],[-13.667,-0.02,1.4689999999999999,-13.185,3.284,1.951],[-4.8149999999999995,-0.02,1.4689999999999999,-4.333,3.284,1.951]]},{"name":"N7_CastPosts_11_12","cut":560,"all":false,"boxes":[[-1.58,-0.02,-3.001,3.365,3.929,0.893],[-13.667,-0.02,-9.951,-13.185,3.284,-9.469000000000001],[-4.8149999999999995,-0.02,-9.951,-4.333,3.284,-9.469000000000001]]},{"name":"N7_CastPosts_12_12","cut":240,"all":false,"boxes":[[-1.58,-0.02,-3.001,3.365,3.929,0.893]]},{"name":"N7_CastPosts_12_11","cut":240,"all":true,"boxes":[[-1.58,-0.02,-3.001,3.365,3.929,0.893]]},{"name":"M7_Houses_12_13","cut":336,"all":false,"boxes":[[-2.664,-0.011,-54.003,10.719,5.733,-41.925]]},{"name":"M7_Arcade","cut":1380,"all":false,"boxes":[[5.7,-0.012,-2.68,14.172,3.655,6.705],[6.14,2.401,6.47,13.862,2.921,8.203],[-1.58,-0.02,-3.001,3.365,3.929,0.893],[-13.667,-0.02,1.4689999999999999,-13.185,3.284,1.951],[-13.667,-0.02,-9.951,-13.185,3.284,-9.469000000000001],[-4.8149999999999995,-0.02,1.4689999999999999,-4.333,3.284,1.951],[-4.8149999999999995,-0.02,-9.951,-4.333,3.284,-9.469000000000001]]},{"name":"D7_Drains_11_12","cut":28,"all":false,"boxes":[[-13.281,-0.016,-8.785,-7.107,3.306,-2.026],[-7.335,-0.022,-8.839,-6.457,3.305,-2.014]]},{"name":"D7_Drains_12_11","cut":44,"all":true,"boxes":[[5.7,-0.012,-2.68,14.172,3.655,6.705]]},{"name":"D7_Drains_12_13","cut":52,"all":false,"boxes":[[-2.664,-0.011,-54.003,10.719,5.733,-41.925]]},{"name":"D7_Forecourt_12_12","cut":72,"all":false,"boxes":[[-5.789,-0.012,7.286,5.789,0.061,17.219]]},{"name":"H7_IslandShops","cut":814,"all":false,"boxes":[[5.7,-0.012,-2.68,14.172,3.655,6.705],[6.14,2.401,6.47,13.862,2.921,8.203],[-13.281,-0.016,-8.785,-7.107,3.306,-2.026],[-7.335,-0.022,-8.839,-6.457,3.305,-2.014]]},{"name":"W8_Ribbon","cut":6616,"all":true,"boxes":[]},{"name":"W8_Gallery","cut":7638,"all":true,"boxes":[]},{"name":"W8_Tea","cut":5136,"all":true,"boxes":[]},{"name":"W8_Counter","cut":2424,"all":true,"boxes":[]},{"name":"W8_Spillway","cut":1660,"all":false,"boxes":[[-5.789,-0.012,7.286,5.789,0.061,17.219]]},{"name":"E8_Gallery","cut":232,"all":true,"boxes":[]}]

static func contains(boxes:Array,a:Vector3,b:Vector3,c:Vector3)->bool:
 for q in boxes:
  if q.has_point(a) and q.has_point(b) and q.has_point(c):return true
 return false

static func isolate(mesh:MeshInstance3D,w:Node3D,plan:Dictionary)->Dictionary:
 var replacement:=ArrayMesh.new()
 var bounds:Array[AABB]=[]
 for raw:Array in plan.boxes:
  var a:=Vector3(raw[0],raw[1],raw[2])
  var b:=Vector3(raw[3],raw[4],raw[5])
  bounds.append(AABB(a,b-a))
 var removed:=0
 var overrides:Array=[]
 var slot_map:Dictionary={}
 for i in mesh.mesh.get_surface_count():
  var data:=mesh.mesh.surface_get_arrays(i)
  var at:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
  if idx.size()%3!=0 or idx.is_empty():return {}
  if bool(plan.all):
   removed+=int(idx.size()/3)
   continue
  var output:=PackedInt32Array()
  output.resize(idx.size())
  var write:=0
  var local:=w.global_transform.affine_inverse()*mesh.global_transform
  for t in range(0,idx.size(),3):
   if contains(bounds,local*at[idx[t]],local*at[idx[t+1]],local*at[idx[t+2]]):
    removed+=1
    continue
   output[write]=idx[t]
   output[write+1]=idx[t+1]
   output[write+2]=idx[t+2]
   write+=3
  if write>0:
   output.resize(write)
   data[Mesh.ARRAY_INDEX]=output
   replacement.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
   replacement.surface_set_material(replacement.get_surface_count()-1,mesh.mesh.surface_get_material(i))
   slot_map[i]=replacement.get_surface_count()-1
   overrides.append(mesh.get_surface_override_material(i))
 if removed!=int(plan.cut):return {"actual":removed}
 return {"part":mesh,"mesh":replacement,"overrides":overrides,"slots":slot_map,"discarded":removed}

static func tint_mat(part:String)->ShaderMaterial:
 var book={
  "Brick":[0,PHOTO+"brick_",.0,.833,.621],
  "Stone":[1,LIMESTONE,.0,.721,.528],
  "Wood":[2,OLDWOOD,.0,.694,.512],
  "Iron":[3,PHOTO+"oxide_",.396,.578,.493],
  "Roof":[4,PHOTO+"oxide_",.467,.633,.423],
  "Glass":[5,PHOTO+"oxide_",.225,.337,.474],
  "Sign":[6,PHOTO+"oxide_",.0,.67,.46]
 }
 if not book.has(part):return null
 var p:Array=book[part]
 var mat:=ShaderMaterial.new()
 mat.shader=WASH
 mat.set_shader_parameter("kind",p[0])
 mat.set_shader_parameter("scan",load(p[1]+"diff.jpg"))
 mat.set_shader_parameter("pores",load(p[1]+"nor_gl.jpg"))
 var rough:String=p[1]+"rough.jpg"
 if not ResourceLoader.exists(rough):rough=LIMESTONE+"rough.jpg"
 mat.set_shader_parameter("rough_map",load(rough))
 mat.set_shader_parameter("metalness",p[2])
 mat.set_shader_parameter("dry_rough",p[3])
 mat.set_shader_parameter("scale_n",p[4])
 return mat

static func install(w:Node3D)->void:
 var geo:=w.get_node_or_null("DistrictArt")
 if not geo or geo.has_node("FerryWorks"):return
 var asset:=load(HULL) as PackedScene
 if asset==null:return
 var fresh:=asset.instantiate() as Node3D
 if fresh==null:return
 var parts:Array=[]
 var count:=0
 for plan:Dictionary in SUBTRACTIONS:
  var original:=geo.find_child(str(plan.name),true,false) as MeshInstance3D
  var cut:=isolate(original,w,plan) if original and original.mesh else {}
  if cut.is_empty() or not cut.has("mesh"):
   fresh.free()
   push_error("Keeps older ferry: "+str(plan.name)+" / expected "+str(plan.cut)+" / read "+str(cut.get("actual",-1)))
   return
  parts.append(cut)
  count+=int(cut.discarded)
 fresh.name="FerryWorks"
 fresh.set_meta(&"removed_trim_triangles",count)
 fresh.set_meta(&"art_only",true)
 geo.add_child(fresh)
 for m in fresh.find_children("*","MeshInstance3D",true,false):
  var nm:=str(m.name).trim_prefix("Ferry_")
  m.material_override=tint_mat(nm)
  if nm in ["Sign","Glass"]:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for cut in parts:
  var original:MeshInstance3D=cut.part
  original.mesh=cut.mesh
  for i in cut.overrides.size():original.set_surface_override_material(i,cut.overrides[i])
 # The V7 quality hook retains these reference tuples. Remap its face
 # slots as well, so switching quality never addresses a removed old surface.
 var coat_holder:=geo.get_node_or_null("V7PortWorks")
 if coat_holder and "_slabs" in coat_holder:
  var slots_by_piece:Dictionary={}
  for cut in parts:slots_by_piece[cut.part]=cut.slots
  var live:Array=[]
  for slot:Array in coat_holder.get("_slabs"):
   var original:MeshInstance3D=slot[0]
   if not slots_by_piece.has(original):live.append(slot);continue
   var retained:Dictionary=slots_by_piece[original]
   if retained.has(slot[1]):live.append([original,retained[slot[1]],slot[2]])
  coat_holder.set("_slabs",live)
