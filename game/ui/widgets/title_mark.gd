class_name TitleMark
extends Control
## Wordmark with a small mirrored emblem.

var text: String
var font_size: int


func _init(t: String = "Mirrorlock", fs: int = 76) -> void:
	text = t
	font_size = fs
	custom_minimum_size.y = fs * 1.16
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var font: Font = UIKit.font(800)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var mark_size: float = font_size * 0.73
	var gap: float = font_size * 0.22
	var x: float = (size.x - width - mark_size - gap) * 0.5
	var mark: Rect2 = Rect2(x, (size.y - mark_size) * 0.5, mark_size, mark_size)
	var fill: Color = Style.AMBER if Style.DARK else Color("F1E3FF")
	var edge: Color = Color.TRANSPARENT if Style.DARK else Color("CFB3F5")
	draw_style_box(UIKit.box(fill, int(mark_size * 0.22), edge, 2 if not Style.DARK else 0), mark)
	var centre: Vector2 = mark.get_center()
	var symbol: Color = Style.PAPER_INK if Style.DARK else Color("7947BA")
	draw_line(centre - Vector2(0, mark_size * 0.27), centre + Vector2(0, mark_size * 0.27), Color(symbol, 0.45), 2.0, true)
	for side: float in [-1.0, 1.0]:
		var a: Vector2 = centre + Vector2(side * 0.13, -0.18) * mark_size
		var b: Vector2 = centre + Vector2(side * 0.29, 0) * mark_size
		var c: Vector2 = centre + Vector2(side * 0.13, 0.18) * mark_size
		var ink: Color = Color("C94C85") if not Style.DARK and side > 0 else symbol
		draw_polyline(PackedVector2Array([a, b, c]), ink, 3.0, true)
	var baseline: float = size.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(mark.end.x + gap, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Style.INK)
