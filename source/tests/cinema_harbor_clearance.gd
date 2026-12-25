extends "res://tests/v7_harbor_clearance.gd"
## Keep the archived keyboard cases. Replay both ways along the renewed
## street and underneath the two cast galleries. Also verify the imported
## Godot scene bounds directly, independently of the Blender-side survey.
func _build_grid()->void:
 super._build_grid()
 var owner_node:=s.find_child("V7PortWorks",true,false) as Node3D
 if not owner_node:return
 var inner:=0
 var skyline:=0
 var crossings:Array=[]
 var district:=AABB(Vector3(-206.,-15.,-188.),Vector3(412.,200.,376.))
 for m in owner_node.find_children("*","MeshInstance3D",true,false):
  var key:=str(m.name).left(2)
  if key in ["W8","E8"]:inner+=1
  if key in ["P8","L8","C8"]:
   skyline+=1
   var actual:AABB=m.global_transform*m.get_aabb()
   if actual.grow(.32).intersects(district):crossings.append(m.name)
 check(inner>=7,"Near kiosk, gallery, pier, grip and fittings: "+str(inner))
 check(skyline>=50 and crossings.is_empty(),"Skyline beyond district: "+str(skyline)+" intrusive "+str(crossings))
 check(owner_node.find_children("*","Camera3D",true,false).is_empty(),"No injected cameras")
 check(owner_node.find_children("*","Light3D",true,false).is_empty(),"No injected lights")
func reach(label:String,start:Vector3,target:Vector3,jumps:Array=[],grab:=true,fold:=999.,slide:=[-3.,-1.],sprint:=true):
 if label=="P_upgraded":
  # The existing northeast fingerpost is at (5.6,0,-6.09).
  # Test its open approach, then both ways tight to the tea-house sill.
  for x in [.72,-5.375,5.055,5.521]:
   for sign_value in [-1.,1.]:
    var offset:=12.2 if x==.72 else 7.94
    if x==5.521:offset=5.079
    var from:=Vector3(x,0.,offset*sign_value)
    var to:=Vector3(x,0.,-offset*sign_value)
    await super.reach("U_gallery_%s_%s"%[x,sign_value],from,to,[],false)
 await super.reach(label,start,target,jumps,grab,fold,slide,sprint)
