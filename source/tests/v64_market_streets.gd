extends "res://tests/v64_market_walk.gd"
## Street-level continuity: two closed circuits, no sprint jump, teleport,
## moving cable, edge trick, or respawn inside a course.
const NORTH:=[[80,-2,0],[93,-2,0],[93,18,0],[92.1,30,0],[92,76.3,0],[91,105,0],[91,107.83,0],[80,107.72,0],
	[80,139.9,0],[63.45,140.2,0],[63.39,156.39,0],[51.7,157.67,0],[30.34,158.54,0],[30.23,163.36,0],[5.67,163.16,0],
	[5.63,140.3,0],[0,140,0],[0,66.2,0],[67.72,65.58,0],[67.72,-2,0],[80,-2,0]]
const WEST:=[[-66,0,0],[-130.6,0,0],[-130.6,21.7,0],[-151.41,22,0],[-151.41,39.73,0],[-157.1,39.81,0],[-157.48,84.65,0],[-130.7,84.56,0],[-130.7,94,0],[-108,94,0],[-108,83.164,0],
	[-66,83.189,0],[-66,0,0]]
func _test()->void:
	await boot()
	for pair in [[NORTH,"Clockwise north bank"],[WEST,"West isle loop"]]:
		var route:Array=pair[0]
		var c:Array=route[0]
		await series(Vector3(c[0],0,-c[1]),route.slice(1),pair[1])
		check(actions.is_empty(),"No parkour action required")
	print("MARKET_CIRCUITS ",total-failures,"/",total)
	quit(1 if failures>0 else 0)
