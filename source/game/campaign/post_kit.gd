extends "res://game/campaign/master_kit.gd"
## The two halves of the postal circuit share geometry units, not tracks.
## Sections specify fixed world bearings; no procedural seeds, route scaling,
## or run-time generation. A checkpoint is always on the flat between turns.
const Art := preload("res://game/campaign/post_landmarks.gd")
# Length in metres, clear width, opening, change in altitude.
const RUNS := {
	"jump": [18., 2.85, 5.63, 0.], "vault": [16.,3.33,0.,0.],
	"slide":[16.,3.46,0.,0.], "shutter":[18.,3.61,0.,0.],
	"climb":[17.,3.31,0.,2.07], "drop":[20.,3.44,3.68,-3.93],
	"break":[25.,3.07,5.54,0.], "rise":[18.,3.27,0.,4.06],
	"left":[22.,3.42,8.69,0.], "right":[22.,3.42,8.69,0.],
	"charge":[21.,3.37,7.74,0.], "rail":[17.,2.98,0.,0.],
	"skid":[24.,3.68,4.85,0.], "launch":[25.,3.65,5.06,0.],
	"twin":[30.,3.07,15.6,0.], "weave":[29.,5.68,0.,0.]
}
const DECK := [0,1,2,2,1,0,1,2,0,1]
const TRIM := ["c45528","348070","be5f34","913872","8e593c","bc432a","ab5130","3397c5","266b99","b43928"]
const GLINT := ["ffcf8e","81fdd6","e2f9ff","ff78cc","ffcd76","ff8140","ffdfae","67feff","fff2ad","ffbf57"]

func course(number:int,sections:Array) -> Dictionary:
	var ix := number-13
	prepare(DECK[ix])
	chapter_number=number
	body.name="Mailway%02d" % number
	rng.seed=781033+number*807
	mat("accent",TRIM[ix],.52,.31,.14)
	mat("local",GLINT[ix],.31,.27,1.12)
	var points:Array[Vector3]=[Vector3.ZERO]
	var stops:Array=[]
	var legs:Array=[]
	var built:Array[String]=[]
	var names:Array=[]
	var hints:Array=[]
	var offset:=0
	var elevation:=0.
	var rank:=ix/9.
	assert(sections.size()==Story.BOOK[number-1].count)
	for row in sections:
		var dir:=FWD.rotated(UP,-deg_to_rad(row[0]))
		var tokens:PackedStringArray=row[2].split(" ")
		for token in tokens:
			var rule:Array=RUNS[token]
			var width:float=rule[1]
			var span:float=rule[2]
			var progress:=rank*.63+.37*offset/float(sections.size())
			if token in ["charge","jump","left","right","break"]:
				span+=progress*(.46 if token!="charge" else .28)
				width-=progress*.36
			points.append(points[-1]+dir*rule[0]+UP*rule[3])
			elevation=minf(elevation,points[-1].y)
			var part:String={"rise":"ramp","weave":"ramp","skid":"jump","launch":"jump","twin":"jump"}.get(token,token)
			legs.append([part,width,span])
			built.append(token)
		offset+=1
		stops.append(legs.size())
		names.append(row[1])
		hints.append(row[4])
	base_y=elevation-29.
	lay(points,legs,stops)
	for i in moves.size():
		var m:=moves[i]
		var d:Vector3=((m.to-m.from)*FLAT).normalized()
		match built[i]:
			"twin": _island(m,d,rank)
			"skid","launch": _link(m,d,built[i])
			"weave": _slalom(m,d)
	for i in sections.size():
		var slot:=0 if i==0 else int(stops[i-1])
		var delivery:String=sections[i][3]
		var side:=1. if delivery.ends_with("+") else -1.
		var kind:=delivery.trim_suffix("+").trim_suffix("-")
		issue(slot,kind,2.37,-.78 if i%2==0 else .78)
		if kind!=delivery:
			var normal:=((points[slot+1]-points[slot])*FLAT).normalized().cross(UP)
			archive(slot+1,normal*side,10.13+.52*rank)
	assert(branches.size()==3 and gear.size()<=16)
	Art.dress(self,points,stops)
	var result:=complete(elevation-6.91,names,hints)
	result.section_ends=stops
	return result

# Distinct, solid S-bends. No invisible walls: running straight into an
# alternating partition is a real collision, and a player can stop and look.
func _slalom(m:Dictionary,d:Vector3) -> void:
	var s:=d.cross(UP)
	var b:=Basis.looking_at(d,UP)
	var braid:Array[Vector3]=[]
	for i in 3:
		var side:float=-1. if i!=1 else 1.
		var at:Vector3=m.from+d*(6.5+8.*i)
		var slab:=at-s*side*1.16
		box(slab+UP*1.71,Vector3(3.4,3.42,.52),"hull",true,b)
		for j in 6: box(slab-d*.283+UP*(.4+j*.53),Vector3(3.37,.089,.09),"accent",false,b)
		box(slab+UP*3.44,Vector3(3.59,.13,.74),"enamel",false,b)
		box(slab+s*side*1.68+UP*1.7,Vector3(.10,3.38,.57),"trail",false,b,false)
		sign_at(slab-d*.37+UP*1.57,d,"<<<" if side<0. else ">>>",2.5,.97,"trail","ink",.018)
		var clear:=at+s*side*1.51
		arrow(clear-d*1.33+UP*.05,d,"trail",.97)
		arrow(clear+UP*.05,d,"trail",.76)
		braid.append(clear)
	m.kind="weave"
	m.braid=braid

# Full sprint lands on the short island with 2.5–3.5 m left for the next
# takeoff. The plate is always stable and can be used as a temporary anchor.
func _island(m:Dictionary,d:Vector3,rank:float) -> void:
	var mid:Vector3=m.from.lerp(m.to,.5)
	var size:=5.45-rank*.58
	var width:=2.81-rank*.51
	var start:=mid-d*(size*.5)
	var end:=mid+d*(size*.5)
	_deck(start,end,width)
	_edge(start+d*.064,-d,width,"trail")
	_edge(end-d*.064,d,width,"signal")
	_pier_v(mid,d,width)
	for j in 2: arrow(end-d*(.76+j*.84)+UP*.055,d,"signal",.87)
	for x:float in [-1.,1.]:
		var pole:=start+d*.18+d.cross(UP)*x*(width*.5+.086)
		beam(pole-UP*.58,pole+UP*.79,.082,.096,"hull")
		beam(pole+UP*.45,pole+UP*.82,.095,.12,"trail",false,false)
	m.kind="twin"
	m.gap=(m.gap-size)*.5
	m.second=m.at+size+m.gap

# An immediate exit jump after a duck or vault. The beam ends 2.16 m
# before the lip. A runner can link the actions OR walk out and charge.
func _link(m:Dictionary,d:Vector3,kind:String) -> void:
	var low:=kind=="skid"
	var lip:float=m.at+.63
	var center:=lip-(2.86 if low else 4.24)
	var p:Vector3=m.from+d*center
	_obstacle_v4(p,d,m.width,low)
	var s:=d.cross(UP)
	for x:float in [-1.,1.]:
		var post:Vector3=p+s*x*(m.width*.5+.17)
		beam(post-UP*.75,post+UP*2.67,.12,.14,"hull")
		beam(post+UP*.79,post+UP*2.56,.137,.15,"signal",false,false)
	sign_at(p-d*.82+s*(m.width*.5+.39)+UP*2.33,d,"出闸接跳" if low else "撑跃接跳",1.97,.57,"signal","ink",.0072)
	m.kind=kind
	m.setup=center-(2.48 if low else 1.31)

func _pier_v(p:Vector3,d:Vector3,w:float) -> void:
	# Independent support beneath every station, keeping silhouette in
	# the playable layer clear even on the lower platforms of the shaft.
	var foot:=Vector3(p.x,base_y,p.z)
	var b:=Basis.looking_at(d,UP)
	var s:=d.cross(UP)
	var tower:=chapter_number in [16,17,22]
	if tower:
		var height:=p.y-base_y
		box(foot.lerp(p,.5)-UP*.51,Vector3(w+.61,height-1.,4.72),"concrete",false,b)
		for j:float in [-1.,1.]:
			var panel:=p+s*(w*.5+.32)*j-UP*4.
			box(panel,Vector3(.13,3.6,4.15),"cabin",false,b,false)
			box(panel+UP*1.82,Vector3(.22,.14,4.25),"local",false,b,false)
			pipe(foot+s*(w*.5+.42)*j,p+s*(w*.5+.42)*j-UP*.75,.15,"slate")
	else:
		pipe(foot,p-UP*.89,1.84,"steel")
		pipe(p-UP*3.9,p-UP*3.52,2.27,"accent")
		pipe(p-UP*3.53,p-UP*3.42,2.31,"local",8,false)
		for j:float in [-1.,1.]:
			beam(p-UP*4.8,p+s*.46*w*j-UP*.9,.36,.49,"hull")
	box(p-UP*.87,Vector3(w+.71,.51,2.53),"hull",false,b)
	box(p-UP*.84,Vector3(w+.77,.10,2.56),"accent",false,b)
