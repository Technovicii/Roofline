extends "res://tests/v64_station_diner.gd"
## Actual F5, two right arrows and Enter, then continuous movement
## through the rooftop shift. No body fixtures, menu warps or flags.
## -- native [boxes] [toggle] [still]
func _read_supper(keyphrase:String) -> bool:
	var delta:Vector3=w.anchors.station_cook-p.position
	delta.y=0
	aim(delta.normalized())
	await wait(14)
	if not check(s._near=="station_cook","at the kitchen counter"): return false
	await tap(KEY_ENTER)
	await wait(13)
	var text:=PackedStringArray()
	for n in s.ui.screen.find_children("*","Label",true,false):
		if n.is_visible_in_tree():text.append(n.text)
	if not check(s.flow=="dialog" and "\n".join(text).contains(keyphrase),"resident remembers this visit: "+keyphrase):return false
	await tap(KEY_ENTER)
	await wait(22)
	return check(s.flow=="play" and s.trials.active==-1 and s.marks[2]==[0,0,0],"optional conversation, no quest mutation")

func _promenade()->void:
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	meal=w.get_node("NightMeal")
	route="kitchen counter"
	if not await run_route(START.slice(1)+WEST.slice(0,4)+INTERCHANGE.slice(0,2)+THROUGH.slice(0,1)+[[-132.,130.,0.],[-129.4,134.1,0.]],false):return
	if not await _read_supper("橙色翼标"):return
	route="through the car"
	if not await run_route([[-132.,130.,0.]]+THROUGH.slice(1),false):return
	await _meal(false)
	if failures or not meal.served: return
	route="go back to thank the cook"
	if not await run_route([[-115.,161.73,0.],[-115.,134.,0.],[-129.4,134.1,0.]],false):return
	await _read_supper("两只蛋")
