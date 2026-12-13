extends Node3D
## Only this fixed ring of buildings exists. A full lap through the pool
## rebases all positions, never the run distance or the character's velocity.
const Route = preload("res://game/escape/route.gd")
const Roof = preload("res://game/escape/roof.gd")
const COUNT := 12
const BACK := 3
const REBASE := 384
const SIZE := Route.LENGTH
var base := 0
var head := 0
var code := 0
var hard := false
var pool: Array[Roof] = []
var city: Node
var refills := 0
var shifts := 0
var max_fill_us := 0

func setup(source: Node,economy: bool) -> void:
	city = source
	name = "Skyway"
	var mats := Roof.materials(city)
	var cube := BoxMesh.new()
	for j in COUNT:
		var slot := Roof.new()
		slot.name = "Roof%02d"%j
		add_child(slot)
		slot.init(mats,cube)
		pool.append(slot)
	add_to_group(&"roofline_detail_profile")
	set_low_spec(economy)

func set_low_spec(economy: bool) -> void:
	for slot in pool: slot.detail(city,economy)

func start(number: int,tight: bool) -> void:
	code = number
	hard = tight
	base = 0
	head = 0
	refills = 0
	shifts = 0
	for j in range(-BACK,COUNT-BACK): _fill(j)
	max_fill_us = 0

func _fill(n: int) -> void:
	var t := Time.get_ticks_usec()
	pool[posmod(n,COUNT)].fill(Route.make(code,n,hard),base-n*SIZE,code)
	max_fill_us = maxi(max_fill_us,Time.get_ticks_usec()-t)
	refills += 1

func current(n: int) -> Roof:
	var slot := pool[posmod(n,COUNT)]
	return slot if slot.index==n else null

func advance(runner: CharacterBody3D,metres: float) -> void:
	var index := floori(metres/SIZE)
	while head<index:
		head += 1
		_fill(head+COUNT-BACK-1)
	if -runner.global_position.z>=REBASE and runner.state in ["sprint","run","walk","idle","slide","roll"] and runner.is_on_floor():
		base += REBASE
		shifts += 1
		for roof in pool:
			roof.position.z += REBASE
			roof.reset_physics_interpolation()
		runner.offset_run_origin(Vector3.BACK*REBASE)

func ahead(metres: float) -> Array:
	var cues := []
	var n := floori(metres/SIZE)
	for i in range(n,n+3):
		var roof := current(i)
		if roof==null: continue
		for e in roof.plan.events:
			if e.done or e.end+i*SIZE<metres-.28: continue
			if e.z+i*SIZE-metres>36.: return cues
			cues.append([e,e.z+i*SIZE-metres,i])
			if cues.size()==3: return cues
	return cues
