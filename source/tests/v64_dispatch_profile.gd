extends "res://tests/v64_paper_profile.gd"
## Eight independent story loads, six possible district orders. This verifies
## what the shelf will present, not traversal. Generate a private numeric
## YH_PROFILE_PROBE and invoke with "-- 0", then "-- 1" through "-- 7".
const ORDERS := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const ACTED := [9,9,10]
const TO_DO := ["三十七","七号船","青钟厅的开关"]
const LEFT := ["铃市需要几份物资？","旧港的渡船靠岸了吗？","云台的药送上楼了吗？"]

func _go() -> void:
	var token:=OS.get_environment("YH_PROFILE_PROBE")
	var args:=OS.get_cmdline_user_args()
	if not token.is_valid_int() or args.size()!=1 or not args[0].is_valid_int() or int(args[0]) not in range(8):
		print("Supply a unique YH_PROFILE_PROBE and a stage from 0 to 7")
		quit(2)
		return
	var n:=int(args[0])
	for ix in ORDERS.size():
		var order:Array=ORDERS[ix]
		var base:="user://dispatch-fixture-%s-%d"%[token,ix]
		var writer:=Sandbox.new()
		writer._save_file=base+".cfg"
		s=Director.new()
		s.game=writer
		s.districts=Cases.districts()
		s._load_save()
		var posted:=clampi(n-2,0,3)
		var all_sent:=posted==3
		var checked:=n>=6
		check(s.posted()==posted and s.ending_available()==all_sent,"main only")
		check(s.home.checked_in==checked,"reunion persisted independently")
		var intro:=Cases.dispatch_intro(s.marks,s.home.checked_in)
		if n<=2:check(intro==Cases.INTRO,"initial premise still available")
		elif all_sent:check(("想回访" in intro)!=checked,"reunion optional, then acknowledged")
		else:
			for d in 3:check((LEFT[d] in intro)==(order.find(d)>=posted),"only missing notices")
		for d in 3:
			var f:int=s.marks[d][0]
			var card:=Cases.dispatch_card(s.districts[d],f,all_sent,checked)
			if order.find(d)<posted:
				check(f==15 and card[0]=="已收到","posted remains posted")
			elif n>=2:
				check(f==ACTED[d] and TO_DO[d] in card[1],"real position in story")
				if d==2:check("红炉厂" in card[2],"east done so west remains")
			else:check(f==n*8 and card[0]==("可探索" if n==0 else "进行中"),"before first visit")
			if n>0:
				check(s.marks[d][1]==[15,0,9][d] and int(s.marks[d][2])==0,"side orders independent")
				check(s.selected[d]==1,"preserve the chosen side job")
				check(s.trials.record_cm==6199,"old flight badges stay earned")
		if n==0:
			for d in 3:
				s.marks[d]=[8,[15,0,9][d],0]
				s.selected[d]=1
			s.trials.record_cm=6199
		elif n==1:
			for d in 3:s.marks[d][0]=ACTED[d]
		elif n in [2,3,4]:
			s.current=order[n-2]
			s.marks[s.current][0]=15
		elif n==5:
			s.home.checked_in=true
		if n<7:s._persist()
		s.free()
		writer.free()
	print("V64_DISPATCH_PROFILE stage=%d %d/%d"%[n,tested-failed,tested])
	quit(1 if failed else 0)
