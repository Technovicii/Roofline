extends RefCounted
## This service is dormant in the free story. A data-only sampling lane is
## opened by an explicit repeat run at its actual pickup. No motor callbacks,
## from/to warps, action replay, or empty "best" placeholder is involved.
const Tape = preload("res://game/openstory/paper_log.gd")
const Figure = preload("res://game/openstory/paper_figure.gd")
var enabled := false
var _index: Dictionary = {}
var _key := ""
var _rehearsal: Tape
var _candidate: Tape
var _double: Figure
var _time := .0

func _path(s,j: int) -> String:
	return "%s-pace-%d-%d.bin"%[str(s.path).get_basename(),s.current,j]

func _new_log(s,j: int):
	var tape := Tape.new()
	var ids: Array = s.TASK_POINTS[j]
	tape.plan(s.current,j,s.stage.anchors[ids[0]],s.stage.anchors[ids[1]])
	return tape

func previous_run(s,j: int):
	if j not in [1,2] or not s._timed(j): return null
	var path := _path(s,j)
	if not _index.has(path):
		var tape: Tape = _new_log(s,j)
		tape.load_file(path)
		_index[path] = tape
	return _index[path]

func caption(s,j: int) -> String:
	var tape: Tape = previous_run(s,j)
	if tape==null or not tape.valid: return ""
	return "与纸影同跑  /  %s    %.2f 秒"%["开" if enabled else "关",tape.ms*.001]

func toggle(s,j: int) -> void:
	var tape: Tape = previous_run(s,j)
	if tape==null or not tape.valid: return
	enabled = not enabled
	if not enabled:
		conceal()
	elif s._replay_job==j and s._replay_step==1 and _candidate!=null:
		prepare_double(s)

func prepare_double(s) -> void:
	if not enabled or _rehearsal==null or not _rehearsal.valid: return
	if not is_instance_valid(_double):
		var model := Figure.new()
		if not model.make():
			model.free()
			return
		s.stage.add_child(model)
		_double = model
	_double.begin(s.p,_rehearsal,s.p.glide.get("shadow"))

func clear_profile() -> void:
	cancel()
	enabled = false
	_index.clear()

func conceal() -> void:
	if is_instance_valid(_double): _double.conceal()

func cancel() -> void:
	if is_instance_valid(_double):
		_double.conceal()
		_double.queue_free()
	_double = null
	_rehearsal = null
	_candidate = null
	_key = ""
	_time = .0

func _pose(actor) -> int:
	if actor.glide.active:
		return Tape.Action.BRAKE if actor.glide.braking else Tape.Action.GLIDE
	match str(actor.state):
		"walk","run","sprint","wallrun": return Tape.Action.STRIDE_RUN
		"jump","fall","wallkick","walljump": return Tape.Action.LEAP
		"roll","dive": return Tape.Action.TUCK
		"hang","shimmy","grab": return Tape.Action.HOLD
		"climb","vault","mantle": return Tape.Action.MANTLE
		"slide","crouch","charge": return Tape.Action.SLIDE
	return Tape.Action.STILL

func begin(s,j: int) -> void:
	cancel()
	if s._replay_job!=j or s._replay_step!=1 or not s._timed(j): return
	_rehearsal = previous_run(s,j)
	if _rehearsal==null: return
	_key = _path(s,j)
	_candidate = _new_log(s,j)
	_candidate.begin(s.p.global_position,s.p.avatar_pivot.rotation.y,_pose(s.p))
	prepare_double(s)

func sample(s,t: float) -> void:
	if _candidate==null: return
	_time = t
	_candidate.put(t,s.p.global_position,s.p.avatar_pivot.rotation.y,_pose(s.p))
	if is_instance_valid(_double): _double.clock(t,enabled and not s._clean and s.flow=="play")

func finish_run(elapsed: int, resets: int) -> bool:
	if _candidate==null or _key.is_empty() or resets>0: return false
	if _rehearsal!=null and _rehearsal.valid and elapsed>=_rehearsal.ms: return false
	if not _candidate.seal(elapsed,resets): return false
	var checked := Tape.new()
	checked.plan(_candidate.district,_candidate.job,_candidate.start,_candidate.finish)
	if not checked.read_bytes(_candidate._data): return false
	if not checked.save_file(_key): return false
	_index[_key] = checked
	return true
