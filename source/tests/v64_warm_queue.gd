extends SceneTree
## For headless runs test the production ownership logic with a deterministic
## transport. Godot 4.5.1 Dummy can race threaded RID initialization; actual
## threaded resources are exercised again in the native window acceptance.
const Warm = preload("res://game/openstory/asset_warm.gd")
class DeterministicWarm extends Warm:
	var outstanding := {}
	var delivered := {}
	var failed_path := ""

	func _enqueue_scene(path: String) -> bool:
		if outstanding.has(path): return false
		outstanding[path] = 3
		return true

	func _scene_state(path: String) -> int:
		if not outstanding.has(path): return ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		outstanding[path] = int(outstanding[path])-1
		if int(outstanding[path])>0: return ResourceLoader.THREAD_LOAD_IN_PROGRESS
		return ResourceLoader.THREAD_LOAD_FAILED if path==failed_path else ResourceLoader.THREAD_LOAD_LOADED

	func _take_scene(path: String) -> Resource:
		outstanding.erase(path)
		delivered[path] = int(delivered.get(path,0))+1
		return null if path==failed_path else PackedScene.new()

var bad:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	if not ok: bad+=1
	print("PASS " if ok else "FAIL ",label)
func await_empty(warm, limit:=6000) -> void:
	for i in limit:
		warm.pump()
		if warm.pending.is_empty(): return
		# --fixed-fps counts frames, not real milliseconds on the IO thread.
		OS.delay_msec(2)
		await process_frame
func run() -> void:
	var native := DisplayServer.get_name()!="headless"
	var warm: Warm = Warm.new() if native else DeterministicWarm.new()
	warm.begin(0)
	var requested: int = warm.pending.size()
	check(requested>=1 and not warm.ready(),"transport gets a request")
	warm.abandon()
	check(warm.wanted.is_empty() and warm.retained.is_empty(),"cancel clears ownership immediately")
	warm.begin(0)
	check(warm.pending.size()==requested,"re-enter district without duplicate requests")
	warm.begin(1)
	check(warm.wanted.size()>=1 and warm.wanted.has(Warm.ASSETS[1][0]),"switch ownership to another open district")
	await await_empty(warm)
	check(warm.ready() and warm.pending.is_empty(),"canceled requests and latest requests all consumed %s"%str(warm.pending.keys()))
	check(warm.retained.size()==Warm.ASSETS[1].size() and not warm.retained.has(Warm.ASSETS[0][0]),
		"only latest scene is pinned, not the aborted district")
	var district_probe: String = Warm.ASSETS[1][0]
	var pinned: PackedScene = warm.retained.get(district_probe)
	warm.begin(1)
	check(warm.ready() and warm.retained.get(district_probe)==pinned and warm.pending.is_empty(),
		"entering a fully warmed district reuses the retained asset without another request")
	warm.begin(2)
	check(not warm.retained.has(district_probe) and not warm.wanted.has(district_probe),
		"on choosing a different district, the speculative reference is dropped immediately")
	warm.abandon()
	check(warm.retained.is_empty(),"finish drops all prewarm references")
	await await_empty(warm)
	check(warm.pending.is_empty(),"abandoned requests are drained, not left to hold memory")
	if not native:
		var fake := warm as DeterministicWarm
		fake.failed_path = Warm.ASSETS[0][0]
		warm.begin(0)
		await await_empty(warm)
		check(warm.ready() and not warm.retained.has(fake.failed_path),"failed requests don't retain a scene or block entry")
		check(fake.outstanding.is_empty() and int(fake.delivered[fake.failed_path])==2,
			"each initial and retry request is consumed exactly once")
		warm.abandon()
	for i in 8: await process_frame
	print("V64_WARM_TRANSPORT ", "native threaded resources" if native else "headless deterministic ownership")
	print("V64_WARM_QUEUE_FAILURES=",bad)
	quit(int(bad>0))
