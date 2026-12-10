extends Control

const Model = preload("res://lessons/calculus/calculus_model.gd")
const Plot = preload("res://lessons/calculus/function_plot.gd")
enum Stage { CLOCK, AVERAGE, CLOSER, DERIVATIVE, CRUISE, SLICES, INTEGRAL }

var motion := Model.new() # In this journey f(t) is distance in metres.
var stage := Stage.CLOCK
var time := 1.0
var gap := 1.0
var pieces := 2
var font: Font
var box: Rect2

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func caption(pos: Vector2, words: String, color := Plot.TICKS, px := 17) -> void:
	draw_string(font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func point(t: float, y: float) -> Vector2:
	return box.position + Vector2(t / 2 * box.size.x, (1 - y / 4) * box.size.y)

func _draw() -> void:
	if size.x < 200 or size.y < 120:
		return
	if stage == Stage.CLOCK:
		draw_track()
		return
	box = Rect2(52, 48, size.x - 96, size.y - 96)
	var is_speed := stage >= Stage.CRUISE
	caption(Vector2(12, 24), "车速（米/秒）" if is_speed else "路程（米）")
	caption(Vector2(box.end.x - 80, size.y - 2), "时间（秒）")
	for i in 5:
		var t := i * 0.5
		draw_line(point(t, 0), point(t, 4), Plot.GRID)
		draw_line(point(0, i), point(2, i), Plot.AXIS if i == 0 else Plot.GRID)
		caption(point(t, 0) + Vector2(-6, 20), Model.num(t), Plot.TICKS, 14)
		caption(point(0, i) + Vector2(-25, 5), str(i), Plot.TICKS, 14)
	if is_speed:
		draw_speed_chart()
	else:
		draw_distance_chart()

func draw_track() -> void:
	var start := Vector2(54, size.y * 0.61)
	var length := size.x - 108
	var finish := start + Vector2(length, 0)
	var tick_width := length / 4.0
	var px := start.x + motion.f(time) * tick_width
	caption(Vector2(start.x, start.y - 101), "起点", Plot.TICKS, 16)
	draw_dashed_line(start - Vector2(0, 90), start, Plot.TICKS, 1, 5)
	draw_rect(Rect2(start, Vector2(length, 12)), Color("#45655b"))
	draw_line(start, Vector2(px, start.y), Plot.SECANT, 4)
	for i in 17:
		var base := start + Vector2(tick_width * i / 4, 12)
		draw_line(base, base + Vector2(0, 12 if i % 4 == 0 else 5), Plot.TICKS)
		if i % 4 == 0:
			caption(base + Vector2(-5, 35), str(i / 4), Plot.TICKS)
	caption(finish + Vector2(-48, 71), "米（m）")
	var car := Vector2(px, start.y)
	var body := PackedVector2Array([
		car + Vector2(-36, -10), car + Vector2(-36, -24), car + Vector2(-23, -28),
		car + Vector2(-13, -43), car + Vector2(9, -43), car + Vector2(23, -28),
		car + Vector2(36, -23), car + Vector2(36, -10)])
	draw_colored_polygon(body, Plot.CURVE)
	draw_colored_polygon(PackedVector2Array([car+Vector2(-17,-29), car+Vector2(-9,-39), car+Vector2(7,-39), car+Vector2(16,-29)]), Color("#34584e"))
	for offset in [-22, 21]:
		draw_circle(car + Vector2(offset, -9), 9, Color("#162e2a"), true, -1, true)
		draw_circle(car + Vector2(offset, -9), 4, Plot.TICKS, true, -1, true)
	draw_circle(car, 4, Plot.SECANT, true, -1, true)

func draw_distance_chart() -> void:
	var points := PackedVector2Array()
	for i in 121:
		var t := float(i) / 60
		points.append(point(t, motion.f(t)))
	draw_polyline(points, Plot.CURVE, 3.5, true)
	var a := point(1, motion.f(1))
	if stage == Stage.DERIVATIVE:
		draw_dashed_line(point(0.5, 0), point(2, 3), Plot.TANGENT, 3, 9, true, true)
		caption(point(1.58, 2.16) + Vector2(8, 21), "切线", Plot.TANGENT)
	else:
		var end_time := 1 + (gap if stage == Stage.CLOSER else 1.0)
		var b := point(end_time, motion.f(end_time))
		var corner := Vector2(b.x, a.y)
		draw_colored_polygon(PackedVector2Array([a, corner, b]), Color(Plot.SECANT, 0.12))
		draw_dashed_line(a, corner, Plot.SECANT, 1.2, 5)
		draw_dashed_line(corner, b, Plot.SECANT, 1.2, 5)
		draw_line(a, b, Plot.SECANT, 3, true)
		draw_circle(b, 5, Plot.SECANT, true, -1, true)
		if stage == Stage.AVERAGE:
			caption(b + Vector2(-130, -10), "2 秒，4 米", Plot.SECANT)
			caption((a + corner) / 2 + Vector2(-24, 24), "经过 1 秒", Plot.SECANT)
			caption((corner + b) / 2 + Vector2(-84, 5), "多走 3 米", Plot.SECANT)
	draw_circle(a, 5, Plot.CURVE, true, -1, true)
	caption(a + Vector2(-85, -12), "1 秒，1 米", Plot.CURVE)

func draw_speed_chart() -> void:
	if stage == Stage.CRUISE:
		shade(0, 2, 3, Plot.SECANT)
		draw_line(point(0, 3), point(2, 3), Plot.CURVE, 3, true)
		caption(point(0.5, 1.5), "宽 2 秒 × 高 3 米/秒", Plot.SECANT, 20)
		return
	if stage == Stage.SLICES:
		var width := 2.0 / pieces
		for i in pieces:
			var t := i * width
			shade(t, t + width, motion.derivative(t + width), Plot.TANGENT, motion.derivative(t))
			shade(t, t + width, motion.derivative(t), Plot.SECANT)
	else:
		draw_colored_polygon(PackedVector2Array([point(0,0), point(2,0), point(2,4)]), Color(Plot.SECANT, 0.27))
		caption(point(1.10, 0.82), "这块面积 = 路程", Plot.SECANT, 18)
	draw_line(point(0, 0), point(2, motion.derivative(2)), Plot.CURVE, 3.5, true)

func shade(start: float, end: float, height: float, color: Color, base := 0.0) -> void:
	if height <= base:
		return
	var area := Rect2(point(start, height), point(end, base) - point(start, height))
	draw_rect(area, Color(color, 0.34))
	draw_rect(area, color, false, 1)
