extends SceneTree
## Compare every visible terrain record (including order) to a brute-force
## scan of the actual districts. This is CPU query work, not an FPS metric.
const Index=preload("res://game/openstory/atlas_spatial.gd")
var failures:=0
func _initialize() -> void: run.call_deferred()
func filter(records: Array[Dictionary], ids: PackedInt32Array, query: Rect2) -> PackedInt32Array:
	var matches := PackedInt32Array()
	for i in ids:
		var at: Vector2=records[i].a
		var end: Vector2=records[i].b
		if query.intersects(Rect2(at,end-at).abs()): matches.append(i)
	return matches
func run() -> void:
	var g: Node=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-index-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	for i in 9: await process_frame
	var s: Node=g.get("story")
	s.call("open")
	for district in 3:
		s.call("travel",district)
		for i in 40:
			await process_frame
			if s.get("flow")=="play": break
		var stage: Node=s.get("stage")
		if not is_instance_valid(stage):
			failures+=1
			continue
		var atlas: Array[Dictionary]=stage.get("atlas")
		var idx:=Index.new()
		idx.build(atlas)
		var across: Vector2=stage.get("bounds")
		var total:=0
		var highzoom_batch:=0
		var highzoom_n:=0
		var optimized:=0
		var regular:=0
		var mismatches:=0
		var query_count:=0
		for zoom: float in [1.,1.5,2.4,3.8,5.5]:
			var ext := across/zoom
			for x in 8:
				for z in 8:
					var end := across-ext
					var pan := Vector2(lerpf(-end.x,end.x,float(x)/7.),lerpf(-end.y,end.y,float(z)/7.))
					# Slightly wider than the map bounds on a journal with a square panel.
					var q:=Rect2(pan-ext-Vector2(12.,8.),ext*2.+Vector2(24.,16.))
					var t:=Time.get_ticks_usec()
					var brute:=filter(atlas,idx.all,q)
					regular+=Time.get_ticks_usec()-t
					t=Time.get_ticks_usec()
					var candidates:=idx.inside(q)
					var selected:=filter(atlas,candidates,q)
					optimized+=Time.get_ticks_usec()-t
					if selected!=brute: mismatches+=1
					if zoom>=3.8:
						highzoom_batch+=candidates.size()
						highzoom_n+=idx.all.size()
					total+=candidates.size()
					query_count+=1
		if mismatches or highzoom_batch>highzoom_n*.69: failures+=1
		print("ATLAS_DISTRICT ",district," n=",atlas.size()," queries=",query_count," mismatch=",mismatches,
			" mean_candidates=",float(total)/query_count," zoom_share=",100.*highzoom_batch/maxi(highzoom_n,1),
			" index_cpu_us=",optimized," brute_cpu_us=",regular)
	g.call("_show_menu")
	g.queue_free()
	for i in 12: await process_frame
	print("V64_ATLAS_INDEX_FAILURES=",failures)
	quit(int(failures>0))
