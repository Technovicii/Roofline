extends SceneTree
## Compare synchronous resource materialization at the click boundary.
## No viewport/shader compile or complete-district entry is measured here.
const Warm=preload("res://game/openstory/asset_warm.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var a:=OS.get_cmdline_user_args()
	var index:=clampi(int(a[0]),0,2) if not a.is_empty() else 0
	var prefetched:="warm" in a
	var warm:=Warm.new()
	var prefetch_us:=0
	if prefetched:
		var before:=Time.get_ticks_usec()
		warm.begin(index)
		while not warm.pending.is_empty() and Time.get_ticks_usec()-before<30_000_000:
			warm.pump()
			OS.delay_msec(2)
			await process_frame
		prefetch_us=Time.get_ticks_usec()-before
		if not warm.pending.is_empty() or warm.retained.size()!=Warm.ASSETS[index].size():
			printerr("The planned resource warm-up did not complete")
			quit(2)
			return
	var click:=Time.get_ticks_usec()
	var held: Array[PackedScene]=[]
	for path: String in Warm.ASSETS[index]:
		var scene:=load(path) as PackedScene
		if scene==null: quit(1);return
		held.append(scene)
	var ready_us:=Time.get_ticks_usec()-click
	var make:=Time.get_ticks_usec()
	var number:=0
	for scene in held:
		var local:=scene.instantiate()
		number+=local.get_child_count()
		local.free()
	var make_us:=Time.get_ticks_usec()-make
	print("PREWARM_PROFILE ",JSON.stringify({"town":index,"warmed":prefetched,"prefetch_us":prefetch_us,"at_click_us":ready_us,"instantiate_us":make_us,"root_children":number}))
	warm.abandon()
	quit(0)
