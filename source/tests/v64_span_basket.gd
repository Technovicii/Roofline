extends "res://tests/v64_pilot.gd"
## Jump while moving and open briefly. The car carries the runner
## after landing; the moving floor must not run out additional kite line.
var line
func _initialize() -> void:run.call_deferred()
func trial(side:int,frames:int,fold:int) -> void:
	release()
	for i in 435:
		if line.target==line.car_stop:break
		await physics_frame
	var dir:Vector3=line.RIDGE[1-side]-line.RIDGE[side]
	dir.y=0.
	dir=dir.normalized()
	await ready_at(line.RIDGE[side],dir)
	await ticks(28)
	key(KEY_E)
	key(KEY_E,false)
	await ticks(frames)
	var held:=0
	var mark:int=p.glide.last_landing.get("count",0)
	key(KEY_SPACE)
	for i in 146:
		if p.glide.active:
			held+=1
			if held>=fold:key(KEY_SPACE,false)
		if p.is_on_floor() and i>5:break
		await physics_frame
	var end:Vector3=p.position
	var car1:Vector3=line.position
	var reached:bool=line.target!=line.car_stop and absf(end.y-car1.y)<.12 and p.is_on_floor()
	var offset:=end-car1
	var span0:float=p.glide.span
	var on_deck:=0
	release()
	for i in 30:
		if p.is_on_floor() and absf(float(p.position.y-line.position.y))<.16:on_deck+=1
		await physics_frame
	var now:Dictionary=p.glide.last_landing
	var ok:bool=int(now.get("count",0))==mark+1
	var reach:float=now.get("span",0.)
	var displacement:float=line.position.distance_to(car1)
	print("FERRY %d %d %d: floor%d %d held%d recorded%d span%.2f %.2f drift%.2f local "%[side,frames,fold,int(reached),on_deck,held,int(ok),span0,reach,displacement],offset," ",record)
	check(reached and displacement>2. and held==fold,"first touch on a moving deck")
	if frames==268:
		check(on_deck>0 and on_deck<6 and not ok,"slipped off before the support was confirmed")
	else:
		var delta:Vector3=now.get("to",Vector3.ZERO)-now.get("from",Vector3.ZERO)
		var chord:=Vector2(delta.x,delta.z).length()
		check(ok and on_deck==30 and not p.glide.measuring,"sustained contact issues one landing")
		check(absf(span0-reach)<.001 and absf(span0-chord)<.001 and absf(p.glide.span-span0)<.001,"tape anchored to first support")
		check(end.distance_to(now.get("to",Vector3.ZERO))<.002,"first feet, not the basket after settling")
func run() -> void:
	await launch_game()
	if await visit(0):
		story.market_cable=3
		story.marks[0][0]=15
		line=story.stage.get_meta("v64_ropeway")
		var timeline:=[58,100,130,175,208,245,268] if "stress" in args else [130,268]
		for n in timeline:
			for side in 2:await trial(side,n,12)
	await report("SPAN_BASKET")
