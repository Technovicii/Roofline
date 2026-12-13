extends Node
## 《逆风之城》 • campaign director. The live Runner, bindings, world lighting
## and capsule controller are shared with ROOFLINE. All 3D scene geometry,
## residents, equipment and props are loaded from authored Blender assets.
const BOOK := preload("res://game/windstory/story_data.gd").BOOK
const Stage = preload("res://game/windstory/stage.gd")
const Display = preload("res://game/windstory/display.gd")
const Music = preload("res://game/windstory/music.gd")
const Relics = preload("res://game/windstory/relics.gd")
const Keys = preload("res://game/keybindings.gd")
const ROUTES := [[0],[0],[1],[2,3],[4],[0],[6],[5,4],[4],[6]]
const STOPS := [[2,4,6],[1,3,5],[1,2,6],[6,3,6],[1,2,3,4],[1,3,3],[1,2,3,4,5],[1,3,5],[1,6],[1,3,6]]
const LIGHT := [[0],[1],[3],[8,10],[7],[11],[4],[7,11],[11],[9]]
const POSTS := ["雾里的早餐铺","寻访三位街坊","银线日落赛","盐晶与天文台","核对三份档案","站台的最后一班车","五份自愿委托","船厂撤离与双线告急","在听证会上发言","收好最后一封信"]
const FORKS := ["北行 · 优先传递名单","东行 · 抢救最后档案"]
const PLEAS := ["永久纠正历史记录","落实追责与赔偿","为还在等待的人发声"]
const STATEMENTS := ["原简报和修订记录要一起留着。以后再有人查，就知道发生过什么。","签过字的人、复核的日期、赔偿的办法，都请写明白。大家已经等了六年。","先把住处、学校和回诊的路接上。别让人又拿着一张过期的通知站在门口。"]
const AMENDMENTS := ["市档案馆已保留两个版本，并永久标注简报错误。","复核名单和补偿进度首次在社区公开。","北岸开通了接驳车，迁居家庭的孩子可以回原校上课。"]
const SOUNDS := ["齿轮转动的第五秒","空桥里的风笛","盐晶开裂","穹顶下的晚钟","联络台的呼号","锈蚀钢索的低鸣","开往内陆的列车"]
const TAPES := [
	"老齿轮每隔五秒轻轻磕一下。老板说，他听了三十年，拿它给豆浆计时。",
	"两座塔之间的风道只在东南风里发声。小周听得出，今天有人跑过了终点还没停。",
	"一层盐在太阳底下裂开。把录音放慢，听起来像一整座城在翻书。",
	"校钟刚敲完，一只没收好的风筝擦过了穹顶。录音背面是两个人的笑声。",
	"“收到。”那天深夜，接线员念完最后一个人的名字，才把耳机放下。",
	"风退了。吊臂下的钢索依次回响。旧码头的工人把它们叫作低音弦。",
	"顾伯说，报站前的两声短铃，是给来不及道别的人留的时间。"
]
const CACHE_POINTS := [
	Vector3(12.,1.2,-188.),Vector3(9.35,0.,-171.),Vector3(-9.4,0.,-119.),
	Vector3(-12.,1.2,-219.),Vector3(6.9,-.01,-84.55),Vector3(-11.,1.2,-73.),Vector3(-6.64,-.01,-239.2)
]
const CACHE_CLUES := [
	"海边潮汐塔 · 173 m 或 200 m 往右","风笛检修台 · 171 m 右侧",
	"蓝晶观测礁 · 119 m 左侧","云海眺望台 · 211 m 或 229 m 往左",
	"调度档案柜 · 85 m 右侧","吊装平台 · 54 m 或 88 m 往左","月台长椅 · 239 m 左侧"
]
const LAST := 10
const RUN_TIME := 21.80
var game
var p
var ui: Display
var stage: Stage
var music: Music
var recorder := AudioStreamPlayer.new()
var active := false
var clean := false
var saved := true
var path := ""
var cfg := ConfigFile.new()
var unlocked := 0
var chosen := 0
var chapter := 0
var part := 0
var done := 0
var post := 0
var flow := ""
var focus := 0
var prior := ""
var prior_focus := 0
var heard := 0
var saved_residents := 0
var favors := 0
var branch := -1
var plea := -1
var cargo := false
var assisted := false
var bridge_retry := false
var wander := false
var board := -1
var awaiting := -1
var before := Vector3.ZERO
var run_dist := 0.
var race := -1.
var race_best := 0.
var lap := 0
var lines := []
var line_no := 0
var label := ""
var after := ""
var faults := 0
var place_name := ""
var target_slot := 0
var target_text := ""
var target_x := 0.
var near_slot := -1
var available := -1
var prompt := ""
var pinned := -1
var feedback := ""
var _paint := 0.
var _race_actor: Node3D
var _rival_progress := 0.
var _rival_stride := 0.
var _music_on := false
var footprint := 0.
var hooks := 0
var glides := 0
var collecting := false
var note_found := -1

func setup(host: Node) -> void:
	game = host
	p = game.player
	name = "WindCarved"
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = Display.new()
	add_child(ui)
	ui.setup(self)
	recorder.name = "PortableRecorder"
	recorder.volume_db = -4.
	add_child(recorder)

func open() -> void:
	if active or game.phase!="menu" or game._atlas_open or game.settings_open() or game.campaign.active or game.dispatch.active or game.escape.active: return
	active = true
	clean = false
	game.hud.hide()
	game.hud.set_process_input(false)
	for gate in game._gate_nodes: gate.hide()
	game.windmarks.hide()
	game.echo.hide()
	game.wayfinder.hide()
	if game.city.get_parent(): game.remove_child(game.city)
	stage = Stage.new()
	add_child(stage)
	stage.setup(self)
	if not is_instance_valid(music) and ResourceLoader.exists("res://assets/v6/story_audio/tape.ogg"):
		music = Music.new()
		add_child(music)
	_music_on = is_instance_valid(music)
	path = game._save_file.get_basename()+"-windstory-v6.cfg"
	cfg = ConfigFile.new()
	if FileAccess.file_exists(path): saved = cfg.load(path)==OK
	unlocked = _read("book","open",0,0,LAST)
	chosen = _read("book","last",unlocked,0,unlocked)
	branch = _read("book","rescue",-1,-1,1)
	plea = _read("book","voice",-1,-1,2)
	saved_residents = _read("book","aid",0,0,7)
	favors = _read("book","neighbors",0,0,31)
	heard = _read("book","tapes",0,0,127)
	race_best = _read("book","personal",0,0,86400000)*.001
	_shelf()

func leave() -> void:
	if not active: return
	active = false
	recorder.stop()
	recorder.stream = null
	if _music_on: music.stop_theme()
	game.menu_camera.make_current()
	stage.shutdown()
	remove_child(stage)
	stage.queue_free()
	stage = null
	ui.close()
	if not game.city.get_parent(): game.add_child(game.city)
	game.world.set_chapter_profile(-1)
	game.hud.show()
	game.hud.set_process_input(true)
	game.wayfinder.visible = not game._clean_view

func _read(group: String, key_name: String, fallback: int, lo: int, hi: int) -> int:
	var v: Variant = cfg.get_value(group,key_name,fallback)
	return v if v is int and v>=lo and v<=hi else fallback

func _persist() -> void:
	for kv in [["open",unlocked],["rescue",branch],["voice",plea],["aid",saved_residents],
		["neighbors",favors],["tapes",heard],["personal",roundi(race_best*1000.)]]:
		cfg.set_value("book",kv[0],kv[1])
	saved = cfg.save(path)==OK

func _write_post() -> void:
	if wander: return
	var group := "route_%d"%chapter
	for kv in [["part",part],["done",done],["post",post],["cargo",int(cargo)],["started",1]]:
		cfg.set_value(group,kv[0],kv[1])
	cfg.set_value("book","last",chapter)
	_persist()

func can_continue(n: int) -> bool:
	return n<LAST and _read("route_%d"%n,"started",0,0,1)==1

func _shelf() -> void:
	recorder.stop()
	game._set_paused(true)
	stage.set_memory(false)
	if not stage.swap(0):
		_missing(0)
		return
	stage.grade(0,0)
	p.respawn(Vector3.ZERO)
	stage.cover()
	if _music_on: music.chapter(0)
	_window("shelf")

func _missing(id: int) -> void:
	feedback = "未能载入「%s」的地形文件。请完整解压游戏，保留所有资源。"%Stage.DISTRICT_TEXT[id]
	_window("missing")

func start(id: int, fresh := false) -> void:
	if id<0 or id>unlocked: return
	chosen = id
	chapter = id
	wander = id==LAST
	var group := "route_%d"%id
	var resume := can_continue(id) and not fresh
	done = 0
	part = 0
	post = 0
	cargo = false
	assisted = false
	bridge_retry = false
	race = -1.
	lap = 0
	faults = 0
	footprint = 0.
	hooks = 0
	glides = 0
	run_dist = 0.
	game.elapsed = 0.
	game.free_run = false
	game._total_falls = 0
	if resume:
		done = _read(group,"done",0,0,(1<<BOOK[id].beats.size())-1)
		part = _read(group,"part",0,0,ROUTES[id].size()-1)
		post = _read(group,"post",0,0,6)
		cargo = _read(group,"cargo",0,0,1)==1
		if chapter==2 and done==3:
			post = 2
			race = 0.
		if chapter==3 and done>0: part = 1
		if chapter==7 and part==1 and branch<0: part = 0
		if chapter==4 and done==15: post = 4
	if wander:
		part = 6
		cfg.set_value("book","last",LAST)
		_persist()
	if not _load_place(): return
	if _music_on: music.chapter(9 if wander else chapter)
	if wander:
		_say("秋日 · 旅途归来",["许遥｜欢迎回来。七个地方，各留了一盘录音。还有一件事……","许遥｜修理费，别再装作听不清了。"],"go")
	elif resume:
		_resume()
	else:
		_say(BOOK[chapter].day,BOOK[chapter].intro,"go")

func _load_place() -> bool:
	game._set_paused(true)
	pinned = -1
	awaiting = -1
	_race_actor = null
	_rival_progress = 0.
	var id: int = part if wander else ROUTES[chapter][part]
	if not stage.swap(id):
		_missing(id)
		return false
	place_name = Stage.DISTRICT_TEXT[id]
	stage.grade(9 if wander else LIGHT[chapter][part])
	stage.set_memory(chapter==3 and part==1 and done==1)
	if wander:
		_prop(80,5,1,CACHE_POINTS[id]+Vector3.UP*.008)
	else:
		if chapter==3 and done==3: stage.grade(8)
		if chapter==8 and done==1: stage.grade(9)
		if chapter==4 and done==15: stage.grade(11)
		_dress()
	p.respawn(Vector3(0.,.028,-40.*post))
	game.checkpoint = p.position
	before = p.position
	stage.title()
	return true

func _dress() -> void:
	# The item at the hand-off gate and the museum display are real
	# authored props. Moving to the other track cannot collect a package.
	if chapter==7 and part==1 and not cargo:
		var x := -3.12 if branch==0 else 3.12
		var dist := 80. if branch==0 else 120.
		_prop(72,4 if branch==0 else 5,0 if branch==0 else 1,Vector3(x,.01,-dist))
		stage.actor(73,"worker",x+signf(x),dist+1.)
	if chapter==9 and branch>=0:
		_prop(95,4 if branch==0 else 5,0 if branch==0 else 1,Vector3(-2.23,.01,-40.))
		stage.actor(96,"gubo",-2.12,41.)
	var entries: Array = BOOK[chapter].beats
	for i in entries.size():
		if (chapter==3 and ((part==0)!=(i==0))) or (chapter==7 and part==1): continue
		var dist: float = STOPS[chapter][i]*40.
		var side := 1. if (i%2)==0 else -1.
		if chapter==0: side = -1. if i==2 else 1.
		if chapter==1: side = -1. if i==0 else 1.
		var who: String = entries[i].who
		if chapter==5:
			if i==2: side = -1.
			elif i==1: side = 1.
			elif i==0: side = 1.
		var actor := stage.actor(i,who,side*1.68,dist+1.)
		if (chapter==6 and i==1) or (chapter==7 and i==2):
			stage.actor(90+i,"aqi" if chapter==6 else "father",side*2.84,dist+.81)
		if chapter==7 and done&(1<<i):
			if actor: actor.hide()
			if i==2: stage.cast[92].hide()
		if chapter==3 and i==1 and done>1 and actor: actor.hide()
		if chapter==5 and i==2 and actor: actor.hide()
		if chapter==9 and i==2 and done==0 and actor: actor.hide()
		if chapter==5 and i==0 and done>0 and actor: actor.hide()
		_prop(i,chapter,i,Vector3(side*2.55,.012,-dist+.04))
	if chapter==1: stage.actor(-1,"xuyao",1.68,241.)
	if chapter==5: stage.actor(51,"xuyao",2.98,122.94)
	if chapter==8 and done==0:
		stage.actor(30,"gubo",-2.88,41.5)
		stage.actor(31,"worker",-1.38,42.)
		stage.actor(32,"florist",3.01,41.7)
	if chapter==3 and part==1 and done==1: _set_pacer(1)
	if chapter==2 and done==3: _set_pacer(1)

func _prop(id: int, which: int, slot: int, pos: Vector3) -> void:
	var relic: Node3D = Relics.for_beat(which,slot)
	if relic:
		stage.seats.add_child(relic)
		relic.position = pos
		relic.rotation.y = signf(pos.x)*.33
		stage.props[id] = relic

func _set_pacer(id: int) -> void:
	var n: Node3D = stage.cast.get(id)
	if n and n.has_method("pace"):
		_race_actor = n
		n.rotation.y = 0.
		_rival_progress = 80. if chapter==2 else minf(119.,post*40.+3.45)
		_rival_stride = 0.
		n.position = Vector3(-1.58,.01,-_rival_progress)

func _pacer(dt: float) -> void:
	if not is_instance_valid(_race_actor): return
	var end := 240. if chapter==2 else 120.
	# In memory Lin Ran waits on the next *landing*, never frozen above
	# a gap as she would be with a simple "player position + distance".
	var next_pad := clampf((floorf((-p.position.z+10.)/40.)+1.)*40.,40.,120.)
	var dest := 80.+160.*race/RUN_TIME if chapter==2 else next_pad
	var speed := 10.8 if chapter==2 else clampf(8.8-(_rival_progress+p.position.z-7.)*.18,4.9,10.45)
	var from := _rival_progress
	_rival_progress = minf(end,move_toward(from,maxf(from,dest),dt*speed))
	var h := 0.
	var span := absf(fposmod(_rival_progress,40.)-20.)
	if span<4.: h = 1.54*(1.-pow(span/4.,2.))
	var x := -1.58
	_race_actor.position = Vector3(x,h+.01,-_rival_progress)
	if _rival_progress>=end-.01 or _rival_progress-from<=.00001:
		_race_actor.call("pace",-1.)
		_race_actor.rotation.y = PI+.41
		if _rival_progress>=end-.01: _race_actor = null
	else:
		_rival_stride = fposmod(_rival_stride+(_rival_progress-from)/3.7,1.)
		_race_actor.rotation.y = 0.
		_race_actor.call("pace",_rival_stride)

func _window(value: String) -> void:
	flow = value
	game.phase = "play" if value=="play" else ("pause" if value=="pause" else "story_"+value)
	game._set_paused(value!="play")
	focus = 0
	ui.swap(value)

func _resume() -> void:
	stage.settle()
	p.camera.make_current()
	stage.set_hands(true)
	p.avatar_pivot.visible = not p.is_first_person()
	before = p.position
	_window("play")
	_targets()

func pause_game() -> void:
	if not active or flow in ["pause","shelf","missing","finish","journal"] or game.phase=="guide": return
	prior = flow
	prior_focus = focus
	_window("pause")

func _unpause() -> void:
	if prior=="play": _resume()
	else:
		_window(prior)
		focus = prior_focus

func recover(fell := true) -> void:
	if not active or flow!="play": return
	if fell:
		faults += 1
		if stage.bridge_down and post==5: bridge_retry = true
		game._total_falls = faults
	if chapter==2 and race>=0.:
		post = 2
		race = 0.
		_set_pacer(1)
	stage.clear_tools()
	var keep: bool = p._sprint_latched
	p.respawn(Vector3(0.,.048,-40.*post))
	p._sprint_latched = keep
	before = p.position
	game.checkpoint = p.position
	game.sound.play_event("respawn")

func _say(title: String, text: Array, follow: String) -> void:
	label = title
	lines = text
	line_no = 0
	after = follow
	_window("talk")
	_shot_line()

func _shot_line() -> void:
	if lines.is_empty(): return
	var who := str(lines[line_no]).get_slice("｜",0)
	stage.talk(not who.begins_with("林渡") and not who.contains("磁带"))
	if after=="beat" and chapter==5 and awaiting==2 and line_no==2:
		stage.depart()
		if stage.hero: stage.hero.hide()
	elif after=="beat" and chapter==9 and awaiting==2 and line_no==lines.size()-1:
		stage.depart()
		stage.cut(Vector3(-.75,1.87,-232.),Vector3(6.71,1.92,-244.),49.)
	if after=="beat" and chapter==5 and awaiting==1 and line_no==1 and stage.props.has(1):
		var deck: Vector3 = stage.props[1].position
		stage.cut(deck+Vector3(.41,1.29,.88),deck+Vector3(0.,.81,.02),37.)
	if after=="beat" and chapter==5 and awaiting==1 and line_no==3:
		stage.scene(51)
	if after=="beat" and chapter==9 and awaiting==0 and line_no==2 and stage.props.has(95):
		var exhibit: Vector3 = stage.props[95].position
		stage.cut(exhibit+Vector3(-.37,1.41,.98),exhibit+Vector3(0.,.77,.04),42.)
	if after=="beat" and (line_no==1 or lines.size()==1 and stage.hero==null) and stage.props.has(awaiting) and chapter!=5:
		var pin: Vector3 = stage.props[awaiting].position
		stage.cut(pin+Vector3(signf(pin.x)*.33,1.34,.83),pin+Vector3(0.,.78,.04),38.)
	elif after=="beat" and line_no==2 and stage.props.has(awaiting) and chapter!=5:
		stage.scene(awaiting)

func _next_line() -> void:
	if line_no<lines.size()-1:
		line_no += 1
		_shot_line()
		ui.refresh()
		return
	match after:
		"go":
			_write_post()
			_resume()
		"beat": _beat_done()
		"end": _finish()
		"outro": _outro()
		"fork":
			part = 1
			cargo = false
			post = 0
			if _load_place():
				_write_post()
				_resume()
		"heard":
			stage.grade(9)
			_write_post()
			_resume()
		"tape": _resume()
		"turn":
			_window("fork")

func _beat(index: int) -> void:
	var entry: Dictionary = BOOK[chapter].beats[index]
	awaiting = index
	var txt: Array = entry.lines.duplicate()
	if chapter==2 and index==2:
		if _race_actor: _race_actor.call("pace",-1.)
		_race_actor = null
		if race_best<=.0 or race<race_best: race_best = race
		txt.push_front("小周｜%s。你的用时 %.2f 秒，我跑了 %.2f 秒。"%["你赢了" if race<=RUN_TIME else "这趟我先到",race,RUN_TIME])
		race = -1.
	if chapter==3 and index==1:
		if _race_actor:
			_race_actor.call("pace",-1.)
			_race_actor.position = Vector3(-1.68,.01,-121.)
			_race_actor.rotation.y = PI+.3
			_race_actor = null
		txt = txt.slice(2)
		txt.push_front("林渡追上去。姐姐把书包递回来，顺手揉乱了他的头发。")
	if chapter==5 and index==1:
		if _music_on: music.silence_for_tape()
		txt.append_array(["许遥把录音机关掉，窗外只剩下雨声。","林渡｜我一直以为她不怕。其实她只是想回家。"])
	if chapter==5 and index==2 and stage.cast.has(2): stage.cast[2].show()
	if chapter==9 and index==0:
		txt.append("馆藏 07｜"+("滞留名单原件与抢救档案的复制品。北侧接应记录。" if branch==0 else "最后一箱历史实物中的手写原件。东侧档案室。"))
	if chapter==9 and index==2:
		txt.push_front("顾伯｜"+("北边那份名单我亲手收到了。玻璃柜里放的是档案的复制件。" if branch==0 else "东边救下的手写原件就在玻璃柜里。那道水印，我没让他们擦。"))
	if chapter==6 and index==3: txt.append("林渡｜碗我替他收着。到北岸出口的时候，一起捎过去。")
	if chapter==6 and index==4: txt.append("孩子们把风筝线绕在手心里，约好雨停后再来。")
	stage.scene(index)
	game.sound.play_event("collectible")
	_say(entry.name,txt,"beat")

func _beat_done() -> void:
	stage.talk(false)
	done |= 1<<awaiting
	pinned = -1
	if chapter==3 and awaiting==0:
		part = 1
		post = 0
		if _load_place():
			_say("白岭旧校园 · 六年前",["晚霞把路照成了橙色。回过神来，他又是那个追在姐姐身后的少年。","林苒｜书包在我这儿。来，追上就给你。"],"go")
		return
	if chapter==3 and awaiting==1:
		stage.set_memory(false)
		stage.grade(8)
		if stage.hero: stage.hero.hide()
	if chapter==2 and awaiting==1:
		race = 0.
		_set_pacer(1)
	if chapter==5 and awaiting==0 and stage.hero: stage.hero.hide()
	if chapter==9 and awaiting==0:
		if stage.cast.has(96): stage.cast[96].hide()
		if stage.cast.has(2): stage.cast[2].show()
	if chapter==5 and awaiting==1:
		_beat(2)
		return
	if chapter==7:
		if stage.hero: stage.hero.hide()
		if awaiting==2 and stage.cast.has(92): stage.cast[92].hide()
	if chapter==8 and awaiting==0:
		_window("hearing")
		return
	if chapter==4 and awaiting==3:
		stage.grade(11)
		run_dist = 0.
		_say("雨里 · 没有目的地",["他冲出了联络站。没有人指路，没有人计时。往哪儿跑都行。"],"go")
		return
	if not open_route() and all_done():
		_outro()
	else:
		_write_post()
		_resume()

func _outro() -> void:
	var txt: Array = BOOK[chapter].outro.duplicate()
	if chapter==6 and done&8: txt.push_front("旧主顾把空碗还给林渡，碗底留着一枚面钱。")
	if chapter==7: txt.push_front("许遥｜"+("名单已交到调度员手里。救援船正在清点人数。" if branch==0 else "最后一箱原始档案进了干燥室。另一组已经把名单送达。"))
	if chapter==8 and plea>=0: txt.append("公共档案 · "+PLEAS[plea]+"。陈述已收录。")
	if chapter==9:
		if plea>=0: txt.push_front("电台｜"+AMENDMENTS[plea])
		if favors&1: txt.push_front("修理店门口，那盆没有署名的绿植长出了新叶。")
	_say(BOOK[chapter].day,txt,"end")

func _finish() -> void:
	if chapter==7: saved_residents = done
	if chapter==6: favors = done
	cfg.set_value("route_%d"%chapter,"started",0)
	unlocked = maxi(unlocked,chapter+1)
	chosen = chapter+1
	cfg.set_value("book","last",chosen)
	_persist()
	_window("finish")

func open_route() -> bool:
	return chapter in [1,6,7] and part==0

func all_done() -> bool:
	return not wander and done==(1<<BOOK[chapter].beats.size())-1

func count(mask: int) -> int:
	var n := 0
	while mask>0:
		n += mask&1
		mask >>= 1
	return n

func _targets() -> void:
	near_slot = -1
	available = -1
	prompt = ""
	target_x = 0.
	target_slot = 6
	var z: float = -p.position.z
	var nearest := clampi(roundi(z/40.),1,6)
	if absf(z-nearest*40.)<4.6 and absf(p.position.x)<5.7 and p.position.y>-.26 and p.position.y<2.66:
		near_slot = nearest
	collecting = false
	if wander:
		var collected: bool = bool(heard&(1<<part))
		var spot: Vector3 = CACHE_POINTS[part]
		collecting = not collected
		target_slot = 6 if collected else roundi(-spot.z/40.)
		target_x = 0. if collected else spot.x
		target_text = "前往下一区" if collected else SOUNDS[part]
		if p.position.distance_to(spot)<2.25:
			prompt = "Enter   "+("重听" if collected else "拾取磁带")
			available = 80
		elif near_slot==6 and absf(p.position.x)<4.3:
			prompt = "Enter   换乘"
			available = 81
		return
	if chapter==7 and part==1:
		target_text = "避难大厅" if cargo else ("左侧 · 接过滞留名单" if branch==0 else "右侧 · 取走档案")
		if stage.bridge_down and bridge_retry and near_slot==5:
			available = 83
			prompt = "Enter   接通应急桥"
		if not cargo:
			target_slot = 2 if branch==0 else 3
			target_x = -3.12 if branch==0 else 3.12
		return
	if chapter==4 and done==15:
		target_text = ""
		return
	if open_route():
		var closest := INF
		var entries: Array = BOOK[chapter].beats
		target_text = {1:"回到修理店",6:"前往听证会",7:"悬索连廊"}[chapter]
		for i in entries.size():
			if done&(1<<i): continue
			var slot: int = STOPS[chapter][i]
			var dz := absf(float(slot*40)-z)
			if near_slot==slot:
				available = i
				prompt = "Enter   "+str(entries[i].name)
			if pinned==i or (pinned<0 and dz<closest):
				closest = dz
				target_slot = slot
				target_text = entries[i].name
		if near_slot==6 and (chapter!=1 or all_done()):
			available = 82
			prompt = "Enter   "+str({1:"修理店",6:"听证会",7:"悬索连廊"}[chapter])
		return
	for i in BOOK[chapter].beats.size():
		if done&(1<<i): continue
		target_slot = STOPS[chapter][i]
		target_text = BOOK[chapter].beats[i].name
		break

func _listen(index: int) -> void:
	recorder.stop()
	var file := "res://assets/v6/field_tapes/%02d.ogg"%index
	if not ResourceLoader.exists(file): return
	recorder.stream = load(file)
	if DisplayServer.get_name()!="headless": recorder.play()

func _exit_tree() -> void:
	if is_instance_valid(recorder):
		recorder.stop()
		recorder.stream = null

func _interact() -> void:
	_targets()
	if available<0: return
	if available==80:
		var cassette: Vector3 = stage.props[80].position
		p.avatar_pivot.hide()
		stage.cut(cassette+Vector3(signf(cassette.x)*.36,1.31,.91),cassette+Vector3(0.,.79,0.),38.)
		heard |= 1<<part
		_listen(part)
		_persist()
		game.sound.play_event("collectible")
		_say("声音磁带  %02d     /     %s"%[part+1,SOUNDS[part]],[TAPES[part]],"tape")
	elif available==81:
		_travel((part+1)%7)
	elif available==83:
		stage.set_bridge(false)
		assisted = true
		bridge_retry = false
		game.sound.play_event("gear_used")
	elif available==82:
		if chapter==1:
			stage.scene(-1)
			_outro()
		elif chapter==6:
			_outro()
		else:
			var remaining := 3-count(done)
			var text := "许遥｜另外 %d 处已经由专业队接手。"%remaining if remaining>0 else "许遥｜三处都接上了。人员正往高地走。"
			_say("船厂 · 两个求援信号",[text,"许遥｜北侧接应点在等名单，东侧档案室进水了。选一边，我派另一组走另一边。"],"turn")
	else:
		_beat(available)

func _travel(id: int) -> void:
	recorder.stop()
	part = id
	post = 0
	lap += 1
	if _load_place(): _resume()

func _update_post() -> void:
	if near_slot<1 or near_slot==post or not p.is_on_floor(): return
	if not wander and not open_route() and not (chapter==4 and done==15) and near_slot>target_slot: return
	post = near_slot
	game.checkpoint = Vector3(0.,.048,-post*40.)
	_write_post()

func tick(dt: float) -> void:
	if not active or flow!="play": return
	game.elapsed += dt
	var flying := stage.soaring
	stage.drive(dt,stage.location==2,chapter==7)
	if stage.soaring and not flying: glides += 1
	game.sound.update_motion(p.get_speed(),p.is_on_floor(),p.state,dt)
	if race>=0.: race += dt
	_pacer(dt)
	if p.position.y < -8. or absf(p.position.x)>25. or p.position.z>15. or p.position.z< -254.:
		recover()
		return
	_targets()
	_update_post()
	var moved: float = p.position.distance_to(before)
	before = p.position
	if moved<1.: footprint += moved
	if chapter==4 and done==15:
		if moved<1. and p.position.y>=-.2: run_dist += moved
		if run_dist>=62.:
			_say("旧巷檐下",["水顺着护腕流进袖口。林渡慢慢松开拳头。","顾伯｜小林，来旧站一趟。我找到一卷她的磁带。"],"outro")
			return
	elif chapter==7 and part==1:
		if near_slot==target_slot:
			if not cargo and absf(p.position.x-target_x)<1.72:
				cargo = true
				if stage.props.has(72): stage.props[72].hide()
				_write_post()
				game.sound.play_event("collectible")
			elif cargo:
				_outro()
				return
	elif not wander and not open_route() and near_slot==target_slot:
		if p.position.y<.42:
			post = near_slot
			game.checkpoint = Vector3(0.,.048,-post*40.)
			for i in BOOK[chapter].beats.size():
				if not done&(1<<i):
					_beat(i)
					break
			return
	_paint -= dt
	if _paint<=0.:
		_paint = .055
		ui.refresh()

func options() -> Array:
	match flow:
		"shelf": return ["start","archive","menu"]
		"talk": return ["next"]
		"finish": return ["start","archive","shelf","menu"]
		"pause": return ["resume","retry","shelf","menu"]
		"fork": return ["north","east"]
		"hearing": return ["truth","repair","people"]
		"retry": return ["cancel","confirm"]
		"archive":
			var log_items := ["back"]
			if heard>0: log_items.append("listen")
			return log_items
		"missing","cache": return ["back"]
		"journal":
			var ids := ["resume"]
			if wander:
				for i in 7: ids.append("route"+str(i))
			elif open_route():
				for i in BOOK[chapter].beats.size():
					if not done&(1<<i): ids.append("pin"+str(i))
			return ids
	return []

func command(id: String) -> void:
	if id.begins_with("jump"):
		chosen = clampi(id.substr(4).to_int(),0,unlocked)
		focus = 0
		ui.refresh()
		return
	if id.begins_with("route") and wander:
		_travel(clampi(id.substr(5).to_int(),0,6))
		return
	if id.begins_with("pin") and open_route():
		pinned = id.substr(3).to_int()
		_resume()
		return
	match id:
		"menu": game._show_menu()
		"shelf": _shelf()
		"start": start(chosen)
		"next": _next_line()
		"listen":
			note_found = -1
			_window("cache")
			_change_note(1)
		"archive":
			board = 1 if flow=="finish" else 0
			_window("archive")
		"back":
			if flow=="missing": game._show_menu()
			elif flow=="cache":
				recorder.stop()
				_window("archive")
			else: _window("finish" if board==1 else "shelf")
		"resume":
			if flow=="journal": _resume()
			else: _unpause()
		"retry": _window("retry")
		"cancel": _window("pause")
		"confirm": start(chapter,true)
		"north","east":
			branch = int(id=="east")
			_say(FORKS[branch],["林渡｜"+("我走北侧，名单给我。" if branch==0 else "我去东侧拿实物。"),"许遥｜另一组已出发。"+("左侧八十米的交接台等你。" if branch==0 else "右侧一百二十米的档案箱，再往前就是大厅。"),"许遥｜最后一段桥面断了。到缺口前用 %s 牵引，按住 %s 展翼。失手后可在上一个铜盘叫应急桥。"%[Keys.caption("gear"),Keys.caption("jump")]],"fork")
		"truth","repair","people":
			plea = ["truth","repair","people"].find(id)
			_say("林渡的陈述",["林渡｜"+STATEMENTS[plea],"记录员｜陈述已登记。明早开始逐案复核。"],"heard")

func _change_note(step: int) -> void:
	for i in 7:
		note_found = posmod(note_found+step,7)
		if heard&(1<<note_found):
			_listen(note_found)
			ui.refresh()
			return

func key(event: InputEvent) -> void:
	if not active or game.phase=="guide" or game.settings_open() or not event is InputEventKey or event.echo or not event.pressed: return
	var k: int = event.keycode if event.keycode else event.physical_keycode
	if k==KEY_M:
		AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
	elif k==KEY_F11:
		if DisplayServer.get_name()!="headless":
			var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif flow=="play":
		if k==KEY_ESCAPE: pause_game()
		elif k==KEY_TAB: _window("journal")
		elif k==KEY_F2:
			clean = not clean
			ui.visible = not clean
		elif k in [KEY_ENTER,KEY_KP_ENTER]: _interact()
		elif event.is_action_pressed("restart",false): recover(false)
		elif event.is_action_pressed("gear",false):
			if stage.pull(): hooks += 1
		else: return
	elif k==KEY_ESCAPE:
		match flow:
			"archive","missing","cache": command("back")
			"shelf": command("menu")
			"pause","journal": command("resume")
			"finish": command("shelf")
			"retry": command("cancel")
			_: pause_game()
	elif k==KEY_TAB and flow=="journal": _resume()
	elif k in [KEY_ENTER,KEY_KP_ENTER] or (flow=="talk" and k==KEY_SPACE):
		var ids := options()
		if focus<ids.size(): command(ids[focus])
	elif k in [KEY_LEFT,KEY_RIGHT] and flow=="cache":
		_change_note(-1 if k==KEY_LEFT else 1)
	elif k in [KEY_LEFT,KEY_RIGHT] and flow=="shelf":
		command("jump"+str(posmod(chosen+(-1 if k==KEY_LEFT else 1),unlocked+1)))
	elif k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB]:
		var ids := options()
		if ids.size()>0:
			focus = posmod(focus+(-1 if k in [KEY_UP,KEY_LEFT] else 1),ids.size())
			ui.refresh()
	elif k in [KEY_1,KEY_2,KEY_3] and flow in ["fork","hearing"]:
		var ids := options()
		if k-KEY_1<ids.size(): command(ids[k-KEY_1])
	else: return
	get_viewport().set_input_as_handled()
