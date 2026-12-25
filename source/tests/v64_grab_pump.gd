extends "res://tests/v64_harbor_sluice.gd"
## Use -- request short deliver for both endpoints and the missed landing.
## F5 → worker → slide → retry → pump roof → across the quay → cold store.
## No respawn, flight direction correction or save-state edits.
func _talk(id:String)->void:
	if id not in ["optional2_a","optional2_b"] or stopped:
		await super._talk(id)
		return
	var gap:Vector3=w.anchors[id]-p.position
	if gap.length()>.19:_aim(gap)
	await _f(13)
	var old:int=int(s.marks[1][2])
	var at:Vector3=p.position
	_test(s._nearest(at)==id and s.feet_planted(),"on the actual work platform "+id)
	var jt:=id=="optional2_a"
	_key(KEY_SPACE if jt else KEY_E,true)
	_key(KEY_E if jt else KEY_SPACE,true)
	await _f(5)
	_release()
	_test(s.flow=="play" and p.state=="jump" and not p.is_on_floor() and int(s.marks[1][2])==old,"jump, not handoff "+id)
	if s.flow!="play":
		stopped=true
		return
	await _f(63)
	_test(s.feet_planted() and p.position.distance_to(at)<.15 and int(s.marks[1][2])==old,"release and settle on "+id)
	await super._talk(id)
