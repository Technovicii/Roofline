extends "res://tests/v64_pilot.gd"
## External route JSON; actual stock player W, turn, R and F5 inputs. Nothing
## relocates the player after the district card. For a pure original-path run:
## godot --headless --path <project> --fixed-fps 60 --script <this file>
const RULES_PATH:="res://game/openstory/public_walks.gd"
const LEGACY:={"district":0,"waypoints":[[-5.9,0.,9.1],[-10.54,0.,9.1],[-10.54,0.,6.5]],"expect_added":false}
var spec:Dictionary
var distance_m:=0.
var far_step:=0.
var saw_extension:=false
var floor_extension:=false
var floor_start:=Vector3.ZERO
var dive_checked:=false
var smallest_x:=INF
var largest_x:=-INF
var smallest_z:=INF
var largest_z:=-INF
var entry_meter:=-1.
var exit_meter:=-1.
var walk_end_meter:=0.
var inside_floor:=false
var count_distance:=true
var trace:Array[Array]=[]
func _initialize()->void:run.call_deferred()
func xy(value:Array)->Vector3:
	return Vector3(value[0],value[1],value[2])
func requested(labels:Array)->bool:
	for option:String in args:
		if option in labels:return true
	return false
func render(tag:String)->void:
	var folder:=OS.get_environment("CINEMA_PUBLIC_PHOTOS")
	if not opengl or folder.is_empty():return
	RenderingServer.force_draw(false,1./60.)
	var im:=root.get_texture().get_image()
	check(not im.is_empty() and im.save_jpg(folder.path_join(tag+".jpg"),.967)==OK,"actual in-game frame "+tag)
func face(goal:Vector3)->void:
	var heading:=atan2(-goal.x,-goal.z)
	for n in 80:
		if turn(heading,8.5):break
		await ticks(1)
	await ticks(3)
func open_card(d:int)->bool:
	await ticks(16)
	for i in d:await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	for i in 530:
		if story.flow!="loading":break
		await process_frame
	await ticks(49)
	if story.flow=="dialog":await tap(KEY_ESCAPE)
	return check(story.flow=="play" and story.current==d,"F5 card, original controls")
func tick_position(before:Vector3, record_data:=true)->void:
	var delta:Vector3=p.position-before
	far_step=maxf(far_step,delta.length())
	if count_distance:distance_m+=Vector2(delta.x,delta.z).length()
	smallest_x=minf(smallest_x,p.position.x)
	largest_x=maxf(largest_x,p.position.x)
	smallest_z=minf(smallest_z,p.position.z)
	largest_z=maxf(largest_z,p.position.z)
	var clip:Variant=spec.get("entry_polygon",[])
	if count_distance and clip is Array and clip.size()==4:
		var part:=Rect2(clip[0],clip[1],clip[2],clip[3])
		var this_floor:=part.has_point(Vector2(p.position.x,p.position.z))
		if this_floor and not inside_floor and entry_meter<0.:entry_meter=distance_m
		if not this_floor and inside_floor and entry_meter>=0. and exit_meter<0.:exit_meter=distance_m
		inside_floor=this_floor
	if not record_data:return
	var allowed_legacy:bool=absf(p.position.x)<=story.stage.bounds.x+9. and absf(p.position.z)<=story.stage.bounds.y+9.
	if not allowed_legacy:
		saw_extension=true
		if story.feet_planted():floor_extension=true
func walk(goal:Vector3)->bool:
	var dif:Vector3=(goal-p.position)*Vector3(1,0,1)
	if dif.length_squared()<.03:return true
	var direction:=dif.normalized()
	await face(direction)
	key(KEY_W)
	var stuck:=0
	var here:Vector3=p.position
	var last_p:Vector3=here
	for i in 2750:
		if (goal-p.position).dot(direction)<.36:break
		await physics_frame
		tick_position(last_p)
		if p.position.distance_squared_to(last_p)<.00001:stuck+=1
		else:stuck=0
		last_p=p.position
		if stuck>72 or far_step>1.75 or story.flow!="play":break
	release()
	for t in 42:
		await physics_frame
		tick_position(last_p)
		last_p=p.position
	trace.append([[here.x,here.y,here.z],[p.position.x,p.position.y,p.position.z]])
	return check(story.feet_planted() and p.position.distance_to(goal)<.46 and far_step<1.75,"continuous walk to "+str(goal))
func click_map(map,position:Vector2)->void:
	var pixel:Vector2=map.get_global_transform_with_canvas()*position
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pixel
		e.global_position=pixel
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await ticks(20)

func pin_controls()->bool:
	await tap(KEY_TAB)
	await ticks(24)
	if not check(story.flow=="journal" and is_instance_valid(story.ui.paper_atlas),"actual Tab atlas"):
		return false
	var map=story.ui.paper_atlas
	var box=spec.entry_polygon
	var want:=Vector2(box[0]+3.5,box[1]+box[3]*.5)
	var missing:=Vector2(want.x,box[1]-6.0)
	var chart:Rect2=map._chart_rect()
	check(chart.position.x<=box[0] and chart.end.x==story.stage.bounds.x,"map fit shows only reviewed append as new content")
	await click_map(map,map.project(want))
	check(story.nav.override=="@pin" and Vector2(story.nav.custom.x,story.nav.custom.z).distance_to(want)<.05,"player can mark a real extended position")
	var set_at:Vector3=story.nav.custom
	map=story.ui.paper_atlas
	await click_map(map,map.project(missing))
	check(story.nav.custom==set_at,"no mark in blank framing corner")
	render("extended-atlas")
	await tap(KEY_TAB)
	await ticks(30)
	return check(story.flow=="play","Tab returns from expanded map")

func payload_without_footholds()->String:
	var cf:=ConfigFile.new()
	if cf.load(story.path)!=OK:return "unavailable"
	var out:Dictionary={}
	for section in cf.get_sections():
		var row:Dictionary={}
		for k in cf.get_section_keys(section):
			if k not in ["district","foothold","foothold_look"]:
				row[k]=str(cf.get_value(section,k))
		out[section]=row
	return JSON.stringify(out)
func same_anchor(d:int)->bool:
	return p.position.distance_to(story.stage.anchors.spawn)<.2 and story.stage.location==d
func run()->void:
	var file:=OS.get_environment("CINEMA_PUBLIC_ROUTE")
	spec=LEGACY.duplicate(true)
	if not file.is_empty():
		var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(file))
		if not value is Dictionary or not value.has("district") or not value.has("waypoints"):
			push_error("Malformed public walk test path")
			quit(5)
			return
		spec=value
	var d:int=int(spec.district)
	await launch_game()
	if not await open_card(d) or not check(same_anchor(d),"normal F5 spawn"):
		await report("PUBLIC_WALK")
		return
	floor_start=p.position
	var payload:=payload_without_footholds()
	var checksums:Dictionary={}
	for label in ["marks","best","selected","found_mail","thanked_mail","clocks"]:checksums[label]=JSON.stringify(story.get(label))
	var route_ok:=true
	for row in spec.waypoints:
		var goal:=xy(row)
		if opengl and goal.x< -193. and goal.x> -198. and not dive_checked:
			dive_checked=true
			await face(goal-p.position)
			render("inside-yard")
		if not await walk(goal):
			route_ok=false
			break
	if route_ok:
		var expected:bool=bool(spec.get("expect_added",false))
		check(saw_extension==expected and floor_extension==expected,"landed outside exact old boundary only as expected")
		render("walk-new" if expected else "walk-old")
		if expected:
			if spec.has("entry_polygon"):await pin_controls()
			var there:Vector3=p.position
			await ticks(60)
			var checkpoint:Vector3=story._stable
			check(checkpoint.distance_to(there)<2.09 and (absf(checkpoint.x)>story.stage.bounds.x+9. or absf(checkpoint.z)>story.stage.bounds.y+9.),"safe return point inside extension")
			if spec.has("test_return"):
				count_distance=false
				await walk(xy(spec.test_return))
				await tap(KEY_R)
				await ticks(41)
				check(p.position.distance_to(checkpoint)<.25,"R returns to true safe foothold")
			game.call("_show_menu")
			await ticks(36)
			await tap(KEY_F5)
			check(story.flow=="shelf","F5 reopen with ordinary save")
			if await open_card(d):
				check(p.position.distance_to(checkpoint)<2.3,"old save path resumes approved extension")
				check(payload=="unavailable" or payload==payload_without_footholds(),"preserves existing config keys and values, except ordinary position")
		for k in checksums:check(JSON.stringify(story.get(k))==checksums[k],"unmodified "+k)
		count_distance=true
		for row in spec.get("return",[]):
			if not await walk(xy(row)):break
	walk_end_meter=distance_m
	print("EXTENSION_TRACE ",JSON.stringify({"first_cutout_crossing_m":entry_meter,"old_reentry_m":exit_meter,"min_x":smallest_x,"max_x":largest_x,"min_z":smallest_z,"max_z":largest_z,"end_total_m":walk_end_meter,"start":[floor_start.x,floor_start.y,floor_start.z],"walk_m":distance_m,"largest_step":far_step,"outside_old":saw_extension,"landed_outside_old":floor_extension,"segments":trace}))
	await report("PUBLIC_WALK")
