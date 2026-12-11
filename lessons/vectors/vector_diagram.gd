extends Control

const Model = preload("res://lessons/vectors/vector_model.gd")
const Op = Model.Op
const A_COLOR := Color("#a8e9c5")
const B_COLOR := Color("#92cef2")
const GOLD := Color("#ffd18a")
const AXIS := Color("#708796")
const GRID := Color("#344d5b")
signal moved(which: String, value: Vector2)

var model: Model
var font: Font
var dragging := ""
var drag_tip := Vector2.ZERO
var drag_start := Vector2.ZERO
var drag_scale := 1.0
var show_hand_rule := false
var label_rects: Array[Rect2] = []

func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)
	mouse_exited.connect(func(): mouse_default_cursor_shape = CURSOR_ARROW)

func origin() -> Vector2:
	return (size * 0.5).round()

func unit_size() -> float:
	var extent := Vector2(4, 3.5).max(model.a.abs())
	if model.uses_b():
		extent = extent.max(model.b.abs())
	match model.op:
		Op.ADD, Op.CROSS: extent = extent.max((model.a + model.b).abs())
		Op.SCALE: extent = extent.max((model.k * model.a).abs())
		Op.COMBINE: extent = extent.max((model.k * model.a).abs()).max((model.k * model.a + model.m * model.b).abs())
		Op.DOT, Op.PROJECT: extent = extent.max(model.projection().abs())
	if model.op == Op.DOT:
		var height := model.dot_rectangle_height()
		extent = extent.max(height.abs()).max((model.projection() + height).abs())
	return maxf(1, minf((size.x / 2 - 54) / extent.x, (size.y / 2 - 34) / extent.y))

var scale_px := 1.0

func screen(v: Vector2) -> Vector2:
	return origin() + Vector2(v.x, -v.y) * scale_px

func handle_at(pos: Vector2) -> String:
	var da := pos.distance_to(screen(model.a))
	var db := pos.distance_to(screen(model.b)) if model.uses_b() else INF
	if minf(da, db) > 18: return ""
	return "a" if da <= db else "b"

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = handle_at(event.position)
			drag_start = event.position
			drag_tip = model.a if dragging == "a" else model.b
			drag_scale = scale_px
		else:
			dragging = ""
		accept_event()
	elif event is InputEventMouseMotion:
		if dragging != "":
			var offset: Vector2 = (event.position - drag_start) / drag_scale
			var v := (drag_tip + Vector2(offset.x, -offset.y)).snappedf(0.5)
			moved.emit(dragging, v.clampf(-4, 4))
		mouse_default_cursor_shape = CURSOR_DRAG if dragging != "" or handle_at(event.position) != "" else CURSOR_ARROW

func _draw() -> void:
	if not model: return
	scale_px = unit_size()
	label_rects.clear()
	draw_grid()
	var a := model.a
	var b := model.b
	match model.op:
		Op.ADD, Op.CROSS:
			if not is_zero_approx(a.cross(b)):
				draw_colored_polygon(PackedVector2Array([screen(Vector2.ZERO), screen(a), screen(a+b), screen(b)]), Color(GOLD, 0.14))
			dashed(a, a+b, B_COLOR)
			dashed(b, a+b, A_COLOR)
		Op.LENGTH, Op.COMPONENTS:
			var corner := Vector2(a.x, 0)
			draw_arrow(Vector2.ZERO, corner, GOLD, 2)
			draw_arrow(corner, a, GOLD, 2)
			right_angle(corner, Vector2.ZERO, a)
		Op.UNIT:
			draw_arc(origin(), scale_px, 0, TAU, 96, Color(GOLD, 0.7), 1.8, true)
		Op.DOT, Op.PROJECT:
			if b != Vector2.ZERO:
				var p := model.projection()
				if model.op == Op.DOT and p != Vector2.ZERO:
					var h := model.dot_rectangle_height()
					draw_colored_polygon(PackedVector2Array([origin(), screen(p), screen(p+h), screen(h)]), Color(GOLD, 0.2))
					draw_polyline(PackedVector2Array([origin(), screen(h), screen(h+p), screen(p)]), Color(GOLD, 0.65), 1.5, true)
					tag(h/2, "|b|", GOLD)
				var direction := Vector2(b.normalized().x, -b.normalized().y)
				draw_dashed_line(origin()-direction*size.length(), origin()+direction*size.length(), Color(B_COLOR, 0.45), 1.3, 6)
				dashed(a, p, GOLD)
				right_angle(p, p + b.normalized(), a)
		Op.ANGLE:
			draw_angle()
	draw_arrow(Vector2.ZERO, a, A_COLOR, 4)
	if model.uses_b():
		draw_arrow(Vector2.ZERO, b, B_COLOR, 4)
	match model.op:
		Op.ADD: result_arrow(Vector2.ZERO, a + b, "a + b")
		Op.SUBTRACT: result_arrow(b, a, "a − b")
		Op.SCALE: result_arrow(Vector2.ZERO, model.k * a, "ka")
		Op.COMBINE:
			var first := model.k * a
			var end := first + model.m * b
			draw_arrow(Vector2.ZERO, first, A_COLOR, 2, true)
			draw_arrow(first, end, B_COLOR, 2, true)
			draw_circle(screen(first), 4, A_COLOR, true, -1, true)
			tag(first, "ka", A_COLOR)
			tag((first + end) / 2, "mb", B_COLOR)
			result_arrow(Vector2.ZERO, end, "ka + mb")
		Op.UNIT:
			if a != Vector2.ZERO: result_arrow(Vector2.ZERO, a.normalized(), "a / |a|")
		Op.DOT, Op.PROJECT:
			if b != Vector2.ZERO:
				var p := model.projection()
				draw_arrow(Vector2.ZERO, p, GOLD, 2.8)
				draw_circle(screen(p), 3.5, GOLD, true, -1, true)
				tag(p, "H", GOLD)
		Op.CROSS:
			var z := a.cross(b)
			if z != 0:
				if show_hand_rule: draw_angle(true)
				draw_normal(Vector2.ZERO if show_hand_rule else (a+b)/2, z)
		Op.LENGTH:
			tag(a * 0.5, model.result_text(), GOLD)
	if model.uses_b(): handle(b, "b", B_COLOR)
	handle(a, "a", A_COLOR)

func draw_grid() -> void:
	var o := origin()
	var step := 1 if scale_px >= 24 else 2
	for x in range(-ceili(o.x / scale_px), ceili(o.x / scale_px) + 1):
		if x % step != 0: continue
		var sx := screen(Vector2(x, 0)).x
		draw_line(Vector2(sx, 0), Vector2(sx, size.y), AXIS if x == 0 else GRID)
		if x != 0 and sx < size.x - 24:
			draw_string(font, Vector2(sx+3, o.y+16), str(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AXIS)
	for y in range(-ceili(o.y / scale_px), ceili(o.y / scale_px) + 1):
		if y % step != 0: continue
		var sy := screen(Vector2(0, y)).y
		draw_line(Vector2(0, sy), Vector2(size.x, sy), AXIS if y == 0 else GRID)
		if y != 0 and sy > 24:
			draw_string(font, Vector2(o.x+5, sy-3), str(y), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AXIS)
	draw_string(font, o+Vector2(-15, 17), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AXIS)
	draw_string(font, Vector2(size.x-14, o.y-7), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, AXIS)
	draw_string(font, Vector2(o.x+8, 16), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, AXIS)

func dashed(start: Vector2, end: Vector2, color: Color) -> void:
	if start != end:
		draw_dashed_line(screen(start), screen(end), Color(color, 0.85), 2, 7, true, true)

func right_angle(corner: Vector2, along: Vector2, toward: Vector2) -> void:
	var c := screen(corner)
	var u := screen(along) - c
	var v := screen(toward) - c
	var length := minf(10, minf(u.length(), v.length()) * 0.45)
	if length < 2: return
	u = u.normalized() * length
	v = v.normalized() * length
	draw_polyline(PackedVector2Array([c+u, c+u+v, c+v]), Color(GOLD, 0.8), 1.4, true)

func draw_arrow(start: Vector2, end: Vector2, color: Color, width: float, dashed_shaft := false) -> void:
	var tip := screen(end)
	var delta := tip - screen(start)
	if delta.length() < 1: return
	var head := minf(12, delta.length() * 0.45)
	var base := tip - delta.normalized() * head
	var wing := delta.normalized().orthogonal() * head * 0.46
	if dashed_shaft:
		draw_dashed_line(screen(start), base, color, width, 7, true, true)
	else:
		draw_line(screen(start), base, color, width, true)
	draw_colored_polygon(PackedVector2Array([tip, base+wing, base-wing]), color)

func result_arrow(start: Vector2, end: Vector2, caption: String) -> void:
	draw_arrow(start, end, GOLD, 2.8)
	if start == end:
		draw_circle(screen(end), 4, GOLD, true, -1, true)
	tag(end, caption, GOLD)

func handle(v: Vector2, caption: String, color: Color) -> void:
	draw_circle(screen(v), 8, color, false, 1.6, true)
	tag(v, caption, color)

func tag(v: Vector2, caption: String, color: Color) -> void:
	var bounds := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16) + Vector2(8, 2)
	var rect := Rect2(screen(v) + Vector2(10, -bounds.y), bounds)
	rect.position.x = clampf(rect.position.x, 0, size.x - bounds.x)
	rect.position.y = clampf(rect.position.y, 0, size.y - bounds.y)
	for other in label_rects:
		if other.intersects(rect):
			rect.position.y = other.end.y + 2
	label_rects.append(rect)
	draw_rect(rect, Color("#203847", 0.92))
	draw_string(font, rect.position + Vector2(4, font.get_ascent(16)), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)

func draw_angle(directed := false) -> void:
	if not model.has_angle(): return
	var start := -model.a.angle()
	var sweep := -model.a.angle_to(model.b)
	var radius := minf(50, minf(model.a.length(), model.b.length()) * scale_px * 0.65)
	if absf(sweep) > 0.001:
		draw_arc(origin(), radius, minf(start, start+sweep), maxf(start, start+sweep), 48, GOLD, 3, true)
	if directed:
		var radial := Vector2.from_angle(start + sweep)
		var tip := origin() + radial * radius
		var tangent := radial.rotated(signf(sweep) * PI / 2)
		var head := minf(9, radius * absf(sweep) / 2)
		var base := tip - tangent * head
		draw_colored_polygon(PackedVector2Array([tip, base + radial * head/2, base - radial * head/2]), GOLD)
		return
	var mid := Vector2.from_angle(start+sweep/2) * (radius+15) / scale_px
	tag(Vector2(mid.x, -mid.y), "θ", GOLD)

func draw_normal(center: Vector2, z: float) -> void:
	var p := screen(center)
	draw_circle(p, 9, GOLD, false, 1.8, true)
	if z > 0:
		draw_circle(p, 2.8, GOLD, true, -1, true)
	else:
		draw_line(p-Vector2(4, 4), p+Vector2(4, 4), GOLD, 1.8, true)
		draw_line(p-Vector2(4, -4), p+Vector2(4, -4), GOLD, 1.8, true)
	tag(center, "+z" if z > 0 else "−z", GOLD)
