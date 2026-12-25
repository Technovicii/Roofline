extends RefCounted
## Optional visits do not gate the ending index.
const BOARD := Vector3(-4.58,0,1.62)
const COORD := "coordinator"
const ID := "return_parcels"
const THANKS := [
	"三十七份都到了，最后一箱是奶粉。七号船的十四个人已经上岸，车站的药也送上楼了。\n许遥合上名册：林渡，轮到你报平安了。",
	"你在灯塔打完信号，岸上立刻有人提着灯来接船。十二个乘客，两个船员，全都上了岸。\n末班船改成了运药船，天亮再走。",
	"两路电一通，第一趟电梯就载着药上了楼。护士托我带声谢。\n楼上刚才有人敲暖气管，三下短的。他说，收到了。"]
const AGAIN := [
	"那天我数来数去，总觉得少了一份。后来才想起来，名单上没有跑腿的人。\n别急着走，告示板前的面还热着。",
	"灯塔没熄。来接船的人说，雾里能先看见家门口的灯，心里就不慌了。",
	"药都送到了。你听，楼上那几下敲管子的声音，我现在一听就明白。"]
const NEIGHBORS := [
	["花婆婆已经接到温室的水，第一桶先给孩子们洗脸。","陶师傅的女儿看到面馆顶的红伞了。"],
	["备用救生圈已经系牢，救援艇也能出发。","冷库重新响了，明早的鱼不会坏了。"],
	["医务室也收到了备用药箱。","天桥亮起灯后，等在站外的家人也能认出路了。"]]
# Geometry and legible signatures are both tied to existing completion bits.
# Visiting an exhibit never issues a new job or changes a neighbouring flag.
const CARDS := ["Spring","Parasol","Lifering","Frost","Gauze","Lantern","Runner"]
const SIGNERS := ["温室","面馆","南码头","冷库","医务室","天桥","林渡"]
const FILE := "res://assets/v64/post/ReplyCards.glb"
const WRITING := preload("res://assets/ui-font.otf")
const BOTH := [
	"花婆婆给孩子们打了水。陶师傅的女儿也看到了屋顶的伞。",
	"救援艇系好了备用圈，冷库也转起来了，明早能收到新鲜鱼。",
	"医务室收到了备用药箱，天桥上的灯也为站外的家人亮了。"]

func _earned(s) -> PackedInt32Array:
	var earned := PackedInt32Array()
	for d in 3:
		for j in 2:
			if int(s.marks[d][j+1])&s.DONE: earned.append(d*2+j)
	return earned

func _reply_slips(s) -> void:
	var earned := _earned(s)
	if checked_in: earned.append(6)
	var group: Node3D = s.stage.get_node_or_null("DistrictArt/HearthReplies")
	if earned.is_empty() and not group: return
	if not group:
		if not ResourceLoader.exists(FILE): return
		group=s.stage.prop(FILE,BOARD)
		group.name="HearthReplies"
		var paper:=StandardMaterial3D.new()
		paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paper.vertex_color_use_as_albedo=true
		paper.albedo_color=Color("#e5e1d7")
		for index in 7:
			var leaf:=group.find_child(CARDS[index],true,false) as MeshInstance3D
			if not leaf: continue
			leaf.material_override=paper
			leaf.visibility_range_end=19.
			leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tag:=Label3D.new()
			tag.name="Signed"
			tag.font=WRITING
			tag.font_size=48
			tag.outline_size=0
			tag.text=SIGNERS[index]
			tag.modulate=Color("#241813")
			tag.pixel_size=.000975
			# A longer site name gets the same cap height, not tiny text.
			if tag.text.length()==3: tag.scale.x=.714
			tag.rotation.x=-PI*.5
			tag.position=Vector3(.034,.009,-.006)
			tag.double_sided=false
			tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tag.visibility_range_end=5.8
			leaf.add_child(tag)
	for index in 7:
		var leaf:=group.find_child(CARDS[index],true,false) as MeshInstance3D
		if not leaf: continue
		var slot:=earned.find(index)
		leaf.visible=slot>=0
		if slot<0: continue
		var east:float=(slot-(earned.size()-1)*.5)*.208
		leaf.position=Vector3(east,.450,.385)
		leaf.basis=Basis(Vector3.RIGHT,1.012)*Basis(Vector3.UP,.032*sin(index*5.))

var visited := 0
var checked_in := false

func load_state(c: ConfigFile) -> void:
	var f = c.get_value("story","return_visits",0)
	visited = f&7 if typeof(f)==TYPE_INT else 0
	checked_in = c.get_value("story","runner_home",false)==true

func save_state(c: ConfigFile) -> void:
	c.set_value("story","return_visits",visited)
	c.set_value("story","runner_home",checked_in)

func bind(s) -> void:
	if s.current!=0 or not s.ending_available(): return
	_reply_slips(s)
	if s.stage.anchors.has(ID): return
	var st = s.stage
	var crates: Node3D = st.prop("res://assets/v64/post/Homecoming.glb",BOARD)
	crates.name = "Delivered37"
	var lamps: Node3D = st.prop("res://assets/v64/post/ReceiptLights.glb",Vector3(-4.58,2.96,.84))
	lamps.name = "PaperLights"
	st.collider(BOARD+Vector3.UP*.253,Vector3(2.606,.506,.624))
	if s._local_spawns.has(0):
		var relative: Vector3 = s._local_spawns[0]-BOARD
		if absf(relative.x)<1.8 and absf(relative.z)<.78 and relative.y<.57:
			s._local_spawns[0] = st.ground(BOARD+Vector3.BACK*1.3)
	st.anchor(ID,BOARD+Vector3.BACK*.4)
	var label: Label3D = st.sign("签收 · 37 份",BOARD+Vector3(0,1.05,0),Color("#ffdb9b"),28)
	label.hide()
	st.marks[ID] = label
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffbd75")
	lamp.light_energy = .89
	lamp.omni_range = 3.6
	lamp.omni_attenuation = 1.42
	lamp.shadow_enabled = false
	lamps.add_child(lamp)
	lamp.position = Vector3(0,-.36,.36)
	for i in range(1,10):
		var h := 2.768-.193*sin(PI*float(i)*.1)
		var bulb: MeshInstance3D = st._mesh(Vector3(-5.86+.256*i,h,.842),Vector3(.098,.044,.098),Color("#ffe79b"),Basis.IDENTITY,true)
		bulb.name = "Wick%d"%i

func remark(s) -> String:
	var text := str(AGAIN[s.current]) if visited&(1<<s.current) and (s.current!=0 or checked_in) else str(THANKS[s.current])
	var first:=bool(int(s.marks[s.current][1])&s.DONE)
	var second:=bool(int(s.marks[s.current][2])&s.DONE)
	if first and second: text += "\n"+str(BOTH[s.current])
	elif first or second: text += "\n"+str(NEIGHBORS[s.current][0 if first else 1])
	return text

func visit(s) -> void:
	var who: Dictionary = s.data().npcs[COORD]
	var text := remark(s)
	visited |= (1<<s.current)
	s.nav.reached(COORD)
	s._face = COORD
	s.stage.face_resident(COORD,s.p.global_position)
	s._modal("dialog")
	s._portrait(COORD)
	s._persist()
	var buttons := []
	if s.current==0:
		var label := "看看留给我的面" if checked_in else "我也平安"
		buttons.append({"label":label,"action":func():inspect(s,true),"strong":true})
	buttons.append({"label":"三地回访","action":s.ending,"strong":s.current!=0})
	buttons.append({"label":"继续探索","action":s.resume})
	s.ui.dialog(str(who.name),str(s.data().name)+"  /  雨后回访",text,buttons)

func inspect(s, from_desk := false) -> void:
	if s.current!=0 or not s.ending_available(): return
	if from_desk:
		checked_in = true
		_reply_slips(s)
	s.nav.reached(ID)
	s._modal("dialog")
	s.stage.mute_residents()
	for label in s.stage.marks.values(): label.hide()
	s._persist()
	if s._talk_tween and s._talk_tween.is_running(): s._talk_tween.kill()
	if s.p.visible:
		s._portrait_actor_hidden = true
		s.p.visible = false
	var camera: Camera3D = s._talk_cam
	var side := 1. if s.p.global_position.x<BOARD.x else -1.
	var eye := BOARD+Vector3(side*.25,1.61,2.50)
	camera.make_current()
	camera.global_transform = Transform3D(Basis.looking_at((BOARD+Vector3(0,.177,.313))-eye,Vector3.UP),eye)
	camera.fov = 40. if s.reduce_motion() else 44.
	if not s.reduce_motion():
		s._talk_tween = s.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		s._talk_tween.tween_property(camera,"fov",40.,1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var detail := "三箱物资都盖了验收章。阿栖在箱盖上留了一碗面，筷子是两种颜色。"
	var senders:=PackedStringArray()
	for item in _earned(s): senders.append(SIGNERS[item])
	if not senders.is_empty():
		detail += "\n"+("街坊的六张纸条，末尾都写着：这回换你歇会儿。" if senders.size()==6 else "夹在箱沿的纸条来自"+"、".join(senders)+"。")
	if checked_in: detail += "\n林渡：我也平安。  许遥：这就齐了。面趁热吃，碗算我洗。"
	else: detail += "\n许遥还在等你亲口报一声平安。"
	var choices := [{"label":"继续探索","action":s.resume,"strong":true}]
	if not checked_in: choices.append({"label":"去见许遥","action":func():s.revisit(0)})
	if not _pages(s).is_empty(): choices.append({"label":"雨停以后","action":func():_read(s,0)})
	choices.append({"label":"三地回访","action":s.ending})
	s.ui.dialog("留给林渡的那一碗","铃市  /  告示板前",detail,choices)

# A coda only exists for mail the player actually returned. The delivery
# and "I'm safe" bits already exist; reading never grants or stores a flag.
const CODAS := [
	["陈叔果然装了三个包子。孩子和新来的弟弟一人拿了一个，又把纸袋递回来。第三个还冒着热气，袋口歪歪扭扭地写着两个字：林渡。",
	"阿栖缝好燕尾的那天，水车房一丝风也没有。来取伞的人握住伞柄轻轻一转。两根黑线分开了。\n「看，飞了。」",
	"郭会计亲手贴上了最后一颗亮纸星。他踮着脚，贴得有点歪。有人要替他扶正，他说：「就这么留着。远远一看，我就知道哪颗是我。」"],
	["风琴亭最短的笛管响了。老罗这回没在码头等。他在家摆好了两副碗筷。\n那张一碰就晃的桌子，今天连汤面上的葱花都没动。",
	"脚伤好了，那位乘客真来帮孟叔拎鱼篓。过了桥，两个人一人抓着一边提手，谁也不松开。\n「还上了没？」「明天再走一趟吧。」",
	"小徒弟第一次教人打八字结，教完又把人叫住，叮嘱他留半截绳尾。\n鲍爷爷张了张嘴，没说话。他想叮嘱的那一句，已经有人替他说了。"],
	["沈衡给下一张陪护票盖了两枚章。一枚端端正正，一枚矮了半截。\n小姑娘说：「这枚让我自己盖。我今天陪爸爸坐车。」",
	"银杏茶的头一壶分给了夜班工人。第二壶，邓姨替你热了三次。\n这回她把椅子拉到面前：「坐下喝。不许再端着跑。」",
	"尾厢最后一盏灯迟迟没有熄。易师傅提着钥匙走过去，发现有人在门边等着。\n「你总给我们照路。今天换我送你下车。」"]]

func _pages(s) -> PackedInt32Array:
	var found:=PackedInt32Array()
	if not checked_in or s.current!=0 or not s.ending_available():return found
	for d in 3:
		var delivered:=int(s.found_mail[d])&int(s.thanked_mail[d])
		for j in 3:
			if delivered&(1<<j):found.append(3*d+j)
	return found

func _read(s, page:int) -> void:
	var pages:=_pages(s)
	if page<0 or page>=pages.size():return
	var code:=pages[page]
	var d:=floori(code/3.)
	var j:=code%3
	var buttons: Array=[]
	if page+1<pages.size(): buttons.append({"label":"下一页","action":func():_read(s,page+1),"strong":true})
	if page>0: buttons.append({"label":"上一页","action":func():_read(s,page-1)})
	buttons.append({"label":"回到告示板","action":func():inspect(s)})
	buttons.append({"label":"继续探索","action":s.resume})
	var topic: String="雨停以后  /  %s  /  %d · %d"%[s.districts[d].name,page+1,pages.size()]
	s.ui.dialog(s.Letters.NAMES[d][j],topic,CODAS[d][j],buttons)
