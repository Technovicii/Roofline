extends SceneTree
const Compass = preload("res://game/openstory/field_compass.gd")
var checks := 0
var failures := 0

class Runner extends CharacterBody3D:
	var yaw := 0.0

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var p := Runner.new()
	root.add_child(p)
	var compass := Compass.new()
	root.add_child(compass)
	var base := Vector3(21,0,48)
	var entrance := base + Vector3(5,0,-1)
	var goal := base+Vector3(0,8,0)
	p.position = base
	compass.follow(p,"test","地标",goal,"交接",false,Color.WHITE,entrance)
	_expect(compass._secondary_line()=="上方 8 m  /  Tab 看入口", "Wrong side under roof offers the entrance")
	p.position=entrance
	compass._sample()
	_expect(compass._secondary_line()=="上方 8 m  /  入口附近", "Already there; no loop back through the journal")
	p.position=entrance+Vector3(3.65,0,0)
	compass._sample()
	_expect(compass._at_entrance,"A step at the threshold doesn't flicker")
	p.position=entrance+Vector3(4.3,0,0)
	compass._sample()
	_expect(not compass._at_entrance,"Leaving the documented entrance resets arrival")
	p.position=entrance+Vector3(0,6,0)
	compass.follow(p,"below","地标",base,"交接",false,Color.WHITE,entrance)
	_expect(compass._secondary_line()=="下方 6 m  /  Tab 看入口","A roof above an interior destination offers its entrance")
	compass.follow(p,"below","地标",base,"交接",false,Color.WHITE)
	_expect(not compass._at_wall and "下方 6 m" in compass._secondary_line(),"No hint where no entrance is documented")
	p.position=base
	compass.follow(p,"below","地标",base,"交接",true,Color.WHITE,entrance)
	_expect(compass._secondary_line()=="已到达  /  交接","True proximity retains the real action")
	compass.follow(p,"@pin","自由标记",base,"交接",false,Color.WHITE,entrance)
	_expect(compass._secondary_line()=="0 m  /  仅标方向","Free pins don't guess a floor")
	p.queue_free()
	compass.queue_free()
	await process_frame
	print("V64_COMPASS_ACCESS %d/%d"%[checks-failures,checks])
	quit(1 if failures else 0)
