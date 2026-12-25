extends "res://game/openstory/vista/film_axis.gd"
## V6.4 • Three different hours, one lens. No screen copy, no new pass.
## Only active during a full-detail district. The plate, key light, sky and
## water keep exactly the same world-space bearing as the underlying scene.
const STOCKS := [
	# Bell Market: a pearl sky behind ivory awnings. Cyan skylight inside
	# the empty shop backs, without a second hard reflection on the plaster.
	{"key":"ffe5c2","key_e":1.213,"key_s":.161,"shade":"b9d1e1","fill":.28,
	"ambient":"b4c8df","amb":.358,"fog":"99b9cb","fog_e":.736,
	"sky":"4079a2","cloud":"ffecd6","gain":.391,
	"exposure":.831,"white":1.194,"sat":.958,"contrast":1.066},
	# Old Harbour: a copper shaft over salt water. Keep the water palette
	# itself; the cool side of the wooden quays needs its own blue return.
	{"key":"ffcb9f","key_e":1.235,"key_s":.16,"shade":"91c2da","fill":.37,
	"ambient":"a2bed5","amb":.418,"fog":"c59e87","fog_e":.707,
	"sky":"343e65","gain":.421,
	"exposure":.853,"white":1.206,"sat":.989,"contrast":1.063},
	# Yuntai: damp blue hour behind a warm train. Soft cool bounce under
	# the covered platforms, with no solar flare on the crescent moon.
	{"key":"c9ddfe","key_e":.761,"key_s":.318,"shade":"a3bdec","fill":.276,
	"ambient":"a4b5da","amb":.409,"fog":"808aaa","fog_e":.646,
	"sky":"11213e","cloud":"9a738a","gain":.127,
	"exposure":.857,"white":1.148,"sat":.985,"contrast":1.055}
]
const AIR := [
	["ffe29f",.65,"d8eadb",.073],
	["ffdec3",.602,"ffd7ac",.089],
	["e3e8fc",.385,"838ec7",.087]
]

func negative(i:int,base:Dictionary)->Dictionary:
	return base.merged(STOCKS[i],true)

func expose(v)->void:
	var i:int=v._region
	var e:Environment=v._world.environment
	# The objects near the player and the silhouette at the first jump
	# must remain optically clean. The harbour uses an exponential falloff.
	e.fog_depth_begin=[19.,15.,18.][i]
	e.fog_depth_end=[610.,458.,578.][i]
	e.fog_depth_curve=[1.08,1.17,1.105][i]
	e.fog_sun_scatter=[.048,.078,.029][i]
	e.fog_aerial_perspective=[.135,.174,.147][i]
	v._world.sun.shadow_opacity=[.908,.927,.856][i]
	v._sky_put("film_stock",true)
	v._mountain.set_shader_parameter("film_stock",true)
	pin(v)

func pin(v)->void:
	super.pin(v)
	var i:int=v._region
	var c=v._world.cinema
	var a:Array=AIR[i]
	_write(c.specks,"hue",v._tint(a[0]))
	_write(c.specks,"density",a[1])
	_write(c.mist,"hue",v._tint(a[2]))
	_write(c.mist,"density",a[3])
	# Reuse the same small suspended particle pool. The former chapter
	# put orange furnace sparks in the station's blue evening sky.
	if i==2:
		_write(c.specks,"family",4)
		_write(c.specks,"wind",Vector3(.73,-2.29,.32))
		_write(c.specks,"radius",.028)
		_write(c.mist,"wind",Vector3(.73,-.22,.32))
		# Re-pin after the host reconfigures a weather setting mid-stride.
		if _actor:wet_step()

# Catch the local reflected light with the real Blender shoes. Use the
# interpolated Garment, never the capsule, a predicted contact, or a ray.
var _soles:Array[Node3D]=[]
var _panels:=[[],[],[]]
var _lit_bay:=-1
var _actor:Node3D

func bind_bays(runner:Node3D,wet:Array)->void:
	if not is_instance_valid(runner) or not "visual" in runner:return
	if not _soles.is_empty():return
	var rig:Node3D=runner.visual
	if not is_instance_valid(rig) or not "ankles" in rig or rig.ankles.size()!=2:return
	var a:=rig.ankles[0].get_node_or_null("Garment") as Node3D
	var b:=rig.ankles[1].get_node_or_null("Garment") as Node3D
	if not a or not b:return
	_actor=runner
	_soles.assign([a,b])
	for row in wet:
		var k=row[2].get_shader_parameter("place")
		if k!=null and k in [0,1,2]:_panels[k].append(row[2])

func _foot(n:Node3D,level:float)->Vector4:
	var t:=n.global_transform
	var centre:=t*Vector3(0.,-.081,-.057)
	var weight:=1.-smoothstep(.027,.242,absf(centre.y-level))
	var v:=t.basis.z*weight
	return Vector4(centre.x,centre.z,v.x,v.z)

func _spot(at:Vector3)->int:
	if absf(at.y)<.32:
		if absf(at.x)<23. and absf(at.z-4.)<51.:return 0
		if absf(at.x+69.83)<11. and absf(at.z-101.5)<17.:return 1
	if absf(at.y-14.4)<.32 and absf(at.x+95.)<13. and absf(at.z+177.)<11.:return 2
	return -1

func clear_bay()->void:
	if _lit_bay<0:return
	for m in _panels[_lit_bay]:
		m.set_shader_parameter("shoe_l",Vector4.ZERO)
		m.set_shader_parameter("shoe_r",Vector4.ZERO)
	_lit_bay=-1

func wet_step()->void:
	var k:=-1
	if is_instance_valid(_actor) and _soles.size()==2 and is_instance_valid(_soles[0]) and is_instance_valid(_soles[1]) and _soles[0].is_visible_in_tree():
		k=_spot(_actor.global_position)
	if k!=_lit_bay:clear_bay()
	if k<0:return
	_lit_bay=k
	var level:=14.4 if k==2 else .0
	var l:=_foot(_soles[0],level)
	var r:=_foot(_soles[1],level)
	for m in _panels[k]:
		m.set_shader_parameter("shoe_l",l)
		m.set_shader_parameter("shoe_r",r)

func release()->void:
	clear_bay()
	super.release()
