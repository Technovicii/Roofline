extends RefCounted
## V7 / recovery tug cosmetic attachment. No clock, sensors, collisions or
## input. Hubs reuse the two existing rotation references; the signal uses
## exactly the pre-existing light material and responds to the same tint.
const GANNET: PackedScene = preload("res://assets/v7/wardens/gannet.glb")
const ENAMEL: Shader = preload("res://game/v7_gannet.gdshader")
static func install(shell: Node3D, light: StandardMaterial3D, hubs: Array[Node3D]) -> void:
	var arts := GANNET.instantiate() as Node3D
	var body := arts.find_child("GannetEnamel",true,false) as MeshInstance3D
	var strip := arts.find_child("GannetPulse",true,false) as MeshInstance3D
	var coat := ShaderMaterial.new()
	coat.shader = ENAMEL
	body.material_override = coat
	strip.material_override = light
	for label in ["GannetPort","GannetStarboard"]:
		var rim := arts.find_child(label,true,false) as MeshInstance3D
		var pivot := Node3D.new()
		pivot.name = label+"Bearing"
		pivot.transform = rim.transform
		var carrier := rim.get_parent()
		carrier.add_child(pivot)
		rim.owner = null
		rim.reparent(pivot,false)
		rim.transform = Transform3D.IDENTITY
		rim.material_override = coat
		hubs.append(rim)
	shell.add_child(arts)
