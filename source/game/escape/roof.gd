extends StaticBody3D
## Refillable cell. The mesh, collision slots and signal text are allocated
## at launch; no node, mesh or texture is loaded while crossing a seam.
const Route = preload("res://game/escape/route.gd")
const Cutwater = preload("res://game/escape/beta3_art.gd")
var cutwater := Cutwater.new()
const FONT = preload("res://assets/ui-font.otf")
const WIDTH := Route.WIDTH
const MAX_COUNTS := [8,36,262,226,38]
const DECK := 0
const CITY := 1
const METAL := 2
const TAPE := 3
const PICK := 4
const STEEL := Color("415462")
const IRON := Color("203342")
const CHALK := Color("ede3cb")
const RUST := Color("c8542e")
const UP := Color("ffae59")
const DOWN := Color("57e9f6")
const LINE := Color("ffe5ad")
const PAL := [Color("607789"),Color("47647a"),Color("93725d"),Color("597a76")]
var plan := {}
var index := -9999
var cells: Array[MultiMesh] = []
var visuals: Array[MultiMeshInstance3D] = []
var slots: Array[CollisionShape3D] = []
var tags: Array[Label3D] = []
var used := PackedInt32Array()
var bodies := 0
var labels := 0
var accent: Color
var palette: Color
var top_count := PackedInt32Array([0,0,0,0,0])

static func materials(city: Node) -> Array:
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.metallic = .26
	metal.roughness = .47
	var stripe := metal.duplicate() as StandardMaterial3D
	stripe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# The detached city's materials are still live and retain all texture
	# imports and quality settings. No second loading of scanned surfaces.
	return [city.get("_materials").concrete_scan,city.get("_materials").facade,metal,stripe,stripe]

func init(mats: Array,box: BoxMesh) -> void:
	cutwater.setup(self)
	collision_mask = 1
	collision_layer = 1
	used.resize(MAX_COUNTS.size())
	for i in MAX_COUNTS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = box
		mm.instance_count = MAX_COUNTS[i]
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-93,-72,-40),Vector3(186,139,49)) if i==CITY else AABB(Vector3(-35,-10,-34),Vector3(70,41,38))
		cells.append(mm)
		var draw := MultiMeshInstance3D.new()
		draw.name = ["Paving","Facades","Cornice","Navigation","Beacons"][i]
		draw.multimesh = mm
		draw.material_override = mats[i]
		if i not in [DECK,METAL]: draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visuals.append(draw)
		add_child(draw)
	for i in 12:
		var col := CollisionShape3D.new()
		col.shape = BoxShape3D.new()
		col.disabled = true
		slots.append(col)
		add_child(col)
	for i in 4:
		var tag := Label3D.new()
		tag.font = FONT
		tag.font_size = 46
		tag.outline_size = 10
		tag.outline_modulate = Color("0b1723")
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.visibility_range_end = 19
		tag.visibility_range_end_margin = 3
		tag.hide()
		tags.append(tag)
		add_child(tag)

func detail(city: Node,economy: bool) -> void:
	cutwater.set_economy(economy)
	var surfaces: Dictionary = city.get("_economy_materials" if economy else "_materials")
	visuals[DECK].material_override = surfaces.concrete_scan
	visuals[CITY].material_override = surfaces.facade

func fill(data: Dictionary,z: float,code: int) -> void:
	index = data.n
	plan = data
	position.z = z
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(code,index,5207))
	accent = Route.ACCENTS[data.zone]
	palette = PAL[data.zone]
	used.fill(0)
	bodies = 0
	labels = 0
	for f: Vector4 in data.floors: _floor(f)
	for h in data.hurdles: _hurdle(h)
	for e in data.events: _signal(e)
	_skyline(rng)
	_pickups()
	for i in range(bodies,slots.size()): slots[i].disabled = true
	for i in range(labels,tags.size()): tags[i].hide()
	for i in cells.size():
		cells[i].visible_instance_count = used[i]
		top_count[i] = maxi(top_count[i],used[i])
		visuals[i].visible = used[i]>0
	reset_physics_interpolation()

func _solid(p: Vector3,s: Vector3) -> void:
	var col := slots[bodies]
	col.position = p
	col.shape.size = s
	col.disabled = false
	bodies += 1

func _label(p: Vector3,txt: String,color: Color,scale_px: float) -> int:
	var tag := tags[labels]
	tag.text = txt
	tag.modulate = color
	tag.position = p
	tag.pixel_size = scale_px
	tag.show()
	labels += 1
	return labels-1

func _box(layer: int,p: Vector3,s: Vector3,c: Color,r := Basis.IDENTITY) -> void:
	var i := used[layer]
	cells[layer].set_instance_transform(i,Transform3D(r.scaled_local(s),p))
	cells[layer].set_instance_color(i,c)
	used[layer] = i+1

func _floor(f: Vector4) -> void:
	var x := f.x
	var w := f.w
	var length := f.z-f.y
	var z := -(f.y+f.z)*.5
	var deck := Vector3(x,-.20,z)
	_solid(Vector3(x,-.72,z),Vector3(w,1.44,length))
	_box(DECK,deck,Vector3(w,.4,length),Color("747f85") if plan.zone!=2 else Color("83776c"))
	# Blender soffit batched with this cell in cutwater.begin().
	_box(CITY,Vector3(x,-32.69,z),Vector3(w-.16,62.5,length-.1),palette)
	var rail := maxf(1,length-.20)
	for side: float in [-1.0,1.0]:
		var edge := x+side*(w*.5-.07)
		_box(METAL,Vector3(edge,-.31,z),Vector3(.16,.64,length),STEEL)
		_box(TAPE,Vector3(edge-side*.18,.013,z),Vector3(.051,.012,length-.04),accent)
		_box(METAL,Vector3(edge,-.74,z),Vector3(.16,.12,rail),CHALK)
		var parts := maxi(1,roundi(length/5.3))
		for j in parts:
			var p := -(f.y+length*(j+.5)/parts)
			_box(TAPE,Vector3(edge-side*.30,.013,p),Vector3(.075,.013,.91),CHALK)
			_box(METAL,Vector3(edge+side*.055,-.24,p),Vector3(.125,.56,.51),IRON)
			_box(TAPE,Vector3(edge+side*.062,.046,p),Vector3(.13,.026,.36),accent)
	# Docks have transverse metal cut lines every few panels.
	if length>8:
		_box(METAL,Vector3(x,.006,z),Vector3(w-.3,.008,.061),STEEL)

# Use a barred aluminium grille rather than a solid black rectangle across
# the view. Its box, feet, skirt and rails occupy the same collision volume;
# the openings are sight lines, not walkable gaps. All parts use the existing
# per-roof MultiMeshes, including the light strips and the exposed fasteners.
func _hurdle(h: Dictionary) -> void:
	var w: float = h.w
	var depth: float = h.depth
	var high: float = h.top-h.base
	var point := Vector3(h.x,h.base+high*.5,-h.z-depth*.5)
	var size := Vector3(w,high,depth)
	var low: bool = h.kind=="slide"
	var wall: bool = h.kind=="wall"
	var tint := LINE if wall else (DOWN if low else UP)
	var front := -float(h.z)
	_solid(point,size)
	if not low and not wall: _box(METAL,point,size,RUST)
	cutwater.press.clasp(Vector3(h.x,h.base,front+.057),w,1.35 if wall else (.71 if low else high))
	_box(METAL,Vector3(h.x,h.top-.074,point.z),Vector3(w+.025,.147,depth+.03),IRON)
	_box(METAL,Vector3(h.x,h.base+.07,point.z),Vector3(w+.025,.14,depth+.03),IRON)
	for side: int in [-1,1]:
		var q := point+Vector3(side*(w*.5-.11),0,0)
		_box(METAL,q,Vector3(.21,high+.03,depth+.04),STEEL)
		_box(TAPE,Vector3(q.x,q.y,front+.025),Vector3(.074,high-.15,.017),tint)
		if low:
			var post := Vector3(q.x,.59,point.z)
			var stem := Vector3(.22,1.20,depth)
			_solid(post,stem)
			_box(METAL,post,stem,IRON)
			_box(TAPE,Vector3(q.x,.85,front+.034),Vector3(.095,.42,.02),DOWN)
		# Recessed bolts read as real fasteners rather than glowing UI.
		for y: float in [h.base+.16,h.top-.16]:
			_box(METAL,Vector3(q.x,y,front+.05),Vector3(.078,.078,.07),CHALK,Basis(Vector3.BACK,PI*.25))
	if wall or low:
		var skirt := 1.35 if wall else .71
		var bottom: float = h.base+skirt
		var height: float = h.top-bottom
		var y: float = h.base+skirt*.5
		_box(METAL,Vector3(h.x,y+.018,point.z),Vector3(w-.32,skirt-.036,depth-.022),STEEL if wall else Color("236580"))
		_box(METAL,Vector3(h.x,y,front+.025),Vector3(w-.45,skirt-.096,.063),IRON)
		var bars := maxi(3,roundi(w/.69))
		for j in range(1,bars):
			var foot := Vector3(h.x+w*(float(j)/bars-.5),bottom+height*.5,front-.052)
			_box(METAL,foot,Vector3(.055,height,.097),STEEL)
		for j in 3:
			var bar := Vector3(h.x,bottom+height*(j+1)*.239,front-.014)
			_box(METAL,bar,Vector3(w-.24,.041,.052),IRON)
		_box(TAPE,Vector3(h.x,h.top-.08,front+.025),Vector3(w-.302,.054,.031),tint)
		_box(TAPE,Vector3(h.x,bottom-.04,front+.05),Vector3(w-.32,.046,.027),tint)
		if wall:
			var move := 1 if h.x<plan.a else -1
			for j in 3:
				var x: float = h.x+(j-1)*1.23
				for face: float in [-1.,1.]:
					var q := Vector3(x,y+face*.205,front+.078)
					_box(TAPE,q,Vector3(.63,.14,.036),LINE,Basis(Vector3.BACK,-move*face*.842))
			for j in 7:
				var x: float = h.x+(j-3)*.55
				_box(TAPE,Vector3(x,h.top-.08,front+.059),Vector3(.25,.122,.023),UP,Basis(Vector3.BACK,.27))
		else:
			_box(TAPE,Vector3(h.x,h.base+.016,point.z),Vector3(w-.32,.027,.14),DOWN)
			_chevrons(h.x,w,y,front,DOWN,true)
	else:
		_box(METAL,Vector3(h.x,point.y,front+.022),Vector3(w-.53,high-.29,.05),IRON)
		for j in range(1,maxi(2,roundi(w/1.55))):
			var x: float = h.x+w*(float(j)/maxi(2,roundi(w/1.55))-.5)
			_box(METAL,Vector3(x,point.y,front+.061),Vector3(.094,high-.16,.084),STEEL)
			_box(METAL,Vector3(x,h.top+.004,point.z),Vector3(.09,.012,depth),IRON)
		_chevrons(h.x,w,point.y,front,UP,false)
	_box(TAPE,Vector3(h.x,h.base+.07 if low or wall else h.top-.053,front+.074),Vector3(w-.12,.079,.017),tint)
	# Never project a decorative line onto thin air after a jump.
	if _paved(h.x,h.z-1.81,w-.56):
		_box(TAPE,Vector3(h.x,.019,front+1.81),Vector3(w-.55,.012,.108),tint)

func _chevrons(x: float,w: float,y: float,z: float,tint: Color,low: bool) -> void:
	var count := maxi(1,floori(w/1.8))
	for j in count:
		var mid := x+w*((j+.5)/count-.5)
		for side: float in [-1.,1.]:
			_box(TAPE,Vector3(mid+side*.221,y,z+.134),Vector3(.589,.112,.02),tint,Basis(Vector3.BACK,side*.67*(1 if low else -1)))

func _paved(x: float,z: float,w: float) -> bool:
	for f: Vector4 in plan.floors:
		if z>=f.y and z<=f.z and absf(f.x-x)+w*.5<=f.w*.5+.012: return true
	return false

func _arrow(x: float,z: float,ang: float,c: Color,s := 1.0) -> void:
	if not _paved(x,z,1.14*s): return
	var base := Basis(Vector3.UP,ang)
	for side: int in [-1,1]:
		var spot := Vector3(x,.040,-z)+base*Vector3(side*.36*s,0,0)
		var rot := base*Basis(Vector3.UP,-side*.66)
		_box(METAL,spot-Vector3.UP*.017,Vector3(1.086*s,.016,.238*s),IRON,rot)
		_box(TAPE,spot,Vector3(.964*s,.018,.141*s),c,rot)

func _edge(x: float,z: float,w: float) -> void:
	_box(TAPE,Vector3(x,.019,-z+.12),Vector3(w-.05,.012,.21),UP)
	for k in floori(w/.5):
		_box(METAL,Vector3(x-w*.5+.30+k*.50,.027,-z+.12),Vector3(.23,.011,.23),IRON,Basis(Vector3.UP,.48))

# Low and high reflectors identify the take-off lip and both edges of a
# crossing. They sit OUTSIDE the running surface; nothing can catch a foot.
func _posts(x: float,z: float,w: float,c: Color,height := .82) -> void:
	for sign_x: int in [-1,1]:
		var edge := Vector3(x+sign_x*(w*.5+.072),height*.5,-z)
		_box(METAL,edge-Vector3.UP*.12,Vector3(.119,height+.24,.165),IRON)
		_box(TAPE,edge+Vector3(0,.27*height,.088),Vector3(.112,height*.42,.022),c)
		_box(TAPE,edge+Vector3(0,height*.53,0),Vector3(.12,.055,.167),c)

func _signal(e: Dictionary) -> void:
	var x: float = e.x
	var z: float = e.z
	var side: int = e.side
	match e.kind:
		"turn":
			var end: float = e.end
			for j in 5:
				_arrow(lerpf(plan.a,x,j*.244),7.95+j*2.87,-side*.85,LINE,1.13)
			_edge(plan.a-side*1.1,end,6.4)
			# Mark the outside curb in perspective instead of drawing a
			# panel over the new lateral route.
			# Big directional boards in the non-traversable gutter are
			# visible above the glancing sun even without the old text HUD.
			for j in 2:
				# The first board is above the shutter crest. The near second
				# board keeps the original eye-level cue through the lateral cut.
				var y := 4.62 if j==0 else 1.27
				var post := Vector3(plan.a-side*5.57,y,-9.3-j*9.52)
				_box(METAL,post,Vector3(2.22,1.52,.17),IRON)
				_box(METAL,Vector3(post.x,y*.5-.55,post.z),Vector3(.22,y+.29,.14),STEEL)
				for k: int in [-1,1]:
					_box(TAPE,post+Vector3(0,k*.68,.092),Vector3(2.13,.047,.02),LINE)
					for half: int in [-1,1]:
						_box(TAPE,post+Vector3(half*.445,k*.238,.098),Vector3(.75,.16,.033),LINE,Basis(Vector3.BACK,-k*side*.818))
			for j in 4:
				var base := Vector3(plan.a-side*4.39,.36,-end+1.2+j*2.45)
				_box(METAL,base,Vector3(.11,1.30,.81),IRON)
				for k: float in [-1.,1.]:
					_box(TAPE,base+Vector3(0,k*.15,.424),Vector3(.39,.09,.035),LINE,Basis(Vector3.BACK,-k*side*.84))
			if plan.kind=="shift": _arrow(x,26,0,accent)
		"gap":
			_edge(x,z,WIDTH)
			_posts(x,z-.35,WIDTH,UP,1.33)
			_posts(x,e.end+.3,WIDTH,accent,.66)
			if plan.kind.begins_with("fork") and plan.kind.ends_with("gap"):
				for sign_x: int in [-1,1]:
					_arrow(x+sign_x*3.2,21.45,0.,UP)
			else:
				_arrow(x,z-Route.JUMP_MARK,0,UP)
			_box(TAPE,Vector3(x,.016,-e.end-.08),Vector3(WIDTH,.013,.13),accent)
			_box(TAPE,Vector3(x,-.18,-e.end+.01),Vector3(WIDTH-.21,.10,.025),accent)
		"beam":
			var width: float = plan.floors[1].w
			_arrow(plan.a,3.28,-side*.62,LINE,1.09)
			_arrow(x,7.32,0,LINE)
			for j in 4: _posts(x,z+.26+3.9*j,width,accent,.45)
			if plan.kind=="beam": _arrow(x,17,0,accent,.8)
			for sign_x: int in [-1,1]:
				var q: float = x+sign_x*(width*.5-.098)
				_box(TAPE,Vector3(q,.027,-15.15),Vector3(.12,.014,12.15),LINE)
		"pass":
			_arrow(plan.a,z-4.8,-side*.92,LINE)
			_arrow(x,z-2.2,0,accent)
			_arrow(x,z+1.5,0,accent,.76)
		"fork":
			var width: float = plan.floors[1].w
			_edge(x,9,6.40-width)
			_edge(x+side*3.20,14,width)
			_posts(x+side*3.20,13.66,width,UP,1.17)
			_posts(x-side*3.20,10.76,width,DOWN,.65)
			for s: int in [-1,1]:
				_arrow(x+s*2.,5,-s*.56,UP if s==side else DOWN,1.13)
				if plan.kind=="fork": _arrow(x+s*3.2,23.7,s*.72,LINE,.82)
		"high":
			for s: int in [-1,1]: _arrow(x+s*2.15,11,0,UP if s==side else DOWN)
		"slide":
			if z>5.: _arrow(x,z-3,0,DOWN)
		"vault":
			_arrow(x,z-2.55,0,UP)

func _skyline(rng: RandomNumberGenerator) -> void:
	cutwater.begin(plan.zone,plan.floors)
	for side: float in [-1.,1.]:
		for ring in 3:
			for j in 2:
				var w := rng.randf_range(10.1,14.1)+3*ring
				var x := side*(22+ring*21+rng.randf_range(-1.,1.))
				var z := -(j+.5)*16+rng.randf_range(-.4,.4)
				var alt := rng.randf_range(-15,8)+ring*rng.randf_range(1,17)
				var c := palette.lerp(PAL[rng.randi_range(0,3)],.52).darkened(rng.randf_range(.0,.28))
				c.a = rng.randi_range(0,2)*.5
				var depth := rng.randf_range(10.,15.)
				_box(CITY,Vector3(x,(alt-66)*.5,z),Vector3(w,alt+66,depth),c)
				var featured := ring==0 and rng.randf()<.39
				cutwater.building(x,z,alt,w,depth,side,ring,featured)
				if ring==0:
					_box(TAPE,Vector3(x-side*(w*.513+.075),alt+.16,z),Vector3(.07,.18,depth-.16),accent)
		# A lower rail deck in the chasm gives the fall a strong depth cue.
		_box(METAL,Vector3(side*12,-8.4,-16),Vector3(2.5,.64,32),STEEL)
		for rail: float in [-.8,.8]:
			_box(TAPE,Vector3(side*12+rail,-8.06,-16),Vector3(.065,.04,32),LINE)
		_box(CITY,Vector3(side*5,-49,-16),Vector3(24.,19.,32),Color("29394a"))
	if index>=0 and index%8==0:
		var xp: float = plan.a
		cutwater.gate(xp)
		for s: int in [-1,1]:
			_box(TAPE,Vector3(xp+s*5.9,2.66,-1.603),Vector3(.115,3.29,.04),accent)
		_box(TAPE,Vector3(xp,5.08,-1.56),Vector3(11.46,.053,.055),accent)
	cutwater.seal()

func _pickups() -> void:
	for item in plan.items:
		item.slot = used[PICK]
		var p: Vector3 = item.p
		if item.id==Route.SHARD:
			_box(PICK,p,Vector3(.183,.30,.11),LINE,Basis(Vector3.BACK,PI*.25))
			_box(PICK,p+Vector3(0,0,.052),Vector3(.098,.16,.018),Color("df6c24"),Basis(Vector3.BACK,PI*.25))
		else:
			var tint: Color = Route.COLORS[item.id]
			_box(PICK,p,Vector3(.49,.49,.17),tint,Basis(Vector3.BACK,PI*.25))
			_box(PICK,p+Vector3(0,0,.084),Vector3(.35,.35,.024),IRON,Basis(Vector3.BACK,PI*.25))
			# New gear has a legible silhouette even before its short-range
			# name comes into view: pause strokes, twin chevrons, grapnel.
			match item.id:
				Route.FOCUS:
					for k: int in [-1,1]:
						_box(PICK,p+Vector3(k*.058,0,.113),Vector3(.047,.205,.034),tint)
				Route.BOOST:
					for i in 2:
						for k: int in [-1,1]:
							_box(PICK,p+Vector3(k*.054,.063-i*.105,.113),Vector3(.145,.038,.027),tint,Basis(Vector3.BACK,-k*.60))
				Route.GRIP:
					_box(PICK,p+Vector3(0,.017,.113),Vector3(.042,.227,.026),tint)
					for k: int in [-1,1]:
						_box(PICK,p+Vector3(.056*k,-.066,.113),Vector3(.16,.043,.026),tint,Basis(Vector3.BACK,k*.65))
				_:
					_box(PICK,p+Vector3(0,0,.105),Vector3(.19,.19,.035),tint,Basis(Vector3.BACK,PI*.25))
			for r: float in [-1.,1.]:
				_box(PICK,p+Vector3(r*.44,0.,0.),Vector3(.039,.36,.04),tint)
			# The item sampler teaches the colours once. At speed there is
			# no flying text in front of an upcoming wall or shutter.
			if index<=8: item.tag = _label(p+Vector3(0,.67,0),Route.ITEMS[item.id],tint,.0057)
		item.count = used[PICK]-item.slot

func consume(item: Dictionary) -> void:
	item.taken = true
	if item.has("tag"): tags[item.tag].hide()
	# Keep an invertible transform for normals; place dead instances
	# underneath the roof, outside the camera frustum, until pool reuse.
	var hide_at := Transform3D(Basis.IDENTITY,Vector3(0,-75,0))
	for k in range(item.slot,item.slot+item.count):
		cells[PICK].set_instance_transform(k,hide_at)
