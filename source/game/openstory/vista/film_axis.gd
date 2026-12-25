extends RefCounted
## The legacy weather setup runs before the story's sky is mounted.
## Copy the district's authoritative light axis to its existing camera,
## not the other way round: the sky plate and water are already aligned.
const SCATTER := [.328,.376,0.]
var _traits: Array = []
var _glass: ShaderMaterial
var _drift: MultiMeshInstance3D
var _gain := .0

func negative(_i:int,base:Dictionary)->Dictionary:
	return base

func expose(v)->void:
	pin(v)

# The host also configures these materials on a weather/quality change.
# Unpin only the values still owned by this shot, never a later host edit.
func _write(mat:ShaderMaterial,name:String,to:Variant)->void:
	var old:Variant=mat.get_shader_parameter(name)
	_traits.append([mat,name,old,to])
	mat.set_shader_parameter(name,to)

func _refreshed()->bool:
	return _glass!=null and not is_equal_approx(float(_glass.get_shader_parameter("scatter")),_gain)

func release()->void:
	var fresh:=_refreshed()
	for t in _traits:
		# Host configure() always rewrites the whole lens, even when it
		# sets a parameter to our value. AIR gets replaced only if visible.
		if fresh and (t[0]==_glass or (is_instance_valid(_drift) and _drift.visible)): continue
		if t[0].get_shader_parameter(t[1])==t[3]:
			t[0].set_shader_parameter(t[1],t[2])
	_traits.clear()
	_glass=null
	_drift=null

func update(v)->void:
	# A weather toggle can reconfigure the host lens between two checks.
	if _refreshed():
		pin(v)

func pin(v)->void:
	release()
	var i:int=v._region
	var c=v._world.cinema
	var dir:Vector3=v._star
	_glass=c.glass
	_drift=c.drift
	_gain=SCATTER[i]
	_write(c.glass,"sun_direction",dir)
	_write(c.glass,"scatter",SCATTER[i])
	_write(c.glass,"scatter_color",v._tint(v._grade.key))
	_write(c.specks,"light",dir)
