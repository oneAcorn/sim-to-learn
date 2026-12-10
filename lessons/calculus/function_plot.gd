extends Control

signal picked_x(value: float)
const Model = preload("res://lessons/calculus/calculus_model.gd")
const CURVE := Color("#bceab6")
const SECANT := Color("#f7bc75")
const TANGENT := Color("#a4d4f8")
const TICKS := Color("#acc6bd")
const GRID := Color("#355650")
const AXIS := Color("#718e83")
const DOMAIN := 2.8
var model: Model
var font: Font
var plot: Rect2
var low := -1.0
var high := 7.0

func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = CURSOR_CROSS

func screen_point(x: float, y: float) -> Vector2:
	return plot.position + Vector2((x + DOMAIN) / (2 * DOMAIN) * plot.size.x, (high - y) / (high - low) * plot.size.y)

func text_at(p: Vector2, value: String, color: Color, px := 14) -> void:
	draw_string(font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	if model == null or size.x < 120 or size.y < 100:
		return
	plot = Rect2(48, 22, size.x - 80, size.y - 62)
	var tick := 1.0
	match model.curve:
		Model.FunctionKind.QUADRATIC:
			low = -0.8
			high = 7.0
		Model.FunctionKind.CUBIC:
			var extent := 7.0
			if model.mode == Model.Mode.DERIVATIVE:
				extent = maxf(extent, absf(model.f(model.x + model.gap())) + 1)
			low = -extent
			high = extent
			tick = 2.0 if extent <= 8 else 4.0
		Model.FunctionKind.SINE:
			low = -1.65
			high = 1.65
			tick = 0.5
	draw_axes(tick)
	if model.mode == Model.Mode.INTEGRAL:
		draw_rectangles()
	else:
		draw_slopes()
	var path := PackedVector2Array()
	for i in 361:
		var t := lerpf(-DOMAIN, DOMAIN, i / 360.0)
		var y := model.f(t)
		if y >= low and y <= high:
			path.append(screen_point(t, y))
	if path.size() > 1:
		draw_polyline(path, CURVE, 3.2, true)
	if model.mode == Model.Mode.DERIVATIVE:
		var a_pos := screen_point(model.x, model.f(model.x))
		var t := model.x + model.gap()
		var b_pos := screen_point(t, model.f(t))
		if model.gap_index != 0 and a_pos.distance_to(b_pos) > 16:
			mark(b_pos, "B", SECANT, -17 if b_pos.x < a_pos.x else 10)
		mark(a_pos, "A", CURVE, -17 if b_pos.x >= a_pos.x else 10)
	else:
		if not is_equal_approx(model.a, model.b):
			mark(screen_point(model.a, 0), "a", CURVE, -17 if model.a < model.b else 10)
		mark(screen_point(model.b, 0), "b" if model.a != model.b else "a = b", SECANT, 10)

func draw_axes(step_y: float) -> void:
	for i in range(-5, 6):
		var x := float(i) * 0.5
		var top := screen_point(x, high)
		var bottom := screen_point(x, low)
		draw_line(top, bottom, AXIS if i == 0 else GRID, 1)
		if i % 2 == 0:
			text_at(bottom + Vector2(-5, 20), str(i / 2), TICKS)
	for j in range(ceili(low / step_y), floori(high / step_y) + 1):
		var y := j * step_y
		var left := screen_point(-DOMAIN, y)
		draw_line(left, screen_point(DOMAIN, y), AXIS if j == 0 else GRID, 1)
		text_at(left + Vector2(-35, 5), Model.num(y), TICKS)
	text_at(screen_point(DOMAIN, 0) + Vector2(7, 4), "x", TICKS)
	text_at(screen_point(0, high) + Vector2(6, -5), "y", TICKS)

func draw_slopes() -> void:
	var a := screen_point(model.x, model.f(model.x))
	var h := model.gap()
	if h != 0.0:
		var b := screen_point(model.x + h, model.f(model.x + h))
		var corner := Vector2(b.x, a.y)
		if absf(a.y - b.y) > 0.1:
			draw_colored_polygon(PackedVector2Array([a, corner, b]), Color(SECANT, 0.15))
		draw_dashed_line(a, corner, SECANT, 1, 6)
		draw_dashed_line(corner, b, SECANT, 1, 6)
	slope_line(model.derivative(model.x), TANGENT, true)
	if h != 0.0:
		slope_line(model.secant(), SECANT, false)

func slope_line(slope: float, color: Color, dashed: bool) -> void:
	var left := -DOMAIN
	var right := DOMAIN
	var intercept := model.f(model.x) - slope * model.x
	if absf(slope) > 0.000001:
		var t1 := (low - intercept) / slope
		var t2 := (high - intercept) / slope
		left = maxf(left, minf(t1, t2))
		right = minf(right, maxf(t1, t2))
	var p := screen_point(left, slope * left + intercept)
	var q := screen_point(right, slope * right + intercept)
	if dashed:
		draw_dashed_line(p, q, color, 2, 8, true, true)
	else:
		draw_line(p, q, color, 2, true)

func draw_rectangles() -> void:
	if model.a == model.b:
		return
	for i in model.count():
		var t := model.midpoint(i)
		var height := model.f(t)
		var color := SECANT if height * model.width() >= 0 else TANGENT
		var p := screen_point(t - model.width() / 2, 0)
		var q := screen_point(t + model.width() / 2, height)
		var box := Rect2(p, q - p).abs()
		draw_rect(box, Color(color, 0.3))
		draw_rect(box, Color(color, 0.9), false, 1)
		draw_circle(screen_point(t, height), 2.5, color, true, -1, true)

func mark(p: Vector2, name_: String, color: Color, dx: int) -> void:
	draw_circle(p, 5.5, color, true, -1, true)
	draw_circle(p, 2.4, Color("#193b35"), true, -1, true)
	text_at(p + Vector2(dx, -8), name_, color, 15)

func _gui_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var drag: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if (click or drag) and plot.size.x > 0:
		picked_x.emit(lerpf(-DOMAIN, DOMAIN, (event.position.x - plot.position.x) / plot.size.x))
		accept_event()
