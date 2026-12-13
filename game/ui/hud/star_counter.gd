extends CanvasLayer
## Big star icon and number in the top-left corner, for the car at `car_path`.
## Placeholder until the real HUD in backlog item 7.

@export var car_path: NodePath

var _label: Label


func _ready() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(24, 20)
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	var icon := Control.new()
	icon.custom_minimum_size = Vector2(56, 56)
	var star := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		var r := 27.0 if i % 2 == 0 else 12.0
		points.append(Vector2(28, 30) + Vector2(cos(angle), sin(angle)) * r)
	star.polygon = points
	star.color = StarPickup.GOLD
	var outline := Line2D.new()
	points.append(points[0])
	outline.points = points
	outline.width = 3.0
	outline.default_color = Color.WHITE
	icon.add_child(star)
	icon.add_child(outline)
	row.add_child(icon)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color("1d3557"))
	_label.add_theme_constant_override("outline_size", 10)
	row.add_child(_label)

	var car: Car = get_node(car_path)
	car.stars_changed.connect(_show)
	_show(car.stars)


func _show(count: int) -> void:
	_label.text = str(count)
	if count > 0:
		_label.pivot_offset = _label.size / 2.0
		var tween := create_tween()
		tween.tween_property(_label, "scale", Vector2.ONE * 1.4, 0.08)
		tween.tween_property(_label, "scale", Vector2.ONE, 0.2)
