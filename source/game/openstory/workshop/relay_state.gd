extends RefCounted
## Local play leaves the existing story, records, clock and collision alone.
const TITLES:=["药房气窗","北堤巡灯","广播配线"]
const TASKS:=["按街面指示开好五扇气窗","按潮表先后锁定两个亮区","把五块陶片还原到街面配线图"]
const STEPS:=["调一扇，左右两扇也会跟着翻。打开第 1、3、5 扇，关上其余两扇。","指针进入金色区域时按空格。也可以按左右键切换为手动，逐格调好后锁定。","点空位上下左右的陶片，或按方向键移动空位。目标是上排 1、2、3，下排 4、5、空。"]
const FINAL:=["药房的气窗打开了，草药可以接着晾。","北堤巡灯已校准，两个潮位都能读准了。","广播室的配线接通了，候车厅又能听见报站。"]
const INIT:=[[0,0,0,0,0],[],[5,0,2,1,4,3]]
const GOAL:=[[1,0,1,0,1],[3,8],[1,2,3,4,5,0]]
const SEND:=["开窗","点灯","通电"]
var kind:int
var values:Array
var trail:Array=[]
var selected:=0
var hand:=0
var manual:=false
var still:=false
var message:=""
func _init(d:int)->void:
	kind=d
	reset()
func reset()->void:
	values=INIT[kind].duplicate()
	selected=0
	hand=0
	manual=still
	trail.clear()
	message=""
func valid()->bool:
	return values==GOAL[kind]
func nearby()->bool:
	return values.size()<2 and (hand+1==GOAL[1][values.size()] or hand==GOAL[1][values.size()])
func step(delta:int)->void:
	manual=true
	hand=posmod(hand+delta,12)
	message=""
func apply(i:int)->void:
	if i<0 or i>5:return
	var before:=[values.duplicate(),hand,selected]
	message=""
	match kind:
		0:
			if i>=5:return
			selected=i
			for j in range(maxi(0,i-1),mini(5,i+2)):
				values[j]=1-values[j]
		1:
			if valid():return
			if not nearby():
				message="没有对准金色区。可按左右键手动调节。"
				return
			values.append(GOAL[1][values.size()])
		2:
			var gap:=values.find(0)
			if absi(i%3-gap%3)+absi(i/3-gap/3)!=1:
				message="只能滑动空位上下左右的陶片。"
				return
			values[gap]=values[i]
			values[i]=0
	trail.append(before)
	if trail.size()>128:trail.pop_front()
func undo()->void:
	if trail.is_empty():
		message="已在起点。"
		return
	var before:Array=trail.pop_back()
	values=before[0]
	hand=before[1]
	selected=before[2]
	message=""
func note()->String:
	if valid():return "已就绪，按 Enter "+SEND[kind]+"。"
	if message!="":return message
	if kind==0:return "左右键选择，空格翻动；也可以直接点下方开关。"
	if kind==1:return ("手动" if manual else "自动")+"    已锁定 %d / 2    当前第 %d 格"%[values.size(),hand+1]
	return "滑动陶片按顺序排好。按 Z 可退回上一步。"
