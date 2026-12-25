extends RefCounted
## One physical prop changes hands. No collisions, extra prompt, clock,
## ownership bit or task trigger. The two separate pilot lamps stay put.
const TRAY := "res://assets/v64/post/EmptyTray.glb"
var job: int
var cargo: Node3D
var dock: Node3D
var tray: Node3D
var _origin: Vector3
var _unfolded := false

func _visual_only(node: Node3D) -> bool:
	if not is_instance_valid(node) or node is CollisionObject3D: return false
	if not node.find_children("*","CollisionObject3D",true,false).is_empty(): return false
	return not node.find_children("*","MeshInstance3D",true,false).is_empty()

func bind(index: int, parcel: Node3D, receiver: Node3D) -> void:
	if not _visual_only(parcel) or not _visual_only(receiver): return
	if not parcel.get_parent() or parcel.get_parent()!=receiver.get_parent(): return
	if not ResourceLoader.exists(TRAY): return
	var scene := load(TRAY) as PackedScene
	if not scene: return
	tray = scene.instantiate() as Node3D
	if not _visual_only(tray):
		if is_instance_valid(tray): tray.free()
		return
	job = index
	cargo = parcel
	dock = receiver
	_origin = cargo.position
	# On the noodle roof an authored canopy opens, not a second folded
	# parasol. Leave its hook, glint timing and the answering window alone.
	_unfolded = cargo.name.ends_with("_Parasol")
	tray.transform = cargo.transform
	tray.name = "DispatchTray"
	tray.hide()
	cargo.get_parent().add_child(tray)

func sync(flags: Array, rehearsal: int, leg: int) -> void:
	if not is_instance_valid(tray) or not is_instance_valid(dock) or not is_instance_valid(cargo): return
	if job>=flags.size(): return
	# Active practice temporarily restages this pair, not a second request.
	# Another district or a restart settles from the real receipt alone.
	var real := int(flags[job])
	var phase := 2 if real&4 else (1 if real&1 else 0)
	if rehearsal==job and leg in [0,1]: phase=leg
	var moved := phase==2 and not _unfolded
	var target := dock.position if moved else _origin
	if cargo.position!=target:
		cargo.hide()
		cargo.position = target
		cargo.reset_physics_interpolation()
	dock.visible = not moved
	tray.visible = phase!=0
	cargo.visible = phase==0 or moved
