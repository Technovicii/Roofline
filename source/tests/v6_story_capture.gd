extends SceneTree
## Native OpenGL composition checks. Accepts an output directory as first
## user arg, then optional shot names. This test stages cameras, not inputs.
var game
var d
var p
var path := ""
var list := []
var total := 0

func _initialize() -> void:
	_run.call_deferred()

func _ticks(n:=3) -> void:
	for i in n: await physics_frame

func _shot(id: String) -> void:
	if not list.is_empty() and not id in list: return
	await _ticks(3)
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	var code := image.save_jpg(path.path_join(id+".jpg"),.945)
	print("FRAME ",id," ",image.get_size()," ",code)
	total+=1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	path = args[0]
	if "hd" in args: root.size = Vector2i(1920,1080)
	DirAccess.make_dir_recursive_absolute(path)
	if args.size()>1: list = Array(args.slice(1))
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v6-frames-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _ticks(8)
	p = game.player
	if p.visual.has_method("set_skin"): p.visual.set_skin("ferry")
	d = game.story
	d.open()
	await _shot("book")
	d.unlocked = 10
	d.start(0,true)
	await _shot("intro")
	d._resume()
	await _ticks(8)
	await _shot("tower")
	d._beat(0)
	await _shot("breakfast")
	d._beat(1)
	await _shot("letter")
	d._next_line()
	await _shot("prop")
	d._resume()
	d.pause_game()
	await _shot("pause")
	d.start(1,true)
	d._window("journal")
	await _shot("investigate")
	d._beat(0)
	await _shot("flowers")
	d.start(2,true)
	d._resume()
	await _ticks(7)
	await _shot("silver")
	d._beat(0)
	await _shot("official")
	d.start(3,true)
	d._resume()
	await _ticks(7)
	await _shot("glass")
	if list.is_empty() or "wings" in list:
		Input.action_press("forward")
		await _ticks(23)
		d.stage.pull()
		await _ticks(24)
		Input.action_press("jump")
		await _ticks(30)
		await _shot("wings")
		Input.action_release("jump")
		Input.action_release("forward")
	d._beat(0)
	d._beat_done()
	d._resume()
	await _ticks(7)
	await _shot("memory")
	d._beat(1)
	await _shot("sister")
	d._beat_done()
	await _ticks(7)
	await _shot("observatory")
	d._beat(2)
	await _shot("xuyao")
	d.start(5,true)
	d._beat(1)
	await _shot("tape")
	d._next_line()
	await _shot("deck")
	d._beat(2)
	await _ticks(140)
	d._next_line()
	await _shot("ghost")
	d.start(7,true)
	d._resume()
	await _ticks(7)
	await _shot("shipyard")
	d._beat(2)
	await _shot("father")
	d._window("fork")
	await _shot("storm")
	d.part = 1
	d._load_place()
	d._resume()
	await _ticks(6)
	await _shot("relay")
	p.respawn(Vector3(0.,.03,-205.))
	d.cargo = true
	await _ticks(12)
	await _shot("bridge")
	d.start(8,true)
	d._beat(0)
	await _shot("hearing")
	d._window("hearing")
	await _shot("vote")
	d.start(9,true)
	d._resume()
	await _ticks(7)
	await _shot("autumn")
	d._beat(0)
	await _shot("autumn_shop")
	d._beat(2)
	d._next_line()
	d._next_line()
	await _ticks(35)
	await _shot("departure")
	d.chosen=10
	d._window("finish")
	await _shot("finish")
	d._window("archive")
	await _shot("archive")
	game._show_menu()
	await _ticks(3)
	print("FRAMES ",total)
	quit()
