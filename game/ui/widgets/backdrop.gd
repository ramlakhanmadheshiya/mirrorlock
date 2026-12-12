class_name Backdrop
extends Control
## A pair of architectural panels mirrored across the screen.

var top: Color = Style.DEFAULT_SKY_TOP
var bottom: Color = Style.DEFAULT_SKY_BOTTOM
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func set_sky(new_top: Color, new_bottom: Color, seconds: float = 0.8) -> void:
	if _tween:
		_tween.kill()
	if top == new_top and bottom == new_bottom:
		queue_redraw()
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "top", new_top, seconds)
	_tween.tween_property(self, "bottom", new_bottom, seconds)
	_tween.tween_method(func(_progress: float) -> void: queue_redraw(), 0.0, 1.0, seconds)


func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	var centre: float = size.x * 0.5
	var unit: float = minf(size.x, 840.0)
	if not Style.DARK:
		_draw_light_shapes(centre, unit)
		return
	var seam: Color = Color(Style.INK, 0.065)
	for side: float in [-1, 1]:
		var a: float = centre + side * unit * 0.21
		var b: float = centre + side * unit * 0.39
		var c: float = centre + side * unit * 0.52
		var panel: PackedVector2Array = PackedVector2Array([
			Vector2(a, 0), Vector2(c, 0), Vector2(c, size.y),
			Vector2(b, size.y), Vector2(b, size.y * 0.57), Vector2(a, size.y * 0.38)])
		draw_colored_polygon(panel, Color(Style.INK, 0.026))
		draw_polyline(PackedVector2Array([panel[5], panel[4], panel[3]]), seam, 1.0, true)
	var light: Rect2 = Rect2(centre - unit * 0.63, 0, unit * 1.26, size.y * 0.72)
	draw_texture_rect(Style.glow_texture(), light, false, Color(Style.AMBER, 0.08 if Style.DARK else 0.05))


func _draw_light_shapes(centre: float, unit: float) -> void:
	var left: float = centre - unit * 0.49
	var right: float = centre + unit * 0.49
	draw_circle(Vector2(left, size.y * 0.25), unit * 0.19, Color("FFD990", 0.35), true, -1.0, true)
	draw_circle(Vector2(right, size.y * 0.28), unit * 0.16, Color("F5B4F3", 0.39), true, -1.0, true)
	draw_circle(Vector2(left, size.y * 0.75), unit * 0.19, Color("9AE6CB", 0.38), true, -1.0, true)
	draw_circle(Vector2(right, size.y * 0.76), unit * 0.20, Color("B6A2FA", 0.28), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		for i: int in 7:
			var p: Vector2 = Vector2(centre + side * unit * (0.37 + float(i % 3) * 0.05), size.y * (0.12 + float(i) * 0.123))
			var col: Color = Look.pair_color(i)
			if i % 2 == 0:
				draw_circle(p, 4.0 + float(i % 3), Color(col, 0.76), true, -1.0, true)
			else:
				var r: float = 5.0 + float(i % 3)
				draw_colored_polygon(PackedVector2Array([p + Vector2.UP * r, p + Vector2.RIGHT * r, p + Vector2.DOWN * r, p + Vector2.LEFT * r]), Color(col, 0.72))
