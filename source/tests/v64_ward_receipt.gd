extends "res://tests/v64_ward_case.gd"
## Fresh F5, no warps. Run normally and with '-- reverse still'. Projection
## uses the mesh bounds only for checks; the game chooses its layout once.
func _screen_bounds(mark:Node3D)->Rect2:
	var box:=Rect2(Vector2.INF,Vector2.ZERO)
	for mesh in mark.find_children("*","MeshInstance3D",true,false):
		var aabb:AABB=mesh.get_aabb()
		for i in 8:
			var xy:Vector2=p.camera.unproject_position(mesh.to_global(aabb.get_endpoint(i)))
			box=box.expand(xy) if box.position.is_finite() else Rect2(xy,Vector2.ZERO)
	return box

# Invisible test-only planes, not stage geometry. The middle of each
# silhouette crosses the reticle; the widest cases overlap both cards.
func _wide_cases()->void:
	var cam:Camera3D=p.camera
	var frame:=root.get_visible_rect()
	var stand:=Node3D.new()
	var shape:=MeshInstance3D.new()
	var plate:=QuadMesh.new()
	shape.mesh=plate
	shape.layers=0
	cam.add_child(stand)
	stand.add_child(shape)
	for span in [Vector2(.24,.56),Vector2(.45,.92),Vector2(.12,.80),Vector2(.23,.91),Vector2(-.2,1.1)]:
		var box:=Rect2(frame.size*Vector2(span.x,.54),frame.size*Vector2(span.y-span.x,.38))
		var a:=cam.project_position(box.position,1.)
		var b:=cam.project_position(box.end,1.)
		var gap:Vector3=cam.global_basis.inverse()*(a-b)
		plate.size=Vector2(absf(gap.x),absf(gap.y))
		shape.global_position=(a+b)*.5
		var side:Vector2=s.ui._receipt_edge(stand)
		var clip:=box.intersection(frame)
		var near:=Rect2(side.x*frame.size.x,0.,(side.y-side.x)*frame.size.x,frame.size.y)
		var far:=Rect2(frame.size.x-near.end.x,0.,near.size.x,frame.size.y)
		_test(near.size.x>frame.size.x*.3 and near.intersection(clip).get_area()<=far.intersection(clip).get_area()+.5,"wide box: least blocked side "+str(span))
	stand.hide()
	_test(s.ui._receipt_edge(stand)==Vector2.ZERO,"hidden stand falls back to regular paper")
	stand.free()

func _tap(k:Key,n:=7):
	var id:String=s._near if s.flow=="play" else ""
	var handing:=k==KEY_ENTER and id in ["optional_a","optional_b"]
	if handing and "reverse" in flags:
		_aim(p.camera.global_basis.z)
		await _f(16)
	await super._tap(k,n)
	if not handing:return
	if not _ok(s.flow=="dialog" and p.camera.current,"receipt keeps gameplay camera"):return
	if id=="optional_b":_wide_cases()
	var pair=w.counter
	var item:Node3D=pair.tray if id=="optional_a" else pair.cargo
	if not _ok(is_instance_valid(item) and item.is_visible_in_tree(),"tray or delivered case exists"):return
	var panel:Control=s.ui.screen.get_child(0)
	var region:=panel.get_global_rect()
	var lens:Transform3D=p.camera.global_transform
	var when:float=s.clocks[2][1]
	var view:=root.get_visible_rect()
	var body:=_screen_bounds(item)
	_test(view.encloses(body) and not body.intersects(region),"real handoff in full view")
	if id=="optional_a":
		_test(is_instance_valid(s._payload) and not region.intersects(_screen_bounds(s._payload)),"pack remains visible")
	_test(view.grow(-24).encloses(region),"receipt inside safe area")
	for b in panel.find_children("*","Button",true,false):
		_test(region.encloses(b.get_global_rect()) and b.size.y>=42.,"button and target size intact")
	var go:Button=s.ui._focus
	_test(go.has_focus() and go.text=="继续探索","default stays on continue")
	await super._tap(KEY_RIGHT)
	_test(not go.has_focus() and s.flow=="dialog","keyboard to next choice")
	await super._tap(KEY_LEFT)
	_test(go.has_focus(),"keyboard back to continue")
	await _f(15)
	_test(panel.get_global_rect()==region and p.camera.global_transform==lens and when==s.clocks[2][1],"stationary on reading")
	if "still" in flags:
		var proof=panel.find_child("DeskPrint",true,false)
		_test(s.reduce_motion() and (not proof.closed or proof._seal>.99) and (not is_instance_valid(s.ui._motion) or not s.ui._motion.is_running()),"still receipt")

func _run()->void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://ward-receipt-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(24)
	p=game.player
	s=game.story
	p.action_performed.connect(_act)
	physics_frame.connect(_watch_step)
	if "still" in flags:
		game.apply_graphics_profile(3)
		game.settings.options.reduced_motion=true
	await _travel_via_journal(2,true)
	await _roofs([[0,-16,0]]+Rail.MED.slice(3),true)
	if not stopped:_test(s.marks[2]==[0,15,0],"only one medicine delivery")
	await _finish()
