extends SceneTree
## Unit/integration contract for optional postcard collection. Real game
## high-route controls are checked separately in v61 journey.
const Views = preload("res://game/windstory/outlooks.gd")
class Lookout:
	extends Node3D
	var location := 0
	var point := Vector3.ZERO
	func crest() -> Vector3:return point
class Walker:
	extends CharacterBody3D
	func _physics_process(dt: float) -> void:
		velocity.y=maxf(-12.,velocity.y-16.*dt)
		move_and_slide()
var failures:=0
var checks:=0
func _initialize():_run.call_deferred()
func _assert(ok: bool, description: String):
	checks+=1
	if not ok: failures+=1; printerr("FAIL ",description)
func _step(n:int):
	for i in n:await physics_frame
func _run():
	var body:=StaticBody3D.new()
	root.add_child(body)
	var ground:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=Vector3(30.,2.,30.)
	ground.shape=b
	body.add_child(ground)
	ground.position.y=-1.
	var hero:=Walker.new()
	var capsule:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=1.78
	shape.radius=.32
	capsule.shape=shape
	hero.add_child(capsule)
	capsule.position.y=.89
	hero.position.y=.12
	root.add_child(hero)
	var lookout:=Lookout.new()
	root.add_child(lookout)
	var view:=Views.new()
	var file:="user://qa-v61-outlook-%d.cfg"%Time.get_ticks_usec()
	view.load_for(file)
	await _step(30)
	_assert(hero.is_on_floor(),"specimen arrived on real floor")
	_assert(view.count()==0,"new independent profile")
	for i in 63:
		_assert(not view.tick(1./60.,lookout,hero,true),"1.05s dwell still locked")
	_assert(view.mask==0 and view.transient.contains("观景点"),"quiet local cue while standing")
	lookout.location=1
	for i in 33:view.tick(1./60.,lookout,hero,true)
	_assert(view.mask==0,"changing district resets dwell")
	for i in 80:view.tick(1./60.,lookout,hero,false)
	_assert(view.mask==0 and view.transient=="","paused or dialogue views not captured")
	lookout.point=Vector3(0.,1.25,0.)
	for i in 80:view.tick(1./60.,lookout,hero,true)
	_assert(view.mask==0,"can't collect from lower route")
	lookout.point=Vector3(3.,0.,0.)
	for i in 80:view.tick(1./60.,lookout,hero,true)
	_assert(view.mask==0,"can't collect from another roof")
	lookout.point=Vector3.ZERO
	hero.velocity.x=1.5
	for i in 80:view.tick(1./60.,lookout,hero,true)
	_assert(view.mask==0,"can't collect while sprinting by")
	hero.velocity.x=0.
	var captures:=0
	for i in 80:captures+=int(view.tick(1./60.,lookout,hero,true))
	_assert(captures==1 and view.mask==2,"normal dwell records exactly once")
	lookout.location=5
	for i in 80:captures+=int(view.tick(1./60.,lookout,hero,true))
	_assert(captures==2 and view.count()==2,"additional district recorded independently")
	var replay:=Views.new()
	replay.load_for(file)
	_assert(replay.mask==34 and replay.count()==2,"roundtrip after save replacement")
	lookout.point=Vector3.INF
	var hidden:=0
	for i in 80:hidden+=int(view.tick(1./60.,lookout,hero,true))
	_assert(hidden==0 and view.transient=="","unmounted landmark suppressed")
	view.load_for("user://some_other_profile.cfg")
	_assert(view.mask==0,"other profile not touched")
	DirAccess.remove_absolute(replay.file)
	print("V61_OUTLOOKS %d/%d passed"%[checks-failures,checks])
	quit(0 if not failures else 1)
