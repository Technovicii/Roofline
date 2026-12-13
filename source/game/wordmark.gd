extends Control
## Hand-plotted italic lettering; no external display font.
const LINES := {
	"R": [[0, 0, 36, 0, 45, 10, 45, 34, 35, 43, 48, 78, 30, 78, 18, 46, 15, 46, 15, 78, 0, 78],
		[15, 14, 29, 14, 30, 16, 30, 29, 27, 32, 15, 32]],
	"O": [[0, 10, 10, 0, 36, 0, 46, 10, 46, 68, 36, 78, 10, 78, 0, 68],
		[15, 16, 17, 14, 29, 14, 31, 16, 31, 62, 29, 64, 17, 64, 15, 62]],
	"F": [[0, 0, 43, 0, 43, 14, 15, 14, 15, 32, 37, 32, 37, 46, 15, 46, 15, 78, 0, 78]],
	"L": [[0, 0, 15, 0, 15, 64, 42, 64, 42, 78, 0, 78]],
	"I": [[0, 0, 15, 0, 15, 78, 0, 78]],
	"N": [[0, 0, 14, 0, 34, 42, 34, 0, 48, 0, 48, 78, 34, 78, 14, 36, 14, 78, 0, 78]],
	"E": [[0, 0, 44, 0, 44, 14, 15, 14, 15, 31, 38, 31, 38, 45, 15, 45, 15, 64, 44, 64, 44, 78, 0, 78]]
}
const ADVANCE := [54, 53, 53, 50, 49, 22, 55, 44]

func _draw() -> void:
	var x := 0
	for i in range(8):
		var ch := "ROOFLINE"[i]
		var paths: Array = LINES[ch]
		for j in range(paths.size()):
			var path: Array = paths[j]
			var ink := Color("f5f3ea") if j == 0 else Color("0b171d")
			if ch == "I": ink = Color("ffb460")
			var points := PackedVector2Array()
			for k in range(0, path.size(), 2):
				var y: float = path[k + 1]
				points.append(Vector2((x + path[k] + (78.0 - y) * 0.17) * size.x / 394.0, y * size.y / 78.0))
			draw_colored_polygon(points, ink)
			points.append(points[0])
			draw_polyline(points, ink, 0.9, true)
		x += ADVANCE[i]
