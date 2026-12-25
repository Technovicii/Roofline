extends RefCounted
## Incidental residents never issue a job or change the active compass.
## The lunch basket belongs to this visit and isn't saved as a quest.
const Cast = preload("res://game/v6_cast.gd")
const COOK := "station_cook"

static func build(s) -> void:
	var st=s.stage
	if s.current!=2 or not st.anchors.has(COOK) or not st.has_node("NightMeal"): return
	if st.residents.has(COOK): return
	var person: Dictionary=s.data().npcs[COOK]
	var actor:=Cast.make(person.model,"res://assets/v64/workers/He.glb")
	actor.set_district_role(&"workbench")
	actor.position=st.anchors[COOK]
	actor.rotation.y=atan2(.46,-.89)
	st.add_child(actor)
	st.residents[COOK]=actor
	var label:Label3D=st.sign(person.name,actor.position+Vector3.UP*(float(actor.get("height_m"))+.22),Color("#f9f5e9"),31)
	label.hide()
	st.marks[COOK]=label

static func talk(s) -> void:
	var meal=s.stage.get_node_or_null("NightMeal")
	if not is_instance_valid(meal): return
	s.nav.reached(COOK)
	s._face=COOK
	s.stage.face_resident(COOK,s.p.global_position)
	s._modal("dialog")
	s._portrait(COOK)
	var person:Dictionary=s.data().npcs[COOK]
	var words:="北楼值夜的还没吃上饭。走西边楼梯上车顶，滑过卷门，到橙色翼标那儿跳起来，张翼借热风落到接饭台。再往北跳，攀上楼顶，我就能把饭吊过去了。"
	if meal.served:
		words="给北楼值夜的每人一份。我儿子那碗有两只蛋。他要问起，你可得说，大家都有两只。"
	elif meal.rolling:
		words="篮子滑出去了。别急着走，等它靠上北楼，看那块餐牌。"
	elif meal.ordered:
		words="接饭台的牌子翻了，我看到了。不用再上餐车，踩东边那五只箱子回台，向北跳，抓住楼沿再翻上去。"
	s.ui.dialog(person.name,person.role,words,[{"label":"继续探索","action":s.resume,"strong":true}])
