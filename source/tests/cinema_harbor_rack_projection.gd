extends "res://tests/cinema_harbor_rack.gd"
## Physical projection checks. Sample plate, recessed drain and grip separately.
var faults:={}
var intersects:=[]
var poses:=0
func trace(a:Vector3,b:Vector3,part:String):
 for data in intersects:
  var bounds:AABB=data[0]
  if not bounds.has_point(a) and not bounds.has_point(b) and bounds.intersects_segment(a,b)==null:continue
  var inv:Transform3D=data[1]
  var tri:TriangleMesh=data[2]
  if not tri.intersect_segment(inv*a,inv*b).is_empty():
   var name_key:=part+" @ "+str(data[3])
   if name_key not in faults:print("INTRUSION ",p.position," ",p.state," ",name_key)
   faults[name_key]=faults.get(name_key,0)+1
func camera_path():
 if not is_instance_valid(p) or p.position.distance_to(Vector3(-58,4,-109))>19.:return
 poses+=1
 var tr:Transform3D=p.camera.global_transform
 trace(tr.origin,tr*Vector3(.083,.047,-.124),"eye")
 trace(tr.origin,tr*Vector3(-.083,.047,-.124),"eye")
 trace(tr.origin,tr*Vector3(.083,-.047,-.124),"eye")
 trace(tr.origin,tr*Vector3(-.083,-.047,-.124),"eye")
 trace(tr.origin,tr*Vector3(0,0,-.124),"eye")
 var pos:Vector3=p.position
 trace(pos+Vector3.UP*.232,pos+Vector3.UP*(p.capsule.height-.23),"body")
 for sample in 8:
  var phi:=float(sample)*PI*.25
  var radial:=Vector3(cos(phi),0.,sin(phi))*.21
  trace(pos+radial+Vector3.UP*.28,pos+radial+Vector3.UP*(p.capsule.height-.28),"edge")
func surface_miss(center:Vector3,n:Vector3)->float:
 var miss:=1.
 for data in intersects:
  var inv:Transform3D=data[1]
  var tri:TriangleMesh=data[2]
  var contact:=tri.intersect_segment(inv*(center+n*.173),inv*(center-n*.173))
  if not contact.is_empty():miss=minf(miss,(inv*center).distance_to(contact.position))
 return miss
func compare(rack:Node3D):
 for m in rack.find_children("*","MeshInstance3D",true,false):
  var tr:Transform3D=m.global_transform
  intersects.append([(tr*m.get_aabb()).grow(.1),tr.affine_inverse(),m.mesh.generate_triangle_mesh(),m.name])
 for name_hit in ["Girder1","Girder2","Girder3"]:
  var hit:=rack.get_node(name_hit) as CollisionShape3D
  var p0:=hit.global_position
  var size:Vector3=hit.shape.size
  var err_top:=0.
  var err_lip:=0.
  var slot_max:=0.
  var slot_min:=1.
  var margin:=0.
  # At this height the steel leaves a designed 6 mm slot between two
  # anti-slip mats. Keep the depth and both shoulders in the acceptance
  # set; distinguish the drainage trough from actual load-bearing faces.
  for x in [-.39,-.23,0.,.23,.39]:
   for z in [-.39,-.23,-.023,.023,.23,.39]:
    var measured:=surface_miss(p0+Vector3(size.x*x,.5*size.y,size.z*z),Vector3.UP)
    err_top=maxf(err_top,measured)
   var basin:=surface_miss(p0+Vector3(size.x*x,.5*size.y,0.),Vector3.UP)
   slot_max=maxf(slot_max,basin)
   slot_min=minf(slot_min,basin)
   for direction in [-1.,1.]:
    for mm in range(0,12):
     var edge_height:=surface_miss(p0+Vector3(size.x*x,.5*size.y,.001*mm*direction),Vector3.UP)
     if edge_height<=.015:
      margin=maxf(margin,float(mm))
      break
     if mm==11:margin=1000.
   err_lip=maxf(err_lip,surface_miss(p0+Vector3(-.5*size.x,0.,size.z*x),Vector3.LEFT))
  print("EDGE ",name_hit," top 30 sample maximum ",err_top," grip face 5 sample maximum ",err_lip)
  print("DRAIN ",name_hit," depth ",slot_min," .. ",slot_max," metal each side by ",margin," mm")
  check(slot_min>.045 and slot_max<.068 and margin<=5.,"narrow drain with both steel shoulders")
  check(err_top<.016 and err_lip<.029,"visual to physical projection "+name_hit)
 physics_frame.connect(camera_path)

func run():
 await launch_game()
 if not await visit(1):quit(2);return
 var support:=story.stage.get_node("HarborFreightWall") as Node3D
 compare(support)
 for eye in [false,true]:
  if eye!=p.first_person:await tap(KEY_V)
  await ready_at(STREET,Vector3.RIGHT)
  p.pitch=.133
  await ticks(14)
  if not await ascend("handhold "+str(eye)):break
 physics_frame.disconnect(camera_path)
 print("POSES ",poses," PROBES ",poses*14," INTRUSIONS ",faults)
 check(poses>100 and faults.is_empty(),"no camera or runner pass-through")
 await report("PORT_RACK_PROJECTION")
