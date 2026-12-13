extends SceneTree
## Synthetic straight-road physics metrics + F9 interaction replay.  No
## warps, inventory writes or injected velocity in the F9 section.
const Drone = preload("res://game/escape/pursuer.gd")
const Director = preload("res://game/escape/director.gd")
const Route = preload("res://game/escape/route.gd")
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
var failed := 0
var checks := 0
var held := {}
var logbook: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool,statement: String) -> void:
	checks += 1
	if ok: return
	failed += 1
	if failed<=10: printerr("FAIL ",statement)

func _key(code: Key,on: bool) -> void:
	if held.get(code,false)==on: return
	held[code] = on
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_key(code,true)
	_key(code,false)

func _ticks(count: int) -> void:
	for j in count: await physics_frame

func _run() -> void:
	_anchors()
	_pursuit()
	await _motor()
	await _through_f9()
	print("V5.1 dynamics: %d passed / %d checks"%( [checks-failed,checks]))
	quit(1 if failed else 0)

func _anchors() -> void:
	var count := 0
	for idx in 8:
		for cell in 130:
			var plan := Route.make(146291+idx*104771,cell,idx%2==1)
			for at in 64:
				var target := Director.belay_target(plan,.5*at)
				var safe := false
				for f: Vector4 in plan.floors:
					if absf(target.x-f.x)+.36<.5*f.w and target.y>f.y+.34 and target.y<f.z-.34:
						safe = true
						break
				for wall in plan.hurdles:
					if target.y>wall.z-.36 and target.y<wall.z+wall.depth+.36 and absf(target.x-wall.x)<wall.w*.5+.36:
						safe = false
				_check(safe,"belay %s %.1f from %.1f on %d"%( [plan.kind,target.y,.5*at,cell]))
				count += 1
	print("BELAY ",count," open positions sampled across both route sets")

func _pursuit() -> void:
	var h := Drone.new()
	root.add_child(h)
	for storm in [false,true]:
		var stopped := []
		for max_distance in [95.,3100.]:
			h.reset(storm)
			var fastest := 0.
			var m := 0.
			var prev := 0.
			var stages := {}
			var sustainable := true
			var monotone := true
			for i in 26000:
				var pace := Drone.pace(m,storm)
				if pace+.00001<prev or pace-prev>.02 and prev>0.: monotone = false
				stages[Drone.stage(m,storm)] = true
				prev = pace
				m += pace/60.
				if h.advance(1./60.,m,0,0,true): sustainable = false
				fastest = maxf(fastest,h.speed)
				if m>=max_distance: break
			_check(sustainable and monotone,"a clean run is sustainable and acceleration is continuous")
			if max_distance>100.:
				_check(stages.size()==7 and absf(prev-(24.0 if storm else 20.0))<.001,"seven speed bands to the documented cap")
				_check(fastest>(23.95 if storm else 19.95),"actual drone pace scales with distance")
			_check(not h.alert,"no persistent approach alarm on a perfect line")
			var lead := h.gap
			var warning := 0
			for i in 240:
				if h.alert: warning+=1
				if h.advance(1./60.,m,0,0,true):
					stopped.append(i+1)
					break
			_check(warning>=29,"the danger warning survives the top speed")
			print("PACE ",("storm" if storm else "classic")," ",int(max_distance),"m: %.2f m/s, drone peak %.2f, lead %.2f, warning %.2fs"%[prev,fastest,lead,warning/60.])
		_check(stopped.size()==2 and stopped[1]<stopped[0]*.73,"less time to recover a late mistake")
		print("Stopped-runner catch ticks: early / late ",stopped)
		h.reset(storm)
		var distance := 0.
		for j in 16000:
			var v := Drone.pace(distance,storm)
			distance += v/60.
			h.advance(1./60.,distance,0,0,true)
			if distance>=3000.: break
		var cap := Drone.pace(distance,storm)
		var before := h.gap
		_check(h.jam(8.) and not h.jam(2.) and h.stunned==Drone.PULSE_TIME,"pulse cap and stacking protection")
		var least := cap
		for j in 90:
			distance+=cap/60.
			h.advance(1./60.,distance,0,0,true)
			least = minf(least,h.speed)
		_check(h.stunned==0. and h.resistance>0. and not h.jam(.5),"insulated fans after pulse")
		_check(least>cap*.76 and least<cap-.5 and h.gap>before and h.gap-before<5.,"pulse is useful, never freezes pursuer")
		print("PULSE ",("storm" if storm else "classic")," %.2f → %.2f m/s, lead gained %.2fm"%[cap,least,h.gap-before])
		h.reset(storm)
		var shielded := true
		for j in 400:
			if h.advance(1./60.,0.,0,0,true): break
		h.jam(Drone.PULSE_TIME)
		h.grace = Drone.SHIELD_TIME
		for j in 77:
			if h.advance(1./60.,0.,0,0,true) or h.gap<1.39: shielded = false
		_check(shielded,"protection keeps the drone behind a blocked runner")
		_check(h.advance(.1,0.,0,0,true),"protection cannot prevent the next real capture")
	h.queue_free()

func _motor() -> void:
	Keys.install(Keys.DEFAULTS)
	var stage := Node3D.new()
	root.add_child(stage)
	var slab := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(120,1,200)
	var col := CollisionShape3D.new()
	col.shape = shape
	slab.add_child(col)
	slab.position.y = -.5
	stage.add_child(slab)
	var p := Player.new()
	stage.add_child(p)
	for level in [9.2,11.2,12.8,16.,20.,24.]:
		p.respawn(Vector3(0,.08,50))
		p.set_escape_run(true)
		p.set_escape_pace(level)
		await _ticks(35)
		var before := p.global_position
		_key(KEY_D,true)
		await _ticks(18)
		var delta := p.global_position-before
		var side := p.velocity.x
		_check(delta.x>1.50 and side>6.45,"responsive lateral speed and displacement")
		_check(absf(delta.z+level*.30)<.01,"steering does not drain runway speed")
		_key(KEY_D,false)
		_key(KEY_A,true)
		await _ticks(7)
		_check(p.velocity.x<0.,"cutback inside 7 ticks")
		_key(KEY_A,false)
		await _ticks(11)
		var takeoff := p.global_position
		_key(KEY_SPACE,true)
		await _ticks(2)
		_key(KEY_SPACE,false)
		var peak := 0.
		for j in 64:
			if p.is_on_floor(): break
			peak = maxf(peak,p.global_position.y)
			await physics_frame
		var span := takeoff.z-p.global_position.z
		_check(span>6.9 and span<8.32 and peak>1.5 and peak<1.77,"landing fits dense roof grammar")
		print("MOTOR %.2f forward, %.2f lateral, %.2f m cut at .30s, %.2f m jump, %.2f m apex"%[level,side,delta.x,span,peak])
		p.set_escape_run(false)
		_check(p._escape_pace==Player.SPRINT_SPEED and not p._escape_hook and p._escape_air_rate==1.,"ordinary movement restored")
	stage.queue_free()
	await process_frame

func _through_f9() -> void:
	var game = load("res://main.tscn").instantiate()
	game._save_file = "user://beta2-meter-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	_tap(KEY_F9)
	await process_frame
	var d = game.escape
	var p = game.player
	d.code = 428710
	p.action_performed.connect(func(label): logbook.append(label))
	_tap(KEY_ENTER)
	await _ticks(1)
	_check(game.phase=="play" and d.path.ends_with("-escape-v51.cfg"),"F9 starts a separate ruleset")
	var saw_boost := false
	var saw_focus := false
	var saw_slow := false
	var saw_double := false
	var saw_warm := false
	var tested_pause := false
	var natural := 0.
	for j in 2400:
		if game.phase!="play": break
		var m: float = d.stream.base-p.global_position.z
		if m>263.: break
		var n := floori(m/32.)
		var u := m-32*n
		var plan: Dictionary = d.stream.current(n).plan
		var x: float = plan.a
		if n in [3,6] and u>7.: x = plan.b
		if n==4 and u>.4 and u<22.5: x = plan.a+plan.side*3.20
		if n==5 and u<21.35: x = plan.events[0].x
		var offset: float = x-p.global_position.x-p.velocity.x*.058
		_key(KEY_A,offset<-.23)
		_key(KEY_D,offset>.23)
		_key(KEY_SPACE,(n==0 and u>14.6 and u<15.3) or (n==4 and u>12.6 and u<13.35) or (n==7 and u>7.6 and u<8.35))
		_key(KEY_C,(n==1 and u>14.1 and u<19.) or (n==7 and u>20.1 and u<24.8))
		if d.blaze>0.: saw_boost = true
		if d.hot_chips>0: saw_double = true
		if d.calm>0.: saw_focus = true
		if d.calm>0. and d.pace<Drone.pace(m,false)*.92: saw_slow = true
		if d.blaze>0. and d.calm>0. and not tested_pause:
			var state := [d.blaze,d.calm,d.distance,d.hunter.travelled,d.pace,p.global_position]
			_tap(KEY_ESCAPE)
			await _ticks(12)
			_check(game.phase=="pause" and state==[d.blaze,d.calm,d.distance,d.hunter.travelled,d.pace,p.global_position],"pause freezes active effects, motor and pursuer")
			_tap(KEY_ESCAPE)
			tested_pause = true
		if d.calm==0. and m>212.: saw_warm = true
		natural = maxf(natural,d.pace)
		await physics_frame
	for k in held: _key(k,false)
	_check(d.distance>262. and d.retries==0 and game.phase=="play","first district passed through real controls")
	_check(logbook.count("抓钩助跃")==1 and not d.assist,"missed low hurdle gets exactly one assisted vault")
	_check(saw_boost and saw_double and d.blaze<=0. and d.hot_chips>=2,"double chip value persists, timed bonus expires")
	_check(saw_focus and saw_slow and tested_pause and saw_warm and natural>12.12,"focus slows pace then returns to natural acceleration")
	_check(d.score()==floori(d.furthest)*2+(d.chips+d.hot_chips)*15+d.bonus,"recap scoring")
	print("F9 %.2f m, double chips %d, assists %d, rescues %d, actions "%[d.distance,d.hot_chips,logbook.count("抓钩助跃"),d.retries],logbook)
	if game.phase=="play":
		_tap(KEY_R)
		_tap(KEY_ENTER)
		await _ticks(3)
		_check(d.calm==0. and d.blaze==0. and d.hot_chips==0 and not d.assist and d.tier==1 and d.pace==Drone.CLASSIC_START,"restart resets new effects")
		_tap(KEY_ESCAPE)
		_tap(KEY_UP)
		_tap(KEY_ENTER)
		await process_frame
		_check(game.phase=="menu" and not p._escape_run,"back to city")
	if FileAccess.file_exists(d.path): DirAccess.remove_absolute(d.path)
