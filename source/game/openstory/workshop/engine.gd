extends RefCounted
## In-memory workshop session. Each instrument implements its own mechanical
## invariant. Inputs are discrete even on low frame rate or muted machines.
const MASS := [1,3,9]
const LIMIT := [8,5,3]
const TAPS := [0,1,0,0,1,1,0]
const END_TRACKS := [2,1,0]
const CLOCK_TARGET := 20
const INITIAL := [[0,0,0],[8,0,0],[1,1],[],[0,0,0,0],[0,40]]
const TITLES := ["茶铺天平","水塔分流","吊机配重","渡口雾笛","邮车扳道","双钟校时"]
const PURPOSES := [
	"给晚班的工人分茶","把清水平分给两家染坊","把米袋吊上船","回应最后一班渡船",
	"把邮车接入站台","让两座钟一起报时"
]
const RULES := [
	"茶在左盘，重 7 两。铜块可放在任一盘，让两边一样重。",
	"两家各要 4 桶水。先选出水池，再选接水池，流到出空或接满为止。",
	"两块配重各沿一条滑轨移动。让重量乘距离的总和正好等于 16。",
	"照着上排的长短声回信。可随时重听，不用跟着时间按键。",
	"扳动开关，让每封信从左边出发，沿线到达右边同字母的站台。",
	"停电后两座钟乱了。左轮带动双钟，右轮单独调东钟。都调到 21:20。"
]
const COMPLETION := [
	"茶叶分好了。水开时，最后一班人也能喝上热茶。",
	"两边各收了四桶水。明早就能开工了。",
	"吊臂稳住了。今晚的大米能按时过海。",
	"对岸回了两声。最后一班渡船靠岸了。",
	"三车信件都进对了站台，没有一封误车。",
	"两座钟一齐响了。站台和候车厅又用上了同一张时刻表。"
]
const ANSWERS := [
	"接近了？试试把一块铜放到茶叶那边。",
	"先用中池装满小池，再把小池倒回大池。",
	"把较重的一块移到第 4 格，再调整较轻的一块。",
	"横线是长声，圆点是短声。退一步可以取消最后一声。",
	"第一处和第三处管上两轨，第二处和第四处管下两轨。",
	"先调西钟，再单独调东钟。过 55 分就从 00 分开始。"
]
const FINISH := ["分茶","放水","起吊","发信","发车","报时"]
var kind := 0
var values: Array = []
var selected := 0
var source := -1
var trail: Array = []
var notice := ""
var attempts := 0

func _init(slot: int = 0) -> void:
	kind=slot
	reset()

func reset() -> void:
	values=INITIAL[kind].duplicate()
	selected=0
	source=-1
	trail.clear()
	notice=""
	attempts=0

func undo() -> void:
	notice=""
	if source>=0:
		source=-1
	elif not trail.is_empty():
		values=trail.pop_back()
	else:
		notice="已经回到开始。"

func loads() -> Vector2i:
	var pair:=Vector2i(7,0)
	for j in 3:
		if values[j]<0: pair.x+=MASS[j]
		if values[j]>0: pair.y+=MASS[j]
	return pair

func moment() -> int:
	return values[0]*2+values[1]*3

func tracks() -> Array:
	var rows:=[0,1,2]
	for i in 4:
		if values[i]:
			var a:int=i%2
			var old:int=rows[a]
			rows[a]=rows[a+1]
			rows[a+1]=old
	return rows

func valid() -> bool:
	match kind:
		0: return loads().x==loads().y
		1: return source<0 and values==[4,4,0]
		2: return moment()==16
		3: return values==TAPS
		4: return tracks()==END_TRACKS
		_: return values==[CLOCK_TARGET,CLOCK_TARGET]

func count() -> int:
	return [3,3,2,2,4,2][kind]

func buttons() -> Array:
	match kind:
		0:
			var labels:=[]
			for i in 3:
				labels.append("%d 两   %s"%[MASS[i],["左盘","架上","右盘"][1+int(values[i])]])
			return labels
		1:
			var labels:=[]
			for i in 3:
				labels.append(("出水  " if source==i else "")+["大池","中池","小池"][i])
			return labels
		2: return ["轻块    2 kg","重块    3 kg"]
		3: return ["短声","长声"]
		4:
			var labels:=[]
			for i in 4: labels.append("%02d    %s"%[i+1,"换轨" if values[i] else "直行"])
			return labels
		_: return ["双钟   +5 分","东钟   +10 分"]

func change(index:int, direction:int=1) -> void:
	if index<0 or index>=count() or abs(direction)!=1: return
	selected=index
	notice=""
	var before:=values.duplicate()
	match kind:
		0: values[index]=wrapi(int(values[index])+direction,-1,2)
		1:
			if source<0:
				if values[index]==0: notice="这个池子没水。先选有水的池。"
				else: source=index
				return
			if index!=source:
				var transfer:=mini(values[source],LIMIT[index]-values[index])
				values[source]-=transfer
				values[index]+=transfer
				if transfer==0: notice="这个池子满了。"
				else: notice="送过去 %d 桶水。"%transfer
			source=-1
		2: values[index]=wrapi(int(values[index])+direction,1,6)
		3:
			if values.size()>=TAPS.size():
				notice="回信已满，退一步或重新开始。"
				return
			values.append(index)
		4: values[index]=1-int(values[index])
		5:
			if index==0: values[0]=posmod(int(values[0])+5*direction,60)
			values[1]=posmod(int(values[1])+(5 if index==0 else 10)*direction,60)
	if before!=values:
		trail.append(before)
		if trail.size()>128: trail.pop_front()

func feedback() -> String:
	if source>=0:return "水从%s流出。再选一个池子接水，或再按一次取消。"%["大池","中池","小池"][source]
	if valid():return "已就绪，按 Enter "+FINISH[kind]+"。"
	if notice!="":return notice
	match kind:
		0:
			var diff:=loads().x-loads().y
			return "%s还重 %d 两。"%["左边" if diff>0 else "右边",absi(diff)]
		1:return "大池和中池各留 4 桶水，小池用来转水。"
		2:return "还差 %d kg·m。"%[16-moment()] if moment()<16 else "超过 %d kg·m。"%[moment()-16]
		3:return "已录入  %d / 7   ·   按 T 重听船上的来信。"%values.size()
		4:
			var hits:=0
			var result:=tracks()
			for j in 3:
				if result[j]==END_TRACKS[j]:hits+=1
			return "接对了 %d / 3 条线路。"%hits
		_:return "西钟走对了，接下来只调东钟。" if values[0]==CLOCK_TARGET else "先把西钟调到 21:20。"

func submit() -> bool:
	if valid():return true
	attempts+=1
	notice=ANSWERS[kind]
	if kind==3:
		for i in values.size():
			if values[i]!=TAPS[i]:
				notice="第 %d 声和来信不同。退回去换成%s。"%[i+1,"短声" if TAPS[i]==0 else "长声"]
				break
	return false
