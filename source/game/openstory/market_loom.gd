extends Node
## Voluntary island sprint. Reuse the corner instrument while grounded.
## Only a faster full return updates its personal time in the story save.
const Keys=preload("res://game/keybindings.gd")
const DESK:=Vector3(-173.21,.0,-65.632)
const SEALS:=[Vector3(-163.35,9.5,-70.45),Vector3(-139.,8.8,-47.6)]
const ID:="market_loom"
const BELL:=60.
const BRISK_MS:=28000
var owner_story
var pilot:CharacterBody3D
var lead:=0
var touched:=0
var active:=false
var elapsed:=0.
var previous:=Vector3.INF
var last_bell:=false
var best:=[0,0]
var recent:=0
var finish_reason:=""
var pegs:=[[],[]]
var crank:Node3D
var crank_home:=0.

func install(stage:Node3D,art:Node3D)->void:
    name="FerryShuttlePractice"
    stage.add_child(self)
    crank=art.find_child("Tide_Crank",true,false) as Node3D
    if is_instance_valid(crank):
        crank.set_meta("v64_mutable",true)
        crank_home=crank.rotation.z
    for i in 2:
        for prop in ["Tide_Desk_","Tide_Reel_"]:
            var part:=art.find_child(prop+str(i),true,false)
            if is_instance_valid(part):
                part.hide()
                part.set_meta("v64_mutable",true)
                pegs[i].append(part)
    set_physics_process(false)
    if not stage.get_parent() or not stage.get_parent().has_method("_timed"):return
    owner_story=stage.get_parent()
    pilot=owner_story.get("p") as CharacterBody3D
    if is_instance_valid(pilot):stage.set_meta("v64_loom",self)

func _unavailable()->bool:
    if not is_instance_valid(owner_story) or not is_instance_valid(pilot) or owner_story.current!=0 or not is_instance_valid(owner_story.stage):return true
    if owner_story.stage!=get_parent() or owner_story._replay_job>=0 or owner_story.trials.active>=0:return true
    if (int(owner_story.marks[0][1])&4)==0:return true
    for j in [1,2]:
        if owner_story._timed(j) and (int(owner_story.marks[0][j])&5)==1:return true
    return false

func offer(at:Vector3)->String:
    if _unavailable() or owner_story.flow!="play":return ""
    if not pilot.is_on_floor() or absf(at.y)>.36 or at.z< -66.63:return ""
    if at.distance_squared_to(DESK)>1.69 or pilot.velocity.length_squared()>5.:return ""
    return ID

func instrument()->String:
    # Use the existing corner instrument, never create another overlay.
    if not active or _unavailable() or owner_story.flow!="play" or owner_story._clean:return ""
    # Flight distance, thermal hover and existing wing controls take precedence.
    if owner_story.p.glide.active:return ""
    var left:=maxi(0,ceili(BELL-elapsed))
    if touched==3:return "回花行转铜轮  ·  %d秒"%left
    return "西棚红%s  东茶青%s  ·  %d秒"%["●" if touched&1 else "○","●" if touched&2 else "○",left]

func caption(id:String)->String:
    if id!=ID:return ""
    var key:=Keys.caption("grab")
    if active:
        if touched==3:return "%s   交梭  ·  %.1f 秒"%[key,elapsed]
        if touched==0:return "%s   停止计时  ·  踩两处屋顶梭毯再回来"%key
        return "%s   停止计时  ·  还差%s"%[key,"东茶青梭" if touched==1 else "西棚红梭"]
    # Keep even the longest bound key (Shift) inside the 412 px prompt.
    var results:=""
    if best[0]>0:results+="  红先 %.2f"%(.001*best[0])
    if best[1]>0:results+="  青先 %.2f"%(.001*best[1])
    if not finish_reason.is_empty():
        if results.is_empty():return "%s  重来  ·  %s"%[key,finish_reason]
        var reason:=finish_reason
        match reason:
            "递梭成功":return "%s  再跑  ·%s"%[key,results]
            "另有委托":reason="已停止"
            "离开西堤或已复位":reason="已取消"
            "潮时已过":reason="已超时"
        return "%s  再跑 · %s%s"%[key,reason,results]
    if not results.is_empty():return "%s  逐潮递梭  ·%s"%[key,results]
    return "%s  逐潮递梭  ·  60 秒踩两毯并返回"%key

func _signs()->void:
    for i in 2:
        for part in pegs[i]:part.visible=bool(touched&(1<<i))

func _stop(reason:String,returned:=false)->void:
    active=false
    finish_reason=reason
    if is_instance_valid(crank):crank.rotation.z=crank_home
    set_physics_process(false)
    if not returned:
        touched=0
        _signs()

func cancel_on_recovery()->void:
    # A manual restart can place the player at the same position. It still
    # invalidates the current lap, without clearing earlier completed laps.
    if active:_stop("已复位")

func _say(words:String)->void:
    if not owner_story._clean:owner_story.ui.toast(words)

func use(id:String)->void:
    if id!=ID or _unavailable() or offer(pilot.global_position)!=ID:return
    if not active:
        touched=0
        lead=0
        elapsed=0.
        last_bell=false
        recent=0
        finish_reason=""
        active=true
        previous=pilot.global_position
        set_physics_process(true)
        _signs()
        _say("两块梭毯，先后不限。28 秒内交回算快梭。")
        owner_story.game.sound.play_event("checkpoint")
        return
    if touched!=3:
        _stop("已停止")
        return
    # The shortest legal journey cannot return in a second. Keep the
    # runtime and save reader on the same domain even if the clock resets.
    if not is_finite(elapsed) or elapsed<1. or elapsed>BELL or lead not in [0,1]:
        _stop("请重试")
        return
    recent=roundi(elapsed*1000.)
    var fresh:bool=best[lead]==0 or recent<int(best[lead])
    _stop("递梭成功",true)
    if fresh:
        # Updated only after both landings and a real hand-in at the desk.
        # The shared array belongs to the profile, not to this temporary stage.
        best[lead]=recent
        owner_story._persist()
    owner_story.game.sound.play_event("collectible")
    var result:="快梭" if recent<=BRISK_MS else "准时交梭"
    _say("%s  ·  %.2f 秒  ·  %s%s"%[result,recent*.001,"西棚先" if lead==0 else "东茶先","新纪录" if fresh else ""])

func _physics_process(dt:float)->void:
    if not active:return
    if _unavailable():
        _stop("另有委托")
        return
    if owner_story.flow!="play" or get_tree().paused:return
    var at:=pilot.global_position
    if at.x> -119. or at.z< -106. or at.z>5. or at.distance_squared_to(previous)>16.:
        _stop("离开西堤或已复位")
        return
    previous=at
    var was:float=elapsed
    elapsed+=dt
    if was<.82 and is_instance_valid(crank):
        var remaining:=maxf(0.,1.-elapsed/.82)
        if owner_story.reduce_motion() or bool(owner_story.game.get("_graphics_economy")):remaining=0.
        crank.rotation.z=crank_home+TAU*remaining*remaining
    if not last_bell and elapsed>=BELL-15.:
        last_bell=true
        owner_story.game.sound.play_event("checkpoint")
    if elapsed>BELL:
        _stop("潮时已过")
        return
    if not pilot.is_on_floor() or touched==3:return
    for i in 2:
        var off:Vector3=at-SEALS[i]
        if touched&(1<<i) or absf(off.y)>.21 or absf(off.x)>1.868 or absf(off.z)>1.787:continue
        if touched==0:lead=i
        touched|=1<<i
        _signs()
        owner_story.game.sound.play_event("collectible" if touched==3 else "checkpoint")
