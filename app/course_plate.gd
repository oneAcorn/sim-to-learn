extends Control

# Each course cover is a scale-independent diagram on a 560 × 256 drafting sheet.
enum Kind { CALCULUS, SURVEY, VECTORS }
var kind := Kind.CALCULUS
var lettering := SystemFont.new()
const MINT := Color("#bbecbd")
const HONEY := Color("#ffc67b")
const PALE := Color("#d7e9dc")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	lettering.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono"])

func line(a: Vector2, b: Vector2, color: Color, width := 1.0) -> void:
	draw_line(a, b, color, width, true)

func annotation(p: Vector2, words: String, color: Color, px := 13) -> void:
	draw_string(lettering, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	var bg := Color("#283f4a") if kind == Kind.SURVEY else Color("#18423f")
	if kind == Kind.VECTORS:
		bg = Color("#1d3544")
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	for x in range(16, int(size.x), 24):
		for y in range(12, int(size.y), 24):
			draw_circle(Vector2(x, y), 1, Color(PALE, 0.16), true, -1, true)
	var scale_factor := minf(size.x / 560.0, size.y / 256.0)
	draw_set_transform((size - Vector2(560, 256) * scale_factor) / 2, 0, Vector2.ONE * scale_factor)
	match kind:
		Kind.SURVEY: draw_survey()
		Kind.VECTORS: draw_vectors()
		Kind.CALCULUS: draw_calculus()

func draw_vectors() -> void:
	var o := Vector2(122, 202)
	var a := Vector2(199, -32)
	var b := Vector2(75, -116)
	var tip := o + a + b
	draw_colored_polygon(PackedVector2Array([o, o+a, tip, o+b]), Color(HONEY, 0.12))
	draw_dashed_line(o+a, tip, Color(PALE, 0.65), 2, 7)
	draw_dashed_line(o+b, tip, Color(PALE, 0.65), 2, 7)
	for data in [[a, MINT], [b, Color("#92cef2")], [a+b, HONEY]]:
		var delta: Vector2 = data[0]
		var v := delta.normalized()
		var end := o + delta
		line(o, end - 8*v, data[1], 3)
		draw_colored_polygon(PackedVector2Array([end, end-15*v+6*v.orthogonal(), end-15*v-6*v.orthogonal()]), data[1])
	annotation(o+a+Vector2(5, 16), "a", MINT, 18)
	annotation(o+b+Vector2(-19, -4), "b", Color("#92cef2"), 18)
	annotation(tip+Vector2(9, 2), "a + b", HONEY, 20)
	annotation(o+Vector2(-18, 19), "O", PALE, 16)

func parabola(x: float) -> Vector2:
	return Vector2(234 + x * 75, 213 - x * x * 26)

func draw_calculus() -> void:
	line(Vector2(54, 213), Vector2(509, 213), Color(PALE, 0.5))
	line(Vector2(234, 229), Vector2(234, 17), Color(PALE, 0.5))
	annotation(Vector2(514, 217), "x", PALE)
	annotation(Vector2(218, 23), "y", PALE)
	for i in range(-2, 4):
		var p := Vector2(234 + i * 75, 213)
		line(p, p + Vector2(0, 4), PALE)
		annotation(p + Vector2(-4, 20), str(i), PALE, 11)
	var a := parabola(1)
	var b := parabola(2.3)
	draw_colored_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b]), Color(HONEY, 0.13))
	draw_dashed_line(a, Vector2(b.x, a.y), Color(HONEY, 0.8), 1, 5)
	draw_dashed_line(Vector2(b.x, a.y), b, Color(HONEY, 0.8), 1, 5)
	var points := PackedVector2Array()
	for i in 145:
		points.append(parabola(lerpf(-2.74, 2.74, i / 144.0)))
	draw_polyline(points, MINT, 3.4, true)
	line(a.lerp(b,-0.46), a.lerp(b,1.4), HONEY, 2.1)
	for p in [a, b]:
		draw_circle(p, 6, HONEY, true, -1, true)
		draw_circle(p, 2.5, Color("#18423f"), true, -1, true)
	annotation(a + Vector2(-16, -9), "A", HONEY)
	annotation(b + Vector2(12, 4), "B", HONEY)
	annotation(Vector2(53, 49), "f(x) = x²", PALE, 16)
	annotation((a+b)/2 + Vector2(-12, 76), "h", HONEY)

func iso(x: float, y: float, z: float) -> Vector2:
	return Vector2(283 + 42*x - 28*z, 165 + 12*x + 16*z - 30*y)

func draw_survey() -> void:
	var o := iso(-3, 0, -1.8)
	var r := iso(3, 0, -1.8)
	var ceiling := Vector2(0, -98)
	var depth := iso(0, 0, 1.8) - iso(0, 0, -1.8)
	draw_colored_polygon(PackedVector2Array([o,r,r+ceiling,o+ceiling]), Color(PALE, 0.09))
	draw_colored_polygon(PackedVector2Array([o,r,r+depth,o+depth]), Color(MINT, 0.06))
	for edge in [[o,r],[o,o+ceiling],[r,r+ceiling],[o+ceiling,r+ceiling],[r,r+depth],[r+depth,o+depth],[o+depth,o]]:
		line(edge[0], edge[1], Color(PALE, 0.58), 1.2)
	for i in range(-2, 3):
		line(iso(i,0,-1.8), iso(i,0,1.8), Color(PALE,0.16))
	for i in [-1,0,1]:
		line(iso(-3,0,i), iso(3,0,i), Color(PALE,0.16))
	var a := iso(-1.45, 1.45, -1.8)
	var b := iso(1.35, 1.45, -1.8)
	var e := iso(-0.45, 2.15, 1.65)
	draw_colored_polygon(PackedVector2Array([a,b,e]), Color(HONEY,0.14))
	draw_dashed_line(a, b, PALE, 1.4, 5)
	for p in [a,b]:
		line(e,p,HONEY,1.9)
		draw_circle(p,4.4,MINT,true,-1,true)
	line(e+Vector2(0,-34), e, PALE, 2)
	line(e+Vector2(-12,-38),e+Vector2(12,-31), PALE, 3)
	draw_circle(e,6,HONEY,true,-1,true)
	annotation(a+Vector2(-9,-10),"A",MINT,16)
	annotation(b+Vector2(7,-6),"B",MINT,16)
	annotation(e+Vector2(-37,18),"E",HONEY,16)
	annotation(Vector2(52,45),"L = 1 m",PALE,16)
