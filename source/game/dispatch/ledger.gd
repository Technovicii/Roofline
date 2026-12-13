extends RefCounted
## Independent scorebook: neither completing nor abandoning a delivery run
## modifies campaign checkpoints or city time trials.
var path := ""
var records := {}

func load_records(base_path: String, plans: Array) -> void:
	path = base_path.get_basename()+"-dispatch-v1.cfg"
	records.clear()
	var cfg := ConfigFile.new()
	var ok := cfg.load(path)==OK
	for plan in plans:
		var id: String = plan.id
		var row := {"points":0,"sweep":0.0,"clears":0,"rank":""}
		if ok:
			var score: Variant = cfg.get_value(id,"points",0)
			var sweep: Variant = cfg.get_value(id,"sweep",0.0)
			var clears: Variant = cfg.get_value(id,"clears",0)
			var rank: Variant = cfg.get_value(id,"rank","")
			if score is int: row.points = clampi(score,0,99999)
			if (sweep is float or sweep is int) and is_finite(float(sweep)) and float(sweep)>0.0 and float(sweep)<=float(plan.secs):
				row.sweep = float(sweep)
			if clears is int: row.clears = clampi(clears,0,99999999)
			if rank is String and rank in ["A","B","S"]: row.rank = rank
		records[id] = row

func submit(run: RefCounted, result: Dictionary) -> void:
	if not result.success: return
	var row: Dictionary = records[run.plan.id]
	row.clears += 1
	if int(result.points) > int(row.points):
		result.best = true
		row.points = result.points
	if ["","B","A","S"].find(result.rank) > ["","B","A","S"].find(row.rank):
		row.rank = result.rank
	if run.swept() and (row.sweep<=0.0 or run.elapsed<row.sweep):
		result.fastest = true
		row.sweep = run.elapsed
	var cfg := ConfigFile.new()
	for id in records:
		for key in records[id]:
			cfg.set_value(id,key,records[id][key])
	result.saved = cfg.save(path)==OK
