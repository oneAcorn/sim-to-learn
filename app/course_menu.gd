extends Control

const UI = preload("res://shared/ui.gd")
const Plate = preload("res://app/course_plate.gd")
const CALCULUS := "res://lessons/calculus/calculus_lab.tscn"
const RESECTION := "res://lessons/resection/two_point_resection.tscn"
const VECTORS := "res://lessons/vectors/vector_lab.tscn"
var ui := UI.new()

func _ready() -> void:
	get_window().min_size = Vector2i(960, 600)
	var page := ui.page(self, 68, 36, 19)
	var mast := ui.row(page)
	mast.add_child(ui.label("simulate-to-learn", 24, UI.DARK, ui.mono))
	ui.space(mast)
	mast.add_child(ui.label("课程目录", 16, UI.MUTE))
	ui.rule(page, "bccabe")
	var heading := ui.column(page, 3)
	heading.add_child(ui.label("交互实验室", 52, UI.INK, ui.bold))
	heading.add_child(ui.label("拖动图上的点，改变实验参数，把观察到的变化一步步算出来。", 19, UI.MUTE))
	var courses := ui.row(page, 24)
	courses.size_flags_vertical = Control.SIZE_EXPAND_FILL
	course(courses, Plate.Kind.CALCULUS, "数学   /   微积分入门", "小车的速度与路程", "拨动计时器看小车走多远，从里程表和速度表读懂导数与积分。", CALCULUS)
	course(courses, Plate.Kind.VECTORS, "数学   /   向量几何", "向量计算", "拖动箭头拼出和向量，再看同一对向量的夹角、投影与张开的面积。", VECTORS)
	course(courses, Plate.Kind.SURVEY, "测绘   /   空间定位", "双点空间后方交会", "在三维教室里瞄准两个靶点，用斜距和倾角推算相机位置。", RESECTION)

func course(parent: Control, kind: Plate.Kind, field: String, title: String, description: String, path: String) -> void:
	var card := ui.panel(parent, UI.PAPER, 12, UI.LINE)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var column := ui.column(card, 0)
	var cover := Plate.new()
	cover.kind = kind
	cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cover.custom_minimum_size.y = 224
	column.add_child(cover)
	var info := ui.column(ui.pad(column, 26, 20, 26, 24), 6)
	info.add_child(ui.label(field, 15, UI.TEAL, ui.bold))
	info.add_child(ui.label(title, 30, UI.INK, ui.bold))
	var blurb := ui.label(description, 17, UI.MUTE)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(blurb)
	var footer := ui.row(info)
	footer.custom_minimum_size.y = 61
	var launch := ui.action(footer, "进入实验   →", func(): get_tree().change_scene_to_file(path), UI.DARK, UI.PAPER, UI.DARK)
	launch.size_flags_vertical = Control.SIZE_SHRINK_END
