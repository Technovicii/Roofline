extends Node3D
## BRAZEN | 锻潮. Read-only registration against the existing roofs and decks.
## No dynamic tick, physics bodies, world-space fields, lights or random calls.
const Shop := preload("res://game/v7_works/catalogue.gd")
# [tile metres, additional draw distance beyond tile, economy policy]
# 0 = optional hardware; 1 = essential visual replacement; 2 = horizon.
const RANGES := {
	&"Arches":[42.8,14.,0], &"Louvres":[42.8,14.,0],
	&"Coping":[42.8,14.,0], &"Drain":[42.8,7.,0],
	&"Service":[42.8,17.,0], &"Return":[42.8,56.,1],
	&"VaultShoe":[42.8,18.,0], &"LoadWall":[42.8,30.,0],
	&"TensionGate":[42.8,21.,0], &"StartApron":[42.8,23.,0],
	&"Mainsail":[178.,0.,2], &"SignalClock":[178.,0.,2],
	&"Silica":[42.8,20.,0], &"Orangery":[42.8,20.,0],
	&"DripEdge":[42.8,26.,0], &"Splice":[42.8,16.,0], &"Cabin":[85.6,126.,0],
	&"Plateway":[40.,29.,0], &"ApronLatch":[48.,28.,0]
}
var _bins:Dictionary = {}
var _trim:=Node3D.new()
var _core:=Node3D.new()
var counts:Dictionary = {}

func _init() -> void:
	name="Brazen"
	_trim.name="Pressings"
	_core.name="Service"
	add_child(_trim)
	add_child(_core)
	Shop.load_plates()

func wetness(amount:float) -> void:
	Shop.wetness(amount)

func set_low_spec(enabled:bool) -> void:
	_trim.visible=not enabled
	for piece:MultiMeshInstance3D in _core.get_children():
		piece.lod_bias=.23 if enabled else .85
		piece.multimesh.mesh=Shop.meshes[&"ReturnLow" if enabled else &"Return"]

func stamp(key:StringName,at:Vector3,scale_by:=Vector3.ONE,frame:=Basis.IDENTITY) -> void:
	var step:float=RANGES[key][0]
	var bucket:=Vector2i(floori(at.x/step+.25),floori(at.z/step+.25))
	if not _bins.has(key): _bins[key]={}
	if not _bins[key].has(bucket): _bins[key][bucket]=[]
	_bins[key][bucket].append(Transform3D(frame.scaled_local(scale_by),at))

func panes(at:Vector3,frame:Basis,width:float,style:int) -> void:
	var key:=&"Arches" if style in [0,3,4] else &"Louvres"
	stamp(key,at,Vector3(width/18.,1.,1.),frame)

func corner(edge_x:Vector3,edge_z:Vector3,height:float,length_x:float,length_z:float,drain:Vector3) -> void:
	stamp(&"Coping",edge_x+Vector3.UP*height,Vector3(length_x/3.,1.,1.))
	# Terminate the second sheet at the first lock, rather than drawing
	# coplanar sheet metal over the inside corner.
	var inset:=Vector3.BACK*signf(edge_z.z-edge_x.z)*.094
	stamp(&"Coping",edge_z+inset+Vector3.UP*height,Vector3((length_z-.188)/3.,1.,1.),Basis(Vector3.UP,PI*.5))
	stamp(&"Drain",drain)

func skyline(top:Vector3,w:float,d:float,ix:int,iz:int) -> void:
	var tower:=top.y>=119.
	if not tower and (top.y<57. or posmod(ix*7+iz*3,4)!=2): return
	var s:=Vector3(w/20.,top.y*.01,d/20.)
	stamp(&"Mainsail",top,s)
	if tower: stamp(&"SignalClock",top,s)

func beam(a:Vector3,b:Vector3,width:float) -> void:
	# The exact same endpoints as the V6.4 hull; each discontinuity starts
	# a new beam. The support kit never stitches two jump edges together.
	var distance:=a.distance_to(b)
	if distance<1.: return
	var basis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
	var steps:=maxi(1,roundi(distance/6.))
	for i in steps:
		var location:=a.lerp(b,(float(i)+.5)/steps)
		stamp(&"Splice",location,Vector3(width/2.16,1.,distance/(steps*6.)),basis)

func finish() -> void:
	for key:StringName in _bins:
		var style:Array=RANGES[key]
		var distance:float=style[1]
		var layer:=_core if style[2]==1 else _trim
		counts[key]=0
		for tile:Vector2i in _bins[key]:
			var stamps:Array=_bins[key][tile]
			counts[key]+=stamps.size()
			var draw:=Shop.rack(layer,key,stamps.size())
			draw.name="%s_%d_%d"%[key,tile.x,tile.y]
			var bounds:=AABB()
			var aabb:=draw.multimesh.mesh.get_aabb()
			for i in stamps.size():
				var transform_i:Transform3D=stamps[i]
				draw.multimesh.set_instance_transform(i,transform_i)
				var box:AABB=transform_i*aabb
				bounds=box if i==0 else bounds.merge(box)
			draw.multimesh.custom_aabb=bounds.grow(.035)
			draw.multimesh.visible_instance_count=stamps.size()
			draw.lod_bias=.72 if style[2]==0 else .85
			if distance>0.:
				draw.visibility_range_end=bounds.size.length()*.5+distance
				draw.visibility_range_end_margin=4.
	_bins.clear()

func chapter(stage:Node3D,index:int) -> void:
	# Match the immutable kit dimensions, not names or runtime task state.
	# The same registration therefore follows sloping and rotated decks.
	stage.add_child(self)
	add_to_group(&"roofline_detail_profile")
	var stage_space:=stage.global_transform.affine_inverse()
	for mount:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
		if not mount.shape is BoxShape3D: continue
		var dims:Vector3=mount.shape.size
		if dims.x<1.65: continue
		var tr:=stage_space*mount.global_transform
		if tr.basis.y.y<.82: continue
		var mm:=roundi(dims.y*1000.)
		var depth:=roundi(dims.z*1000.)
		var walkway:=false
		if index==0: walkway=mm==940
		elif index==1: walkway=mm==440
		elif index==4: walkway=mm in [400,440,500]
		else: walkway=mm in [530,460]
		if walkway and dims.z>=2.1 and dims.x>=2.1:
			var axis:=tr.basis
			var wide:=dims.x
			var span:=dims.z
			if index in [0,1,4] and dims.x>dims.z:
				axis=axis*Basis(Vector3.UP,PI*.5)
				wide=dims.z
				span=dims.x
			var parts:=clampi(roundi(span/9.),1,6)
			var length:=span/parts
			for j in parts:
				var center:=tr.origin+axis.y*dims.y*.5+axis.z*((j+.5)*length-span*.5)
				stamp(&"Plateway",center,Vector3(wide*.25,1.,length*.125),axis)
		elif (mm in [870,1420] and depth==490) or (mm==1960 and depth==1220) or (mm==850 and depth==580) or (mm==880 and depth==570) or (mm==2260 and depth==1380):
			var lower:=tr.origin-tr.basis.y*dims.y*.5+tr.basis.z*dims.z*.5
			stamp(&"ApronLatch",lower,Vector3(dims.x,dims.y,1.),tr.basis)
	finish()
