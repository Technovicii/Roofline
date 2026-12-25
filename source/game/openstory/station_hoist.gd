extends AnimatableBody3D
## A real passenger car, independent of the sealed medical crate lift.
## If a player steps beneath it during a descent the car goes back up.
## It never changes the player's transform, position or velocity.
const BASE := Vector3(7.82,.005,22.52)
const TOP := 3.6
const TRIP := 4.15
const DWELL := 6.0
var pilot: CharacterBody3D
var upper := false
var progress := 0.
var dwell := 0.
var power: Node3D
var director: Node
var _rides := 0
var _boarded := false
var _arriving := false

# A projected gliding footprint may use a stationary cabin. While rising
# or due to depart before touchdown it must not promise a fixed surface.
func safe_touchdown(seconds:float) -> bool:
	if progress<=0.:return not upper
	return upper and progress>=1. and dwell+maxf(seconds,0.)<DWELL

func trips() -> int:
	return _rides

func install(stage:Node3D, art:Node3D, signal_lamp:Node3D) -> void:
	name = "EastPassenger"
	set_meta(&"v64_footstep",1) # The passenger lift has a steel grating floor.
	position = BASE
	process_physics_priority = -12
	power = signal_lamp
	stage.add_child(self)
	stage.set_meta("east_lift_ready",Callable(self,"trips"))
	art.reparent(self,false)
	art.position = Vector3.ZERO
	var box := BoxShape3D.new()
	box.size = Vector3(3.559,.242,3.528)
	var c := CollisionShape3D.new()
	c.shape = box
	c.position.y = -.121
	add_child(c)
	var parent := stage.get_parent()
	if parent and parent.has_method("travel"):
		director = parent
		pilot = parent.get("p") as CharacterBody3D

func _physics_process(dt:float) -> void:
	if director and director.get("flow")!="play": return
	if not is_instance_valid(power) or not power.visible:
		_boarded = false
		_arriving = false
		dwell = 0.
		if progress!=0.:
			progress = 0.
			upper = false
			position = BASE
		return
	var below := false
	var riding := false
	if is_instance_valid(pilot):
		var relative := pilot.global_position-global_position
		below = absf(relative.x)<2.33 and absf(relative.z)<2.32 and relative.y<-.31
		riding = absf(relative.x)<1.58 and absf(relative.z)<1.56 and absf(relative.y)<.14 and pilot.is_on_floor()
		if absf(relative.x)>1.92 or absf(relative.z)>1.92 or absf(relative.y)>.43:
			_boarded = false
	if _arriving:
		if _boarded and riding: _rides += 1
		_arriving = false
		_boarded = false
	if below:
		# Reopen; don't start a new descent until the shaft is clear.
		upper = true
		dwell = 0.
		_boarded = false
	elif (upper and progress>=1.) or (not upper and progress<=0.):
		# Wait for a rider; don't send an empty cabin away from the player.
		if not upper and not riding:
			dwell = 0.
			return
		dwell += dt
		if (upper and dwell>DWELL) or (not upper and dwell>1.5):
			_boarded = not upper and riding
			upper = not upper
			dwell = 0.
		else:
			return
	progress = move_toward(progress,1. if upper else 0.,dt/TRIP)
	if progress>=1. and _boarded: _arriving = true
	position.y = lerpf(BASE.y,TOP,smoothstep(0.,1.,progress))
