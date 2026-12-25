extends "res://tests/v64_glide.gd"
## Opposed input, late handoff and short packing never reset the tape.
func swaps(release_for:int, finish_jump:bool) -> void:
	await launch(64)
	await ticks(71)
	var start:Vector3=p.glide._launch
	var serial:int=p.glide.last_landing.get("count",0)
	var previous:float=p.glide.span
	key(KEY_SPACE,false)
	await ticks(release_for)
	check(p.glide.measuring and not p.glide.active and p.glide.span>previous,"folded line grows")
	key(KEY_SPACE)
	await ticks(13)
	check(p.glide.active and p.glide._launch.distance_to(start)<.01 and logbook.count("开翼")==1,"reopening one arc")
	for i in 540:
		if p.is_on_floor():break
		await physics_frame
	var here:Vector3=p.position
	var target:float=Vector2(here.x-start.x,here.z-start.z).length()
	key(KEY_SPACE,false)
	await ticks(2)
	if finish_jump:key(KEY_SPACE)
	else:release()
	await ticks(10)
	var card:Dictionary=p.glide.last_landing
	check(int(card.get("count",0))==serial+1,"settled only once")
	check(absf(target-card.span)<.001 and card.to.distance_to(here)<.001,"span preserved through carry")
	check(card.span>card.metres and not p.glide.measuring,"folded air included, ground omitted")
	release()
func cancel(which:int) -> void:
	await launch(64)
	await ticks(66)
	var serial:int=p.glide.last_landing.get("count",0)
	if which>0:
		for i in 630:
			if p.is_on_floor():break
			await physics_frame
		await ticks(which-1)
	release()
	p.respawn(Vector3(64,20.08,7.))
	await ticks(17)
	check(not p.glide.measuring and p.glide.span==0. and int(p.glide.last_landing.get("count",0))==serial,"superseded contact discarded")
func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	for gap in [1,3,12,19]:
		await swaps(gap,false)
		await swaps(gap,true)
	for i in [0,1,3,5]:await cancel(i)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(6)
	print("V64_FOLD_HOLD ",checks-errors,"/",checks)
	quit(1 if errors else 0)
