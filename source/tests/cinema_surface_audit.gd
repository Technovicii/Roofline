extends "res://tests/v64_pilot.gd"
## F5 entry and live material bindings. No request to load any new texture
## directly: every texture reported here must already be on a real surface.
const FOLDER="res://assets/cinema/surfaces/"
var rows:Dictionary={}
var found:Dictionary={}
var mats:Dictionary={}
var slots:int=0
func _initialize()->void:run.call_deferred()
func add(texture:Variant,slot:String,owner:Node)->void:
	if not texture is Texture2D:return
	var path:String=texture.resource_path
	if not path.begins_with(FOLDER):return
	var id:=path.get_file()
	if not found.has(id):found[id]={}
	found[id][str(owner.name)+":"+slot]=true
	slots+=1

func collect(m:Material,owner:Node)->void:
	if not m or mats.has(m.get_instance_id()):return
	mats[m.get_instance_id()]=true
	if m is ShaderMaterial:
		if m.shader:
			for key in m.shader.get_shader_uniform_list():
				if key.type==TYPE_OBJECT:add(m.get_shader_parameter(key.name),key.name,owner)
	elif m is BaseMaterial3D:
		for key in m.get_property_list():
			if key.type==TYPE_OBJECT:add(m.get(key.name),key.name,owner)
	if m.next_pass:collect(m.next_pass,owner)

func inspect(i:int)->void:
	found={};mats={};slots=0
	for obj in story.stage.find_children("*","GeometryInstance3D",true,false):
		var g:=obj as GeometryInstance3D
		if not g or not g.is_visible_in_tree():continue
		collect(g.material_overlay,g)
		if g.material_override:
			collect(g.material_override,g)
		elif g is MeshInstance3D and g.mesh:
			for slot in g.mesh.get_surface_count():collect(g.get_active_material(slot),g)
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			for slot in g.multimesh.mesh.get_surface_count():collect(g.multimesh.mesh.surface_get_material(slot),g)
	var sets:Array=[["grey","cobble"],["brick","oxide"],["brick","oxide"]]
	for pack in sets[i]:
		for channel in ["diff","nor_gl","rough"]:
			var expected:String=pack+"_"+channel+".jpg"
			check(found.has(expected),"Active surface "+expected)
	var bindings:Dictionary={}
	for id in found:bindings[id]=found[id].keys()
	rows[i]=bindings
	print("SURFACES_BOOK ",i," mesh_layers=",mats.size()," slot_count=",slots," ",JSON.stringify(bindings))

func run()->void:
	await launch_game()
	game.settings.options.quality=2
	game.settings.options.reduced_motion=false
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	for i in 3:
		if not OS.get_environment("DISTRICT").is_empty() and OS.get_environment("DISTRICT")!=str(i):continue
		if not await visit(i):continue
		await ticks(49)
		inspect(i)
	var filename:=OS.get_environment("CINEMA_SURFACE_AUDIT")
	if not filename.is_empty():
		var out:=FileAccess.open(filename,FileAccess.WRITE)
		out.store_string(JSON.stringify(rows,"  ")+"\n")
		out.close()
	await report("CINEMA_SURFACE_AUDIT")
