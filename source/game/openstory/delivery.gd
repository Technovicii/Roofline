extends RefCounted
## Compare by entry into a half-distance circle, no checkpoint graph.
# Casual and expert targets (ms) are game-time, not wall-time. The expert
# badge requires a clean run. A scenic first delivery never fails or times out.
const CUTS := [
	[[0,0],[48000,24000],[60000,36000]],
	[[0,0],[47000,31000],[52000,35000]],
	[[0,0],[23000,16000],[0,0]]]
# Suggestions grounded in timed runs by each district designer. These do not
# enter the timing or scoring path; a better unseen shortcut always counts.
const SHORTCUTS := [
	["","从水塔往北偏西飞，越过茶棚再收翼，落上花架长坡。到顶层再朝西飞。","斜飞到西南丝台，钻过轧丝机。贴着最后一排房的右檐往西北飞，接上南仓。"],
	["","从外仓向南偏东飞，落地左转。过两座短桥就到内港，不必绕北堤。","过桥沿修船坞西岸向南，见蓝牌「低梁」先滑，第二段坡顶再跳。"],
	["","取到装着备用纱布的药箱后，往西跳上雨棚。最后的短台别停步，接跳抓住医务室檐边。",""]]
var interrupted := [[false,false,false],[false,false,false],[false,false,false]]
var clean := [[0,0,0],[0,0,0],[0,0,0]]
var halfway := [[0,0,0],[0,0,0],[0,0,0]]
var runs := [[0,0,0],[0,0,0],[0,0,0]]
var split := [[0,0,0],[0,0,0],[0,0,0]]
var faults := [[0,0,0],[0,0,0],[0,0,0]]
var trial_mid := 0
var trial_faults := 0

func _read(c: ConfigFile, section: String, key: String) -> int:
	var raw = c.get_value(section,key,0)
	return clampi(raw,0,86400000) if typeof(raw)==TYPE_INT else 0

func load_district(c: ConfigFile, section: String, d: int) -> void:
	for j in [1,2]:
		clean[d][j] = _read(c,section,"clean_%d"%j)
		halfway[d][j] = _read(c,section,"half_%d"%j)
		runs[d][j] = _read(c,section,"runs_%d"%j)
		split[d][j] = _read(c,section,"split_%d"%j)
		faults[d][j] = _read(c,section,"faults_%d"%j)
		interrupted[d][j] = c.get_value(section,"continued_%d"%j,false)==true

func save_district(c: ConfigFile, section: String, d: int) -> void:
	for j in [1,2]:
		c.set_value(section,"clean_%d"%j,clean[d][j])
		c.set_value(section,"half_%d"%j,halfway[d][j])
		c.set_value(section,"runs_%d"%j,runs[d][j])
		c.set_value(section,"split_%d"%j,split[d][j])
		c.set_value(section,"faults_%d"%j,faults[d][j])
		c.set_value(section,"continued_%d"%j,interrupted[d][j])

func begin(d: int,j: int,trial: bool) -> void:
	if trial:
		trial_mid = 0
		trial_faults = 0
	else:
		split[d][j] = 0
		faults[d][j] = 0
		interrupted[d][j] = false

func sample(d: int,j: int,trial: bool,elapsed: float,pos: Vector3,start: Vector3,finish: Vector3) -> void:
	if (trial_mid if trial else int(split[d][j]))>0: return
	if Vector2(pos.x-finish.x,pos.z-finish.z).length_squared()>Vector2(start.x-finish.x,start.z-finish.z).length_squared()*.25: return
	var t := maxi(1,roundi(elapsed*1000.))
	if trial: trial_mid = t
	else: split[d][j] = t

func lose(d: int,j: int,trial: bool) -> void:
	if trial: trial_faults += 1
	else: faults[d][j] = int(faults[d][j])+1

func result(d:int,j:int,trial:bool,time:int,best:Array) -> String:
	if not trial and interrupted[d][j]:
		interrupted[d][j] = false
		return "续送成功，物品已签收。换区或读档不计竞速成绩。"
	var prior := int(best[d][j])
	var current_falls := trial_faults if trial else int(faults[d][j])
	var comparison := "首次送达" if not trial else "首条纪录"
	if prior>0: comparison = ("快 %.2f 秒" if prior>time else "慢 %.2f 秒") % (absf(float(prior-time))*.001)
	if prior==time: comparison = "追平纪录"
	if time>0:
		runs[d][j] = int(runs[d][j])+1
		if prior==0 or time<prior:
			best[d][j] = time
			halfway[d][j] = trial_mid if trial else int(split[d][j])
		if current_falls==0 and (int(clean[d][j])==0 or time<int(clean[d][j])): clean[d][j] = time
	var penalty := "全程无复位" if current_falls==0 else "复位 %d 次，加时 %d 秒" % [current_falls,current_falls*5]
	return "%.2f 秒  /  %s  /  %s" % [float(time)*.001,comparison,penalty]

func stats(d: int,j: int,best: Array) -> String:
	var ms := int(best[d][j])
	if ms<=0: return "暂时没有纪录。重送一趟，取货才开始计时。"
	var clean_ms := int(clean[d][j])
	var saved := "无复位 %.2f 秒" % (float(clean_ms)*.001) if clean_ms>0 else "下次试试不复位"
	return "最快 %.2f 秒  /  %s" % [float(ms)*.001,saved]

func caption(d: int,j: int,elapsed: float,best: Array) -> String:
	var mid := int(halfway[d][j])
	var total := int(best[d][j])
	var goal := "个人 %.1f" % (float(total)*.001) if total else "无复位送达"
	if trial_mid>0 and mid>0: goal = "半程 %+.1f" % ((trial_mid-mid)*.001)
	if trial_faults>0: goal = "含加时 %d 秒" % (trial_faults*5)
	return "重送  %.1f 秒   /   %s" % [elapsed,goal]
func rank(d: int, j: int, best: Array) -> int:
	var ordinary: int = CUTS[d][j][0]
	var expert: int = CUTS[d][j][1]
	if 0<int(clean[d][j]) and int(clean[d][j])<=expert: return 2
	if 0<int(best[d][j]) and int(best[d][j])<=ordinary: return 1
	return 0

func targets(d: int, j: int, best: Array) -> String:
	var award := rank(d,j,best)
	var ordinary := int(float(CUTS[d][j][0])*.001)
	var expert := int(float(CUTS[d][j][1])*.001)
	var caption := "达标 %d 秒  /  高手 %d 秒且无复位"%[ordinary,expert]
	if award==2: return "高手达成  /  %d 秒内无复位  /  送达 %d 趟"%[expert,runs[d][j]]
	if award==1: return "已达标  /  挑战 %d 秒内无复位"%expert
	return caption

func verdict(d: int, j: int, elapsed: int) -> String:
	var target: int = CUTS[d][j][1]
	if elapsed<=target and trial_faults==0: return "高手送达  /  %d 秒内无复位"%int(target*.001)
	if elapsed<=int(CUTS[d][j][0]):
		if trial_faults>0: return "已达标。再试一趟，全程不复位。"
		return "已达标，离高手还差 %.2f 秒。"%((elapsed-target)*.001)
	return "再快 %.2f 秒即可达标。"%((elapsed-int(CUTS[d][j][0]))*.001)
