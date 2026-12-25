extends "res://tests/cinema_field_harbor_walk.gd"
## Default harbour route is replaced with the old publicly used bell route.
## From real entry to the original NPC, then to the roof; no test positioning.
func _main_case()->void:
	await _walk([[-1,11],[-27,11],[-29.69,11],[-29.69,40.4],[-59,40.4],[-59,49.6],[-74,49.6],[-76,53],[-91,63],[-100,54],[-132,54],[-132,-95],[-127,-93]])
	await _leg(Vector3(4,0,-93),[109.7,56.06],true,true)
	await _walk([[18,-91]])
	await _leg("visitor_1")
	await _talk("visitor_1")
	_test(s.trials.active==1,"accepted the north-quay bell request")
	await _walk([[18,-91.12],[-59,-91.12],[-64,-82],[-75,-82]])
	await _leg(Vector3(-75,10.8,-109),[11.3,9.1,6.77],true)
	await _f(18)
	var bell:Vector3=s.trials._bell.global_position
	var d:Vector3=bell-p.position
	if Vector2(d.x,d.z).length()>.06:_aim(d)
	await _f(18)
	var found:bool=not stopped and s._nearest(p.position)==s.field_jobs.BELL_ID and not s.trials.found_bell
	_test(found,"arrival at yellow-sail bell never sets old progress on its own")
	if not found:return
	await Protocol.operate(s,_panel_tap,_test,-1,-1)
