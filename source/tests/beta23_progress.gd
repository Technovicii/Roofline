extends SceneTree
## Supplemental progression and failure checks. Feeds physical key events
## through the real F9 selector; does not teleport or modify live actor data.
const Hunter = preload("res://game/escape/pursuer.gd")
const Route = preload("res://game/escape/route.gd")
var game
var failed := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()
func _tick(n := 3) -> void:
	for i in n:
		await physics_frame
func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _tap(code: Key) -> void:
	_key(code,true)
	_key(code,false)
func _check(ok: bool, what: String) -> void:
	count += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ",what)
func _trace(tight: bool, lo: int, hi: int) -> float:
	var total:=0
	for code in [428710,387602,593928,575771,140383,773091,904222,114521]:
		for slot in range(lo,hi):
			total += Route.make(code,slot,tight).events.size()
	return float(total)/(hi-lo)/8.
func _run() -> void:
	for hard: bool in [false,true]:
		var prior:=Hunter.pace(0.,hard)
		var earlier:=prior
		for distance: int in range(32,6000,32):
			var now:=Hunter.pace(distance,hard)
			if now+0.0001<prior:
				_check(false,"nominal pace moves backward")
				break
			prior=now
		_check(prior>=earlier+3.,("storm" if hard else "classic")+" speed curve adds at least 3 m/s")
		var intro:=_trace(hard,0,8)
		var late:=_trace(hard,64,140)
		_check(late>intro+.45,("storm" if hard else "classic")+" late hazards per roof %.2f > %.2f" % [late,intro])
	_check(Hunter.pace(1700.,true)>Hunter.pace(1700.,false),"storm is genuinely faster at the same distance")
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-beta23-progress-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _tick()
	_tap(KEY_F9);await _tick()
	_tap(KEY_RIGHT);await _tick()
	game.escape.code=387602
	_tap(KEY_ENTER);await _tick(9)
	var d = game.escape
	var p: CharacterBody3D = game.player
	_check(game.phase=="play" and d.hard,"keyboard enters seeded storm, no shortcuts")
	_key(KEY_D,true);await _tick(12)
	var right:=p.velocity.x
	_key(KEY_D,false);_key(KEY_A,true);await _tick(13)
	var left:=p.velocity.x
	_key(KEY_A,false);await _tick(9)
	_check(right>5.5 and left< -3.0 and absf(p.velocity.x)<1.4,"responsive cut and reversal with activation from real keyboard events")
	_check(-p.velocity.z>8.7,"changing lanes does not cut forward momentum")
	var alert:=false
	var max_distance:=0.
	for i in 1900:
		if game.phase!="play": break
		alert=alert or d.hunter.alert
		max_distance=maxf(max_distance,d.furthest)
		await physics_frame
	_check(game.phase!="play" and max_distance<180.,"ignoring obstacles ends run rather than coasting through")
	print("RESULT inaction %.1f m, warning seen %s, result %s" % [max_distance,str(alert),d.result])
	print("BETA23_PROGRESS %d/%d" % [count-failed,count])
	quit(1 if failed else 0)
