extends "res://tests/v64_pocket.gd"
## Diagnostic menu fixtures. Collect every location shot, followed by a
## projection and occlusion check for delivered pins on the actual rig.
func _exercise(i:int,id:String) -> void:
	await super._exercise(i,id)
	if id!="task_b":return
	var state:Array=s.marks.duplicate(true)
	var found:int=s.found_mail[i]
	var reply:int=s.thanked_mail[i]
	await _tap(KEY_TAB)
	await _step(12)
	for j in 3:
		s.found_mail[i]|=1<<j
		var person:String=s.Letters.RESIDENTS[j]
		var slot:String=s.Letters.PIN_MESHES[i][j]
		var actor:Node3D=s.stage.residents[person]
		var chest:Node3D=actor.get("_body")
		var approached:=false
		for v in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
			g.player.respawn(actor.global_position+v*.9+Vector3.UP*.15,-v)
			await _step(34)
			if s._nearest(g.player.global_position)==person:
				approached=true
				break
		_check(approached,"at "+person)
		if not approached:continue
		await _tap(KEY_ENTER)
		await _step(24)
		_check(s.flow=="dialog" and s.Letters.delivered(s,j),"delivery")
		var pin:=chest.get_node_or_null("ReceiptPin") as MeshInstance3D
		if pin:
			var camera:Camera3D=s._talk_cam
			var target:Vector3=pin.global_position
			var ux:=camera.unproject_position(target)/root.get_visible_rect().size
			var bbox:=pin.get_aabb()
			var projected:=Rect2(ux,Vector2.ZERO)
			for k in 8: projected=projected.expand(camera.unproject_position(pin.to_global(bbox.get_endpoint(k)))/root.get_visible_rect().size)
			_check(projected.position.x>.703 and projected.end.x<.91 and projected.end.y<.88,"enamel clear of text "+slot+" "+str(projected))
			var facing:float=(-pin.global_basis.z).dot((camera.global_position-target).normalized())
			print("FITTING ",slot," ",ux," facing=",facing," pixels=",int(ux.x*800.),",",int(ux.y*450.))
			_check(facing>.53 and ux.x>.42 and ux.x<.95 and ux.y>.24 and ux.y<.83 and not camera.is_position_behind(target),"pin visible to portrait "+slot)
			await _frame("cameo-"+slot,true)
		else:_check(false,"pin missing")
		await _tap(KEY_ESCAPE)
		await _step(9)
		_check(s.flow=="play" and g.player.visible,"resume")
	s.found_mail[i]=found
	s.thanked_mail[i]=reply
	_check(s.marks==state,"no unrelated progress")
	await _tap(KEY_TAB)
	await _step(12)
	s.chart_pin(id,s.stage.anchors[id])
	await _step(6)
