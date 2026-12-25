extends RefCounted
## A scripted player presses the real keys, not model.change or S._advance.
static func operate(s,press:Callable,verify:Callable,job:int,step:int,photos:=Callable())->bool:
	var old:int=int(s.marks[s.current][job]) if job>=0 else int(s.trials.found_bell)
	var snapshot:String=FileAccess.get_sha256(s.path)
	await press.call(KEY_ENTER)
	var opened:bool=s.flow=="field_job" and s.ui.screen==s.field_jobs.live
	verify.call(opened,"arrival + first E/Enter opens the physical work, not completion")
	if not opened:return false
	var initial:Array=s.ui.screen.model.values.duplicate()
	var old_note:Variant=s.ui.screen.model.notice
	await press.call(KEY_ENTER)
	var safe:bool=s.flow=="field_job" and s.ui.screen.model.attempts==1 and s.ui.screen.model.notice!=old_note
	verify.call(safe,"incorrect input rejected with a reason")
	if not safe:return false
	var now:int=int(s.marks[s.current][job]) if job>=0 else int(s.trials.found_bell)
	verify.call(now==old and FileAccess.get_sha256(s.path)==snapshot,"wrong submission leaves story and saved bytes untouched")
	await press.call(KEY_RIGHT)
	await press.call(KEY_UP)
	var draft:Array=s.ui.screen.model.values.duplicate()
	var notion:int=s.ui.screen.model.selected
	await press.call(KEY_ESCAPE)
	now=int(s.marks[s.current][job]) if job>=0 else int(s.trials.found_bell)
	verify.call(s.flow=="play" and now==old and s.ui.screen==null and FileAccess.get_sha256(s.path)==snapshot,"Esc leaves the original route and does not mark or save success")
	if s.flow!="play":return false
	await press.call(KEY_ENTER)
	var resumed:bool=s.flow=="field_job" and s.ui.screen.model.values==draft and s.ui.screen.model.selected==notion
	verify.call(resumed,"local draft survives leaving and opening again")
	if not resumed:return false
	await press.call(KEY_R)
	verify.call(s.ui.screen.model.values==initial and s.ui.screen.model.attempts==0,"R visibly restores controls to their initial values")
	var model:Variant=s.ui.screen.model
	var info:Dictionary=s.ui.screen.information
	if photos.is_valid():await photos.call("field-work")
	var kit:int=int(info.get("kit",-1))
	var plan:Array=[]
	if kit==1:plan=[0,1,1,2,2,0,1,2,0,1,1,2,2,0]
	elif kit==3:plan=[0,1,0,0,1,1,0]
	elif kit==4:plan=[0,1,2]
	elif info.has("sequence"):plan=info.target
	else:
		for j in info.target.size():
			for _i in int(info.target[j]):plan.append(j)
	for j:int in plan:
		for _k in model.count():
			if model.selected==j:break
			await press.call(KEY_RIGHT)
		await press.call(KEY_UP)
	verify.call(model.valid(),"actual game controls achieved the validated instrument state")
	if not model.valid():return false
	now=int(s.marks[s.current][job]) if job>=0 else int(s.trials.found_bell)
	verify.call(now==old,"ready indicator without confirmation still does not mark progress")
	if photos.is_valid():await photos.call("field-ready")
	await press.call(KEY_ENTER)
	var accepted:bool
	if job>=0:
		var bit:int=1 if step==0 else 2
		var expected:int=old|8|bit
		if (expected&3)==3:expected|=4
		accepted=s.flow=="dialog" and int(s.marks[s.current][job])==expected and s.job_step_complete(job,s.TASK_POINTS[job][step])
	else:
		accepted=s.flow=="play" and s.trials.found_bell and s.trials.active<0
	verify.call(accepted,"only valid confirmation commits the original bit and narrative outcome")
	return accepted
