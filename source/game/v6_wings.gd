extends Node3D
## R-03 昼燕。只有 Blender 机身与两翼；飞行判定归剧情导演。
## 作为 runner.spine 的子节点添加。关闭时不绘制，不更新，也不占用碰撞层。
const KIT := preload("res://assets/v6/skins/wings.glb")
var deployed := false
var extension := 0.0
var _left: Node3D
var _right: Node3D
var _cycle := 0.0
var _runner: Node

func _ready() -> void:
	name = "R03FlightRig"
	_runner = get_parent()
	while _runner and not _runner.has_method("set_flight_pose"):
		_runner = _runner.get_parent()
	position = Vector3(0,.284,.215)
	var rig := KIT.instantiate()
	add_child(rig)
	_left = rig.find_child("Port",true,false)
	_right = rig.find_child("Starboard",true,false)
	extension = 0.
	visible = false
	set_process(deployed)

func _exit_tree() -> void:
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",false)

## On chapter cuts do not carry half of the folding animation into
## the new location. Normal in-air release still folds over 0.24 s.
func stow() -> void:
	deployed = false
	extension = 0.
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",false)
	hide()
	set_process(false)

func set_deployed(value: bool) -> void:
	if not value and is_inside_tree() and get_tree().paused:
		stow()
		return
	if deployed == value:
		return
	deployed = value
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",value)
	set_process(true)
	if value: show()

func _process(delta: float) -> void:
	if not deployed and extension <= 0.:
		hide()
		set_process(false)
		return
	if get_tree().paused: return
	show()
	_cycle = fposmod(_cycle + delta*5.6,TAU)
	extension = move_toward(extension,1.0 if deployed else 0.0,delta * (3.2 if deployed else 4.2))
	var k := smoothstep(0.0,1.0,extension)
	# Unfold back and outward about the two root hinges. A small gust
	# flattens the dihedral on alternate sides without flexing the mount.
	var twist := sin(_cycle)*.014*k
	rotation.x = -.037 + .34*(1.-k) - k*get_parent().rotation.x
	for side in [-1.0,1.0]:
		var leaf := _left if side < 0 else _right
		leaf.rotation = Vector3(.015*cos(_cycle*1.7)*k,-side*.87*(1.-k),side*(.097*k-1.05*(1.-k))+twist)
		leaf.scale = Vector3(.06+.94*k,.23+.77*k,.10+.90*k)
	visible = extension > 0.0
