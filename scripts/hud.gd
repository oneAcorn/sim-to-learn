extends RefCounted

const Glyph = preload("res://scripts/glyph.gd")
const BG := "f1f3ed"
const PAPER := "fcfdf8"
const INK := "203d34"
const MUTE := "586d61"
const LINE := "d4dbd0"
const DARK := "203f35"
const LIME := "d8ef94"
const PALE := "b8cdbd"
const TEAL := "167659"
const AMBER := "e8ad56"
var viewport_container: SubViewportContainer
var scene_overlay: Control
var sliders := {}
var values := {}
var record_values: Array = []
var formula_popup: PopupPanel
var formula_readings: Array[Label] = []
var coordinates: Array = []
var measure_buttons: Array[Button] = []
var live_distance: Label
var live_angle: Label
var aim_status: Label
var view_buttons: Array[Button] = []
var regular := SystemFont.new()
var bold := SystemFont.new()
var mono := SystemFont.new()
var host: Control

func style(fill: String, radius := 8, border := "") -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.set_corner_radius_all(radius)
	if border != "":
		s.set_border_width_all(1)
		s.border_color = Color(border)
	return s

func label(value: String, px := 16, color := INK, font: Font = null) -> Label:
	var n := Label.new()
	n.text = value
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",Color(color))
	if font:
		n.add_theme_font_override("font",font)
	return n

func icon(symbol: String, color: String, extent := 24) -> Control:
	var g := Glyph.new()
	g.symbol = symbol
	g.ink = Color(color)
	g.custom_minimum_size = Vector2(extent,extent)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g

func pad(parent: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	for pair in [["left",l],["top",t],["right",r],["bottom",b]]:
		m.add_theme_constant_override("margin_"+str(pair[0]),pair[1])
	parent.add_child(m)
	return m

func panel(parent: Control, fill: String, radius := 10, border := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",style(fill,radius,border))
	parent.add_child(p)
	return p

func column(parent: Control,gap := 8) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	parent.add_child(c)
	return c

func row(parent: Control,gap := 8) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	parent.add_child(c)
	return c

func space(parent: HBoxContainer) -> void:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)

func rule(parent: Control, color: String) -> void:
	var line := ColorRect.new()
	line.color = Color(color)
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func action(parent: Control, value: String, callback: Callable, fill := PAPER, fg := INK, edge := LINE) -> Button:
	var b := Button.new()
	b.text = value
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed","focus"]:
		var s := style(fill,6,edge)
		s.content_margin_left = 13
		s.content_margin_right = 13
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		if state == "hover":
			s.bg_color = s.bg_color.lerp(Color(TEAL),0.12)
		if state == "pressed":
			s.bg_color = s.bg_color.lerp(Color(TEAL),0.22)
		if state == "focus":
			s.draw_center = false
			s.set_border_width_all(2)
			s.border_color = Color("6fae8c")
		b.add_theme_stylebox_override(state,s)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,Color(fg))
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func heading(parent: Control, symbol: String, title: String) -> HBoxContainer:
	var h := row(parent,9)
	h.add_child(icon(symbol,TEAL))
	h.add_child(label(title,20,INK,bold))
	return h

func build(root: Control) -> void:
	host = root
	regular.font_names = PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","WenQuanYi Micro Hei","Arial Unicode MS"])
	bold.font_names = regular.font_names
	bold.font_weight = 650
	mono.font_names = PackedStringArray(["Menlo","Consolas","DejaVu Sans Mono"])
	var theme := Theme.new()
	theme.default_font = regular
	root.theme = theme
	var bg := ColorRect.new()
	bg.color = Color(BG)
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := pad(root,30,22,30,24)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := column(outer,16)
	var header := row(page,14)
	var logo := panel(header,DARK,10)
	logo.custom_minimum_size = Vector2(54,54)
	logo.add_child(icon("logo",LIME,54))
	var title := column(header,0)
	title.add_child(label("双点空间后方交会",30,INK,bold))
	title.add_child(label("教室场景  /  吊装相机定位实验",15,MUTE))
	space(header)
	var led := label("●  模拟运行中",14,TEAL,bold)
	header.add_child(led)
	action(header,"重置实验",host.reset_experiment)
	var body := row(page,16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := column(body,14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := column(body,14)
	right.custom_minimum_size.x = 385
	scene_panel(left)
	control_panel(left)
	measurement(right)
	truth(right)
	var legend := panel(right,"e6ede1",9)
	var note := column(pad(legend,17,13,17,13),4)
	note.add_child(label("坐标约定",16,INK,bold))
	note.add_child(label("A 为原点，面向黑板时",14,MUTE))
	note.add_child(label("+X 向左       +Y 向下       +Z 朝向黑板",15,INK,bold))
	rule(note,"c9d5c6")
	note.add_child(label("光束低于水平为正倾角。",14,MUTE))
	note.add_child(label("两次测量共用相机俯角，仅转动测距仪。",14,MUTE))

func scene_panel(parent: Control) -> void:
	var p := panel(parent,PAPER,10,LINE)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var c := column(p,0)
	var h := heading(pad(c,16,9,14,9),"cube","教室场景")
	space(h)
	view_buttons.append(action(h,"轴测",host.reset_view))
	view_buttons.append(action(h,"正视",host.front_view))
	view_buttons.append(action(h,"装置特写",host.instrument_view))
	rule(c,LINE)
	var frame := Control.new()
	frame.clip_contents = true
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(frame)
	viewport_container = SubViewportContainer.new()
	viewport_container.stretch = true
	frame.add_child(viewport_container)
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene_overlay = Control.new()
	scene_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	scene_overlay.mouse_default_cursor_shape = Control.CURSOR_DRAG
	frame.add_child(scene_overlay)
	scene_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rule(c,LINE)
	var footer := row(pad(c,16,8,16,8),8)
	footer.add_child(label("拖动环视   ·   滚轮缩放   ·   拖动 A / B 调整点高",14,MUTE))
	space(footer)
	footer.add_child(label("L  1000 mm",14,TEAL,mono))

func control_panel(parent: Control) -> void:
	var c := column(pad(panel(parent,PAPER,10,LINE),18,12,18,14),10)
	var h := heading(c,"sliders","装置调节")
	space(h)
	h.add_child(label("光心至发射口   50 mm",14,MUTE))
	var fields := row(c,22)
	control_field(fields,"height","靶点离地高度",1100,2480,1)
	control_field(fields,"pitch","相机俯角",-10,48,0.05)
	control_field(fields,"yaw","测距仪转角",-50,50,0.05)

func control_field(parent: Control,key: String,title: String,low: float,high: float,step: float) -> void:
	var c := column(parent,5)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := row(c,4)
	h.add_child(label(title,14,MUTE))
	space(h)
	values[key] = label("",15,INK,mono)
	h.add_child(values[key])
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 26
	for track in [["slider","dbe3d9"],["grabber_area","579378"],["grabber_area_highlight","327856"]]:
		var rail := style(track[1],3)
		rail.content_margin_top = 2
		rail.content_margin_bottom = 2
		s.add_theme_stylebox_override(track[0],rail)
	s.add_theme_constant_override("center_grabber",1)
	for k in ["grabber","grabber_highlight"]:
		var img := GradientTexture2D.new()
		img.width = 16
		img.height = 16
		img.fill = GradientTexture2D.FILL_RADIAL
		img.fill_from = Vector2(0.5,0.5)
		img.fill_to = Vector2(1,0.5)
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0,0.53,0.56,0.88,1])
		grad.colors = PackedColorArray([Color(PAPER),Color(PAPER),Color(TEAL),Color(TEAL),Color(TEAL,0)])
		img.gradient = grad
		s.add_theme_icon_override(k,img)
	c.add_child(s)
	sliders[key] = s
	s.value_changed.connect(host.adjust.bind(key))

func measurement(parent: Control) -> void:
	var c := column(pad(panel(parent,DARK),19,16,19,18),13)
	var h := row(c,8)
	h.add_child(icon("target",LIME))
	h.add_child(label("激光测距仪",21,"f2f7e9",bold))
	space(h)
	aim_status = label("",14,LIME,bold)
	h.add_child(aim_status)
	rule(c,"466253")
	var dat := row(c,18)
	var range_col := column(dat,0)
	range_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_col.add_child(label("实时斜距  /  mm",14,PALE))
	live_distance = label("—",38,LIME,mono)
	range_col.add_child(live_distance)
	var angle_col := column(dat,0)
	angle_col.add_child(label("下倾角  /  °",14,PALE))
	live_angle = label("—",29,"f1f6e8",mono)
	angle_col.add_child(live_angle)
	rule(c,"466253")
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation",14)
	table.add_theme_constant_override("v_separation",7)
	c.add_child(table)
	for s in ["测量记录","斜距 / mm","倾角 / °"]:
		var t := label(s,13,PALE)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(t)
	for i in 2:
		table.add_child(label(["A   左点","B   右点"][i],15,["f0cb8d","b5ded5"][i],bold))
		var pair := []
		for j in 2:
			var v := label("—",16,"f1f6e8",mono)
			table.add_child(v)
			pair.append(v)
		record_values.append(pair)
	var buttons := row(c,8)
	for i in 2:
		var b := action(buttons,"瞄准并测量 "+["A","B"][i],host.measure.bind(i),"e4f0c5",DARK,"e4f0c5")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		measure_buttons.append(b)

func truth(parent: Control) -> void:
	var c := column(pad(panel(parent,PAPER,10,LINE),18,15,18,15),10)
	var h := heading(c,"coords","坐标真值")
	space(h)
	action(h,"计算公式",open_formulas)
	h.add_child(label("mm",15,MUTE,mono))
	rule(c,LINE)
	var t := GridContainer.new()
	t.columns = 4
	t.add_theme_constant_override("h_separation",10)
	t.add_theme_constant_override("v_separation",11)
	c.add_child(t)
	for s in ["相对 A 点","X","Y","Z"]:
		var l := label(s,14,MUTE)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(l)
	for name_ in ["发射口","相机光心"]:
		t.add_child(label(name_,14,INK,bold))
		var xyz := []
		for axis in 3:
			var v := label("",14,INK,mono)
			t.add_child(v)
			xyz.append(v)
		coordinates.append(xyz)

func open_formulas() -> void:
	if not formula_popup:
		build_formulas()
	for i in 2:
		var point: String = ["A","B"][i]
		var distance: String = record_values[i][0].text
		if distance == "—":
			formula_readings[i].text = "%s 点尚无记录，关闭后可瞄准并测量 %s。" % [point,point]
		else:
			var angle: String = record_values[i][1].text
			formula_readings[i].text = "%s 点     %s = %s mm       %s = %s°" % [point,["a","b"][i],distance,["α","β"][i],angle]
	formula_popup.popup_centered_clamped(Vector2i(670,640),0.94)

func build_formulas() -> void:
	formula_popup = PopupPanel.new()
	var popup_theme := Theme.new()
	popup_theme.default_font = regular
	popup_theme.set_stylebox("panel","PopupPanel",style(PAPER,10,LINE))
	formula_popup.theme = popup_theme
	host.add_child(formula_popup)
	var content := MarginContainer.new()
	formula_popup.add_child(content)
	var page := column(pad(content,23,17,23,17),12)
	var header := heading(page,"coords","手动计算公式")
	space(header)
	action(header,"关闭",formula_popup.hide)
	rule(page,LINE)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var body := column(scroll,12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var setup := column(body,3)
	setup.add_child(label("以左点 A 为原点，+X 向左，+Y 向下，+Z 朝向黑板。",16))
	setup.add_child(label("A = (0, 0, 0)     B = (−L, 0, 0)     L = %.0f mm" % (host.BASELINE_M*1000),16,INK,mono))
	var inputs := column(pad(panel(body,"e6ede1"),14,9,14,9),2)
	inputs.add_child(label("测量记录 · 斜距与光束下倾角",16,INK,bold))
	for i in 2:
		var reading_label := label("",16)
		inputs.add_child(reading_label)
		formula_readings.append(reading_label)
	var emitter := column(body,3)
	emitter.add_child(label("激光发射口   E = (x, y, z)",19,TEAL,bold))
	emitter.add_child(label("x = (b² − a² − L²) / (2L)",18,INK,mono))
	emitter.add_child(label("y = −a sin(α)",18,INK,mono))
	emitter.add_child(label("z = −√(a² − x² − y²)",18,INK,mono))
	emitter.add_child(label("两点等高，可用 −b sin(β) 核对 y。发射口在黑板前方，z 取负根。",15,MUTE))
	rule(body,LINE)
	var camera := column(body,3)
	camera.add_child(label("相机光心   C",19,TEAL,bold))
	camera.add_child(label("两束光位于同一俯仰平面，用发射口到黑板的高度差与深度差求俯角 θ。",15,MUTE))
	camera.add_child(label("θ = atan2(−y, −z)",18,INK,mono))
	camera.add_child(label("C = (x, y − h cos(θ), z + h sin(θ))",18,INK,mono))
	camera.add_child(label("h = %.0f mm，为光心沿相机局部向下到发射口的距离。" % (host.OFFSET_M*1000),15,MUTE))
	body.add_child(label("长度统一用 mm，手算时将计算器设为角度制（DEG）。",15,MUTE))
