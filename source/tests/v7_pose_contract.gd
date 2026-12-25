extends SceneTree
## Hash the *solved* local transforms, not the meshes. Run this very script
## against two imported projects in the same Godot version and on one machine.
## It does not touch profile data or write any files.
const Rider = preload("res://game/runner.gd")
const SUITS := ["ferry", "foundry", "summit", "school", "kite"]
const SAMPLES := 27
const POSES := [
    "idle", "walk", "run", "sprint", "crouch", "slide", "roll", "charge",
    "jump", "fall", "vault", "hang", "ledge", "ledge_grab", "climb", "mantle",
    "wallrun", "wallkick", "dive", "air", "airborne", "trim", "pull", "storm"
]

func _initialize() -> void:
    call_deferred("_go")

func _go() -> void:
    var failures := 0
    var frames := 0
    var matrices := 0
    for suit in SUITS:
        var rider := Rider.new()
        var eye := Camera3D.new()
        root.add_child(eye)
        root.add_child(rider)
        if suit == "school":
            rider.set_memory_skin(true)
        else:
            rider.set_skin(suit)
        if rider.worn_skin != suit:
            failures += 1
        var context := HashingContext.new()
        context.start(HashingContext.HASH_SHA256)
        var body := [rider.pelvis, rider.spine, rider.head, rider.bag, rider.tail]
        for chain in [rider.legs, rider.knees, rider.ankles, rider.arms, rider.elbows, rider.wrists]:
            body.append_array(chain)
        if body.size() != 17:
            failures += 1
        for first in [false, true]:
            rider.set_first_person(first, eye)
            var mounts: Array = body
            if first:
                mounts = []
                mounts.append_array(rider._forearms)
                mounts.append_array(rider._gloves)
                if mounts.size() != 4 or not rider._view.visible:
                    failures += 1
            for pose in POSES:
                for j in SAMPLES:
                    var t := float(j)/(SAMPLES-1)
                    var speed := 7.35
                    match pose:
                        "storm": speed = 24.
                        "sprint": speed = 9.2
                        "crouch", "walk", "ledge": speed = 1.48
                        "idle", "charge", "hang", "ledge_grab": speed = 0.
                    var vy := 0.
                    if pose in ["jump","wallkick","dive","air","airborne","pull","trim"]:
                        vy = 7. - 15.*t
                    elif pose == "fall":
                        vy = -4. - 8.*t
                    var v := Vector3(.62*sin(TAU*t), vy, -speed)
                    rider.set_motion_hint(v, -1. if j < SAMPLES/2 else 1., .72*sin(TAU*t), Vector2(.38,-.17))
                    rider.set_traversal_phase(t)
                    rider.set_contact_hint(t*t,Vector3(.08,1.,.19).normalized(),Vector3(.4,.0,.12),t)
                    if pose in ["vault","hang","ledge","ledge_grab","mantle","climb"]:
                        rider.set_grip_target(Vector3(.06,1.66,-.335))
                    rider.set_flight_pose(pose == "trim")
                    if pose == "trim":
                        rider.set_pilot_trim(cos(TAU*t),t<.38,t>.73)
                        rider.set_pilot_span(Vector2(t,.9))
                    rider.set_tether(Vector3(2.,4.,-5.) if pose == "pull" else Vector3.ZERO)
                    var action: String = {"storm":"sprint","trim":"fall","pull":"air"}.get(pose,pose)
                    rider.set_pose(action,speed,v,1./60.)
                    var row := []
                    for mount: Node3D in mounts:
                        var tr := mount.transform
                        if not tr.is_finite() or tr.basis.determinant() < .1:
                            failures += 1
                        row.append(tr)
                        matrices += 1
                    context.update(var_to_bytes(row))
                    frames += 1
        rider.set_first_person(false,eye)
        if rider._view.visible:
            failures += 1
        print("V7_POSE_SIGNATURE ",suit," ",context.finish().hex_encode())
        rider.free()
        eye.free()
    print("V7_POSE_CONTRACT ", frames, " frames / ", matrices, " transforms / failures ", failures)
    quit(1 if failures else 0)
