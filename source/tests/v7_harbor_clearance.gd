extends "res://tests/v64_harbor_walk.gd"
## Replay the original V6.4 keyboard walk. In addition to collision checks,
## probe the actual imported V7 triangles against a small body core and the
## near camera swath. No node or ray query from this test ships into gameplay.
## --headless --fixed-fps 60 --script res://tests/v7_harbor_clearance.gd [-- eyes]
const CELL:=13.
var _cells:Dictionary={}
var _track:=""
var _after:=0
var _visits:=0
var _samples:=0
var _legs:=0
var _hits:Dictionary={}
var _eyes:=false

func _initialize()->void:
 _eyes="eyes" in OS.get_cmdline_user_args()
 physics_frame.connect(_observe)
 run.call_deferred()

func _build_grid()->void:
 var holder:=s.find_child("V7PortWorks",true,false)
 check(holder!=null,"Blender harbour art live")
 if holder==null:return
 check(holder.find_children("*","CollisionObject3D",true,false).is_empty(),"Visual-only harbour root")
 check(holder.find_children("*","CollisionShape3D",true,false).is_empty(),"No added shape nodes")
 var tris:=0
 # These verified old visual batches are deliberately empty after replacement.
 # Do not ignore empty or missing meshes outside this explicit list.
 var candidates:=holder.find_children("*","MeshInstance3D",true,false)
 var retirement:Dictionary={}
 var district_art:=s.get_node_or_null("DistrictArt")
 var office:=district_art.get_node_or_null("NorthTidalOffice") if district_art else null
 if office and int(office.get_meta("hidden_prior_triangles",0))==2574:
  retirement["N7_Sills_09_16"]=true
  candidates.append_array(office.find_children("*","MeshInstance3D",true,false))
 var port:=district_art.get_node_or_null("FerryWorks") if district_art else null
 if port and bool(port.get_meta("art_only",false)) and int(port.get_meta("removed_trim_triangles",0))==38335:
  for retired in ["NewsRibbon","N7_CastPosts_11_11","N7_CastPosts_12_11","D7_Drains_12_11","W8_Ribbon","W8_Gallery","W8_Tea","W8_Counter","E8_Gallery"]:retirement[retired]=true
  candidates.append_array(port.find_children("*","MeshInstance3D",true,false))
 for part in candidates:
  var node:=part as MeshInstance3D
  var t:=node.global_transform
  var bound:AABB=(t*node.get_aabb()).grow(.32)
  if str(node.name).begins_with("V7_"):
   check(not bound.intersects(AABB(Vector3(-206.,-10.,-188.),Vector3(412.,180.,376.))),"Outside district: "+str(node.name))
   continue
  var tri:=node.mesh.generate_triangle_mesh() if node.mesh else null
  if tri==null:
   check(node.mesh!=null and node.mesh.get_surface_count()==0 and retirement.has(str(node.name)),"Verified retired visual or missing triangles: "+str(node.name))
   continue
  tris+=tri.get_faces().size()/3
  var data:=[str(node.name),t.affine_inverse(),tri,bound]
  for x in range(floori(bound.position.x/CELL),floori(bound.end.x/CELL)+1):
   for z in range(floori(bound.position.z/CELL),floori(bound.end.z/CELL)+1):
    var id:=Vector2i(x,z)
    if not _cells.has(id):_cells[id]=[]
    _cells[id].append(data)
 print("PORT PROBE ",tris," contact-area triangles in ",_cells.size()," cells")

func _probe(a:Vector3,b:Vector3,part:String)->void:
 var id:=Vector2i(floori(a.x/CELL),floori(a.z/CELL))
 _samples+=1
 for row in _cells.get(id,[]):
  var bound:AABB=row[3]
  if not bound.has_point(a) and not bound.has_point(b) and bound.intersects_segment(a,b)==null:continue
  var inv:Transform3D=row[1]
  var tri:TriangleMesh=row[2]
  var contact:=tri.intersect_segment(inv*a,inv*b)
  if contact.is_empty():continue
  var who:=_track+" "+part+" "+str(row[0])
  if not _hits.has(who):
   _hits[who]=0
   print("PORT CONTACT ",who," @ ",p.position," eye ",p.camera.global_position," ",p.state)
  _hits[who]+=1

func _observe()->void:
 if _track.is_empty() or not is_instance_valid(p):return
 _after+=1
 if _after<12:return
 _visits+=1
 var cam:Camera3D=p.camera
 var t:=cam.global_transform
 var pos:=p.global_position
 _probe(pos+Vector3.UP*.232,pos+Vector3.UP*(p.capsule.height-.23),"body")
 for sample in 8:
  var phi:=float(sample)*PI*.25
  var radial:=Vector3(cos(phi),0.,sin(phi))*.21
  _probe(pos+radial+Vector3.UP*.28,pos+radial+Vector3.UP*(p.capsule.height-.28),"edge")
 _probe(t.origin,t*Vector3(0.,0.,-.124),"eye")
 for i in [-1.,0.,1.]:
  _probe(t.origin,t*Vector3(.089*i,.047,-.124),"eye")
  _probe(t.origin,t*Vector3(.089*i,-.047,-.124),"eye")

func reach(label:String,start:Vector3,target:Vector3,jumps:Array=[],grab:=true,fold:=999.,slide:=[-3.,-1.],sprint:=true):
 if _cells.is_empty():_build_grid()
 _track=label
 _after=0
 _legs+=1
 if p.first_person!=_eyes:p.set_first_person(_eyes)
 await super.reach(label,start,target,jumps,grab,fold,slide,sprint)
 _track=""
 if label=="P_upgraded":
  print("PORT END eye=",_eyes," legs=",_legs," frames=",_visits," probes=",_samples," incursions=",_hits)
  check(_visits>0 and _hits.is_empty(),"V7 art outside camera and runner core")
