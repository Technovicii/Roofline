extends "res://game/openstory/workshop/engine.gd"
## Reuse the water, signal and interlocking solvers. The remaining controls
## validate the checked paper fields or the ordered mechanical work.
var profile:Dictionary={}
var kit:=-1

func set_profile(info:Dictionary)->void:
	profile=info
	kit=int(info.get("kit",-1))
	kind=maxi(0,kit)
	reset()

func reset()->void:
	if profile.is_empty() or kit>=0:
		super.reset()
		return
	values=[] if profile.has("sequence") else [0,0,0]
	selected=0
	source=-1
	trail.clear()
	notice=""
	attempts=0

func count()->int:
	return super.count() if kit>=0 else 3

func buttons()->Array:
	if kit>=0:return super.buttons()
	if profile.has("sequence"):return profile.sequence
	var out:Array=[]
	for i in count():
		out.append("%s  ▪  %s"%[profile.items[i],profile.choices[i][values[i]]])
	return out

func valid()->bool:
	if profile.is_empty():return false
	if kit>=0:return super.valid()
	return values==profile.target

func change(index:int,direction:int=1)->void:
	if kit>=0:
		super.change(index,direction)
		return
	if not index in [0,1,2] or absi(direction)!=1:return
	selected=index
	notice=""
	if profile.has("sequence"):
		if values.size()>=3:
			notice="操作位已满，退一步或重置再试。"
			return
		# Reject unsafe intermediate work, so entering the right keys after
		# a failed order can't press through the interlock by accident.
		if index!=int(profile.target[values.size()]):
			notice="联锁挡住了这一步。按上面的现场顺序处理。"
			return
		trail.append(values.duplicate())
		values.append(index)
	else:
		trail.append(values.duplicate())
		if trail.size()>64:trail.pop_front()
		values[index]=posmod(int(values[index])+direction,int(profile.choices[index].size()))

func signal_levels()->Array:
	if kit==1:return [values[0]==4,values[1]==4,values[2]==0]
	if kit==3:return [values.size()>1 and values[0]==0 and values[1]==1,values.size()>3 and values[2]==0 and values[3]==0,valid()]
	if kit==4:
		var route:Array=tracks()
		return [route[0]==END_TRACKS[0],route[1]==END_TRACKS[1],route[2]==END_TRACKS[2]]
	if profile.has("sequence"):return [values.size()>0,values.size()>1,values.size()>2]
	return [values[0]==profile.target[0],values[1]==profile.target[1],values[2]==profile.target[2]]

func feedback()->String:
	if valid():return "读数稳定   Enter 确认 · %s"%profile.send
	if kit>=0:return super.feedback()
	if notice!="":return notice
	if profile.has("sequence"):return "已完成 %d / 3 项操作。面板只接受正确的装配顺序。"%values.size()
	var correct:=0
	for i in count():correct+=int(values[i]==profile.target[i])
	return "比对相符 %d / 3 项。还没通过复核，不能提交。"%correct

func submit()->bool:
	if valid():return true
	if kit>=0:return super.submit()
	attempts+=1
	notice="还不能交接。%s"%("先让 3 步机械动作都到位。" if profile.has("sequence") else "再和上方现场记录逐项比较。")
	return false
