extends StaticBody3D
## 药房东侧采光棚、织院布廊。新增碰撞独立于原 DistrictCollision。
## Boxes reproduce the beam depth and finished deck area of the two Blender meshes.
const FIXTURES := [
    ["ApothecaryTransom",-32.,-30.68,17.69,19.62,2.55,.335],
    ["WeaversGallery",-29.85,-28.,20.25,23.82,4.09,.438]
]
static func install(stage:Node3D)->void:
    var body:=StaticBody3D.new()
    body.name="ApothecaryCrossing"
    stage.add_child(body)
    for row in FIXTURES:
        var slat:=CollisionShape3D.new()
        slat.name=row[0]
        var box:=BoxShape3D.new()
        box.size=Vector3(row[2]-row[1],row[6],row[4]-row[3])
        slat.shape=box
        slat.position=Vector3((row[1]+row[2])*.5,row[5]-row[6]*.5,-.5*(row[3]+row[4]))
        slat.set_meta(&"v64_footstep",1 if row[0]=="ApothecaryTransom" else 3)
        body.add_child(slat)
