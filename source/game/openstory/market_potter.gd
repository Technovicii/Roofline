extends RefCounted
## Incidental conversation only. The workbench is already part of the GLB;
## no map pin, event switch, achievement, saved state or new HUD is needed.
const ID := "market_potter"
const CENTER := Vector2(128.488,143.024)
const MOVEMENT := ["jump","crouch","dive","precision","left","right","forward","back"]

static func available(s, feet:Vector3, forward:Vector3) -> bool:
    # Conversation is on the public side of the sales counter. Running
    # through the covered arcade, standing behind it or on the loft never
    # claims the grab input. Ordinary use targets always have priority.
    if feet.x<130.02 or feet.x>132.09 or absf(feet.z-CENTER.y)>1.16 or absf(feet.y)>.22:return false
    if s.current!=0 or s.flow!="play" or not s.can_watch():return false
    if s.p.state!="idle":return false
    # A simultaneous jump and grab can arrive before the next physics tick.
    # Check the remapped actions now; opposite directions must not cancel.
    for action in MOVEMENT:
        if Input.is_action_pressed(action):return false
    if s.p.glide.active or absf(s.p.pitch)>.78 or Vector2(s.p.velocity.x,s.p.velocity.z).length_squared()>.0025:return false
    var toward:=CENTER-Vector2(feet.x,feet.z)
    if Vector2(forward.x,forward.z).dot(toward.normalized())<.75:return false
    var loom=s.stage.get_meta(&"v64_loom") if s.stage.has_meta(&"v64_loom") else null
    if not is_instance_valid(loom) or loom.active:return false
    return true

static func words(s) -> String:
    var umbrella:=int(s.marks[0][2])
    if umbrella&4:
        return "陶师傅跑来就喊：“我女儿看见红伞啦！”我手一抖，碗口都歪了。这只可舍不得卖。"
    if umbrella&8:
        return "陶师傅那把红伞？上窑顶，跳过天井抓住瓷铃上头的檐。再翻两层，从红翅膀那儿能飞到纸伞行。"
    if int(s.marks[0][0])&4:
        return "三十七份，我听见了。你瞧，这只小碗，等出窑了，正好给那家刚添的孩子。"
    return "碗还没出窑，晾架先借你落脚。从南坡上，或借东边的风，从白花纹底下飞进来。"

static func _covered(s) -> bool:
    if s.p.first_person or not s.p.avatar_pivot.is_visible_in_tree():return false
    # Look along just three rays: eyes, wheel, and the delivered extra bowl.
    # An unobstructed over-the-shoulder view stays exactly as the player left it.
    var eye:Vector3=s.p.camera.global_position
    var head:Vector3=s.p.global_position+Vector3.UP*1.63
    var chest:Vector3=s.p.global_position+Vector3.UP*1.36
    var targets:=[Vector3(128.74,1.55,143.024),Vector3(129.072,1.22,143.024)]
    if int(s.marks[0][2])&4:targets.append(Vector3(129.56,1.14,141.136))
    for mark in targets:
        if Geometry3D.get_closest_point_to_segment(head,eye,mark).distance_squared_to(head)<.018225:return true
        if Geometry3D.get_closest_point_to_segment(chest,eye,mark).distance_squared_to(chest)<.04:return true
    return false

static func talk(s) -> void:
    s._modal("dialog")
    if _covered(s):
        # A still cut within the dialogue, never a yaw/position adjustment.
        # Existing resume/leave callbacks return the original camera and rig.
        s._portrait_actor_hidden=true
        s.p.visible=false
        var camera:Camera3D=s._talk_cam
        camera.fov=54.
        camera.global_position=Vector3(131.42,1.51,143.36)
        camera.look_at(Vector3(128.58,.86,141.89),Vector3.UP)
        camera.make_current()
    s.ui.dialog("叶姐","瓷铃坊 · 陶工",words(s),[{"label":"继续探索","action":s.resume,"strong":true}])
