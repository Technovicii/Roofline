extends SceneTree
## Route-neutral mirrored entrances. Start with the closer side in XZ.
## Once marked, labels and pin positions do not switch as the courier moves.
const Harbor = preload("res://game/openstory/harbor.gd")
const Director = preload("res://game/openstory/director.gd")
const Stage = preload("res://game/openstory/stage.gd")
const Cases = preload("res://game/openstory/cases.gd")
var checks:=0
var failures:=0

func verify(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func _initialize() -> void: go.call_deferred()

func go() -> void:
	var s:=Director.new()
	s.districts=Cases.districts()
	s.current=1
	s.stage=Stage.new()
	s.p=CharacterBody3D.new()
	root.add_child(s.p)
	var harbor:=Harbor.new()
	var guide:Dictionary=harbor.guidebook()
	s.stage.set_meta("v64_guidebook",guide)
	s.stage.anchors=Harbor.MOORINGS.duplicate(true)
	s.nav.bind(s)
	for id in ["echo_1","harbor_vista_1"]:
		if not guide[id].has("alternate"):
			verify(false,"missing partner "+id)
			continue
		var west:Dictionary=guide[id]
		var east:Dictionary=guide[id].alternate
		for entrance in [west,east]:
			s.nav.reset()
			s.p.global_position=entrance.via+Vector3(0.,17.,5.)
			s.nav.focus(id,s.stage.anchors[id])
			var advice:Dictionary=s.nav.advise(id)
			verify(advice.via==entrance.via and advice.via_name==entrance.via_name,"same bank")
			verify(advice.approach==entrance.approach and advice.skill==west.skill,"merged text/technique")
			s.nav.pin_access()
			verify(s.nav.custom==entrance.via and s.nav.override=="@via","access point")
			s.p.global_position=Vector3(-entrance.via.x,0.,entrance.via.z)
			s.nav._release_pin()
			verify(s.nav.title("@via")==entrance.via_name and s.nav.advise(id).via==entrance.via and s.nav.custom==entrance.via,"same sign across bisector")
			s.p.global_position=entrance.via+Vector3.UP*7.
			s.nav._release_pin()
			verify(s.nav.override=="@via","floor above does not count")
			s.p.global_position=entrance.via+Vector3.UP*.12
			s.nav._release_pin()
			verify(s.nav.override==id and s.nav.current_position(id)==s.stage.anchors[id],"walk to the site after at entrance")
		s.nav.reset()
		s.p.global_position=Vector3.ZERO
		verify(s.nav.advise(id).via==west.via,"stable on equal distance")
		verify(guide[id].via_name==west.via_name and guide[id].via.x<0.,"no mutation")
	s.stage.free()
	s.p.free()
	s.free()
	print("V64_ENTRANCES ",checks-failures,"/",checks)
	quit(1 if failures else 0)
