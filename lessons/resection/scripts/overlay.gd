extends Control

var sim
const GOLD := Color("ffe1a1")
const MINT := Color("b1e8d8")
const CHARCOAL := Color("254438")
const LINE := Color("63796c")

func marker(i: int) -> Vector2:
	return sim.observer.unproject_position(sim.target(i))

func tag_center(i: int) -> Vector2:
	return marker(i)+Vector2(-14 if i==0 else 14,-24)

func on_target(pos: Vector2,i: int) -> bool:
	return pos.distance_to(marker(i))<14 or pos.distance_to(tag_center(i))<15

func chip(rect: Rect2,text_: String,fill: Color,ink: Color,font_: Font,px: int) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(5)
	draw_style_box(s,rect)
	var y := rect.position.y+(rect.size.y-font_.get_height(px))*0.5+font_.get_ascent(px)
	draw_string(font_,Vector2(rect.position.x,y),text_,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,ink)

func _draw() -> void:
	if sim == null or not sim.observer.is_inside_tree():
		return
	if not sim.close_up and sim.observer.position.z > sim.Room.BOARD_Z:
		for i in 2:
			var p := marker(i)
			var tint := GOLD if i==0 else MINT
			var tag := tag_center(i)
			draw_line(p,tag,tint,1.3,true)
			draw_arc(p,6.7,0,TAU,32,tint,1.4,true)
			draw_circle(p,2.6,tint)
			chip(Rect2(tag-Vector2(10,10),Vector2(20,20)),["A","B"][i],tint,CHARCOAL,sim.hud.mono,14)
		if sim.hit_board and sim.selected<0:
			var hit: Vector2 = sim.observer.unproject_position(sim.end_of_beam)
			draw_circle(hit,3,Color("ffb75a"))
	var camera_pt: Vector2 = sim.observer.unproject_position(sim.camera_model.global_position)
	if sim.close_up:
		callout(camera_pt,Vector2(38,-35),"相机光心")
		callout(sim.observer.unproject_position(sim.meter.global_position),Vector2(48,35),"激光发射口")
	else:
		callout(camera_pt,Vector2(29,-32),"吊装相机")
	# Draw the displayed measurement frame projected into the orbiting view.
	var origin := Vector2(size.x-49,size.y-40)
	for pair in [[Vector3.LEFT,"X","a95c43"],[Vector3.DOWN,"Y","557f53"],[Vector3.FORWARD,"Z","367b87"]]:
		var axis: Vector3 = pair[0]
		var local: Vector3 = sim.observer.global_basis.inverse()*axis
		var d := Vector2(local.x,-local.y)*20
		draw_line(origin,origin+d,Color(pair[2]),2,true)
		draw_string(sim.hud.mono,origin+d+d.normalized()*6+Vector2(-4,4),pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(pair[2]))
	draw_circle(origin,2.6,CHARCOAL)

func callout(p: Vector2, offset_: Vector2, title: String) -> void:
	var elbow := p+offset_
	draw_polyline(PackedVector2Array([p,elbow,elbow+Vector2(12,0)]),LINE,1.4,true)
	chip(Rect2(elbow+Vector2(10,-13),Vector2(86,26)),title,CHARCOAL,Color("f1f6e9"),sim.hud.bold,14)
