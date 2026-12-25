extends RefCounted
## At most one external sleeve is displayed. Remaining cargo is always kept by
## the task state. Neither this mount nor any artwork owns a collision shape.
const FILES := [
	["CountSheets","WaterKey","FoldedRed"],
	["FerryPass","BuoyKit","ColdStore"],
	["","DoctorBag",""]]
const LABELS := [
	["名册副页","备用水阀","红伞"],
	["七号船牌","救生圈","保险丝"],
	["","药箱",""]]
const MOUNT := Vector3(0.,-.202,.147)
const FIT := Vector3(.73,.84,1.)
const ROUND_FIT := Vector3(.73,.73,1.)

## The back of a pack dips through a shoulder roll. Compress the sleeve on
## its own buckle only if that roll brings the low corner to the floor. Uses
## the presented pose, never changing the rig's joints or motor geometry.
class Webbing extends Node:
	var wearer: Node3D
	var sleeve: Node3D
	var pack: Node3D
	var latch: Vector3
	var low: Vector3
	var high: Vector3
	var tucked := false

	func fit(body: Node3D, garment: Node3D, item: Node3D) -> void:
		name = "Webbing"
		process_priority = 15
		process_mode = Node.PROCESS_MODE_PAUSABLE
		wearer = body
		pack = garment
		sleeve = item
		latch = sleeve.position
		low = Vector3.INF
		high = -Vector3.INF
		var inverse := pack.global_transform.affine_inverse()
		for obj in sleeve.find_children("*","MeshInstance3D",true,false):
			var part := obj as MeshInstance3D
			var box := inverse*part.global_transform*part.get_aabb()
			low = low.min(box.position)
			high = high.max(box.end)
		item.add_child(self)

	func _process(_dt: float) -> void:
		if not sleeve.is_visible_in_tree(): return
		var pose := wearer.global_transform.affine_inverse()*pack.global_transform
		var down := -pose.basis.z.y
		if down<.42 and not tucked: return
		var pressure := .0
		if down>=.42:
			var x := pose.basis.x.y
			var y := pose.basis.y.y
			var h := pose.origin.y+minf(x*low.x,x*high.x)+minf(y*low.y,y*high.y)-down*high.z
			pressure = clampf((.005-h)/down,.0,.078)
		tucked = pressure>.0001
		sleeve.position = latch - Vector3.BACK*pressure

static func choose(d: int, flags: Array, tracked: int, carrying_trial: int) -> int:
	if d<0 or d>=FILES.size(): return -1
	if carrying_trial in [1,2] and not str(FILES[d][carrying_trial]).is_empty(): return carrying_trial
	for i: int in [tracked,1,2,0]:
		if i not in [0,1,2] or i>=flags.size(): continue
		if (int(flags[i])&5)==1 and FILES[d][i]!="": return i
	return -1

static func attach(rig: Node3D, d: int, i: int) -> Node3D:
	if not is_instance_valid(rig) or d<0 or d>=FILES.size() or i not in [0,1,2]: return null
	var asset: String = FILES[d][i]
	if asset.is_empty(): return null
	var pack: Node3D = rig.get("bag")
	if not is_instance_valid(pack): return null
	# This identity-local leaf shares the interpolated pose rendered at high
	# refresh rates. The rig itself stays authoritative to the character motor.
	var mount := pack.get_node_or_null("Garment")
	if mount==null: mount = pack
	var scene_path := "res://assets/v64/post/%s.glb"%asset
	if not ResourceLoader.exists(scene_path): return null
	var scene := load(scene_path) as PackedScene
	if scene==null: return null
	var sleeve := scene.instantiate() as Node3D
	sleeve.name = "Dispatch"+asset
	mount.add_child(sleeve)
	sleeve.position = MOUNT
	sleeve.scale = ROUND_FIT if asset in ["BuoyKit","WaterKey"] else FIT
	Webbing.new().fit(rig,mount,sleeve)
	return sleeve
