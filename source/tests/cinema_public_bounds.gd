extends SceneTree
const Rules=preload("res://game/openstory/public_walks.gd")
const Chart=preload("res://game/openstory/atlas.gd")
var checks:=0
var errors:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,tag:String)->void:
	checks+=1
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",tag)
func run()->void:
	var base:=Vector2(182,182)
	var st:=Node3D.new()
	var none:=Rules.review(st)
	ck(none.is_empty(),"unregistered artwork does not grant access")
	ck(Rules.page_rect(base,none)==Rect2(-182,-182,364,364),"legacy paper bounds")
	for d:Vector3 in [Vector3(182,0,0),Vector3(-191,0,0),Vector3(191,0,191),Vector3(2,-6,9)]:
		ck(not Rules.fell(d,base,-6.,none),"baseline allows "+str(d))
	for d:Vector3 in [Vector3(-191.01,3,1),Vector3(191.01,7,191),Vector3(0,-6.01,0),Vector3(0,2,191.01)]:
		ck(Rules.fell(d,base,-6.,none),"baseline rejects "+str(d))
	var route:=Rect2(-220.,19.,40.125,39.)
	st.set_meta(Rules.META,[route])
	var arr:=Rules.review(st)
	var at:=Vector3(-196.,.01,29.5)
	ck(arr==[route],"exact authored narrow corridor")
	ck(not Rules.fell(at,base,-6.,arr) and Rules.fell(at,base,-6.,none),"market point was beyond original horizontal limit")
	ck(Rules.fell(at-Vector3.UP*6.02,base,-6.,arr),"extension still uses old fall plane")
	for d:Vector3 in [Vector3(-221,5,29.5),Vector3(-196,.2,18.99),Vector3(-196,.3,58.01),Vector3(-219.,3,0.)]:
		ck(Rules.fell(d,base,-6.,arr),"no accidental extension or extra margin "+str(d))
	ck(Rules.page_rect(base,arr)==Rect2(-220,-182,402,364),"paper fit (not playable area)")
	ck(Rules.clamp_to_chart(Vector2(-210,29.5),base,arr)==Vector2(-210,29.5),"extension may pin")
	ck(Rules.clamp_to_chart(Vector2(-210,0.),base,arr)!=Vector2(-210,0.),"blank corner may not pin")
	var m=Chart.new()
	m.size=Vector2(580.,342.)
	m.bounds=base
	var old_center:Vector2=m.project(Vector2.ZERO)
	ck(old_center==m.size*.5,"zero change to baseline centering")
	m._public_walks=arr
	m._charted_extension=Rules.page_rect(base,arr)
	var goal:=Vector2(-209.,30.)
	var pixel:Vector2=m.project(goal)
	ck(Rect2(Vector2.ZERO,m.size).has_point(pixel),"extension fits on the paper")
	ck(m.unproject(pixel).distance_to(goal)<.0001,"pin projection round trip")
	m.zoom=2.2
	m.center_on(Vector3(goal.x,0.,goal.y))
	ck(m.key_position==goal and Rect2(Vector2.ZERO,m.size).has_point(m.project(goal)),"focus an extension after zoom")
	m.free()
	st.free()
	print("PUBLIC_BOUNDS ",checks-errors,"/",checks)
	quit(int(errors>0))
