extends RefCounted

enum Mode { DERIVATIVE, INTEGRAL }
enum FunctionKind { QUADRATIC, CUBIC, SINE }
const EXPRESSIONS := ["x²", "x³ − x", "sin(x)"]
const DERIVATIVES := ["2x", "3x² − 1", "cos(x)"]
const PRIMITIVES := ["x³/3", "x⁴/4 − x²/2", "−cos(x)"]
var mode := Mode.DERIVATIVE
var curve := FunctionKind.QUADRATIC
var x := 1.0
# Each step toward zero halves the signed gap. Index zero shows the limit.
var gap_index := 7
var a := 0.0
var b := 2.0
var subdivision_power := 2

func f(t: float) -> float:
	match curve:
		FunctionKind.QUADRATIC: return t * t
		FunctionKind.CUBIC: return t * t * t - t
		_: return sin(t)

func derivative(t: float) -> float:
	match curve:
		FunctionKind.QUADRATIC: return 2.0 * t
		FunctionKind.CUBIC: return 3.0 * t * t - 1.0
		_: return cos(t)

func primitive(t: float) -> float:
	match curve:
		FunctionKind.QUADRATIC: return t * t * t / 3.0
		FunctionKind.CUBIC: return pow(t, 4) / 4.0 - t * t / 2.0
		_: return -cos(t)

func gap() -> float:
	return signi(gap_index) * pow(2.0, absi(gap_index) - 7)

func secant() -> float:
	var h := gap()
	return (f(x + h) - f(x)) / h if h != 0.0 else NAN

func count() -> int:
	return 1 << subdivision_power

func width() -> float:
	return (b - a) / count()

func midpoint(i: int) -> float:
	return a + (i + 0.5) * width()

func midpoint_sum() -> float:
	var heights := 0.0
	for i in count():
		heights += f(midpoint(i))
	return width() * heights

func integral() -> float:
	return primitive(b) - primitive(a)

static func num(value: float, digits := 4) -> String:
	if absf(value) < 0.5 * pow(10.0, -digits):
		return "0"
	return String.num(value, digits).trim_suffix(".0")
