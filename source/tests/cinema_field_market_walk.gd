extends "res://tests/v64_market_story.gd"
const Protocol=preload("res://tests/cinema_field_job_protocol.gd")
func visit(id:String)->bool:
	if id!="task_a":return await super.visit(id)
	await tick(14)
	var yes:bool=s._nearest(p.position)=="task_a" and (int(s.marks[0][0])&1)==0
	check(yes,"walked up but never auto-checked the roster")
	if not yes:return false
	return await Protocol.operate(s,_panel_tap,check,0,0,photo)

func photo(label:String)->void:
	if label not in ["field-work","field-ready"]:return
	await super.photo(label)

func _panel_tap(code:Key)->void:
	await tap(code)
	await tick(16)
