extends Control

const UI = preload("res://shared/ui.gd")
const Model = preload("res://lessons/vectors/vector_model.gd")
const Diagram = preload("res://lessons/vectors/vector_diagram.gd")
const Op = Model.Op
const SHEET := "203847"
const HAND_RULE_SOURCE := "https://openstax.org/books/calculus-volume-3/pages/2-4-the-cross-product"
var ui := UI.new()
var model := Model.new()
var diagram := Diagram.new()
var chart_title: Label
var legend: Label
var formula: Label
var result: Label
var meaning: Label
var notation: Label
var hand_reference: Button
var hand_guide: VBoxContainer
var thumb_direction: Label
var b_controls: HBoxContainer
var swap: Button
var fields := {}
var modes := ButtonGroup.new()

func _ready() -> void:
	get_window().min_size = Vector2i(960, 600)
	var page := ui.page(self, 40, 24, 15)
	var mast := ui.row(page, 16)
	mast.add_child(ui.label("simulate-to-learn", 21, UI.DARK, ui.mono))
	mast.add_child(ui.label("/     数学", 16, UI.MUTE))
	ui.space(mast)
	ui.action(mast, "←   课程目录", func(): get_tree().change_scene_to_file("res://main.tscn"))
	ui.rule(page, "bccabe")
	page.add_child(ui.label("向量计算", 41, UI.INK, ui.bold))
	var body := ui.row(page, 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := ui.column(body, 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_chart(left)
	build_inputs(left)
	build_operations(body)
	refresh()

func build_chart(parent: Control) -> void:
	var panel := ui.panel(parent, SHEET, 12)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sheet := ui.column(ui.pad(panel, 22, 18, 22, 13), 9)
	chart_title = ui.label("", 26, "f1f5ed", ui.bold)
	sheet.add_child(chart_title)
	legend = ui.label("", 16, Diagram.GOLD.to_html())
	sheet.add_child(legend)
	diagram.model = model
	diagram.font = ui.mono
	diagram.custom_minimum_size.y = 235
	diagram.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(diagram)
	diagram.moved.connect(move_vector)
	ui.rule(sheet, "46606d")
	build_hand_guide(sheet)
	sheet.add_child(ui.label("拖动带圆环的箭头端点，或用下方滑块调整坐标。", 15, "c3d5dc"))

func build_hand_guide(parent: Control) -> void:
	hand_guide = ui.column(parent, 4)
	var heading := ui.row(hand_guide)
	heading.add_child(ui.label("右手定则", 18, "f1f5ed", ui.bold))
	ui.space(heading)
	var source := LinkButton.new()
	source.text = "[1] OpenStax《Calculus Volume 3》图 2.54 ↗"
	source.uri = HAND_RULE_SOURCE
	source.tooltip_text = "在浏览器中查看教材手势图"
	source.add_theme_color_override("font_color", Diagram.B_COLOR)
	heading.add_child(source)
	hand_guide.add_child(ui.label("① 伸出右手，四指从原点沿 a 的方向伸直。", 16, "f1f5ed"))
	hand_guide.add_child(ui.label("② 让四指沿较小的夹角向 b 弯曲。", 16, "f1f5ed"))
	thumb_direction = ui.label("", 16, Diagram.GOLD.to_html())
	thumb_direction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hand_guide.add_child(thumb_direction)

func build_inputs(parent: Control) -> void:
	var box := ui.column(ui.pad(ui.panel(parent, UI.PAPER, 10, UI.LINE), 20, 12, 20, 14), 8)
	var header := ui.row(box)
	header.add_child(ui.label("输入向量", 19, UI.INK, ui.bold))
	notation = ui.label("", 15, UI.MUTE)
	header.add_child(notation)
	ui.space(header)
	swap = ui.action(header, "交换 a、b", swap_vectors)
	ui.action(header, "恢复初始值", reset_inputs)
	for key in ["a", "b"]:
		var row := ui.row(box, 16)
		if key == "b": b_controls = row
		row.add_child(ui.label(key, 19, UI.TEAL if key == "a" else "306f95", ui.mono))
		add_slider(row, key + "x", "x", 4)
		add_slider(row, key + "y", "y", 4)

func add_slider(parent: Control, key: String, caption: String, limit: int) -> void:
	var row := ui.row(parent, 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ui.label(caption, 16, UI.MUTE, ui.mono))
	var slider := HSlider.new()
	slider.min_value = -limit
	slider.max_value = limit
	slider.step = 0.5
	slider.custom_minimum_size = Vector2(55, 28)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.tooltip_text = key
	ui.style_slider(slider)
	row.add_child(slider)
	var value := ui.label("", 16, UI.INK, ui.mono)
	value.custom_minimum_size.x = 43
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	fields[key] = {"row": row, "slider": slider, "value": value}
	slider.value_changed.connect(slide.bind(key))

func build_operations(parent: Control) -> void:
	var panel := ui.panel(parent, UI.PAPER, 12, UI.LINE)
	panel.custom_minimum_size.x = 432
	var box := ui.column(ui.pad(panel, 22, 18, 22, 18), 12)
	box.add_child(ui.label("选择运算", 24, UI.INK, ui.bold))
	build_group(box, "合成与缩放", [Op.ADD, Op.SUBTRACT, Op.SCALE, Op.COMBINE])
	build_group(box, "长度与方向", [Op.COMPONENTS, Op.LENGTH, Op.UNIT, Op.ANGLE])
	build_group(box, "投影与乘积", [Op.PROJECT, Op.DOT, Op.CROSS])
	ui.rule(box, UI.LINE)
	box.add_child(ui.label("计算公式", 16, UI.TEAL, ui.bold))
	formula = ui.label("", 18, UI.INK)
	formula.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(formula)
	box.add_child(ui.label("计算结果", 16, UI.TEAL, ui.bold))
	result = ui.label("", 26, UI.INK, ui.bold)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(result)
	add_slider(box, "k", "k", 2)
	add_slider(box, "m", "m", 2)
	meaning = ui.label("", 18, UI.MUTE)
	meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(meaning)
	hand_reference = ui.action(box, "", toggle_hand_guide)
	hand_reference.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func toggle_hand_guide() -> void:
	diagram.show_hand_rule = not diagram.show_hand_rule
	refresh()

func build_group(parent: Control, caption: String, items: Array) -> void:
	var group := ui.column(parent, 5)
	group.add_child(ui.label(caption, 15, UI.MUTE))
	var row := ui.row(group, 6)
	for op: Model.Op in items:
		var b := ui.action(row, Model.NAMES[op], select_mode.bind(op))
		b.toggle_mode = true
		b.button_group = modes
		b.button_pressed = model.op == op
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["pressed", "hover_pressed"]:
			var selected := b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			selected.bg_color = Color(UI.DARK)
			b.add_theme_stylebox_override(state, selected)
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, Color(UI.PAPER))

func select_mode(op: Model.Op) -> void:
	model.op = op
	if op != Op.CROSS: diagram.show_hand_rule = false
	refresh()

func move_vector(which: String, v: Vector2) -> void:
	if which == "a": model.a = v
	else: model.b = v
	refresh()

func swap_vectors() -> void:
	var old_a := model.a
	model.a = model.b
	model.b = old_a
	refresh()

func reset_inputs() -> void:
	var defaults := Model.new()
	defaults.op = model.op
	model = defaults
	diagram.model = model
	refresh()

func slide(value: float, key: String) -> void:
	match key:
		"ax": model.a.x = value
		"ay": model.a.y = value
		"bx": model.b.x = value
		"by": model.b.y = value
		"k": model.k = value
		"m": model.m = value
	refresh()

func refresh() -> void:
	var values := {"ax": model.a.x, "ay": model.a.y, "bx": model.b.x, "by": model.b.y, "k": model.k, "m": model.m}
	for key in fields:
		fields[key].slider.set_value_no_signal(values[key])
		fields[key].value.text = Model.num(values[key])
	fields.k.row.visible = model.op in [Op.SCALE, Op.COMBINE]
	fields.m.row.visible = model.op == Op.COMBINE
	b_controls.visible = model.uses_b()
	swap.visible = model.uses_b()
	notation.text = "a = (a₁, a₂)，b = (b₁, b₂)" if model.uses_b() else "a = (a₁, a₂)"
	hand_reference.visible = model.op == Op.CROSS
	hand_guide.visible = model.op == Op.CROSS and diagram.show_hand_rule
	hand_reference.text = "收起右手定则图解 [1]" if hand_guide.visible else "查看右手定则图解 [1]"
	if hand_guide.visible:
		var z := model.a.cross(model.b)
		if z > 0: thumb_direction.text = "③ 伸出拇指。本图四指逆时针弯曲，拇指朝向你（⊙，+z）。"
		elif z < 0: thumb_direction.text = "③ 伸出拇指。本图四指顺时针弯曲，拇指朝向屏幕里（⊗，−z）。"
		else: thumb_direction.text = "本图的叉积为零，没有拇指方向。拖动端点，让两支非零箭头张开一个介于 0° 与 180° 之间的角。"
	chart_title.text = Model.TITLES[model.op]
	match model.op:
		Op.CROSS:
			legend.text = "金色弧箭头 · 四指从 a 卷向 b 的方向" if hand_guide.visible and model.a.cross(model.b) != 0 else "染色区域 · 平行四边形的面积"
		Op.ANGLE: legend.text = "金色圆弧 · 夹角 θ"
		Op.DOT: legend.text = "OH 的长度是矩形的底长，矩形面积等于 |a · b|"
		Op.PROJECT: legend.text = "H 是垂足，金色箭头从 O 指向 H，表示投影向量 p"
		Op.COMPONENTS, Op.LENGTH: legend.text = "金色折线 · 水平分量与竖直分量"
		Op.UNIT: legend.text = "金色圆 · 半径为 1"
		_: legend.text = "金色箭头 · 运算结果"
	if model.op in [Op.PROJECT, Op.DOT] and model.b == Vector2.ZERO:
		legend.text = "b 为零向量，投影轴未定义"
	formula.text = model.formula_text()
	result.text = model.result_text()
	meaning.text = model.meaning()
	diagram.queue_redraw()
