extends Control

signal explore_requested
const UI = preload("res://shared/ui.gd")
const Diagram = preload("res://lessons/calculus/journey_diagram.gd")
const Model = preload("res://lessons/calculus/calculus_model.gd")

# Feedback is indexed by the learner's choice so each mistake gets a specific hint.
const LESSON := [
	{
		"title": "小车走了多少米？",
		"scene": "小车从起点出发，沿直线向前开。橙色圆点标出它在尺子上的位置。把计时器从 1 秒拨到 2 秒，看看两次读数差了多少。",
		"idea": "我们给这辆车定了一条规则：经过几秒，就把这个数乘以自己，得到走过的米数。例如 1.5 秒时，路程是 1.5 × 1.5 = 2.25 米。",
		"ask": "第 2 秒末，里程表应该显示多少米？",
		"choices": ["2 米", "4 米", "1 米"],
		"feedback": ["2 是计时器的秒数。把滑块拨到 2 秒，再读小车下方的尺子。", "对。2 × 2 = 4 米。给一个时间，就能找到一个对应的路程。数学把这样的对应规则叫作函数。", "1 米是第 1 秒末的读数。再把计时器向右拨 1 秒。"],
		"correct": 1
	}, {
		"title": "这一秒，平均每秒走几米？",
		"scene": "把刚才的读数画成图。横着读时间，竖着读路程。绿点表示第 1 秒末走了 1 米，橙点表示第 2 秒末走了 4 米。",
		"idea": "只看两点之间。横向相隔 2 − 1 = 1 秒，纵向相差 4 − 1 = 3 米。用多走的路程除以经过的时间，就得到这一段的平均速度。",
		"ask": "从第 1 秒末到第 2 秒末，平均速度是多少？",
		"choices": ["4 米/秒", "2 米/秒", "3 米/秒"],
		"feedback": ["4 米包含前一秒走过的 1 米。先从最后的读数里减去起初的读数。", "4 ÷ 2 算出的是从出发到第 2 秒末的平均速度。题目只问最后这一秒。", "对。3 米 ÷ 1 秒 = 3 米/秒。图上橙线的升高量除以横向间隔，叫这条线的斜率。"],
		"correct": 2
	}, {
		"title": "第 1 秒那一刻，车速是多少？",
		"scene": "这一秒里小车还在加速。要估计第 1 秒末的车速，固定绿点，把橙点往它移近，只看紧挨着它的一小段。",
		"idea": "点几次「时间减半」，看平均速度怎样变化。再点「看前一段」，用第 1 秒之前的读数算一次。两边都可以用同一条规则：多走的米数 ÷ 经过的秒数。",
		"ask": "从前后两侧靠近第 1 秒，平均速度都趋近哪个数？",
		"choices": ["2 米/秒", "0 米/秒", "3 米/秒"],
		"feedback": ["对。后半秒算出 2.5 米/秒，前半秒算出 1.5 米/秒。把间隔再缩短，两边的结果都会更接近 2。", "时间和路程都会变小，但还要把它们相除。看看图下方的商。", "3 米/秒用了一整秒的数据。点「时间减半」后，再读一次平均速度。"],
		"correct": 0
	}, {
		"title": "为什么恰好是 2 米/秒？",
		"scene": "用 h 表示再过几秒，h² 就是 h × h。\n起初走了 1 米。过了 h 秒，里程表显示\n(1 + h) × (1 + h) = 1 + 2h + h²。\n减去起初的 1 米，这一段走了 2h + h² 米。",
		"idea": "用这段路程除以 h，平均速度就是 2 + h。比如 h = 0.01 时，结果是 2.01。改用第 1 秒之前的 0.01 秒，算出 1.99。间隔越小，两侧都越接近 2，这个数叫极限。路程在这一刻的变化快慢叫导数，也就是车速。",
		"ask": "要算瞬时速度，可以直接用 0 秒作分母吗？",
		"choices": ["可以，速度就是 0", "不可以，要看趋近的值"],
		"feedback": ["同一时刻的两个里程读数也相同。这样会得到 0 ÷ 0，算不出速度。", "对。先在一小段时间上做除法，再让间隔趋近 0。图中蓝线叫切线，它的斜率就是这个导数。"],
		"correct": 1
	}, {
		"title": "只看速度表，能算回路程吗？",
		"scene": "先做个简单实验：让车保持 3 米/秒，开 2 秒。现在图的纵轴换成了速度。绿线保持水平，表示每一秒都走一样远。",
		"idea": "第 1 秒走 3 米，第 2 秒再走 3 米。画成图，色块的宽是时间，高是速度。宽乘高，就是这段时间走过的路程。",
		"ask": "2 秒 × 3 米/秒，结果表示什么？",
		"choices": ["走了 6 米", "车速是 6 米/秒"],
		"feedback": ["对。3 米 + 3 米 = 6 米。速度图上长方形的面积读作米，因为秒 × 米/秒 = 米。", "速度表一直显示 3 米/秒。把每秒走的米数累加两次，得到的是走过的米数。"],
		"correct": 0
	}, {
		"title": "车速一直变，怎样估计路程？",
		"scene": "回到加速的小车。速度表从 0 开始，每秒增加 2 米/秒。时间乘以 2，就得到当时的车速。先把 2 秒切成两段，每段 1 秒。第一段车速从 0 升到 2，第二段从 2 升到 4。",
		"idea": "每段都用段首的慢速度，估出 0 × 1 + 2 × 1 = 2 米。都用段尾的快速度，估出 2 × 1 + 4 × 1 = 6 米。实际路程夹在两者之间。点「分段加倍」，看看两个估计怎样变。",
		"ask": "为什么分得更细后，快、慢两种估计更接近？",
		"choices": ["每小段内车速变化更小", "小车开得更慢了"],
		"feedback": ["对。每个长方形的高度更接近这一小段的实际车速，图上蓝色的余量也就变小了。", "绿线始终相同，小车按原来的速度行驶。变化的是每一段持续的时间。"],
		"correct": 0
	}, {
		"title": "把每一小段加起来",
		"scene": "分段越细，两种估计都趋近绿线下方的面积。把一小段一小段的量累加，并取无限细分时的极限，这叫定积分。在这张速度图上，它算出了走过的路程。",
		"idea": "这次的色块正好是三角形，能直接算：底 2 秒 × 高 4 米/秒 ÷ 2 = 4 米。用 t 表示时间，车速就是 2t。写作 ∫₀² 2t dt：0 和 2 是起止时间，dt 提醒我们沿时间切成小段。",
		"ask": "如果照这样开到第 3 秒末，车速达到 6 米/秒。从出发算起，一共走了几米？",
		"choices": ["18 米", "6 米", "9 米"],
		"feedback": ["3 × 6 算出整个长方形的面积，相当于假设全程都以最后的速度行驶。绿线下方的三角形只占一半。", "6 米/秒是第 3 秒末的车速。给三角形换上新的尺寸：底是 3 秒，高是 6 米/秒。", "对。3 × 6 ÷ 2 = 9 米，和里程表的 3 × 3 = 9 米吻合。对路程求导能读出此刻的车速，把速度按时间积分又能算回走过的路程。"],
		"correct": 2
	}
]

var ui := UI.new()
var diagram := Diagram.new()
var stage := Diagram.Stage.CLOCK
var picks := {}
var playback: Tween
var player: Button
var gap_power := 0
var before := false
var title: Label
var counter: Label
var chart_title: Label
var readout: Label
var chart_hint: Label
var controls: HBoxContainer
var story: Label
var idea: Label
var question: Label
var options: HBoxContainer
var feedback: Label
var previous: Button
var next: Button

func _ready() -> void:
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			stop_playback()
	)
	var page := ui.page(self, 38, 23, 12)
	var mast := ui.row(page, 14)
	mast.add_child(ui.label("simulate-to-learn", 21, UI.DARK, ui.mono))
	mast.add_child(ui.label("/   微积分入门", 16, UI.MUTE))
	ui.space(mast)
	ui.action(mast, "自由实验", explore_requested.emit)
	ui.action(mast, "课程目录", func(): get_tree().change_scene_to_file("res://main.tscn"))
	ui.rule(page, UI.LINE)
	var heading := ui.row(page, 10)
	title = ui.label("", 34, UI.INK, ui.bold)
	heading.add_child(title)
	ui.space(heading)
	ui.action(heading, "从路程看速度", go.bind(Diagram.Stage.CLOCK))
	ui.action(heading, "从速度算路程", go.bind(Diagram.Stage.CRUISE))
	var body := ui.row(page, 16)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	var left := ui.column(body, 10)
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	var panel := ui.panel(left, "193b35", 12)
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var chart := ui.column(ui.pad(panel, 20, 17, 20, 16), 10)
	chart_title = ui.label("", 21, UI.PAPER, ui.bold)
	chart.add_child(chart_title)
	diagram.font = ui.regular
	diagram.custom_minimum_size.y = 220
	diagram.size_flags_vertical = SIZE_EXPAND_FILL
	chart.add_child(diagram)
	ui.rule(chart, "44655a")
	chart_hint = paragraph(chart, 16, "cfddd1")
	var instrument := ui.column(ui.pad(ui.panel(left, UI.PAPER, 10, UI.LINE), 18, 14, 18, 15), 9)
	readout = paragraph(instrument, 20, UI.INK, ui.bold)
	controls = ui.row(instrument, 10)
	var notes_panel := ui.panel(body, UI.PAPER, 12, UI.LINE)
	notes_panel.custom_minimum_size.x = 500
	var notes := ui.column(ui.pad(notes_panel, 23, 17, 23, 18), 12)
	counter = ui.label("", 15, UI.TEAL, ui.bold)
	notes.add_child(counter)
	story = paragraph(notes, 19)
	idea = paragraph(notes, 18)
	ui.rule(notes, UI.LINE)
	question = paragraph(notes, 19, UI.INK, ui.bold)
	options = ui.row(notes, 5)
	feedback = paragraph(notes, 17, UI.TEAL)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	notes.add_child(space)
	var navigation := ui.row(notes)
	previous = ui.action(navigation, "← 上一步", func(): go(stage - 1))
	ui.space(navigation)
	next = ui.action(navigation, "", advance, UI.DARK, UI.PAPER, UI.DARK)
	go(stage)

func paragraph(parent: Control, px: int, color := UI.INK, font: Font = null) -> Label:
	var label := ui.label("", px, color, font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func clear_row(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func go(index: int) -> void:
	stop_playback()
	stage = clampi(index, 0, LESSON.size() - 1) as Diagram.Stage
	diagram.stage = stage
	var spec: Dictionary = LESSON[stage]
	title.text = spec.title
	counter.text = "第 %d 步 / 共 %d 步" % [stage + 1, LESSON.size()]
	story.text = spec.scene
	idea.text = spec.idea
	question.text = spec.ask
	clear_row(options)
	for i in spec.choices.size():
		ui.action(options, spec.choices[i], choose.bind(i))
	update_feedback()
	previous.disabled = stage == 0
	next.text = "进入自由实验 →" if stage == Diagram.Stage.INTEGRAL else "下一步 →"
	clear_row(controls)
	match stage:
		Diagram.Stage.CLOCK:
			chart_title.text = "沿着尺子，看小车的位置"
			chart_hint.text = "从起点播放，观察哪一秒走得更远。也可以自己拨动计时器，停在任意读数上。"
			controls.add_child(ui.label("计时器", 16, UI.MUTE))
			var slider := HSlider.new()
			slider.min_value = 0
			slider.max_value = 2
			slider.step = 0.05
			slider.value = diagram.time
			slider.size_flags_horizontal = SIZE_EXPAND_FILL
			slider.custom_minimum_size.y = 32
			ui.style_slider(slider)
			controls.add_child(slider)
			slider.value_changed.connect(func(t):
				stop_playback()
				diagram.time = t
				update_readout()
			)
			player = ui.action(controls, "从起点播放", play_trip.bind(slider))
		Diagram.Stage.AVERAGE:
			chart_title.text = "把两个里程读数连起来"
			chart_hint.text = "绿线上的每个点都是一次读数。橙线连起我们选的两次读数。"
		Diagram.Stage.CLOSER:
			chart_title.text = "缩短两次读数之间的时间"
			chart_hint.text = "绿点固定在第 1 秒。橙点越近，算出的平均速度越能代表那一刻。"
			ui.action(controls, "时间减半", halve_gap)
			ui.action(controls, "", switch_side)
			ui.action(controls, "恢复 1 秒间隔", func(): gap_power = 0; update_readout())
		Diagram.Stage.DERIVATIVE:
			chart_title.text = "蓝色虚线给出这一刻的方向"
			chart_hint.text = "把两次读数连成的直线延长。当两点靠近时，直线趋向蓝色切线。"
		Diagram.Stage.CRUISE:
			chart_title.text = "匀速行驶的 2 秒"
			chart_hint.text = "横向的宽表示开了多久，纵向的高表示每秒走多远。"
		Diagram.Stage.SLICES:
			chart_title.text = "用慢、快两种车速估计同一段路程"
			chart_hint.text = "金色是按段首算的路程。加上蓝色部分，就是按段尾算的路程。"
			ui.action(controls, "分段加倍", double_pieces)
			ui.action(controls, "回到两段", func(): diagram.pieces = 2; update_readout())
		Diagram.Stage.INTEGRAL:
			chart_title.text = "速度图给出的总路程"
			chart_hint.text = "速度随时间均匀上升。绿线和时间轴之间的整块面积给出两秒的总路程。"
	controls.visible = controls.get_child_count() > 0
	update_readout()

func play_trip(slider: HSlider) -> void:
	if playback:
		stop_playback()
		return
	player.text = "暂停"
	playback = create_tween()
	playback.tween_method(func(t: float):
		diagram.time = snappedf(t, 0.01)
		slider.set_value_no_signal(diagram.time)
		update_readout()
	, 0.0, 2.0, 2.0)
	playback.finished.connect(stop_playback)

func stop_playback() -> void:
	if playback:
		playback.kill()
		playback = null
		player.text = "从起点播放"

func advance() -> void:
	if stage == Diagram.Stage.INTEGRAL:
		explore_requested.emit()
	else:
		go(stage + 1)

func choose(index: int) -> void:
	picks[stage] = index
	update_feedback()

func update_feedback() -> void:
	var selected: int = picks.get(stage, -1)
	feedback.text = "" if selected < 0 else LESSON[stage].feedback[selected]
	for i in options.get_child_count():
		var tint := Color("#b9d8c3") if i == LESSON[stage].correct else Color("#efcfaa")
		options.get_child(i).modulate = tint if selected == i else Color.WHITE
	feedback.add_theme_color_override("font_color", Color(UI.TEAL if selected == LESSON[stage].correct else "855522"))

func halve_gap() -> void:
	gap_power = mini(gap_power + 1, 5)
	update_readout()

func switch_side() -> void:
	before = not before
	update_readout()

func double_pieces() -> void:
	diagram.pieces = mini(32, diagram.pieces * 2)
	update_readout()

func update_readout() -> void:
	var motion := diagram.motion
	match stage:
		Diagram.Stage.CLOCK:
			readout.text = "计时器   %s 秒         里程表   %s 米" % [Model.num(diagram.time), Model.num(motion.f(diagram.time))]
		Diagram.Stage.AVERAGE:
			readout.text = "多走的路程   4 − 1 = 3 米       经过的时间   2 − 1 = 1 秒"
		Diagram.Stage.CLOSER:
			var interval := 1.0 / (1 << gap_power)
			diagram.gap = -interval if before else interval
			var end_time := 1 + diagram.gap
			var distance := absf(motion.f(end_time) - motion.f(1))
			readout.text = "%s 至 %s 秒的平均速度\n%s 米 ÷ %s 秒 = %s 米/秒" % [Model.num(minf(1, end_time), 6), Model.num(maxf(1, end_time), 6), Model.num(distance, 10), Model.num(interval, 6), Model.num(distance / interval, 6)]
			controls.get_child(0).disabled = gap_power == 5
			controls.get_child(1).text = "看后一段" if before else "看前一段"
		Diagram.Stage.DERIVATIVE:
			readout.text = "第 1 秒末的车速   2 米/秒\n记作 s′(1) = 2，s 表示路程，撇号表示求导。"
		Diagram.Stage.CRUISE:
			readout.text = "行驶时间   2 秒        每秒走   3 米"
		Diagram.Stage.SLICES:
			var width := 2.0 / diagram.pieces
			var lower := 0.0
			var upper := 0.0
			for i in diagram.pieces:
				lower += motion.derivative(i * width) * width
				upper += motion.derivative((i + 1) * width) * width
			readout.text = "%d 段，每段 %s 秒\n慢速度估计   %s 米        快速度估计   %s 米" % [diagram.pieces, Model.num(width), Model.num(lower), Model.num(upper)]
			controls.get_child(0).disabled = diagram.pieces == 32
		Diagram.Stage.INTEGRAL:
			readout.text = "从第 0 秒到第 2 秒     ∫₀² 2t dt = 4 米"
	diagram.queue_redraw()
