extends RefCounted
## A recovered field receipt can be read without talking to anyone first.
## Each person remembers a different piece of life outside the main dispatch.
const RESIDENTS := ["contact","local1","local2"]
const NAMES := [
	["一笼包子","旧伞上的燕子","会发光的名字"],
	["等风的琴","借一块冰","海上的绳结"],
	["陪护票","银杏茶","车窗里的灯"]]
const HINT := [
	["染布廊屋顶，蓝布旁。","北岸水车房，玻璃窗下。","东岛高灯台顶，借青绿风柱上升。"],
	["北堤风琴亭二层。","南湾索桥两塔之间。","西端断崖，乘风飞上风哨。"],
	["东南货场雨棚。","西南银杏茶社屋顶。","北端风塔观测台。"]]
const NEWS := [
	["给陈叔：昨天那笼包子，最后一个我和新来的弟弟分了。你说我长大了，今天能给我分两个吗？",
	"阿栖：找到了。那把画着黑燕子的旧伞，我晾在水车房。别缝一只停着的，缝一只会飞的。",
	"郭先生：我把您送来的名册抄到灯塔上。找到家人的，名字旁就贴一颗亮纸星星。还剩一颗，我替您留着。"],
	["老罗：我在风琴亭修笛管，海风一来，最短那管会先响。我晚上回来，别站码头吹风了。",
	"孟叔：桥上那位崴了脚的乘客说谢谢。那块拿来敷脚的冰，他说得照鱼价赔。",
	"鲍爷爷：八字结我会打了。风哨的绳我重新系了一遍，特意留了半截绳尾，像你教的那样。"],
	["给沈衡：车厢里还空一个座。我陪母亲坐了最后一段，检票员在票上盖了两个小圆章。",
	"邓姨：屋面上丢的那罐茶没坏，封得可严了。明天开门，我给早班的人先泡上一壶。",
	"易师傅：从风塔看，哪节亮灯、哪节刚刚熄灯，一清二楚。尾厢还有一盏，里面的人没睡。"]]
const REACTIONS := [
	["哈，这孩子。只说「给我」，两个肯定又分给别人了。我给他装三个。",
	"会飞的燕子？我会。燕尾多剪一小刀，风从下面一掠，那两根黑线就分开啦。",
	"原来那一颗是留给我的。林渡，劳你替我捎句话：我也回家了。"],
	["那管子坏了五年，她还真修好了。等今晚回去，我也得把晃悠的桌腿修一修。",
	"一块冰，还按鱼价？告诉他，等脚好了上桥来，帮我把鱼篓拎过去就两清。",
	"我年轻时总嫌绳尾碍事。你看，轮到我教孩子，还是把老师傅的话原样说了一遍。"],
	["一张票，两枚章。以后这种票我多留些，让人能陪着家人坐完最后几站。",
	"我就怕那罐茶受潮。明早头一壶给值过夜班的人，第二壶咱俩喝。",
	"那盏灯是我留的。最后下车的人也需要看清脚底下那一步。"]]
var cards := {}

static func key(i: int) -> String: return "echo_%d"%i
static func slot(id: String) -> int:
	if id.length()!=6 or not id.begins_with("echo_"): return -1
	return ["0","1","2"].find(id.right(1))

static func count(mask: int) -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)


# Map notes, conversations and handoffs share one interpretation of the
# two existing save bits. Finding a note alone never counts as delivering it.
static func carried(host, i: int) -> bool:
	return i>=0 and i<RESIDENTS.size() and bool(int(host.found_mail[host.current])&(1<<i))

static func delivered(host, i: int) -> bool:
	return carried(host,i) and bool(int(host.thanked_mail[host.current])&(1<<i))

static func pending(host, i: int) -> bool:
	return carried(host,i) and not delivered(host,i)

static func addressee(host, i: int) -> String:
	return str(host.data().npcs[RESIDENTS[i]].name)

static func step(host, i: int) -> String:
	if delivered(host,i): return "已送达"
	if carried(host,i): return "待送给"+addressee(host,i)
	if host.letters_known(i): return "已有线索"
	return "问问"+addressee(host,i)

static func errand(host, i: int) -> String:
	var who:=addressee(host,i)
	if delivered(host,i): return "回访"+who
	if carried(host,i): return "去找"+who+"送信"
	if host.letters_known(i): return "追踪回执"
	return "去找"+who+"问线索"

# Character-local fittings in metres, measured against the chest mesh.
# Each pin follows the existing breathing and dialogue animation; no extra
# skeleton, persistent process or collectible flag is needed.
const PIN_MESHES := [["Steam","Tern","Star"],["Pipes","Fish","Knot"],["Ticket","Ginkgo","Night"]]
const FIT := {
	"boss":[Vector3(.066,.245,-.176),Vector3(.198,.045,-1.)],
	"aqi":[Vector3(.048,.27,-.098),Vector3(.162,.289,-1.)],
	"gubo":[Vector3(.09,.36,-.138),Vector3(.258,.342,-1.)],
	"father":[Vector3(.078,.365,-.127),Vector3(.197,.318,-1.)],
	"shenheng":[Vector3(.078,.355,-.137),Vector3(.237,.286,-1.)],
	"mother":[Vector3(-.078,.36,-.104),Vector3(-.178,.376,-1.)],
	"worker":[Vector3(.048,.35,-.155),Vector3(-.057,.298,-1.)]
}
const PIN_FILE := "res://assets/v64/post/LetterPins.glb"
func pin(st,i:int) -> void:
	if not st.residents.has(RESIDENTS[i]) or not ResourceLoader.exists(PIN_FILE): return
	var actor:Node3D=st.residents[RESIDENTS[i]]
	var chest:=actor.get("_body") as Node3D
	var id:=str(actor.get("actor_id"))
	if not chest or not FIT.has(id) or chest.has_node("ReceiptPin"): return
	var art:=load(PIN_FILE) as PackedScene
	if not art: return
	var pins:=art.instantiate()
	var symbol:String=PIN_MESHES[st.location][i]
	var source:=pins.find_child(symbol,true,false) as MeshInstance3D
	if source and source.mesh:
		# Share the baked mesh only. Keep the imported scene and its owner tree intact.
		var selected:=MeshInstance3D.new()
		selected.mesh=source.mesh
		selected.name="ReceiptPin"
		selected.set_meta("symbol",symbol)
		selected.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		selected.visibility_range_end=9.
		selected.position=FIT[id][0]
		selected.basis=Basis.looking_at(FIT[id][1],Vector3.UP)
		chest.add_child(selected)
	pins.free()

func build(st, found: int, thanked := 0) -> void:
	cards.clear()
	for i in 3:
		if not st.anchors.has(key(i)): continue
		var at: Vector3 = st.anchors[key(i)]
		st.prop("res://assets/v64/post/CopperMail.glb",at)
		var signal_light: MeshInstance3D = st._mesh(at+Vector3(0,.84,0),Vector3(.24,.05,.26),Color("#daafff"),Basis.IDENTITY,true)
		signal_light.set_meta("v64_mutable",true)
		cards[i] = signal_light
		if found&(1<<i):
			collect(i)
			if thanked&(1<<i): pin(st,i)

func collect(i: int) -> void:
	if cards.has(i) and is_instance_valid(cards[i]): cards[i].hide()
