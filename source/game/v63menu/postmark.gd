extends Control
## A tiny district engraving for the open-world selector. Drawn once at the
## displayed size. The icon has no input region or animation processing.
var _district := 0
var _tint := Color("ffc78c")

func _init() -> void:
	custom_minimum_size = Vector2(78,48)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

func set_district(i: int, tint: Color) -> void:
	_district = clampi(i,0,2)
	_tint = tint
	queue_redraw()

func _path(points: Array, opacity:=1.0, width:=1.3) -> void:
	var buf := PackedVector2Array()
	for i in range(0,points.size(),2):
		buf.append(Vector2(points[i],points[i+1]))
	draw_polyline(buf,Color(_tint,opacity),width,true)

func _solid(points: Array, opacity: float) -> void:
	var buf := PackedVector2Array()
	for i in range(0,points.size(),2):
		buf.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(buf,Color(_tint,opacity))

func _draw() -> void:
	var f := minf(size.x/78.0,size.y/48.0)
	if f<=0.0: return
	draw_set_transform((size-Vector2(78,48)*f)*.5,0.,Vector2.ONE*f)
	# A shared baseline unifies three differently shaped landmarks.
	_path([2,42,76,42],.72)
	match _district:
		0: _bells()
		1: _crane()
		_: _terminal()

func _bells() -> void:
	draw_circle(Vector2(55,16),11,Color(_tint,.14),true,-1,true)
	draw_circle(Vector2(55,16),7,Color(_tint,.48),true,-1,true)
	# Awnings, clock tower, pennant.
	_solid([5,42,5,30,11,23,27,23,27,42],.13)
	_path([3,31,10,23,27,23,27,42],.8)
	_path([5,42,5,31,27,31])
	_path([8,31,8,42,22,42,22,31],.72)
	for x in [11,18]:
		_path([x,30,x+3,24],.68,2.2)
	_path([43,27,56,21,66,26,73,26,73,42],.53)
	_path([49,42,49,31,60,31,66,36,66,42],.91)
	_path([53,38,60,38],.64,1.8)
	_solid([27,42,27,17,35,8,43,17,43,42],.17)
	_path([27,42,27,18,43,18,43,42])
	_path([24,18,35,7,46,18,24,18])
	_path([35,7,35,2])
	_solid([35,2,45,4,35,6],.95)
	draw_arc(Vector2(35,25),4,0,TAU,20,Color(_tint,.96),1.4,true)
	_path([35,22,35,25,38,25],1.,1.)
	_path([32,42,32,35,35,32,38,35,38,42],.9)

func _crane() -> void:
	draw_circle(Vector2(14,18),10,Color(_tint,.16),true,-1,true)
	draw_circle(Vector2(14,18),6.5,Color(_tint,.47),true,-1,true)
	_solid([3,39,3,33,9,30,17,30,17,39],.32)
	_solid([18,39,18,35,36,35,36,39],.22)
	# Braced harbor gantry.
	_path([17,42,26,21,32,21,40,42],1.,1.8)
	_path([20,34,37,34,24,24,34,24,20,34],.71)
	_path([16,21,16,17,25,13,62,4,64,7,32,21,16,21],1.)
	_path([17,17,23,20,27,13,34,19,39,10,45,14,50,7,55,10],.72,1.1)
	_solid([23,20,25,14,32,14,32,20],.8)
	_path([61,8,61,21,59,23,61,25,63,23],.94)
	# Passenger launch and wake.
	_solid([43,34,76,34,71,39,48,39],.79)
	_path([47,34,51,28,64,28,68,34])
	_path([54,31,59,31,62,31],1.,1.5)
	_path([7,45,23,45,25,45],.34,1.)
	_path([43,45,64,45],.56,1.)

func _terminal() -> void:
	draw_circle(Vector2(56,13),10,Color(_tint,.19),true,-1,true)
	draw_circle(Vector2(56,13),6,Color(_tint,.49),true,-1,true)
	# Twin tracks mirror the station roof. Leave the arch open at the feet.
	_path([6,42,6,29,15,29,15,42,15,29,8,35],.66)
	_path([63,42,63,29,73,29,73,42,73,29,65,35],.66)
	_path([21,42,21,29,21,26,27,14,39,9,51,14,57,26,57,42],.48)
	draw_arc(Vector2(39,31),22,PI,TAU,36,_tint,1.9,true)
	draw_arc(Vector2(39,31),17,PI,TAU,36,Color(_tint,.74),1.3,true)
	for i in range(1,6):
		var radial := Vector2.from_angle(PI+PI*float(i)/6.)
		draw_line(Vector2(39,31)+radial*17.,Vector2(39,31)+radial*22.,Color(_tint,.75),1.2,true)
	_path([17,42,17,31,61,31,61,42],1.)
	_path([25,42,25,32,53,32,53,42],.66)
	_path([26,46,35,34,43,34,52,46],.92)
	_path([33,38,45,38],.72,1.2)
	_path([36,21,39,18,42,21,42,29,36,29,36,21],.8)
	_path([39,15,39,8,39,2],.78)
	_path([68,20,71,18,73,19,76,17],.74)
