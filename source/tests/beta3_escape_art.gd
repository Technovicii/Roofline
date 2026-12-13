extends SceneTree
## F9 entry and soak for the Blender Cutwater set. Supply --art-gallery=/tmp/shots
## on the native display to capture fine, wet and economy profile comparisons.
## The wet grade is a diagnostic swap, not a different playable route.
const Art = preload("res://game/escape/beta3_art.gd")
const Route = preload("res://game/escape/route.gd")
var errors := 0
var gallery := ""
var on_gpu := false
var batches := 0
var floors := 0
var count := 0
var visited := [0,0,0,0]
var nearest := 9999.0
var max_count := 0
var game
var stream

func _initialize() -> void: call_deferred("_run")

func _check(good: bool,msg: String) -> void:
    if good: return
    errors += 1
    if errors<9: printerr("CUTWATER FAIL ",msg)

func _key(k: Key) -> void:
    for down in [true,false]:
        var e := InputEventKey.new()
        e.physical_keycode = k
        e.keycode = k
        e.pressed = down
        Input.parse_input_event(e)
        Input.flush_buffered_events()

func _shot(label: String) -> void:
    if gallery.is_empty(): return
    RenderingServer.force_draw(false,1./60.)
    RenderingServer.force_draw(false,1./60.)
    var image := root.get_texture().get_image()
    _check(image!=null and not image.is_empty() and image.save_png(gallery.path_join(label+".png"))==OK,label)
    print("CUTWATER ",label," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
        " primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _cell(roof) -> void:
    var art = roof.cutwater
    var n: int = roof.index
    var original: Dictionary = Route.make(stream.code,n,stream.hard)
    _check(art.district==original.zone,"district")
    _check(art.batches.size()==5 and art.draw.size()==5 and art.counters.size()==5,"batch count")
    _check(art.counters[0]==4 and art.counters[1]+art.counters[2]==4,"one set on every near roof")
    _check(art.counters[4]==original.floors.size(),"one dripline per real floor")
    _check(art.batches[2].mesh==Art.catalogue[Art.QUARTERS[original.zone]],"district GLB")
    _check(art.arch.visible==(n>=0 and n%8==0),"gate at district entrance")
    visited[original.zone]+=art.counters[2]
    count+=1
    for i in 5:
        var mm: MultiMesh = art.batches[i]
        _check(art.draw[i].get_child_count()==0 and art.draw[i].material_override==Art.finish,"no art collisions or material allocation")
        _check(mm.visible_instance_count==art.counters[i] and mm.visible_instance_count<=Art.CAPACITY[i],"batch budget")
        batches+=mm.visible_instance_count
        if not on_gpu: continue # dummy rendering driver does not store transforms
        var bounds := mm.mesh.get_aabb()
        for j in mm.visible_instance_count:
            var box := mm.get_instance_transform(j)*bounds
            _check(mm.custom_aabb.grow(.04).encloses(box),"cull bounds %d:%d %s"%[i,j,box])
            if i==4:
                var f: Vector4 = original.floors[j]
                _check(box.end.y<-.04 and box.position.x>=f.x-f.w*.5-.002 and box.end.x<=f.x+f.w*.5+.002
                    and box.position.z>=-f.z-.002 and box.end.z<=-f.y+.002,"no extra lip on a landing")
            else:
                var edge := minf(absf(box.end.x),absf(box.position.x))
                nearest = minf(nearest,edge)
                _check(edge>=12.25,"skyline clearance %.3fm"%edge)
    # Actual floor shapes must still coincide with all of the route's original positions.
    for j in original.floors.size():
        var f: Vector4 = original.floors[j]
        var col: CollisionShape3D = roof.slots[j]
        _check(not col.disabled and col.shape is BoxShape3D and col.shape.size.is_equal_approx(Vector3(f.w,1.44,f.z-f.y))
            and col.position.is_equal_approx(Vector3(f.x,-.72,-.5*(f.y+f.z))),"unchanged solid")
        floors+=1
    max_count=maxi(max_count,art.counters[4])

func _run() -> void:
    on_gpu = DisplayServer.get_name()!="headless"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--art-gallery=") and on_gpu:
            gallery=arg.get_slice("=",1)
            if not gallery.is_absolute_path() or DirAccess.make_dir_recursive_absolute(gallery)!=OK:
                quit(2)
                return
    game=load("res://main.tscn").instantiate()
    game._save_file="user://cutwater-%d.cfg"%Time.get_ticks_usec()
    root.add_child(game)
    await process_frame
    _key(KEY_F9)
    await process_frame
    if game.phase!="escape_select" or not game.escape.active:
        printerr("CUTWATER F9 entry failed")
        quit(2)
        return
    stream=game.escape.stream
    _check(Art.catalogue.size()>=9 and stream.pool.size()==12,"import and pool")
    var triangles := 0
    for part in Art.catalogue.values():
        _check(part.get_surface_count()==1 and part.get_aabb().has_volume(),"one non-empty surface")
        triangles+=part.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
    _check(triangles>5000 and triangles<15000,"lightweight catalogue")
    game.escape.code=387602
    _key(KEY_ENTER)
    for j in 58: await physics_frame
    _check(game.phase=="play" and game.escape.distance>5.,"real start")
    var initial := 0
    for roof in stream.pool: initial+=roof.get_child_count()
    game.settings.options.quality=2
    game.settings._apply("quality")
    for j in 3: await process_frame
    _shot("01-standard")
    game.world.set_chapter_profile(11)
    for j in 3: await process_frame
    _shot("02-shower-grade")
    game.settings.options.quality=3
    game.settings._apply("quality")
    for j in 3: await process_frame
    _check(stream.pool[0].cutwater.draw[2].visibility_range_end>0 and not game.world.shower.visible,"economy budget")
    _shot("03-economy-wet")
    game.world.set_chapter_profile(9)
    for j in 3: await process_frame
    _shot("04-economy")
    game.settings.options.quality=2
    game.settings._apply("quality")
    _check(stream.pool[0].cutwater.draw[2].visibility_range_end==0,"restore fine")
    _key(KEY_ESCAPE)
    await process_frame
    _check(game.phase=="pause","safe audit state")
    # Paused structural audit; no player position or move is forged.
    for scenario in range(4):
        stream.start(135784+scenario*100003,scenario%2!=0)
        for n in range(128):
            stream._fill(n)
            _cell(stream.current(n))
    var total := 0
    for roof in stream.pool: total+=roof.get_child_count()
    _check(initial==total,"stable child count")
    for n in visited: _check(n>0,"all landmarks appeared")
    print("CUTWATER meshes=",Art.catalogue.size()," triangles=",triangles," cells=",count," floors=",floors,
        " max_floor_units=",max_count," groups=",batches," landmarks=",visited," pool=",initial,"->",total,
        " clearance=",("%.3f m"%nearest if on_gpu else "native-only")," failures=",errors)
    quit(1 if errors else 0)
