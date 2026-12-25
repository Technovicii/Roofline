extends RefCounted
## Match the exact textured surfaces, not the shared imported material.
## The station's sign states, food delivery and train retain their owners.
const Night = preload("res://game/openstory/vista/nightshift.gdshader")
const PIECES := {
	"Shift_Repertory":0, "Moving_Starlight":4,
	"RailDiner_FourDoors":1, "RailDiner_BlueLine":1,
	"Moving_MealBowls":2, "RailDiner_Mess":3
}
const KEYS := {"Enamel and linen":0,"Brushed alloy":1,"Weathered larch":2,
	"Filament !":3,"Filament ~":3}
var slots := []
var enabled := false
var wet_slots := []
var film_enabled := false
var district:Node3D
var cabinet:Node3D
var feed:Node3D
var witnesses:Array[ShaderMaterial]=[]

func bind(stage:Node3D)->void:
	district=stage
	for piece in PIECES:
		var n:=stage.find_child(piece,true,false) as MeshInstance3D
		if not n or not n.mesh or n.material_override!=null:continue
		var k:int=PIECES[piece]
		for slot in n.mesh.get_surface_count():
			if n.get_surface_override_material(slot)!=null:continue
			var source:=n.mesh.surface_get_material(slot) as StandardMaterial3D
			if not source or not KEYS.has(source.resource_name):continue
			var kind:int=KEYS[source.resource_name]
			if kind==2 and not (source.albedo_texture and source.normal_texture):continue
			if kind!=2 and source.albedo_texture:continue
			if piece=="RailDiner_BlueLine" and kind!=2:continue
			if k==4 and kind!=3:continue
			if kind==3 and not source.emission_enabled:continue
			var m:=ShaderMaterial.new()
			m.shader=Night
			m.set_shader_parameter("venue",k)
			m.set_shader_parameter("finish",kind)
			if kind==2:
				m.set_shader_parameter("timber",source.albedo_texture)
				m.set_shader_parameter("grooves",source.normal_texture)
			if kind==3:
				var amber:=source.resource_name=="Filament !"
				m.set_shader_parameter("filament",Vector3(1.,.676,.327) if amber else Vector3(1.,.817,.582))
				m.set_shader_parameter("balance",.895 if amber else .79)
			slots.append([n,slot,m])

# Survey IDs and surface slots from station_terminal and StationRing only.
# Ground views reuse imported PBR images. Do not assign the same material
# globally; the old quarter and the other buildings use that aggregate too.
const RAIN_SURFACES := {
	"Esplanade":[0,["Quay grit","Pitted render"]],
	"Tramway_05":[1,["Quay grit","Pitted render"]],
	"Court_NorthWest_00":[2,["Pitted render"]],
	"TeaCourt_Stalls":[3,["Pitted render","Brushed alloy"]],
	"TeaCourt_Arcade":[4,["Filament ~","Enamel and linen"]],
	"LastLocal":[5,["Brushed alloy","Filament o"]],
	"LastGlass":[6,["Wet lacquer"]],
}
const COAT := ["Quay grit","Pitted render","Brushed alloy","Filament o","Filament ~","Enamel and linen","Wet lacquer"]

func _bind_rain()->void:
	if not is_instance_valid(district):return
	var wet:=load("res://game/openstory/vista/rainline.gdshader") as Shader
	var window:=load("res://game/openstory/vista/coach_window.gdshader") as Shader
	if not wet or not window:return
	feed=district.find_child("Restored2",true,false) as Node3D
	for piece in RAIN_SURFACES:
		var n:=district.find_child(piece,true,false) as MeshInstance3D
		if piece=="Court_NorthWest_00":
			var roof:=district.find_child("NorthWorksSaltRoof",true,false) as MeshInstance3D
			if roof and roof.mesh and roof.mesh.surface_get_material(0) is StandardMaterial3D:
				n=roof
		if not n or not n.mesh or n.material_override!=null:continue
		var place:int=RAIN_SURFACES[piece][0]
		var names:Array=RAIN_SURFACES[piece][1]
		for slot in n.mesh.get_surface_count():
			if n.get_surface_override_material(slot)!=null:continue
			var source:=n.mesh.surface_get_material(slot) as StandardMaterial3D
			if not source or source.resource_name not in names:continue
			var kind:=COAT.find(source.resource_name)
			if kind<0:continue
			if kind==1 and not (source.albedo_texture and source.normal_texture):continue
			if kind==0 and not source.albedo_texture:continue
			if kind>=2 and source.albedo_texture:continue
			if kind in [3,4] and not source.emission_enabled:continue
			var m:=ShaderMaterial.new()
			if place==6:
				m.shader=window
			else:
				m.shader=wet
				m.set_shader_parameter("place",place)
				m.set_shader_parameter("coat",kind)
				if kind<=1:m.set_shader_parameter("patina",source.albedo_texture)
				if kind==1:m.set_shader_parameter("slab",source.normal_texture)
			if place in [0,6]:witnesses.append(m)
			wet_slots.append([n,slot,m])

# One thin, opaque, west-facing Blender batch on the closed side of
# the 21:42. No geometry on the station side, interior, or playable roof.
# Even the deepest stamped part sits 11.5 mm inside the existing contact.
func _fit_hatches()->void:
	if not is_instance_valid(district):return
	var train:=district.find_child("LastLocal",true,false) as MeshInstance3D
	if not train:return
	var model:=load("res://assets/v64/station/WestService.glb") as PackedScene
	var enamel:=load("res://game/openstory/vista/enamel.gdshader") as Shader
	if not model or not enamel:return
	var shell:=model.instantiate() as Node3D
	if not shell:return
	var detail:=shell as MeshInstance3D
	if not detail:detail=shell.find_child("AftSheet_2142",true,false) as MeshInstance3D
	if not detail or not detail.mesh or detail.mesh.get_surface_count()!=1:
		shell.free()
		return
	var paint:=ShaderMaterial.new()
	paint.shader=enamel
	detail.material_override=paint
	detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	detail.visibility_range_end=52.
	detail.visibility_range_end_margin=4.
	if shell!=detail:shell.name=&"LocalTrim_2142"
	train.add_child(shell)
	cabinet=shell

# Observe the actual lamp group, never chapter flags, save state or controls.
# Release the one observer on any tier downgrade or before leaving the map.
func _catch_light()->void:
	if not film_enabled or not is_instance_valid(feed):return
	var on:=feed.is_visible_in_tree()
	for m in witnesses:m.set_shader_parameter("powered",on)

# Keep the legacy night treatment on all non-economy profiles. The wet
# high-detail surfaces are only allocated on first cinema use. Neither
# group stomps another system's override or the original shared resource.
func finish(use:bool,cinema:=false)->void:
	if use!=enabled:
		enabled=use
		_apply(slots,enabled)
	var light:=use and cinema
	if film_enabled==light:return
	film_enabled=light
	if film_enabled and wet_slots.is_empty():_bind_rain()
	if film_enabled and not is_instance_valid(cabinet):_fit_hatches()
	if is_instance_valid(cabinet):cabinet.visible=film_enabled
	if is_instance_valid(feed):
		if film_enabled:
			if not feed.visibility_changed.is_connected(_catch_light):feed.visibility_changed.connect(_catch_light)
			_catch_light()
		elif feed.visibility_changed.is_connected(_catch_light):
			feed.visibility_changed.disconnect(_catch_light)
	_apply(wet_slots,film_enabled)

# Keep the fitting on the original train for exact transform inheritance.
# A normal profile change only hides it. A view-layer teardown is stronger:
# it must also free the fitting when this same district gets remounted.
func release()->void:
	finish(false)
	if is_instance_valid(cabinet):cabinet.free()
	cabinet=null

func _apply(bindings:Array,use:bool)->void:
	for binding in bindings:
		var node=binding[0]
		if not is_instance_valid(node):continue
		var old:Material=node.get_surface_override_material(binding[1])
		if use and old==null:node.set_surface_override_material(binding[1],binding[2])
		elif not use and old==binding[2]:node.set_surface_override_material(binding[1],null)
