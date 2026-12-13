extends "res://game/campaign/rift_build.gd"
## Two elevated districts share the maintenance standards and fire escapes.
## Architecture stays in MultiMesh batches; the route alone owns solid floors.
var smelter := false

func configure(hot:bool) -> void:
	smelter = hot
	base_y = -9.4
	body.name = "BlastWorks" if hot else "OrbitalTransit"
	mat("ink", "191f2b" if hot else "0f1c32", .62,.36)
	mat("steel", "67757e" if hot else "697f99", .38,.52)
	mat("dark", "362d33" if hot else "273955", .64,.44)
	mat("bare", "baa79c" if hot else "c9daed", .42,.41)
	mat("teal", "994425" if hot else "2f4c92", .43,.28)
	mat("trail", "70fbe3" if hot else "8afcff", .41,.01,1.08)
	mat("signal", "ffe384" if hot else "ffd266",.54,.17,.65)
	mat("lamp", "fff3d5" if hot else "b8eeff",.39,.02,3.5)
	mat("edge", "c06535" if hot else "4765bf",.56,.33)
	mat("accent","f78735" if hot else "7262ff",.31,.1,1.25)
	mats.floor.albedo_color = Color("b6aea5" if hot else "b4c4d4")
	mats.concrete.albedo_color = Color("85776f" if hot else "727e97")
	mats.floor.emission = Color("332629" if hot else "202c3b")
	mats.concrete.emission = Color("281e1f" if hot else "0e1732")
	
func finish(death_y:float,tips:Array[String]) -> Dictionary:
	var data:=super.finish(death_y,tips)
	preload("res://game/campaign/industry_art.gd").works(self)
	return data

func sign_at(p:Vector3, direction:Vector3, label:String, width:float, height:float, ink:String="trail", bg:String="ink", size:float=.009) -> void:
	# Never print a fixed key on a sign: the player may have rebound it.
	if label.contains("北闸"):
		label = "07   /   冷却总阀" if smelter else "06   /   列车调度台"
	elif label.contains("抓边"): label="抓边   /   攀上"
	elif label.contains("滑铲"): label="滑铲   ↓"
	elif label.contains("撑跃"): label="撑跃   ↑"
	super.sign_at(p, direction, label, width, height, ink, bg, size)

func _leg_span(a:Vector3,b:Vector3,width:float,style:int) -> void:
	super._leg_span(a,b,width,style)
	var axis := (b-a).normalized()
	var right := axis.cross(UP)
	var count := maxi(1, int(a.distance_to(b)/3.2))
	for s:int in [-1,1]:
		var offset := right * (width*.5+.016)*s
		beam(a+offset-UP*.14,b+offset-UP*.14,.064,.053,"accent",false,false)
		for j in count:
			var at := a.lerp(b,(j+.5)/count)
			var trim := at+offset*.71+UP*.014
			beam(trim-axis*.43,trim+axis*.43,.047,.013,"ink",false,false)
			if smelter:
				var shield := at+offset-UP*.44
				beam(shield-axis*.79,shield+axis*.79,.10,.21,"edge")
				beam(shield-axis*.61,shield-axis*.84-UP*.48,.11,.10,"steel")
			else:
				var lightbox := at+offset*.67+UP*.018
				beam(lightbox-axis*.27,lightbox+axis*.27,.043,.010,"lamp",false,false)

func _support(p:Vector3,dir:Vector3,width:float) -> void:
	if not smelter:
		super._support(p,dir,width)
		return
	var side:=dir.cross(UP)
	var foot:=Vector3(p.x,base_y,p.z)
	for s:int in [-1,1]:
		var offset:=side*width*.38*s
		beam(foot+offset,p+offset-UP*.77,.40,.40,"ink")
		beam(foot+offset+dir*.24,p+offset+dir*.24-UP*.77,.52,.09,"edge")
		beam(foot+offset,p-offset-UP*.77,.20,.22,"steel")
	for j in 3:
		var crossbar:=p-UP*(1.04+j*3.2)
		beam(crossbar-side*width*.50,crossbar+side*width*.50,.32,.29,"teal")

func cut(a:Vector3,b:Vector3,width:float,gap:float) -> void:
	# A diagonal service trunk skips the corner at the price of a thin landing.
	# Start and finish at adjacent gates so there are no skipped checkpoints.
	var d:=(b-a).normalized()
	var side:=d.cross(UP)
	var mid:=(a+b)*.5
	var lip:=mid-d*gap*.5
	var mark:=mid+d*gap*.5
	_leg_span(a,lip,width,0)
	_leg_span(mark,b,width,0)
	_edge(lip-d*.08,d,width,"signal")
	_edge(mark+d*.08,-d,width,"trail")
	for j in 3: arrow(lip-d*(.65+j*.82)+UP*.052,d,"signal",width*.41)
	var post:=a+d*5.1+side*(width*.5+.51)
	beam(post,post+UP*1.55,.092,.092,"steel")
	sign_at(post+UP*1.42,d,"捷径   /   %.1f m"%gap,2.10,.58,"signal","ink",.0057)

func bypass(a:Vector3,b:Vector3) -> void:
	# The catwalk around a fast wall-run costs time but gives a second way
	# through without a special ability, inventory or a particular input style.
	var d:=(b-a).normalized()
	var out:=d.cross(UP)
	var pad:=out*5.86
	var mid:=(a+b)*.5+pad
	_leg_span(a,a+pad,2.3,0)
	_leg_span(a+pad-d*1.09,mid-d*2.05,2.14,0)
	_leg_span(mid+d*2.05,b+pad+d*1.09,2.14,0)
	_leg_span(b+pad,b,2.3,0)
	_edge(mid-d*2.14,d,2.14,"signal")
	_edge(mid+d*2.14,-d,2.14,"trail")
	arrow(a+out*2.40+UP*.062,out,"trail",.7)
	arrow(mid-d*2.86+UP*.052,d,"signal",.68)
	arrow(b+pad-out*1.12+UP*.052,-out,"trail",.72)
	var post:=a+out*3.73+d*1.22
	beam(post,post+UP*1.58,.075,.075,"steel")
	sign_at(post+UP*1.55,d,"绕行   >   4.1 m",2.34,.60,"trail","ink",.006)
