extends "res://tests/v64_pilot.gd"
## Each compact datum is a surveyed deck or top, not a new route.
const SURVEY = preload("res://game/openstory/station.gd").SURVEY
var active=[]
var out=""
func _initialize():run.call_deferred()

func sample(tag:String,row:Array,code:String) -> void:
    var q=p.position
    var level:float=row[6]
    var grounded:bool=p.is_on_floor() and absf(q.y-level)<.042 and q.x>=row[1] and q.x<=row[2] and -q.z>=row[3] and -q.z<=row[4]
    check(grounded and (code!="slide" or p.state=="slide"),tag+" "+code)
    if DisplayServer.get_name()!="headless" and (args.is_empty() or tag in args):
        RenderingServer.force_draw(false,1./60.)
        var frame=root.get_texture().get_image()
        if frame!=null: frame.save_jpg(out.path_join(tag+"-"+code+".jpg"),.935)

func run():
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    if not await visit(2):
        await report("CINEMA_CONTACT")
        return
    var hall=story.stage.find_child("ChimingHall*",true,false)
    if not check(is_instance_valid(hall),"hall loaded"):
        await report("CINEMA_CONTACT")
        return
    game.hud.hide()
    story.ui.hide()
    out=OS.get_environment("OUT")
    if out.is_empty():out=ProjectSettings.globalize_path("user://cinema-contact")
    if opengl:DirAccess.make_dir_recursive_absolute(out)
    for row in SURVEY:
        var tag:String=row[0]
        if not hall.find_child("Plaza_"+tag,true,false):continue
        active.append(tag)
        var q=Vector3((row[1]+row[2])*.5,row[6],-(row[3]+row[4])*.5)
        var w:float=row[2]-row[1];var d:float=row[4]-row[3]
        var dir:=Vector3.RIGHT if w>d else Vector3.FORWARD
        if tag=="Flatbed":q.z=-10.65
        await ready_at(q,dir)
        p.pitch=-.295
        key(KEY_SPACE)
        await ticks(4)
        key(KEY_SPACE,false)
        var lifted:=false
        for i in 95:
            await ticks(1)
            if p.position.y>q.y+.24:lifted=true
            if lifted and p.is_on_floor():break
        check(lifted,tag+" jump")
        await ticks(3)
        sample(tag,row,"touch")
        await ready_at(q-dir*minf(1.18,maxf(w,d)*.5-.445),dir)
        p.pitch=-.283
        key(KEY_W)
        key(KEY_SHIFT)
        for i in 24:
            await ticks(1)
            if p.velocity.length()>5.54:break
        key(KEY_C)
        await ticks(8)
        sample(tag,row,"slide")
        release()
    check(active.size()==16,"sixteen distinct contact tests")
    await report("CINEMA_CONTACT")
