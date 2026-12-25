extends SceneTree
## Independent, anonymous QA fixtures. Run three separate processes in an
## isolated user data directory; reuse a unique decimal YH_PROFILE_PROBE id:
## --script res://tests/v64_paper_profile.gd -- write (then read, then check).
## Does not boot renderer or campaign; v64_story_clinic.gd covers live input.
const Director = preload("res://game/openstory/director.gd")
const Stage = preload("res://game/openstory/stage.gd")
const Cases = preload("res://game/openstory/cases.gd")
const Tape = preload("res://game/openstory/paper_log.gd")
class Sandbox extends Node:
	var _save_file := ""
var s
var tested := 0
var failed := 0
var old := ""
var current := ""

func check(asserted:bool,label:String) -> void:
	tested += 1
	if not asserted:
		failed += 1
		print("FAIL ",label)

func _initialize() -> void: _go.call_deferred()

func skeleton() -> ConfigFile:
	var cfg:=ConfigFile.new()
	cfg.set_value("story","district",2)
	for d in 3:
		var key:="district_%d"%d
		cfg.set_value(key,"tracked",1)
		cfg.set_value(key,"seen_vista",d>0)
		for j in 3:
			var complete:=j>0 and (d!=2 or j==1)
			cfg.set_value(key,"job_%d"%j,15 if complete else 9)
			cfg.set_value(key,"ms_%d"%j,12121 if complete else 0)
			cfg.set_value(key,"carry_%d"%j,12.121 if complete else 5.7)
	return cfg

func _go() -> void:
	var token:=OS.get_environment("YH_PROFILE_PROBE")
	var args:=OS.get_cmdline_user_args()
	if not token.is_valid_int() or args.size()!=1 or args[0] not in ["write","read","check"]:
		print("Supply a unique YH_PROFILE_PROBE and -- write, read or check")
		quit(2)
		return
	var base:="user://practice-fixture-%s"%token
	old=base+"-openstory-v63.cfg"
	current=base+"-openstory-v64.cfg"
	var writer:=Sandbox.new()
	writer._save_file=base+".cfg"
	s=Director.new()
	s.game=writer
	s.districts=Cases.districts()
	s.stage=Stage.new()
	s.stage.anchors={"optional_a":Vector3(1,2,10),"optional_b":Vector3(31,2,10),"optional2_a":Vector3(-31,1,7),"optional2_b":Vector3(0,2,10)}
	if args[0]=="write":
		check(skeleton().save(old)==OK,"legacy file seeded")
		s._load_save()
		check(s.path==current and s.current==0 and s.marks[2][1]==0,"V6.3 remains separate; no incorrect transfer to larger map")
		check(skeleton().save(current)==OK,"early V6.4 layout seeded")
	s._load_save()
	check(s.current==2 and s.selected[2]==1 and s.vistas[2] and s.marks[2][1]==15,"old fields restored")
	check(s.best[2][1]==12121 and is_equal_approx(float(s.clocks[2][1]),12.121),"existing fastest retained independent of paper")
	check(not s.pace.enabled and s.pace._double==null and s.pace._candidate==null,"independent process default hidden")
	for d in 3:
		s.current=d
		check(s.pace.previous_run(s,0)==null,"no main story tracking")
		for j in [1,2]:
			if d==2 and j==2:
				check(s.pace.previous_run(s,j)==null,"no non-shipping record")
				continue
			var p:String=s.pace._path(s,j)
			var t:Tape=s.pace.previous_run(s,j)
			var init:int=11000+100*d+j
			if args[0]=="write":
				check(not t.valid and s.pace.caption(s,j)=="","blank on migration")
				check(make_file(d,j,init),"first anonymous record")
			elif args[0]=="read":
				check(t.valid and t.ms==init and not s.pace.caption(s,j).is_empty(),"clean persisted")
				s.pace.toggle(s,j)
				check(s.pace.enabled,"opt-in accepted")
				if d!=2 or j!=1:s.pace.toggle(s,j)
				check(make_file(d,j,init-2000),"replace with faster")
				check(not make_file(d,j,init-3000,1),"ignore fast run with reset")
				check(not make_file(d,j,init),"ignore slower")
				if d==1 and j==2:
					var f:=FileAccess.open(p,FileAccess.WRITE)
					f.store_32(0x51574238)
					f.close()
			else:
				if d==1 and j==2:
					check(not t.valid and s.pace.caption(s,j)=="","unreadable practice does not affect story")
					check(make_file(d,j,init-900),"fresh clean record repairs bad practice")
				else:
					check(t.valid and t.ms==init-2000,"replacement survived another process")
	if args[0]=="read":check(s.pace.enabled,"leaving enabled before process close")
	s.current=2
	s._persist()
	var back:=ConfigFile.new()
	check(back.load(current)==OK and back.get_value("district_2","ms_1",0)==12121,"normal saves unchanged")
	check(FileAccess.get_file_as_string(old)==skeleton().encode_to_text(),"V6.3 untouched")
	s.stage.free()
	s.free()
	writer.free()
	print("V64_PROFILE ",args[0]," ",tested-failed,"/",tested)
	quit(1 if failed>0 else 0)

func make_file(d:int,j:int,ms:int,falls:=0) -> bool:
	var fresh:Tape=s.pace._new_log(s,j)
	fresh.begin(fresh.start,.2,1)
	for i in range(1,121):
		fresh.put(float(ms)*i/120000.,fresh.start.lerp(fresh.finish,i/120.),.2,1)
	s.pace._candidate=fresh
	s.pace._key=s.pace._path(s,j)
	s.pace._rehearsal=s.pace.previous_run(s,j)
	var result:bool=s.pace.finish_run(ms,falls)
	s.pace.cancel()
	return result
