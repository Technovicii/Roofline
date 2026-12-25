extends "res://tests/cinema_ferry_forms.gd"
## Sample original route's normal walking clearance. This is not an altered
## camera mode or a claim that all extreme jumps have been tested.
var models:=[]
var cleared:=0
var faults:={}
func nearby(a:Vector3,b:Vector3)->bool:
 for data in models:
  var range_box:AABB=data[0]
  if range_box.intersects_segment(a,b)==null and not range_box.has_point(a):continue
  var tr:Transform3D=data[1]
  var triangles:TriangleMesh=data[2]
  if not triangles.intersect_segment(tr*a,tr*b).is_empty():return true
 return false

func observe():
 if not is_instance_valid(p) or not is_instance_valid(p.camera):return
 cleared+=1
 var pos:Vector3=p.global_position
 for k in range(7):
  var ang:float=TAU*float(k)/7.
  var around:Vector3=Vector3(cos(ang),0.,sin(ang))*.295 if k!=6 else Vector3.ZERO
  if nearby(pos+around+Vector3.UP*.26,pos+around+Vector3.UP*1.997):
   if not faults.has("body"):print("FERRY BODY HIT ",pos," ray ",around)
   faults["body"]=faults.get("body",0)+1
 var tr:Transform3D=p.camera.global_transform
 for sample in [Vector3(.09,.049,-.12),Vector3(-.09,.049,-.12),Vector3(.09,-.049,-.12),Vector3(-.09,-.049,-.12)]:
  if nearby(tr.origin,tr*sample):
   if not faults.has("camera"):print("FERRY CAMERA HIT ",pos)
   faults["camera"]=faults.get("camera",0)+1

func start_harbour()->bool:
 if not await super.start_harbour():return false
 var art:=story.stage.find_child("FerryWorks",true,false) as Node3D
 if not check(art!=null,"visible replacement loaded"):return false
 var packed:=art.scene_file_path
 print("FERRY VARIANT ",packed)
 if not check(packed.ends_with("FerryWorksD.glb"),"actual D geometry"):return false
 for m in art.find_children("*","MeshInstance3D",true,false):
  var tr:Transform3D=m.global_transform
  models.append([(tr*m.get_aabb()).grow(.12),tr.affine_inverse(),m.mesh.generate_triangle_mesh()])
 var old=story.stage.get_node("DistrictCollision")
 var ledges=[Vector3(10.,3.61,2.85),Vector3(-11.89,3.27,-3.81),Vector3(.889,3.619,-1.18)]
 for lev in ledges:
  # Compare the re-modeled walking skin to the surveyed box top;
  # thin paint and plate seams are measured to 14mm.
  check(nearby(lev+Vector3.UP*.014,lev-Vector3.UP*.014),"walk skin at original roof "+str(lev))
 check(old!=null and old.get_child_count()==1769,"retained physical fixture count")
 physics_frame.connect(observe)
 return true
func report(id:String)->void:
 if physics_frame.is_connected(observe):physics_frame.disconnect(observe)
 print("FERRY CLEARANCE ",cleared," poses ",cleared*11," rays ",faults)
 check(cleared>900 and faults.is_empty(),"no sampled normal-path visual intrusion")
 await super.report(id)
