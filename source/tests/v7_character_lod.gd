extends SceneTree
## Standalone, headless wardrobe audit. No saves, controls or player nodes.
const Form = preload("res://game/runner.gd")
const Tests = ["ferry","foundry","summit","school","kite"]
const Limbs = ["knee_l","knee_r","elbow_l","elbow_r"]
var failures := 0
var checks := 0
func _check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        push_error(label)
        failures += 1

func _initialize() -> void: call_deferred("_go")
func _go() -> void:
    var model:=Form.new()
    root.add_child(model)
    for id in Tests:
        if id=="school":model.set_memory_skin(true)
        else:
            model.set_memory_skin(false)
            model.set_skin(id)
        _check(model._fitted.size()==17 and model.worn_skin==id,id+" remains attached")
        var totals:=[0,0,0,0]
        var changed:=0
        for name in model._fitted:
            var mesh:ArrayMesh=model._fitted[name]
            _check(mesh.get_surface_count()==1,str(name)+" single draw surface")
            var s:Dictionary=mesh.get("_surfaces")[0]
            var lods:Array=s.get("lods",[])
            var n:int=s.index_count
            var scores:=[n,n,n,n]
            for j in range(0,lods.size(),2):
                var bytes:PackedByteArray=lods[j+1]
                var width:=2 if s.vertex_count<=65535 else 4
                _check(bytes.size()%(width*3)==0,str(name)+" triangle count")
                var m:int=bytes.size()/width
                _check(m<n,str(name)+" LOD smaller than base")
                var valid:=true
                for k in range(0,bytes.size(),width):
                    var index:=bytes.decode_u16(k) if width==2 else bytes.decode_u32(k)
                    if index>=s.vertex_count:valid=false
                _check(valid,str(name)+" LOD vertex in range")
                for step in 3:
                    if lods[j]<=[.00361,.00901,.02401][step]:
                        scores[step+1] = mini(scores[step+1],m)
            if not lods.is_empty():changed+=1
            if name in [&"LeftElbow",&"LeftWrist",&"RightElbow",&"RightWrist"]:
                _check(lods.is_empty(),"1P keeps full-detail indices")
            for step in 4: totals[step]+=int(scores[step]/3)
        print("V7_LAYERS ",id," : ",totals," | layered pieces ",changed)
        _check(changed>0,"at least one preserved import tier")
        if id=="kite":continue
        for key in ["idle","sprint","jump","fall","slide","roll","hang","climb"]:
            model.set_pose(key,7.,Vector3(0.,0.,-7.),.1)
            var joints:=[model.knees[0],model.knees[1],model.elbows[0],model.elbows[1]]
            for i in 4:
                var q:Quaternion=joints[i].quaternion
                var param:Vector4=model._rig_fabric.get_shader_parameter(Limbs[i])
                _check(param.is_equal_approx(Vector4(q.x,q.y,q.z,q.w)),id+" "+key+" "+Limbs[i]+" solved visual fold")
    model.free()
    print("V7_CUT ",checks-failures,"/",checks)
    quit(1 if failures else 0)
