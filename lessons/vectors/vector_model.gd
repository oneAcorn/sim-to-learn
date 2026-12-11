extends RefCounted

enum Op { ADD, SUBTRACT, SCALE, COMBINE, COMPONENTS, LENGTH, UNIT, ANGLE, PROJECT, DOT, CROSS }
const NAMES := ["加法", "减法", "数乘", "线性组合", "分量", "模长", "单位化", "夹角", "投影", "点积", "叉积"]
const TITLES := ["平行四边形的对角线", "从 b 的端点走向 a 的端点", "沿一条直线伸缩", "把缩放后的箭头首尾相接", "沿坐标轴拆开向量", "端点离原点有多远", "同一方向上的单位向量", "两支箭头之间的夹角", "把 a 投影到 b 所在的直线", "用 a 在 b 上的投影读出点积", "两支箭头张开的面积"]
const INITIAL_A := Vector2(3, 1)
const INITIAL_B := Vector2(-1, 2)
var op := Op.ADD
var a := INITIAL_A
var b := INITIAL_B
var k := 1.5
var m := -0.5

func uses_b() -> bool:
	return op not in [Op.SCALE, Op.LENGTH, Op.UNIT, Op.COMPONENTS]

func has_angle() -> bool:
	return a != Vector2.ZERO and b != Vector2.ZERO

func projection() -> Vector2:
	return a.project(b) if b != Vector2.ZERO else Vector2.ZERO

func dot_rectangle_height() -> Vector2:
	var normal := b.orthogonal()
	return -normal if normal.dot(a) > 0 else normal

static func num(x: float, digits := 2) -> String:
	return String.num(x, digits).trim_suffix(".0") if absf(x) >= 0.5 * pow(10, -digits) else "0"

static func coords(v: Vector2) -> String:
	return "(%s, %s)" % [num(v.x), num(v.y)]

static func relation(v: Vector2, digits := 2) -> String:
	return " = " if v.distance_to(v.snappedf(pow(10, -digits))) < 0.000001 else " ≈ "

func formula_text() -> String:
	match op:
		Op.ADD: return "a + b = (a₁ + b₁, a₂ + b₂)"
		Op.SUBTRACT: return "a − b = (a₁ − b₁, a₂ − b₂)"
		Op.SCALE: return "ka = (ka₁, ka₂)"
		Op.COMBINE: return "ka + mb = (ka₁ + mb₁, ka₂ + mb₂)"
		Op.COMPONENTS: return "a = (a₁, 0) + (0, a₂)"
		Op.LENGTH: return "|a| = √(a₁² + a₂²)"
		Op.UNIT: return "u = (a₁ / |a|, a₂ / |a|)　（|a| > 0）"
		Op.ANGLE: return "θ = arccos[(a₁b₁ + a₂b₂) / (|a| |b|)]\n两向量均非零，θ 以度为单位。"
		Op.PROJECT:
			var formula := "p = t b，t 是 b 的缩放倍数（无单位）\nt = (a₁b₁ + a₂b₂) / (b₁² + b₂²)"
			if b == Vector2.ZERO: return formula + "\nb 为零，分母为 0，t 无定义。"
			var t := a.dot(b) / b.length_squared()
			return formula + "\n   = %s / %s%s%s" % [num(a.dot(b)), num(b.length_squared()), relation(Vector2(t, 0), 3), num(t, 3)]
		Op.DOT:
			var formula := "a · b = a₁b₁ + a₂b₂"
			if has_angle(): formula += " = |a| |b| cos θ"
			return formula + "\n代入  %s × (%s) + %s × (%s)" % [num(a.x), num(b.x), num(a.y), num(b.y)]
		Op.CROSS: return "a × b = (0, 0, a₁b₂ − a₂b₁)\n本图取 a、b 的 z 分量均为 0。"
	return ""

func result_text() -> String:
	match op:
		Op.ADD: return "a + b = " + coords(a + b)
		Op.SUBTRACT: return "a − b = " + coords(a - b)
		Op.SCALE: return "ka = " + coords(k * a)
		Op.COMBINE: return "ka + mb = " + coords(k * a + m * b)
		Op.LENGTH:
			var length := a.length()
			return "|a|" + relation(Vector2(length, 0)) + num(length)
		Op.UNIT:
			if a == Vector2.ZERO: return "单位方向未定义"
			var unit := a.normalized()
			return "a / |a|" + relation(unit) + coords(unit)
		Op.COMPONENTS: return "a = (%s, 0) + (0, %s)" % [num(a.x), num(a.y)]
		Op.ANGLE:
			if not has_angle(): return "夹角未定义"
			var degrees := absf(rad_to_deg(a.angle_to(b)))
			return "θ" + relation(Vector2(degrees, 0)) + num(degrees) + "°"
		Op.DOT: return "a · b = " + num(a.dot(b))
		Op.PROJECT:
			if b == Vector2.ZERO: return "投影方向未定义"
			return "p" + relation(projection()) + coords(projection())
		Op.CROSS: return "a × b = (0, 0, %s)" % num(a.cross(b))
	return ""

func meaning() -> String:
	match op:
		Op.ADD:
			if a + b == Vector2.ZERO: return "两步走完回到原点，和向量为零。"
			if is_zero_approx(a.cross(b)): return "两步都在同一直线上。沿 a 走，再沿 b 走，金色端点就是落点。"
			return "沿 a 走，再从它的端点沿虚线走一个 b。金色箭头从原点指向平行四边形的对顶点，表示两步的总位移。"
		Op.SUBTRACT:
			if a == b: return "两个端点重合。从 b 的端点到 a 的端点，位移为零。"
			return "从 b 的端点出发，加上金色箭头，恰好到达 a 的端点。因此 b + (a − b) = a。"
		Op.SCALE:
			if a == Vector2.ZERO: return "起点和端点重合。零向量乘任何标量，结果仍在原点。"
			if k == 0: return "系数为零，箭头缩回原点，得到零向量。"
			var direction := "同向" if k > 0 else "反向"
			return "金色箭头与 a %s，长度是原来的 %s 倍。把 k 调过零，观察箭头怎样翻转。" % [direction, num(absf(k))]
		Op.COMBINE: return "先沿 a 走 k 倍，再从那里沿 b 走 m 倍。负系数让那一步倒着走，金色箭头直达最终落点。"
		Op.LENGTH: return "从原点到 a 端点的直线距离就是模长。水平、竖直两段的长度分别是 |a₁| 和 |a₂|。"
		Op.UNIT:
			if a == Vector2.ZERO: return "零向量没有方向，也无法除以自己的长度。把 a 拖离原点即可单位化。"
			return "保留 a 的方向，把长度调到 1。无论 a 原来多长，金色端点都落在单位圆上。"
		Op.COMPONENTS: return "先横向走 %s 格，再纵向走 %s 格，就到了 a 的端点。负数分别表示向左或向下。" % [num(a.x), num(a.y)]
		Op.ANGLE:
			if not has_angle(): return "夹角需要两个方向。把零向量拖离原点，即可看到两支箭头所夹的角。"
			return "从共同起点看两支箭头，取 0° 到 180° 之间的角。只改变长度并保持方向，夹角就保持不变。"
		Op.DOT:
			if b == Vector2.ZERO: return "b 为零，投影轴没有方向。由坐标公式，两项乘积均为 0，点积仍为 0。"
			if a == Vector2.ZERO: return "a 的端点就在原点，它在 b 上的投影长度为 0，点积也为 0。"
			if a.dot(b) == 0: return "两向量垂直。a 在 b 上的投影缩成一个点，矩形面积和点积都为零。"
			var sign_text := "图中 p 与 b 同向，点积取正。" if a.dot(b) > 0 else "图中 p 与 b 反向，点积取负。"
			return "p 是 a 在 b 所在直线上的投影向量。矩形的底长是 |p|，高是 |b|，面积等于 |a · b|。%s" % sign_text
		Op.PROJECT:
			if b == Vector2.ZERO: return "零向量无法指定投影轴。把 b 拖离原点，就能确定垂足。"
			if a == Vector2.ZERO: return "a 的端点就在原点 O，垂足 H 与 O 重合，投影 p 为零向量。"
			if a.dot(b) == 0: return "a 与 b 垂直。从 a 的端点向 b 所在直线作垂线，垂足 H 正好在原点 O，投影 p 为零向量。"
			var construction := "从 a 的端点向 b 所在直线作垂线，交点 H 是垂足。投影向量 p 从原点 O 指向 H。"
			if a.cross(b) == 0:
				construction = "a 的端点就在 b 所在直线上，也是垂足 H。从 O 到 H 的投影向量 p 与 a 相等。"
			var direction := "t > 0，p 与 b 同向。" if a.dot(b) > 0 else "t < 0，p 与 b 反向。"
			var length := projection().length()
			return "%s%s\n投影长度 |p| = |t| |b|%s%s" % [construction, direction, relation(Vector2(length, 0), 3), num(length, 3)]
		Op.CROSS:
			var z := a.cross(b)
			if z == 0: return "平行四边形的面积为零。叉积是零向量，没有可用拇指指示的方向。"
			var sense := "逆时针转向 b，叉积指向屏幕外（+z）" if z > 0 else "顺时针转向 b，叉积指向屏幕内（−z）"
			return "把 a、b 放在 xy 平面，染色面积为 %s。按右手定则，a %s。" % [num(absf(z)), sense]
	return ""
