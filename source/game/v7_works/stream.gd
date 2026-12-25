extends RefCounted
## Visual-only companion of the twelve Cutwater slots. All racks are
## preallocated; a seal is the only place visible counts are committed.
const Shop:=preload("res://game/v7_works/catalogue.gd")
const BANKS:=[&"Cistern",&"Joint",&"Clasp",&"Attic"]
const BUDGET:=[4,16,12,8]
const LIMIT:=[81.,54.,46.,133.]
const OUTER:=AABB(Vector3(-80.,-20.,-35.),Vector3(160.,70.,38.))
const WALL_BOX:=AABB(Vector3(-33.,-28.,-34.),Vector3(66.,37.,36.))
const LANE_BOX:=AABB(Vector3(-15.,-.5,-34.),Vector3(30.,9.,36.))
var racks:Array[MultiMeshInstance3D]=[]
var meters:=PackedInt32Array([0,0,0,0])
var quarter:=-1
var economy:=false

func setup(roof:Node3D) -> void:
	for i in BANKS.size():
		var rack:=Shop.rack(roof,BANKS[i],BUDGET[i])
		rack.multimesh.custom_aabb=WALL_BOX if i==0 else (OUTER if i==3 else LANE_BOX)
		rack.visibility_range_end=LIMIT[i]
		rack.visibility_range_end_margin=5.
		rack.lod_bias=.67
		racks.append(rack)

func set_economy(low:bool) -> void:
	economy=low
	for rack in racks: rack.visible=not low

func _press(i:int,tr:Transform3D) -> void:
	if meters[i]>=BUDGET[i]: return
	racks[i].multimesh.set_instance_transform(meters[i],tr)
	meters[i]+=1

func begin(district:int,floors:Array) -> void:
	# Clasp entries were already queued from Roof._hurdle(). Do not reset
	# meters here: the interval is bounded by two successive calls to seal().
	if district!=quarter:
		quarter=district
		racks[0].multimesh.mesh=Shop.meshes[&"Cistern" if district%2==0 else &"Exchange"]
	for f:Vector4 in floors:
		var span:=f.z-f.y
		# Keep narrow transfer beams completely clear. Each ornament sits
		# within a real, uninterrupted floor; never bridge a gap in the art.
		if f.w<5. or span<2.3: continue
		var count:=2 if span>=16. else 1
		var pitch:=span/count
		var base:=Basis.from_scale(Vector3(f.w/8.6,1.,pitch/8.))
		for j in count:
			_press(1,Transform3D(base,Vector3(f.x,0.,-f.y-pitch*(j+.5))))

func building(x:float,z:float,y:float,w:float,d:float,side:float,ring:int) -> void:
	if ring>0 and y<4.8: return
	var face:=Basis(Vector3.UP,-side*PI*.5).scaled_local(Vector3(d/12.,1.,w/12.))
	_press(0 if ring==0 else 3,Transform3D(face,Vector3(x,y,z)))

func clasp(at:Vector3,w:float,height:float) -> void:
	# A sub-plate behind the original graphic only, no new obstacle or cue.
	if w<2. or height<.60: return
	_press(2,Transform3D(Basis.from_scale(Vector3(w,height,1.)),at))

func seal() -> void:
	for i in racks.size():
		racks[i].multimesh.visible_instance_count=meters[i]
		meters[i]=0
