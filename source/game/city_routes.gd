extends RefCounted
## Authored section endpoints. Every straight is expanded to adjacent rooftops
## before it is handed to the controller, so hints and respawns also know bends.
const LINES := [
	{
		"id":"dock", "title":"东港快线",
		"corners":[Vector2i(4,4),Vector2i(4,1),Vector2i(7,1),Vector2i(7,-1),
			Vector2i(7,-3),Vector2i(9,-3),Vector2i(9,-5),Vector2i(6,-5),
			Vector2i(6,-7),Vector2i(4,-7)],
		"labels":["集装箱场","船坞东门","桥吊","通风井","红塔","港口外廊","吊装平台","海风道","引航台"]
	},
	{
		"id":"garden", "title":"花园天际线",
		"corners":[Vector2i(-3,4),Vector2i(-3,2),Vector2i(-6,2),Vector2i(-6,0),
			Vector2i(-6,-2),Vector2i(-9,-2),Vector2i(-9,-5),Vector2i(-6,-5),
			Vector2i(-6,-7),Vector2i(-8,-7),Vector2i(-8,-9)],
		"labels":["西市入口","玻璃花房","空中花园","飞桥","树荫长廊","花台","山腰电台","天文台","北门广场","日落观景台"]
	},
	{
		"id":"relay", "title":"环城接力",
		"corners":[Vector2i(-9,8),Vector2i(-9,4),Vector2i(-7,4),Vector2i(-7,0),
			Vector2i(-7,-4),Vector2i(-9,-4),Vector2i(-9,-8),Vector2i(-5,-8),
			Vector2i(-1,-8),Vector2i(3,-8),Vector2i(6,-8),Vector2i(9,-8),
			Vector2i(9,-4),Vector2i(9,0),Vector2i(9,4),Vector2i(7,4),
			Vector2i(7,8),Vector2i(3,8),Vector2i(-1,8),Vector2i(-5,8),Vector2i(-8,8)],
		"labels":["西南花市","风廊","温室","青桥","蔷薇台","观景台","信号塔","天线阵列","北岸","码头西口","东岸灯塔","起重机","海关楼顶","造船厂","黄线入口","车站东翼","站前大楼","南方剧场","轨道尽头","终点平台"]
	}
]
const PICKUP_CELLS := [
	Vector2i(1,1),Vector2i(-2,0),Vector2i(1,-2),Vector2i(3,2),
	Vector2i(5,0),Vector2i(8,3),Vector2i(8,-4),Vector2i(10,-7),
	Vector2i(-6,1),Vector2i(-5,-4),Vector2i(-10,-3),Vector2i(-8,6),
	Vector2i(-4,-8),Vector2i(-1,-6),Vector2i(2,-10),Vector2i(5,-9),
	Vector2i(-5,7),Vector2i(-2,9),Vector2i(3,6),Vector2i(8,9)
]

static func cells(vertices:Array) -> Array[Vector2i]:
	var result:Array[Vector2i]=[]
	var p:Vector2i=vertices[0]
	result.append(p)
	for i in range(1,vertices.size()):
		var goal:Vector2i = vertices[i]
		var d:Vector2i = (goal-p).sign()
		assert(d.x==0 or d.y==0, "Route legs must be cardinal")
		while p!=goal:
			p+=d
			result.append(p)
	return result

static func course(id:String, title:String, spawn:Vector3, points:Array[Vector3], gates:Array[Vector3], names:Array[String]) -> Dictionary:
	var distance := 0.0
	var path:Array[Vector3]=[spawn]
	for point in points:
		distance+=path.back().distance_to(point)
		path.append(point)
	return {"id":id,"title":title,"spawn":spawn,"points":points,"path":path,"gates":gates,"names":names,"length":distance}

static func from_line(line:Dictionary, centers:Dictionary) -> Dictionary:
	var points:Array[Vector3]=[]
	var gates:Array[Vector3]=[]
	var names:Array[String]=[]
	for cell in cells(line.corners):
		points.append(centers[cell]+Vector3.UP*.10)
	for i in range(1,line.corners.size()):
		gates.append(centers[line.corners[i]]+Vector3.UP*.10)
		names.append(line.labels[i-1])
	var spawn:=points[0]+Vector3.BACK*4.7
	return course(line.id,line.title,spawn,points,gates,names)
