extends "res://tests/v64_diner_flight.gd"
## The actual North Hall route and keys stay in v64_diner_flight.
## Check the predictive duck separately from the true shutter clearance.
## Tested at --fixed-fps 60 and 144.
class LensProbe extends Node:
 var game_test
 func _process(dt:float)->void: game_test.sample_lens(dt)

var lens_probe:=LensProbe.new()
var near_crop:=BoxShape3D.new()
var shape_query:=PhysicsShapeQueryParameters3D.new()
var last_y:=INF
var last_ceiling:=INF
var first_y_step:=-1.
var slide_peak:=0.
var clearance_hits:=0
var under:=0
var start_at:=0.
var slide_frames:=0
var limit:=.29
var under_y:=5.84

func run()->void:
 await launch_game()
 if await visit(2):
  var order=story.stage.get_node_or_null("NightMeal")
  if check(is_instance_valid(order) and order.pilot==p,"North Hall authored fixtures"):
   shape_query.shape=near_crop
   shape_query.collision_mask=1
   shape_query.collide_with_areas=false
   shape_query.exclude=[p.get_rid()]
   lens_probe.game_test=self
   lens_probe.process_priority=760
   root.add_child(lens_probe)
   await through(order)
   lens_probe.queue_free()
   print("DINER LENS first %.5f, peak %.5f, begins @ %.5f, under eye %.3f; %d near intersections"%[first_y_step,slide_peak,start_at,under_y,clearance_hits])
   check(slide_frames>=5 and first_y_step>=0. and first_y_step<limit and slide_peak<limit and start_at>140. and start_at<141.,"predictive duck does not drop the view early")
   check(under>=3 and clearance_hits==0 and under_y<=5.851,"real low shutter still closes the near crop safely")
 await report("DINER_LENS_ENTRY")

func sample_lens(dt:float)->void:
 if story.flow!="play" or p.first_person:return
 var north:float=-p.position.z
 if north<139.2 or north>147.8:return
 var limit_this_frame:=maxf(.285,18.*dt)
 var eye:Camera3D=p.camera
 var view:=eye.get_camera_transform()
 var cap:float=p._follow_clamp
 var step:=maxf(0.,last_y-view.origin.y) if last_y<INF else 0.
 if north<141.92 and p.state=="slide":
  slide_frames+=1
  slide_peak=maxf(slide_peak,step)
  limit=maxf(limit,limit_this_frame)
 if first_y_step<0. and last_ceiling==INF and cap<INF and p.state=="slide":
  first_y_step=step
  start_at=north
 var half:=tan(deg_to_rad(eye.fov*.5))*eye.near
 near_crop.size=Vector3(2.*half*21./9.,2.*half,.003)
 shape_query.transform=view.translated(-view.basis.z*eye.near)
 if not eye.get_world_3d().direct_space_state.intersect_shape(shape_query,1).is_empty():
  clearance_hits+=1
 # Check the eye passing directly underneath, not just the avatar's feet.
 if view.origin.z< -142.23 and view.origin.z> -143.07:
  under+=1
  under_y=maxf(under_y,view.origin.y)
 last_y=view.origin.y
 last_ceiling=cap

