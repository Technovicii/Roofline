extends Control
## Printed example of the actual parcel. The relief is a Blender product
## render, not a new viewport or a second 3D model inside the running street.
const Cases = preload("res://game/openstory/courier_case.gd")
const CLOSING := [
	["已报数","已接通","已撑开"],
	["已引航","已系牢","已换好"],
	["","已送达",""]]
var proof: Texture2D
var closed := false
var ink := Color("#edc584")
var _seal := .0

static func receipt(district: int, job: int, data: Dictionary, signed_off: bool) -> Dictionary:
	if district not in [0,1,2] or job not in [0,1,2]: return {}
	var file: String = Cases.FILES[district][job]
	if file=="": return {}
	var path := "res://assets/v64/post/art/%s.png"%file
	if not ResourceLoader.exists(path): return {}
	var title: String = Cases.LABELS[district][job]
	var task: Dictionary = data.tasks[job]
	var contact: String = data.npcs[["coordinator","optional_npc","optional_npc2"][job]].name
	return {
		"signed":signed_off,
		"head":title+"    /    "+(str(CLOSING[district][job]) if signed_off else str(task.b_name)),
		"ribbon":("已交接" if signed_off else "已取件")+"    ·    "+contact+"的委托    /    "+str(task.title),
		"path":path,
		"label":title}

func setup(fields: Dictionary, still: bool) -> void:
	name = "DeskPrint"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(144.,144.)
	size_flags_vertical = SIZE_SHRINK_CENTER
	proof = load(str(fields.path)) as Texture2D
	closed = fields.signed
	if closed:
		ink = Color("#99ead3")
		if still: _seal = 1.
		else:
			var press := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			press.tween_interval(.085)
			press.tween_method(_ink_stamp,.0,1.,.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _ink_stamp(progress: float) -> void:
	_seal = progress
	queue_redraw()

func _draw() -> void:
	var mid := size*.5
	var r := minf(size.x,size.y)*.5
	draw_circle(mid,r*.927,Color("#1c353f"),true,-1.,true)
	draw_arc(mid,r*.917,.0,TAU,72,Color("#405860"),1.,true)
	# Four press registration corners and a soft, short studio shadow.
	for sign_x in [-1.,1.]:
		for sign_y in [-1.,1.]:
			var corner := mid+Vector2(sign_x,sign_y)*(r-4.)
			draw_line(corner,corner-Vector2(sign_x,0)*10.,Color("#53707a"),1.,true)
			draw_line(corner,corner-Vector2(0,sign_y)*10.,Color("#53707a"),1.,true)
	if proof:
		var bounds := Rect2(Vector2.ONE*6.,size-Vector2.ONE*12.)
		draw_texture_rect(proof,Rect2(bounds.position+Vector2(2.,5.),bounds.size),false,Color(.0,.0,.0,.27))
		draw_texture_rect(proof,bounds,false)
	if _seal>.001:
		var q := Vector2(size.x-18.,size.y-18.)
		var radius := 17.*lerpf(1.28,1.,_seal)
		var pigment := Color(ink,_seal)
		draw_circle(q,radius,Color(.06,.18,.20,_seal),true,-1.,true)
		draw_arc(q,radius*.90,0.,TAU,36,pigment,1.8,true)
		var points := PackedVector2Array([q+Vector2(-.48,-.02)*radius,q+Vector2(-.16,.30)*radius,q+Vector2(.43,-.30)*radius])
		draw_polyline(points,pigment,2.7,true)
