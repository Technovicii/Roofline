extends SceneTree
## Small renderer-specific diagnostic. It deliberately bypasses Stage and
## avoids making a player, HUD, WorldEnvironment or district instances.
const Warm = preload("res://game/openstory/asset_warm.gd")
var queue := Warm.new()
var releases := []
func _initialize() -> void: exercise.call_deferred()
func exercise() -> void:
	var mode:=OS.get_environment("ROOFLINE_WARM_PROBE")
	await process_frame
	await process_frame
	for district in [2,0,1,2]:
		var now:=Time.get_ticks_msec()
		match mode:
			"sync":
				for path in Warm.ASSETS[district]: releases.push_back(load(path))
				releases.clear()
			"threaded","cancel","keep":
				queue.begin(district)
				if mode=="cancel" and district==0: queue.abandon()
				for i in 1000:
					queue.pump()
					if queue.pending.is_empty(): break
					if i%6==0: RenderingServer.force_draw(false,1./60.)
					await process_frame
					OS.delay_usec(1000)
				var valid:=queue.pending.is_empty()
				if not valid:
					push_error("Warm requests did not settle "+str(queue.pending))
					quit(1)
					return
				if mode=="keep": releases.append_array(queue.retained.values())
				queue.abandon()
		print("WARM_ISOLATED mode=",mode," district=",district," ms=",Time.get_ticks_msec()-now)
		for i in 3:
			await process_frame
			RenderingServer.force_draw(false,1./60.)
	releases.clear()
	for i in 12:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	print("WARM_ISOLATED_DONE")
	quit()
