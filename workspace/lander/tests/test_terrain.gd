extends "res://tests/TestCase.gd"

const Generator = preload("res://scripts/TerrainGenerator.gd")
const VIEW = Vector2(1152, 648)

func _initialize() -> void:
	var gen = Generator.new()
	check(gen.generate_terrain(42, VIEW) == gen.generate_terrain(42, VIEW), "misma semilla, mismo terreno")
	check(gen.generate_terrain(42, VIEW) != gen.generate_terrain(123, VIEW), "otra semilla, otro terreno")

	for level in [1, 5, 15]:
		for s in range(100):
			var where = " (nivel %d, semilla %d)" % [level, s]
			var data = gen.generate_terrain(s, VIEW, level)
			var points = data["terrain_points"]
			var pad = data["platform_points"]
			check(points[0].x == 0.0 and is_equal_approx(points[-1].x, VIEW.x), "cubre el ancho" + where)
			var inside = true
			var ordered = true
			for i in points.size():
				inside = inside and points[i].y >= VIEW.y * 0.35 - 0.1 and points[i].y <= VIEW.y
				ordered = ordered and (i == 0 or points[i].x >= points[i - 1].x)
			check(inside, "alturas dentro de límites" + where)
			check(ordered, "x nunca retrocede" + where)
			check(pad.size() == 2 and pad[0].y == pad[1].y, "plataforma plana" + where)
			check(pad[1].x - pad[0].x >= 30.0, "plataforma más ancha que la nave" + where)
	finish()
