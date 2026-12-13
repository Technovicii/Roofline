extends Node3D
## 雁回市居民。所有可见部件、道具和转轴来自 Blender；这里只驱动外部模型。
const INDEX := {
	"xuyao":1.660,"linran":1.706,"shenheng":1.792,"aqi":1.475,"gubo":1.674,
	"boss":1.691,"florist":1.548,"worker":1.777,"father":1.745,"zhou":1.774,"mother":1.638
}
const ALIASES := {
	"许遥":"xuyao","林苒":"linran","沈衡":"shenheng","阿栖":"aqi","顾伯":"gubo",
	"早餐老板":"boss","老板":"boss","早餐铺老板":"boss","面馆老板":"boss","老面馆老板":"boss",
	"花婆婆":"florist","卖花老妇人":"florist","卖花婆婆":"florist","海边工人":"worker",
	"南栈工人":"worker","工人":"worker","父亲":"father","阿栖父亲":"father","阿栖的父亲":"father",
	"母亲":"mother","小周":"zhou","xu":"xuyao","lin":"linran","ran":"linran","shen":"shenheng",
	"qi":"aqi","gu":"gubo","flower":"florist","dock":"worker","dad":"father","cook":"boss",
}
# Breathing rate, speech tempo, gesture strength, habitual head tilt.
const MANNER := {
	"xuyao":Vector4(1.72,1.11,.81,.027), "linran":Vector4(1.74,.93,.82,-.029),
	"shenheng":Vector4(1.29,.86,.32,.004), "aqi":Vector4(2.09,1.18,.95,.055),
	"gubo":Vector4(1.28,.75,.42,-.018), "boss":Vector4(1.68,.94,.82,.019),
	"florist":Vector4(1.46,.79,.49,.022), "worker":Vector4(1.85,1.04,.78,-.02),
	"father":Vector4(1.77,.92,.55,-.037), "zhou":Vector4(2.18,1.20,1.14,.035),
	"mother":Vector4(1.95,.83,.34,-.04)
}
var _manner := Vector4(1.8,1.,1.,0.)
var _line_sec := 0.0
var actor_id: String
var height_m := 1.70
var _head: Node3D
var _eyes: Node3D
var _body: Node3D
var _gesture: Node3D
var _mouth: Node3D
var _speaking := false
var _voice := 0.0
var _clock := 0.0
var _blink := 2.0
var _rest_arm := Vector3.ZERO
var _stride := -1.0
var _waving := false
var _raise := 0.0
var _joints: Array[Node3D] = []
var _hips: Node3D
const JOINTS := ["LHip","LKnee","LAnkle","LArm","LForearm","RHip","RKnee","RAnkle","RArm","Gesture"]
# One left-foot gait cycle: heel strike, compression, toe-off, flight,
# recovery and knee drive. Local Blender pivots are all directly articulated.
const STRIDE := [
	Vector3(0.68,-0.43,-0.33),Vector3(0.50,-0.57,0.00),
	Vector3(0.22,-0.55,0.25),Vector3(-0.23,-0.29,-0.12),
	Vector3(-0.50,-0.58,-0.60),Vector3(-0.46,-1.07,-0.30),
	Vector3(-0.11,-1.54,0.10),Vector3(0.28,-1.79,0.29),
	Vector3(0.74,-1.79,0.30),Vector3(1.03,-1.50,0.22),
	Vector3(1.08,-0.99,-0.05),Vector3(0.92,-0.53,-0.32)
]

static func canonical(id:String) -> String:
	var key := id.strip_edges().to_lower()
	key = ALIASES.get(key,key)
	return key if INDEX.has(key) else ""

static func make(id:String) -> Node3D:
	var who := canonical(id)
	var n := new()
	n.name = "Resident_" + who
	n.actor_id = who
	n.set_process(false)
	if who.is_empty():
		return n
	n.height_m = INDEX[who]
	n._manner = MANNER[who]
	var file := "res://assets/v6/people/%s.glb" % who
	if not ResourceLoader.exists(file):
		push_warning("Missing resident: "+who)
		return n
	var packed := load(file) as PackedScene
	if packed == null:
		return n
	var figure := packed.instantiate() as Node3D
	n.add_child(figure)
	n._head = figure.find_child(who+"_Head",true,false) as Node3D
	n._eyes = figure.find_child(who+"_Eyes",true,false) as Node3D
	n._body = figure.find_child(who+"_Chest",true,false) as Node3D
	n._gesture = figure.find_child(who+"_Gesture",true,false) as Node3D
	n._mouth = figure.find_child(who+"_Lip",true,false) as Node3D
	if n._gesture:
		n._rest_arm = n._gesture.rotation
	if who == "linran" or who == "zhou":
		n._hips = figure.find_child(who+"_Base",true,false) as Node3D
		for suffix: String in JOINTS:
			var joint := figure.find_child(who+"_"+suffix,true,false) as Node3D
			if not joint:
				n._joints.clear()
				break
			n._joints.append(joint)
	n._clock = float(hash(who)%1700)*0.01
	n._blink = 0.5 + fmod(n._clock,3.2)
	n.set_process(n._head != null)
	return n

func speak(on:bool=true) -> void:
	_speaking = on
	if on:
		_line_sec = 0.0

func wave(on:bool=true) -> void:
	_waving = on and actor_id == "linran"
	if _waving:
		pace(-1.)

func pace(f:float) -> void:
	if _joints.is_empty() or not _hips:
		return
	if f < 0.0:
		if _stride >= 0.0:
			for j in _joints:
				j.rotation = Vector3.ZERO
			_hips.position = Vector3.ZERO
			_body.rotation = Vector3.ZERO
			_head.rotation = Vector3.ZERO
		_stride = -1.0
		return
	_waving = false
	_raise = 0.0
	_stride = fposmod(f,1.0)
	var v := _stride*TAU
	var k := height_m/1.7
	_hips.position = Vector3(sin(v)*0.018, -0.010-0.033*cos(2.0*v-0.65),0)*k
	_body.rotation = Vector3(-0.195,-0.127*cos(v),0.065*sin(v))
	_head.rotation = Vector3(0.125-0.04*cos(v*2.0),0.1*cos(v),-0.05*sin(v))
	for side in 2:
		var t := fposmod(_stride+0.5*side,1.0)
		var step := t*12.0
		var index := int(step)%12
		var angles: Vector3 = STRIDE[index].lerp(STRIDE[(index+1)%12],step-floorf(step))
		var i := 5*side
		_joints[i].rotation.x = angles.x
		_joints[i+1].rotation.x = angles.y
		_joints[i+2].rotation.x = angles.z
		_joints[i+3].rotation = Vector3(-0.26-0.85*cos(t*TAU+0.25),0,0.10*(2*side-1))
		_joints[i+4].rotation = Vector3(1.28-0.24*cos(t*TAU-0.44),0,-0.12*(2*side-1))

func _process(dt:float) -> void:
	if not is_instance_valid(_head) or not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position)>625.0:
		return
	_clock += dt
	# A finished gesture should settle even while the user pauses to read.
	_line_sec += dt
	var syllable := _line_sec*_manner.y
	var speaking_now := _speaking and syllable < 4.9
	_voice = move_toward(_voice, 1.0 if speaking_now else 0.0, dt*4.0)
	var breath := sin(_clock*_manner.x)
	var phrase := sin(syllable*3.65)*0.68 + sin(syllable*7.97)*0.32
	var emphasis := _voice*_manner.z
	var nod := (0.84*phrase + 0.16*sin(syllable*1.4))*emphasis
	var target := 0.0
	var lift := 0.0
	if _stride >= 0.0:
		return
	if cam and cam.global_position.distance_squared_to(global_position)<36.0:
		var v := to_local(cam.global_position)-Vector3.UP*(height_m-0.11)
		if v.z < -0.2:
			target = clampf(atan2(-v.x,-v.z),-0.56,0.56)
			lift = clampf(atan2(v.y,Vector2(v.x,v.z).length()),-0.25,0.24)
	var stoop := .045 if actor_id in ["gubo","florist"] else .0
	if actor_id=="mother":
		var check_child := smoothstep(0.32,0.92,cos(_clock*0.93))*(1.0-_voice)
		lift -= 0.43*check_child
		target -= 0.25*check_child
	var smooth := 1.0-exp(-dt*6.0)
	_head.rotation.y = lerpf(_head.rotation.y,target+sin(_clock*0.82)*0.036,smooth)
	_head.rotation.x = lerpf(_head.rotation.x,stoop+lift+breath*0.015+nod*0.108,smooth)
	_head.rotation.z = _manner.w+cos(_clock*1.3)*0.018+emphasis*0.035
	if _body:
		_body.rotation.x = breath*0.009-stoop-emphasis*0.022
		_body.rotation.y = sin(_clock*0.7)*0.022+nod*0.039
		_body.rotation.z = sin(_clock*0.56)*0.010
	if _gesture:
		_gesture.rotation = _rest_arm + Vector3(0.028*breath+emphasis*0.32+nod*0.21,0.0,0.033+emphasis*0.14-nod*0.08)
	if _waving or _raise > 0.0:
		_raise = move_toward(_raise,1.0 if _waving else 0.0,dt*1.44)
		if not _joints.is_empty() and _gesture:
			var reach := smoothstep(0.,1.,_raise)
			var arc := sin(5.9*_clock)*0.32+sin(2.8*_clock)*0.08
			var arm := Quaternion(Vector3.BACK,1.56+0.04*arc)*Quaternion(Vector3.RIGHT,0.12)
			var hand := Quaternion(Vector3.BACK,1.49+arc)*Quaternion(Vector3.UP,-1.35)
			_joints[8].quaternion = Quaternion.IDENTITY.slerp(arm,reach)
			_gesture.quaternion = _gesture.quaternion.slerp(hand,reach)
			_head.rotation.z -= 0.12*reach
	if _eyes:
		_blink -= dt
		if _blink < -0.145:
			_blink = 2.6+1.1*sin(_clock*0.46)+1.35*abs(phrase)
		_eyes.scale.y = maxf(0.035,1.0-sin(clampf(-_blink/0.145,0.0,1.0)*PI))
	if _mouth:
		var articulation := 0.83+0.58*sin(syllable*22.4)+0.25*cos(syllable*32.7)
		var cadences := 1.-smoothstep(.81,.97,cos(syllable*3.49+.95))
		_mouth.scale.y = 1.0 + _voice*cadences*articulation
