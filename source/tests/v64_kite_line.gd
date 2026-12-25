extends "res://tests/v64_three_winds.gd"
## The same destination cannot grow farther by circling an updraft.
## Exercise the real NPC, active caption, first touchdown and save reader.
func spin(rounds:int,dps:float=120.,at:float=-178.5) -> void:
	var start:=Vector3(-162.,11.4,4.)
	var record_count:=int(p.glide.last_landing.get("count",0))
	await leave(start,Vector3.LEFT,7.1)
	for i in 145:
		if p.position.x<=at:break
		await physics_frame
	key(KEY_S)
	await ticks(32)
	var origin:Vector3=p.position
	var yaw:float=p.yaw
	var height:=0.
	var radius:=0.
	var decreased:=0
	var shown:=true
	var prior:float=p.glide.span
	var duration:=int(round(360.*60.*float(rounds)/absf(dps)))
	for i in duration:
		turn(yaw+deg_to_rad(dps*float(i+1)/60.),4.)
		height=maxf(height,p.position.y)
		radius=maxf(radius,Vector2(p.position.x+181.,p.position.z-4.).length())
		if not p.glide.active:break
		if prior>p.glide.span+.006:decreased+=1
		prior=p.glide.span
		shown=shown and story.trials.caption(story).contains("跨度 %d m"%floori(p.glide.span))
		await physics_frame
	var exit:Vector3=p.position
	key(KEY_S,false)
	for i in 155:
		if p.position.x<= -191.15:break
		await physics_frame
	key(KEY_SPACE,false)
	await ticks(4)
	check(not p.glide.active and p.glide.measuring and story.trials.caption(story).contains("跨度"),"measure the last metres with the wing folded")
	for i in 150:
		if p.is_on_floor():break
		await physics_frame
	release()
	await ticks(13)
	var point:Dictionary=p.glide.last_landing
	var gap:Vector3=point.get("to",Vector3.ZERO)-point.get("from",Vector3.ZERO)
	var dist:=Vector2(gap.x,gap.z).length()
	print("SPIN ",rounds," × ",dps," maxH %.2f radius %.2f deployed %.1f net %.2f recorded %.2f valid%d "%[height,radius,point.get("metres",0.),dist,story.trials.record_cm*.01,int(record_count!=point.get("count",0))],origin," ",exit," ",p.position," ",record)
	check(record_count+1==int(point.get("count",0)) and absf(point.get("span",0.)-dist)<.001,"measured from first opening to touchdown")
	check(dist<24. and point.get("metres",0.)>60. and decreased>100 and shown,"turning back shortens the tape, not the odometer")
	check(not p.glide.measuring and story.trials.active==0 and story.trials.record_cm==floori(dist*100.),"one small island is not a gold flight")
	check(saved_result("flight",story.trials.record_cm),"only the span is saved")

func accept() -> void:
	await ready_at(story.stage.anchors.visitor_0,Vector3.RIGHT)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	check(story.trials.active==0,"kite maker accepts")

func gold() -> void:
	var point:Dictionary=p.glide.last_landing
	var chord:float=point.get("span",0.)
	check(chord>60. and absf(chord-point.get("metres",0.))<.02,"straight flight retains gold")
	check(story.trials.active<0 and story.trials.record_cm==floori(chord*100.),"tape locks on the landing frame")
	check(saved_result("flight",story.trials.record_cm),"the better medal persists")
func run() -> void:
	await launch_game()
	if await visit(1):
		await accept()
		await spin(5)
		await spin(4,-120.)
		await long_jump(Vector3(-196.5,11.4,4.),Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(-4.)),3.3,58.)
		gold()
		await accept()
		await long_jump(Vector3(117.,19.,-116.),Vector3.BACK,4.8,60.)
		gold()
	await report("KITE_LINE")
