extends RefCounted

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

var regular := SystemFont.new()
var bold := SystemFont.new()
var mono := SystemFont.new()

func _init() -> void:
	var cjk_families := PackedStringArray(["Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "WenQuanYi Micro Hei", "Arial Unicode MS"])
	bold.font_weight = 650
	for font: SystemFont in [regular, bold]:
		font.font_names = PackedStringArray(["PingFang SC"]) + cjk_families
		# SystemFont selects one family. Supply another face for missing glyphs.
		var fallback := SystemFont.new()
		fallback.font_names = cjk_families
		fallback.font_weight = font.font_weight
		font.fallbacks = [fallback]
	mono.font_names = PackedStringArray(["Menlo","Consolas","DejaVu Sans Mono"])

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

func page(root: Control, horizontal: int, vertical: int, gap: int) -> VBoxContainer:
	var page_theme := Theme.new()
	page_theme.default_font = regular
	root.theme = page_theme
	var background := ColorRect.new()
	background.color = Color(BG)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := pad(root, horizontal, vertical, horizontal, vertical)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return column(margin, gap)

func style_slider(s: HSlider) -> void:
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
