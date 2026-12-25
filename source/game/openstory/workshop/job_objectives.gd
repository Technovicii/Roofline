extends RefCounted
## Connect the pre-existing story anchors and props to real work, without
## new collision, report bits, routes, out-of-world tasks, or save fields.
const Profiles=preload("res://game/openstory/workshop/job_profiles.gd")
const Model=preload("res://game/openstory/workshop/job_model.gd")
const JobFace=preload("res://game/openstory/workshop/job_panel.gd")
const Keys=preload("res://game/keybindings.gd")
const BELL_ID="@job_signal_bell"
var drafts:Dictionary={}
var status_banks:Dictionary={}
var live:Control
var latch:Dictionary={}
var indicators:Array[StandardMaterial3D]=[]

func reset_session()->void:
	drafts.clear()
	detach()

func detach()->void:
	status_banks.clear()
	indicators.clear()
	live=null
	latch.clear()

func profile(town:int,job:int,step:int)->Dictionary:
	return Profiles.DATA.get(Profiles.key(town,job,step),{})

func caption(town:int,job:int,step:int)->String:
	var info:=profile(town,job,step)
	return "" if info.is_empty() else str(info.title)

func bell_offer(s,at:Vector3,forward:Vector3)->String:
	if s.current!=1 or s.trials.active!=1 or not s.feet_planted():return ""
	var bell:Node3D=s.trials._bell
	if not is_instance_valid(bell):return ""
	var to:Vector3=bell.global_position-at
	if absf(to.y)>.62:return ""
	to.y=0.
	if to.length_squared()>4. or (to.length()>.56 and forward.dot(to.normalized())<-.12):return ""
	var near:=bell.global_position+Vector3.UP*.42
	var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.31,near,1,[s.p.get_rid()])
	var hit:Dictionary=bell.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and (hit.position as Vector3).distance_to(near)>.35:return ""
	return BELL_ID

func open(s,job:int,step:int)->void:
	var key:=Profiles.key(s.current,job,step)
	var job_id:String=s.TASK_POINTS[job][step]
	_enter(s,key,job_id,job,step)

func open_bell(s)->void:
	if s.current==1 and s.trials.active==1:_enter(s,"harbor_bell",BELL_ID,-1,-1)

func _enter(s,key:String,job_id:String,job:int,step:int)->void:
	if s.flow!="play" or not is_instance_valid(s.stage) or not Profiles.DATA.has(key):return
	var info:Dictionary=Profiles.DATA[key]
	if not drafts.has(key):
		var first:=Model.new()
		first.set_profile(info)
		drafts[key]=first
	var panel:=JobFace.new()
	panel.model=drafts[key]
	panel.still=s.reduce_motion()
	panel.information=info
	panel.town=str(s.data().name)
	panel.site="北堤黄帆楼" if job<0 else str(s.data().tasks[job].get("a_name" if step==0 else "b_name"))
	latch={"district":s.current,"stage":s.stage.get_instance_id(),"job":job,"step":step,"key":key,"id":job_id}
	live=panel
	_build_lamps(s,job_id)
	panel.operated.connect(_operated.bind(s,panel))
	panel.dismissed.connect(_dismiss.bind(s,panel))
	s._modal("field_job")
	s.ui.instrument_panel(panel)
	_lamps(s,job_id,panel.model.call("signal_levels"),false)

func _same(s,panel:Control)->bool:
	return s.flow=="field_job" and live==panel and s.ui.screen==panel and is_instance_valid(s.stage) and not latch.is_empty() and s.current==int(latch.district) and s.stage.get_instance_id()==int(latch.stage)

func _operated(_slot:int,_values:Array,_submitted:bool,_playing:int,s,panel:Control)->void:
	if _same(s,panel):_lamps(s,latch.id,panel.model.call("signal_levels"),false)

func _dismiss(ok:bool,s,panel:Control)->void:
	if not _same(s,panel):return
	var ctx:=latch.duplicate()
	live=null
	latch.clear()
	if not ok or not panel.model.valid():
		_lamps(s,ctx.id,panel.model.call("signal_levels"),false)
		s.resume()
		return
	drafts.erase(ctx.key)
	if int(ctx.job)<0:
		if s.current!=1 or s.trials.active!=1:
			s.resume()
			return
		_lamps(s,ctx.id,[true,true,true],true)
		s.resume()
		s.trials.signal_bell(s)
		return
	_lamps(s,ctx.id,[true,true,true],true)
	s._advance(int(ctx.job),int(ctx.step),true)

func _build_lamps(s,id:String)->void:
	if status_banks.has(id) and is_instance_valid(status_banks[id]):return
	var parent:Node3D=s.trials._bell if id==BELL_ID else s.stage.equipment.get(id)
	if not is_instance_valid(parent):return
	var bar:=Node3D.new()
	bar.name="FieldJobSignalBank"
	bar.position=Vector3(0,.63,.22) if id==BELL_ID else Vector3(0,.048,.064)
	parent.add_child(bar)
	var mesh:=SphereMesh.new()
	mesh.radius=.017
	mesh.height=.034
	mesh.radial_segments=8
	mesh.rings=4
	for i in 3:
		var spot:=MeshInstance3D.new()
		spot.name="Readout_%d"%i
		spot.mesh=mesh
		spot.position=Vector3((i-1)*.073,0,0)
		spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.add_child(spot)
	status_banks[id]=bar

func _lamp(idx:int)->StandardMaterial3D:
	if indicators.is_empty():
		for shade in [Color("#ffbc60"),Color("#80eac6"),Color("#26ed87")]:
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=shade
			mat.emission_enabled=true
			mat.emission=shade
			mat.emission_energy_multiplier=.72
			indicators.append(mat)
	return indicators[idx]

func _lamps(s,id:String,levels:Array,done:bool)->void:
	var bank:Node3D=status_banks.get(id)
	if not is_instance_valid(bank):return
	for i in 3:
		var child:MeshInstance3D=bank.get_child(i)
		child.material_override=_lamp(2 if done else (1 if levels[i] else 0))
		if id==BELL_ID:
			var bell:Node3D=s.trials._bell
			if is_instance_valid(bell):bell.rotation.z=0.04*(float(levels.count(true))-1.) if not done else 0.
