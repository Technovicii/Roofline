extends SceneTree
## Unit rehearsal: no district mesh is needed to verify the 9 fold geometry,
## arming behaviour, memory cap, reset disqualification and fastest replacement.
const Race = preload("res://game/openstory/paper_race.gd")
const Tape = preload("res://game/openstory/paper_log.gd")
const Figure = preload("res://game/openstory/paper_figure.gd")
var checks := 0
var fails := 0
var photos := ""
class Motor extends Node3D:
	var avatar_pivot := Node3D.new()
	var state := "run"
	var glide := {"active":false,"braking":false}
	func _ready() -> void: add_child(avatar_pivot)

class Street extends Node3D:
	var anchors := {"a":Vector3(-11,0,0),"b":Vector3(11,0,0)}
class Visit:
	const TASK_POINTS := [[],["a","b"],["a","b"]]
	var _replay_job := -1
	var _replay_step := -1
	var flow := "play"
	var _clean := false
	var path := "user://y64-rehearse-%d.cfg"%Time.get_ticks_usec()
	var current := 0
	var p := Motor.new()
	var stage := Street.new()
	func _timed(j: int) -> bool: return j==1 or (current<2 and j==2)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: fails += 1
	print("OK " if ok else "FAIL ",label)

func _initialize() -> void: run.call_deferred()

func draft(visit, race, frames: int, lost := false) -> bool:
	visit._replay_job = 1
	visit._replay_step = 1
	visit.p.position = visit.stage.anchors.a
	race.begin(visit,1)
	for i in range(1,frames+1):
		var t := float(i)/frames
		visit.p.position = visit.stage.anchors.a.lerp(visit.stage.anchors.b,t)
		if t>.22 and t<.62: visit.p.position.y += 1.4*sin((t-.22)*PI/.40)
		visit.p.glide.active = t>.25 and t<.51
		race.sample(visit,i/60.)
	var saved: bool = race.finish_run(roundi(frames*1000./60.),int(lost))
	race.cancel()
	return saved

func draw_sheet() -> void:
	var cam := Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#203c48")
	cam.environment = env
	root.add_child(cam)
	cam.make_current()
	cam.position = Vector3(0.,.92,7.)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.2
	var figures := []
	for i in 10:
		var model := Figure.new()
		if not model.make():
			model.free()
			check(false,"origami mesh failed to load")
			return
		root.add_child(model)
		model.set_process(false)
		model.visible = true
		model.position = Vector3((i%5-2)*1.47,1.03-2.04*floorf(i/5.),.0)
		model.rotation.y = -.52 if i%2==0 else .42
		model._mat.set_shader_parameter("density",.94)
		if i>0:model.set_blend_shape_value(i-1,1.)
		figures.append(model)
	if DisplayServer.get_name()!="headless" and not photos.is_empty():
		await process_frame
		RenderingServer.force_draw(false)
		check(root.get_texture().get_image().save_jpg(photos.path_join("folds.jpg"),.96)==OK,"captured fold sheet")
	for model in figures: model.queue_free()
	cam.queue_free()
	await process_frame

func run() -> void:
	photos = OS.get_environment("YH_PHOTOS")
	var s := Visit.new()
	root.add_child(s.stage)
	root.add_child(s.p)
	var race := Race.new()
	check(not race.enabled,"default hidden")
	race.begin(s,1)
	check(race._candidate==null and race._double==null,"no recorder or double on an ordinary first visit")
	s._replay_job = 1
	s._replay_step = 0
	race.begin(s,1)
	check(race._candidate==null,"not recording before pickup")
	check(not draft(s,race,450,true),"faulted run cannot create first reference")
	check(not race.previous_run(s,1).valid,"no saved time")
	check(draft(s,race,360),"clean attempt saved")
	check(race.previous_run(s,1).ms==6000 and race._double==null,"6s run invisible until requested")
	check(not draft(s,race,360),"tie does not change file")
	check(not draft(s,race,375),"slower run not saved")
	check(not draft(s,race,300,true),"faster with recovery does not replace")
	race.clear_profile()
	check(race.previous_run(s,1).ms==6000,"persistent on second visit")
	race.toggle(s,1)
	check(race.enabled,"opt in following a clean personal split")
	s.p.position = s.stage.anchors.a
	race.begin(s,1)
	var model := race._double
	check(is_instance_valid(model),"one paper runner")
	if is_instance_valid(model):
		check(model.mesh.get_surface_count()==1 and model.mesh.get_blend_shape_count()==9,"single surface and nine shape targets")
		check(model.find_children("*","Skeleton3D",true,false).is_empty() and model.find_children("*","CollisionShape3D",true,false).is_empty(),"no rig or colliders")
		var eye := Vector3(0,1.,6.)
		var hero := Vector3(7,0,3)
		var history = race._rehearsal
		model.draw_at(history,2.,hero,eye)
		check(model.visible and absf(model.global_position.x+3.66667)<.01,"real-time position and figure is visible")
		check(model.get_blend_shape_value(6)>.99,"deployed wing pose")
		var at: Vector3 = model.global_position
		model.draw_at(history,2.,at+Vector3.RIGHT*3.48,eye)
		check(not model.visible,"leave 3.5m of narrow beam clear")
		var spot := Node3D.new()
		s.stage.add_child(spot)
		model.begin(s.p,history,spot)
		spot.global_position = at
		model.draw_at(history,2.,hero,eye)
		check(not model.visible,"clear landing footprint")
		spot.global_position = at+Vector3(0.,0.,-5.)
		model.draw_at(history,2.,hero,eye)
		check(not model.visible,"clear projected view of landing behind runner")
		spot.global_position = Vector3(10,0,-10)
		model.draw_at(history,2.,hero,eye)
		check(model.visible,"unrelated touchdown position remains outside")
		spot.hide()
		model.draw_at(history,2.,model.global_position,eye)
		check(not model.visible,"overtake hides it")
		model.draw_at(history,2.,hero,model.global_position+Vector3.UP)
		check(not model.visible,"lens inside silhouette hides it")
		model.draw_at(history,2.,hero+Vector3.RIGHT*120.,eye)
		check(not model.visible,"far fade")
		model.draw_at(history,6.,hero,eye)
		check(not model.visible,"no post-finish avatar")
		model.draw_at(history,2.,hero,eye)
		s._clean = true
		race.sample(s,.10)
		check(not model.visible and not model._permitted,"clean HUD forces hidden")
		s._clean = false
		race.sample(s,.15)
		race.toggle(s,1)
		check(not race.enabled and not model.visible,"manual disable immediate")
	race.cancel()
	check(draft(s,race,315),"faster clean replaces")
	check(race.previous_run(s,1).ms==5250,"fastest clean retained")
	check(not race.previous_run(s,2).valid,"other order independent")
	race.clear_profile()
	check(not race.enabled and race.previous_run(s,1).ms==5250,"next boot default hidden; saved time present")
	s.stage.queue_free()
	s.p.queue_free()
	await process_frame
	await draw_sheet()
	print("V64_PAPER_MOTOR %d/%d"%[checks-fails,checks])
	quit(1 if fails else 0)
