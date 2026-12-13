extends SceneTree
## Complete the advanced cycle using the real front door and actual movement
## inputs. No warps, inventory presses, fake checkpoints or velocity writes.
## Driver yaw is the mouse look channel used by the other nine-chapter run.
## --from-gates presses R after reaching each nonfinal gate (36 planned);
## --early advances the jump/charge trigger by .16 m, about one sprint tick.
const AXIS:=Vector3(1,0,1)
const CNTLS:=["jump","grab","crouch","precision","forward","sprint","left","right"]
var game
var player
var chapter:int
var reset_each:bool="--from-gates" in OS.get_cmdline_user_args()
var early:bool="--early" in OS.get_cmdline_user_args()
var planned:=0
var seen:Dictionary={}
var fail:int=0
var path:="user://d2-routes-%d.cfg"%Time.get_ticks_usec()
var trace:bool="--trace" in OS.get_cmdline_user_args()
var tight:bool="--tight" in OS.get_cmdline_user_args()
var alternate:bool="--alternate" in OS.get_cmdline_user_args()
var collect_all:bool="--collect-all" in OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("_run")

func tap(key: Key) -> void:
	for held in [true,false]:
		var e := InputEventKey.new()
		e.keycode=key
		e.physical_keycode=key
		e.pressed=held
		root.push_input(e)

func _stop() -> void:
	for a in CNTLS: Input.action_release(a)

func _act(label:String) -> void:
	seen[label]=int(seen.get(label,0))+1
	if trace: print("  +%4d %s %s v=%s"%[Engine.get_physics_frames(),label,player.global_position,player.velocity])

func _run() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file=path
	root.add_child(game)
	player=game.player
	player.action_performed.connect(_act)
	for i in 5: await physics_frame
	tap(KEY_B)
	tap(KEY_0)
	var passed:=0
	for ch in range(9,12):
		chapter=ch
		planned=0
		tap(KEY_ENTER)
		for i in 8: await physics_frame
		if game.phase!="play" or game.campaign.index!=ch:
			printerr("FAIL: cannot launch ",ch+1)
			fail+=1
			break
		if tight or ch==10: tap(KEY_V)
		await physics_frame
		var data:Dictionary=game.campaign.data
		seen.clear()
		await _race(data)
		_stop()
		if game.phase!="chapter_done" or game.current_gate!=data.gates.size() or game._total_falls!=planned or (reset_each and planned!=game.current_gate-1):
			printerr("FAIL: chapter ",ch+1," gate=",game.current_gate," retries=",game._total_falls,
				" phase=",game.phase," pos=",player.global_position," elapsed=",game.elapsed)
			fail+=1
			break
		passed+=game.current_gate
		print("Ch. %02d  %s  %d gates  %d legs  %.1f m  %.2f s  %d retries  supplies pressed=0  clues=%d  actions=%s"%
			[ch+1,game.campaign.ui.info.title,game.current_gate,data.moves.size(),data.length,game.elapsed,game._total_falls,
			game.campaign.archive.count(ch),seen])
		if reset_each: print("Planned R restarts: ",planned,"; unplanned: ",game._total_falls-planned)
		if collect_all and game.campaign.archive.count(ch)!=3: fail+=1
		if seen.get("蹬墙跑",0)<3 or seen.get("蓄力远跳",0)<2 or seen.get("滑铲",0)<3: fail+=1
		if alternate and ch==10 and (not seen.has("换墙跑") or not seen.has("换墙跳")): fail+=1
	if fail==0:
		tap(KEY_ENTER)
		if game.phase!="chapter_select" or game.campaign.ui.index!=11: fail+=1
		tap(KEY_ESCAPE)
		if game.phase!="menu" or not game.city.is_inside_tree(): fail+=1
		print("Advanced campaign end-to-end: ",passed," gates, city restored=",game.city.is_inside_tree())
	var archive:String=game.campaign.archive.path
	game.queue_free()
	for i in 3: await physics_frame
	for file in [path,archive,archive+".prev",archive+".new"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("Advanced campaign failures: ",fail)
	quit(int(fail>0))

func _race(d:Dictionary) -> void:
	var leg:=0
	var takeoff:=false
	var second:=false
	var climbed:=false
	var hang_frames:=0
	var charge:=0
	var stalled:=0
	var previous:=Vector3.INF
	var target:Array=d.route.duplicate()
	var moves:Array=d.moves.duplicate()
	var kick_timer:=-1
	var switch_timer:=-1
	if alternate and d.has("switch_path"):
		var path_info:Dictionary=d.switch_path
		moves[path_info.start]=path_info
		for i in range(path_info.finish-path_info.start-1):
			target.remove_at(path_info.start+1)
			moves.remove_at(path_info.start+1)
	Input.action_press("forward")
	Input.action_press("sprint")
	for frame in 13000:
		await physics_frame
		if player.sprint_enabled(): Input.action_release("sprint")
		if game.phase!="play" or game._total_falls!=planned: return
		var pos:Vector3=player.global_position
		if pos.distance_to(previous)<.004: stalled+=1
		else: stalled=0
		if stalled>80:
			printerr("FAIL: stalled on leg ",leg," ",moves[leg]," state=",player.state)
			return
		previous=pos
		for a in ["jump","grab"]: Input.action_release(a)
		if leg+1>=target.size(): return
		var delta:Vector3=(target[leg+1]-pos)*AXIS
		if delta.length()<.97:
			leg+=1
			takeoff=false
			second=false
			climbed=false
			hang_frames=0
			charge=0
			if leg+1>=target.size(): return
			if reset_each and game.current_gate > planned:
				# Start every section from the game's own R checkpoint.
				# Never set a transform or overwrite movement state here.
				_stop()
				tap(KEY_R)
				planned+=1
				for settle in 14: await physics_frame
				pos=player.global_position
				if pos.distance_to(target[leg])>.21 or not player.is_on_floor() or game._total_falls!=planned:
					printerr("FAIL: invalid gate start ",planned," ",pos," wanted ",target[leg])
					fail+=1
					return
				Input.action_press("forward")
				Input.action_press("sprint")
			if collect_all:
				for branch in d.branches:
					if target[leg].distance_to(d.route[branch.start])>.01: continue
					await _excursion(target[leg],branch)
					if game.phase!="play" or game._total_falls!=planned: return
					pos=player.global_position
					Input.action_press("forward")
			delta=(target[leg+1]-pos)*AXIS
			if trace: print("  leg ",leg," ",moves[leg].kind, "  ",pos)
		var move:Dictionary=moves[leg]
		var dir:Vector3=((move.to-move.from)*AXIS).normalized()
		var progress:float=(pos-move.from).dot(dir)
		var aim:=delta
		if move.kind=="weave":
			for turn:Vector3 in move.braid:
				# Advance through the whole opening, not just its centre.
				if (turn-pos).dot(dir)>-.37:
					aim=((turn+dir*.98)-pos)*AXIS
					break
		if move.kind=="skid" and progress>move.setup and progress<move.at:
			if not Input.is_action_pressed("crouch"): Input.action_press("crouch")
		elif not (move.kind in ["slide","shutter"] and progress>move.at and progress<move.at+4.31):
			Input.action_release("crouch")
		if move.kind in ["left","right","switch"] and delta.length()>2.5:
			if move.kind=="switch" and progress>move.at+15.8: aim=delta
			elif progress>move.at-.78: aim=dir
			else: aim=(move.from-pos)*AXIS + dir*(progress+2.08)
		if move.kind=="launch" and progress>move.setup and progress<move.setup+1.86:
			Input.action_press("grab")
		_aim(aim)
		var advance:=.16 if early and move.kind in ["jump","break","left","right","charge","twin","skid","launch"] else 0.
		if progress>move.at-advance:
			match move.kind:
				"left","right","jump","break","twin","launch","skid":
					if move.kind=="twin" and not second and progress>move.second-advance and player.is_on_floor():
						second=true
						Input.action_press("jump")
					if not takeoff and player.is_on_floor():
						Input.action_press("jump")
						takeoff=true
				"switch":
					if not takeoff and player.is_on_floor():
						Input.action_press("jump")
						takeoff=true
						kick_timer=0
					if player._second_wall:
						Input.action_release("right")
						switch_timer+=1
						if switch_timer==21: Input.action_press("jump")
					elif kick_timer==15:
						Input.action_press("jump")
						Input.action_press("right")
					kick_timer+=1
				"slide","shutter":
					if progress<move.at+4.31 and not Input.is_action_pressed("crouch"): Input.action_press("crouch")
				"vault","climb":
					if player.state=="hang" and not climbed:
						hang_frames+=1
						# One deliberate press, after the catch. Never retrigger
						# a held jump every tick or rely on a one-frame gap.
						if hang_frames==5:
							Input.action_press("jump")
							climbed=true
					elif progress<move.at+1.81 and not climbed:
						Input.action_press("grab")
				"drop":
					if player.velocity.y < -4.5: Input.action_press("crouch")
				"charge":
					if charge==0: Input.action_press("precision")
					charge+=1
					if charge>=35: Input.action_release("precision")

func _excursion(base:Vector3, branch:Dictionary) -> void:
	# The side stations require a jump out AND a jump back. Never use the
	# collector to cover a missing floor or a branch without an exit.
	_stop()
	for i in 31: await physics_frame
	for target:Vector3 in [branch.point, base]:
		var jumped:=false
		var braked:=false
		var axis:Vector3=branch.side if target!=base else -branch.side
		var lip:Vector3=branch.end if target!=base else branch.land
		Input.action_press("forward")
		for i in 245:
			await physics_frame
			if game.phase!="play" or game._total_falls!=planned: return
			var delta:Vector3=(target-player.global_position)*AXIS
			Input.action_release("jump")
			if braked:
				if player.is_on_floor() and player.get_speed()<.05: break
				continue
			_aim(delta)
			if player.is_on_floor() and not jumped and (lip-player.global_position).dot(axis)<1.0:
				Input.action_press("jump")
				jumped=true
			if jumped and delta.length()<1.54:
				Input.action_release("forward")
				braked=true
		_stop()


func _aim(delta:Vector3) -> void:
	var yaw:=atan2(-delta.x,-delta.z)
	if DisplayServer.get_name()=="headless":
		player.yaw=yaw
		return
	var turn:=InputEventMouseMotion.new()
	turn.screen_relative=Vector2(angle_difference(yaw,player.yaw)/player.sensitivity,0.)
	turn.relative=turn.screen_relative
	Input.parse_input_event(turn)
	Input.flush_buffered_events()
