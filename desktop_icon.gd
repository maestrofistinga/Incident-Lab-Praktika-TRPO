extends Control

var kind: StringName
var ink := Color("#dce4ff")


func _init(symbol: StringName, dimensions := 18, color := Color("#dce4ff")) -> void:
	kind = symbol
	ink = color
	custom_minimum_size = Vector2(dimensions, dimensions)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(size * 0.5 - Vector2(9, 9))
	match kind:
		&"logo", &"start":
			_stroke([Vector2(1, 13), Vector2(7, 3), Vector2(11, 3), Vector2(17, 13)])
			_stroke([Vector2(5, 13), Vector2(13, 13)])
			draw_circle(Vector2(9, 9), 1.3, ink, true, -1.0, true)
		&"catalog":
			for x in [2, 10]:
				for y in [2, 10]:
					draw_rect(Rect2(x, y, 5, 5), ink, false, 1.4)
		&"sound", &"muted":
			_stroke([Vector2(1, 7), Vector2(4, 7), Vector2(8, 3), Vector2(8, 15),
				Vector2(4, 11), Vector2(1, 11), Vector2(1, 7)])
			if kind == &"muted":
				_stroke([Vector2(11, 7), Vector2(16, 12)])
				_stroke([Vector2(11, 12), Vector2(16, 7)])
			else:
				draw_arc(Vector2(8, 9), 4, -0.75, 0.75, 12, ink, 1.5, true)
				draw_arc(Vector2(8, 9), 8, -0.65, 0.65, 12, ink, 1.5, true)
		&"ticket":
			_stroke([Vector2(4, 17), Vector2(4, 1), Vector2(11, 1), Vector2(14, 4),
				Vector2(14, 17), Vector2(4, 17)])
			_stroke([Vector2(7, 7), Vector2(11, 7)])
			_stroke([Vector2(7, 11), Vector2(11, 11)])
		&"folder":
			_stroke([Vector2(1, 15), Vector2(1, 4), Vector2(7, 4), Vector2(9, 6), Vector2(17, 6), Vector2(17, 15), Vector2(1, 15)])
		&"task":
			draw_rect(Rect2(1, 2, 16, 14), ink, false, 1.4)
			_stroke([Vector2(3, 10), Vector2(6, 10), Vector2(8, 6), Vector2(11, 12), Vector2(13, 9), Vector2(15, 9)])
		&"settings":
			draw_arc(Vector2(9, 9), 6.0, 0, TAU, 22, ink, 1.4, true)
			draw_arc(Vector2(9, 9), 2.4, 0, TAU, 18, ink, 1.4, true)
			for index in 6:
				var point := Vector2.from_angle(index * TAU / 6)
				_stroke([Vector2(9, 9) + point * 6.0, Vector2(9, 9) + point * 8.0])
		&"doc":
			_stroke([Vector2(4, 1), Vector2(11, 1), Vector2(15, 5), Vector2(15, 17), Vector2(4, 17), Vector2(4, 1)])
			_stroke([Vector2(11, 1), Vector2(11, 6), Vector2(15, 6)])
			_stroke([Vector2(7, 9), Vector2(12, 9)])
			_stroke([Vector2(7, 13), Vector2(12, 13)])
		&"trash":
			_stroke([Vector2(3, 5), Vector2(15, 5)])
			_stroke([Vector2(7, 5), Vector2(7, 2), Vector2(11, 2), Vector2(11, 5)])
			_stroke([Vector2(5, 6), Vector2(6, 16), Vector2(12, 16), Vector2(13, 6)])
		&"browser":
			draw_arc(Vector2(9, 9), 7.5, 0, TAU, 28, ink, 1.4, true)
			_stroke([Vector2(1.7, 9), Vector2(16.3, 9)], 1.25)
			_stroke([Vector2(9, 1.7), Vector2(6.7, 5), Vector2(6, 9),
				Vector2(6.7, 13), Vector2(9, 16.3)], 1.25)
			_stroke([Vector2(9, 1.7), Vector2(11.3, 5), Vector2(12, 9),
				Vector2(11.3, 13), Vector2(9, 16.3)], 1.25)
		&"network":
			for radius in [4.0, 8.0, 12.0]:
				draw_arc(Vector2(9, 16), radius, 4.07, 5.36, 16, ink, 1.5, true)
			draw_circle(Vector2(9, 16), 1.2, ink)
		&"keyboard":
			draw_rect(Rect2(1, 4, 16, 10), ink, false, 1.4)
			for x in [4, 7, 10, 13]:
				draw_circle(Vector2(x, 7), 0.65, ink)
			_stroke([Vector2(5, 11), Vector2(13, 11)])
		&"calc":
			draw_rect(Rect2(3, 1, 12, 16), ink, false, 1.4)
			_stroke([Vector2(6, 6), Vector2(12, 6)])
			for x in [6, 9, 12]:
				for y in [9, 13]:
					draw_circle(Vector2(x, y), 0.8, ink)
		&"print":
			draw_rect(Rect2(2, 5, 14, 8), ink, false, 1.4)
			draw_rect(Rect2(5, 1, 8, 4), ink, false, 1.4)
			draw_rect(Rect2(5, 10, 8, 7), ink, false, 1.4)
		&"check":
			_stroke([Vector2(3, 9), Vector2(7, 13), Vector2(15, 5)], 2.0)


func _stroke(points: PackedVector2Array, width := 1.5) -> void:
	draw_polyline(points, ink, width, true)

