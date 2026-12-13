extends RefCounted
## Blender set dressing for the scripted interactions. Mesh geometry is
## imported from YanhuiRelics.glb. There is no procedural visual fallback.
const LIB := "res://assets/v6/relics/YanhuiRelics.glb"
const MAP := [
	["Breakfast","Letter","Letter"],
	["Flowers","StationSign","Archive"],
	["","",""],
	["","","Recorder"],
	["Archive","Archive","Archive","Archive"],
	["StationSign","Tape",""],
	["Flowers","StationSign","Archive","Breakfast",""],
	["","",""],
	["Archive","Letter"],
	["Recorder","Letter","StationSign"]
]
static var models: Dictionary = {}

static func _cache() -> void:
	if not models.is_empty() or not ResourceLoader.exists(LIB): return
	var source := load(LIB) as PackedScene
	if not source: return
	var node:=source.instantiate()
	for c in node.find_children("*","MeshInstance3D",true,false):
		if c.mesh: models[str(c.name)] = c.mesh
	node.free()

static func for_beat(chapter: int, beat: int) -> Node3D:
	if chapter<0 or chapter>=MAP.size() or beat<0 or beat>=MAP[chapter].size(): return null
	var name: String=MAP[chapter][beat]
	if name.is_empty(): return null
	_cache()
	if not models.has("Table") or not models.has(name): return null
	var root:=Node3D.new()
	root.name="BlenderProp"+name
	for part in ["Table",name]:
		var mi:=MeshInstance3D.new()
		mi.name=part
		mi.mesh=models[part]
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end=54.
		mi.visibility_range_end_margin=3.
		root.add_child(mi)
	return root
