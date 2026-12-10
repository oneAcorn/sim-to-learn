extends Control

const UI = preload("res://shared/ui.gd")
const Model = preload("res://lessons/calculus/calculus_model.gd")
const Plot = preload("res://lessons/calculus/function_plot.gd")
const Journey = preload("res://lessons/calculus/first_journey.gd")
var journey := Journey.new()
var exploration: Control
var ui := UI.new()
var model := Model.new()
var plot: Plot
var mode_buttons: Array[Button] = []
var curve_buttons: Array[Button] = []
var legends: Array[Label] = []
var fields := {}
var refine: Button
var gesture: Label
var question: Label
var steps: Array[Label] = []
var solution: VBoxContainer
var practice: VBoxContainer
var answer: LineEdit
var feedback: Label
var practice_button: Button
var practicing := false

func _ready() -> void:
	get_window().min_size = Vector2i(960, 600)
	add_child(journey)
	journey.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journey.explore_requested.connect(open_exploration)

func open_exploration() -> void:
	journey.hide()
	if exploration:
		exploration.show()
		return
	exploration = Control.new()
	add_child(exploration)
	exploration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := ui.page(exploration, 40, 24, 14)
	var mast := ui.row(page, 16)
	mast.add_child(ui.label("simulate-to-learn", 21, UI.DARK, ui.mono))
	mast.add_child(ui.label("/     数学", 16, UI.MUTE))
	ui.space(mast)
	ui.action(mast, "回到小车课", func(): exploration.hide(); journey.show())
	ui.action(mast, "←   课程目录", func(): get_tree().change_scene_to_file("res://main.tscn"))
	ui.rule(page, "bccabe")
	var head := ui.row(page, 8)
	head.add_child(ui.label("自由实验 · 斜率与面积", 39, UI.INK, ui.bold))
	ui.space(head)
	for mode_name in ["导数实验", "定积分实验"]:
		mode_buttons.append(ui.action(head, mode_name, change_mode.bind(mode_buttons.size())))
	var body := ui.row(page, 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := ui.column(body, 14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_graph(left)
	build_controls(left)
	build_notes(body)
	select_button(mode_buttons, model.mode, false)
	select_button(curve_buttons, model.curve, true)
	refresh()

func build_graph(parent: Control) -> void:
	var panel := ui.panel(parent, "193b35", 12)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var chart := ui.column(ui.pad(panel, 18, 16, 18, 12), 5)
	var header := ui.row(chart, 6)
	header.add_child(ui.label("函数图像", 21, "e9f3e5", ui.bold))
	ui.space(header)
	for expression in Model.EXPRESSIONS:
		curve_buttons.append(ui.action(header, expression, change_curve.bind(curve_buttons.size()), "305249", "e4eee0", "658073"))
	var legend := ui.row(chart, 17)
	for color in [Plot.CURVE, Plot.SECANT, Plot.TANGENT]:
		var item := ui.label("", 14, color.to_html(), ui.bold)
		legend.add_child(item)
		legends.append(item)
	plot = Plot.new()
	plot.model = model
	plot.font = ui.mono
	plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plot.custom_minimum_size.y = 230
	chart.add_child(plot)
	plot.picked_x.connect(move_point)
	ui.rule(chart, "44655a")
	gesture = ui.label("", 15, "bfcec0")
	gesture.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chart.add_child(gesture)

func build_controls(parent: Control) -> void:
	var c := ui.column(ui.pad(ui.panel(parent, UI.PAPER, 10, UI.LINE), 18, 12, 18, 18), 8)
	var head := ui.row(c)
	head.add_child(ui.label("实验参数", 20, UI.INK, ui.bold))
	ui.space(head)
	refine = ui.action(head, "", refine_once)
	var sliders := ui.row(c, 26)
	add_slider(sliders, "x", "取点 x", -1.5, 1.5, 0.05)
	add_slider(sliders, "h", "间距 h", -7, 7, 1)
	add_slider(sliders, "a", "下限 a", -2, 2, 0.05)
	add_slider(sliders, "b", "上限 b", -2, 2, 0.05)
	add_slider(sliders, "n", "矩形数 n", 0, 6, 1)

func add_slider(parent: Control, key: String, title: String, low: float, high: float, step: float) -> void:
	var box := ui.column(parent, 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := ui.row(box)
	head.add_child(ui.label(title, 15, UI.MUTE))
	ui.space(head)
	var value := ui.label("", 16, UI.INK, ui.mono)
	head.add_child(value)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size.y = 28
	slider.tooltip_text = title
	ui.style_slider(slider)
	box.add_child(slider)
	fields[key] = {"box": box, "slider": slider, "value": value}
	slider.value_changed.connect(slide.bind(key))

func note(parent: Control, words: String, px: int, color: String, font: Font = null) -> Label:
	var label := ui.label(words, px, color, font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func build_notes(parent: Control) -> void:
	var panel := ui.panel(parent, UI.PAPER, 12, UI.LINE)
	panel.custom_minimum_size.x = 425
	var c := ui.column(ui.pad(panel, 24, 21, 24, 20), 13)
	var header := ui.row(c)
	header.add_child(ui.label("计算手记", 26, UI.INK, ui.bold))
	ui.space(header)
	practice_button = ui.action(header, "自己算", toggle_practice)
	ui.rule(c, UI.LINE)
	question = note(c, "", 19, UI.INK, ui.bold)
	solution = ui.column(c, 12)
	for caption in ["从图上读数", "用读数来估计", "用公式算出结果"]:
		var section := ui.column(solution, 3)
		section.add_child(ui.label(caption, 15, UI.TEAL, ui.bold))
		steps.append(note(section, "", 18, UI.INK))
	steps.append(note(solution, "", 16, UI.MUTE))
	practice = ui.column(c, 12)
	note(practice, "在下方填入精确值或四舍五入到两位小数的结果。", 17, UI.MUTE)
	answer = LineEdit.new()
	answer.placeholder_text = "输入数值"
	answer.custom_minimum_size.y = 44
	answer.add_theme_stylebox_override("normal", ui.style("eaf0e7", 6, UI.LINE))
	answer.add_theme_color_override("font_color", Color(UI.INK))
	answer.add_theme_color_override("caret_color", Color(UI.INK))
	answer.add_theme_color_override("font_placeholder_color", Color(UI.MUTE))
	practice.add_child(answer)
	answer.text_submitted.connect(func(_s): check_answer())
	var actions := ui.row(practice)
	ui.action(actions, "核对答案", check_answer, UI.DARK, UI.PAPER, UI.DARK)
	ui.action(actions, "查看解法", toggle_practice)
	feedback = note(practice, "", 17, UI.TEAL)

func change_mode(index: int) -> void:
	model.mode = index as Model.Mode
	select_button(mode_buttons, index, false)
	refresh()

func change_curve(index: int) -> void:
	model.curve = index as Model.FunctionKind
	select_button(curve_buttons, index, true)
	refresh()

func slide(value: float, key: String) -> void:
	match key:
		"x": model.x = value
		"h": model.gap_index = roundi(value)
		"a": model.a = value
		"b": model.b = value
		"n": model.subdivision_power = roundi(value)
	refresh()

func move_point(value: float) -> void:
	var key := "x" if model.mode == Model.Mode.DERIVATIVE else "b"
	fields[key].slider.value = value

func refine_once() -> void:
	if model.mode == Model.Mode.DERIVATIVE:
		model.gap_index -= signi(model.gap_index)
	else:
		model.subdivision_power = mini(6, model.subdivision_power + 1)
	refresh()

func toggle_practice() -> void:
	practicing = not practicing
	refresh()
	if practicing:
		answer.grab_focus()

func check_answer() -> void:
	var typed := answer.text.strip_edges().replace("−", "-")
	if not typed.is_valid_float() or not is_finite(typed.to_float()):
		feedback.text = "请填写一个数值，例如 0.75。"
		return
	var expected := model.derivative(model.x) if model.mode == Model.Mode.DERIVATIVE else model.integral()
	if absf(typed.to_float() - expected) <= 0.00500001:
		feedback.text = "算对了！调整参数可以再试一题。"
	elif model.mode == Model.Mode.DERIVATIVE:
		feedback.text = "再试一次。先求出 f′(x) = %s，再代入取点的横坐标。" % Model.DERIVATIVES[model.curve]
	else:
		feedback.text = "再试一次。用原函数 F(x) = %s，计算 F(b) − F(a)。" % Model.PRIMITIVES[model.curve]

func select_button(buttons: Array[Button], index: int, dark_row: bool) -> void:
	for i in buttons.size():
		var button := buttons[i]
		var fill := ("bdddc1" if i == index else "305249") if dark_row else (UI.DARK if i == index else UI.PAPER)
		var ink := (UI.INK if i == index else UI.PAPER) if dark_row else (UI.PAPER if i == index else UI.INK)
		for state in ["normal", "hover", "pressed"]:
			var style := button.get_theme_stylebox(state) as StyleBoxFlat
			style.bg_color = Color(fill) if state == "normal" else Color(fill).lerp(Color(UI.TEAL), 0.16)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, Color(ink))
		button.accessibility_description = "已选中" if i == index else ""

func refresh() -> void:
	var diff := model.mode == Model.Mode.DERIVATIVE
	var settings := {"x": model.x, "h": model.gap_index, "a": model.a, "b": model.b, "n": model.subdivision_power}
	for key in settings:
		fields[key].box.visible = (key in ["x", "h"]) == diff
		fields[key].slider.set_value_no_signal(settings[key])
		fields[key].value.text = Model.num(settings[key])
	fields.h.value.text = Model.num(model.gap(), 6)
	fields.n.value.text = str(model.count())
	legends[0].text = "━  函数"
	legends[1].text = "━  割线 AB" if diff else "■  正贡献"
	legends[2].text = "┄  切线" if diff else "■  负贡献"
	legends[1].visible = not diff or model.gap_index != 0
	gesture.text = "x 表示输入的数，f(x) 是对应的高度。拖动图面移动 A，h 是从 A 到 B 的横向变化量。" if diff else "从 a 算到 b。每小段用中点的高度乘宽度，再把结果相加。拖动图面改变终点 b。"
	refine.text = "将 h 减半" if diff else "矩形数加倍"
	refine.disabled = absi(model.gap_index) <= 1 if diff else model.subdivision_power == 6
	solution.visible = not practicing
	practice.visible = practicing
	practice_button.text = "返回手记" if practicing else "自己算"
	answer.clear()
	feedback.text = ""
	if diff:
		derivative_notes()
	else:
		integral_notes()
	plot.queue_redraw()

func derivative_notes() -> void:
	var x := Model.num(model.x)
	var h := model.gap()
	var t := model.x + h
	question.text = "f(x) = %s\n在 x = %s 处，切线的斜率是多少？" % [Model.EXPRESSIONS[model.curve], x]
	steps[0].text = "A ≈ (%s, %s)\nB ≈ (%s, %s)" % [x, Model.num(model.f(model.x)), Model.num(t, 6), Model.num(model.f(t))]
	if h == 0:
		steps[1].text = "A 与 B 重合，差商的分母为 0。此时不能直接相除，要取 h → 0 时的极限。"
	else:
		steps[1].text = "割线斜率 = [f(x + h) − f(x)] / h\n≈ [%s − (%s)] / (%s)\n≈ %s" % [Model.num(model.f(t), 6), Model.num(model.f(model.x), 6), Model.num(h, 6), Model.num(model.secant(), 6)]
	var rule: String = ["(x + h)² − x² = 2xh + h²\n差商 = 2x + h，令 h → 0。", "展开 (x + h)³ 后，差商为\n3x² + 3xh + h² − 1。令 h → 0。", "用和角公式展开 sin(x + h)。当 h → 0，sin(h)/h → 1，(cos(h) − 1)/h → 0。"][model.curve]
	var substitution: String = ["2 × (%s)", "3 × (%s)² − 1", "cos(%s)"][model.curve] % x
	var relation := " ≈ " if model.curve == Model.FunctionKind.SINE else " = "
	steps[2].text = "%s\nf′(x) = %s\nf′(%s) = %s%s%s" % [rule, Model.DERIVATIVES[model.curve], x, substitution, relation, Model.num(model.derivative(model.x), 6)]
	steps[3].text = "试试负的 h，让 B 从左侧靠近 A。" if model.curve != Model.FunctionKind.SINE else "角度取弧度。把 x 移到 0，观察切线的斜率。"

func integral_notes() -> void:
	var n := model.count()
	question.text = "f(x) = %s\n从 %s 到 %s 的定积分是多少？" % [Model.EXPRESSIONS[model.curve], Model.num(model.a), Model.num(model.b)]
	steps[0].text = "把积分区间均分成 %d 段。\nΔx = (b − a) / n = %s" % [n, Model.num(model.width(), 8)]
	steps[1].text = "每段贡献 = f(中点) × Δx\n第一段 ≈ (%s) × (%s)\n%d 段相加 ≈ %s" % [Model.num(model.f(model.midpoint(0))), Model.num(model.width(), 8), n, Model.num(model.midpoint_sum(), 6)]
	var a := Model.num(model.a)
	var b := Model.num(model.b)
	var substitution: String
	match model.curve:
		Model.FunctionKind.QUADRATIC:
			substitution = "[(%s)³ − (%s)³] / 3" % [b, a]
		Model.FunctionKind.CUBIC:
			substitution = "[(%s)⁴ − (%s)⁴] / 4\n    − [(%s)² − (%s)²] / 2" % [b, a, b, a]
		_:
			substitution = "cos(%s) − cos(%s)" % [a, b]
	steps[2].text = "找一个求导后等于 f 的函数，叫原函数。\nF(x) = %s\n定积分 = F(b) − F(a)\n= %s\n≈ %s" % [Model.PRIMITIVES[model.curve], substitution, Model.num(model.integral(), 6)]
	steps[3].text = "矩形和与定积分相差约 %s。%s" % [Model.num(absf(model.midpoint_sum() - model.integral()), 6), "交换上下限会改变积分的符号。" if model.a != model.b else "上下限重合，积分为 0。"]
