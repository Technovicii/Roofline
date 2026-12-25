extends RefCounted
## One queue per director. Canceling a journey clears ownership but still
## collects already-issued engine requests, including during the main menu.
const ASSETS := [
	["res://assets/v63/market/market.glb","res://assets/cinema/terrain/market.glb", "res://assets/v7/market/bellwork.glb", "res://assets/cinema/market/teabank.glb"],
	["res://assets/v64/harbor/quay.glb","res://assets/cinema/terrain/harbor.glb", "res://assets/v7/harbor/Quayside.glb", "res://assets/cinema/harbor/TidalGate.glb"],
	["res://assets/v63/station/station_terminal.glb","res://assets/v64/station/StationRing.glb","res://assets/cinema/terrain/station.glb", "res://assets/v7/station/NorthWorks.glb", "res://assets/cinema/station/ChimingHall.glb"]
]
var pending := {}
var wanted := {}
var retained := {}

static func applies() -> bool:
	var opt := OS.get_environment("ROOFLINE_ASYNC_DISTRICT")
	var args := OS.get_cmdline_args()
	return DisplayServer.get_name()!="headless" and (opt=="1" or (opt!="0" and not ("--script" in args or "-s" in args)))

func begin(d: int) -> void:
	wanted.clear()
	# A player reading the district shelf may already have the exact asset
	# pinned. Keep that one request/result rather than restarting assembly.
	# An old district never stays pinned after selecting a different one.
	for path: String in retained.keys():
		if not path in ASSETS[d]: retained.erase(path)
	for path: String in ASSETS[d]:
		if retained.has(path) or pending.has(path):
			wanted[path]=true
		elif _enqueue_scene(path):
			pending[path]=true
			wanted[path]=true

func abandon() -> void:
	wanted.clear()
	retained.clear()

func pump() -> void:
	for path: String in pending.keys():
		var state:=_scene_state(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		if state==ResourceLoader.THREAD_LOAD_LOADED or state==ResourceLoader.THREAD_LOAD_FAILED:
			# get consumes the request; failed assets are not retained.
			var asset:=_take_scene(path)
			if asset!=null and wanted.has(path): retained[path]=asset
		pending.erase(path)

func ready() -> bool:
	for path: String in wanted:
		if pending.has(path): return false
	return true

# Keep transport separate from ownership so the cancel/re-entry rules can
# be tested without asking Godot's Dummy renderer to initialize threaded meshes.
func _enqueue_scene(path: String) -> bool:
	return ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK

func _scene_state(path: String) -> int:
	return ResourceLoader.load_threaded_get_status(path)

func _take_scene(path: String) -> Resource:
	return ResourceLoader.load_threaded_get(path)
