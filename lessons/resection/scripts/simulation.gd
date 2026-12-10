extends Control

const Room = preload("res://lessons/resection/scripts/classroom.gd")
const G = preload("res://lessons/resection/scripts/geometry.gd")
const Hud = preload("res://lessons/resection/scripts/hud.gd")
const Overlay = preload("res://lessons/resection/scripts/overlay.gd")
const OPTICAL_CENTER := Vector3(-1.34,2.94,0.32)
const OFFSET_M := 0.050
const BASELINE_M := 1.000
const A_X := -0.78
const DEFAULT_HEIGHT := 1.78
const DEFAULT_AZIMUTH := 30.0
const DEFAULT_ELEVATION := 23.0
var hud := Hud.new()
var viewport := SubViewport.new()
var world := Node3D.new()
var observer := Camera3D.new()
var rig := Node3D.new()
var camera_model := Node3D.new()
var meter := Node3D.new()
var beam: MeshInstance3D
var spots: Array[Node3D] = []
var overlay: Control
var target_height := DEFAULT_HEIGHT
var pitch := 0.0
var yaw := 0.0
var selected := 0
var records := [null,null]
var hit_board := false
var end_of_beam := Vector3.ZERO
var reading := Vector2.ZERO # slant distance in mm, downward inclination in degrees
var azimuth := DEFAULT_AZIMUTH
var elevation := DEFAULT_ELEVATION
var zoom := 1.0
var dragging_point := -1
var dragging_view := false
var drag_height_offset := 0.0
var view_mode := 0
var close_up := false

func _ready() -> void:
	get_window().min_size = Vector2i(960,600)
	hud.build(self)
	hud.viewport_container.add_child(viewport)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("e5ebe1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff4e7")
	env.ambient_light_energy = 0.68
	var environment := WorldEnvironment.new()
	environment.environment = env
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55,-25,0)
	light.light_energy = 0.46
	light.light_specular = 0.15
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 22
	world.add_child(light)
	var room := Room.new()
	world.add_child(room)
	room.build()
	build_rig()
	for i in 2:
		var t := Node3D.new()
		world.add_child(t)
		G.cylinder(t,Vector3.ZERO,Vector3.BACK*0.008,0.044,["ffe4a6","b0ecdf"][i],true)
		G.cylinder(t,Vector3.BACK*0.009,Vector3.BACK*0.011,0.019,["d37c27","217565"][i],true)
		spots.append(t)
	beam = G.cylinder(world,Vector3.ZERO,Vector3.UP,0.012,"ffa62e",true)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	observer.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(observer)
	observer.current = true
	overlay = Overlay.new()
	overlay.sim = self
	hud.scene_overlay.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.scene_overlay.gui_input.connect(scene_input)
	hud.scene_overlay.resized.connect(update_view)
	reset_experiment()
	update_view.call_deferred()

func build_rig() -> void:
	world.add_child(rig)
	rig.position = OPTICAL_CENTER
	# Local +Z faces the board, +X points left, and Godot's local +Y is up.
	rig.rotation.y = PI
	camera_model.name = "camera_model"
	rig.add_child(camera_model)
	# The trunnions share the optical centre's X axis with the fixed yoke.
	for x in [-0.115,0.115]:
		G.cylinder(camera_model,Vector3(x,0,0),Vector3(signf(x)*0.139,0,0),0.018,"53625b")
		G.box(camera_model,Vector3(x,0,-0.028),Vector3(0.021,0.045,0.09),"66766d")
	G.box(camera_model,Vector3(0,0.026,-0.158),Vector3(0.26,0.145,0.245),"d7ded9")
	G.box(camera_model,Vector3(0,0.096,-0.158),Vector3(0.277,0.026,0.26),"e7e9df")
	G.cylinder(camera_model,Vector3(0,0,-0.06),Vector3(0,0,-0.005),0.040,"42504f")
	G.cylinder(camera_model,Vector3(0,0,-0.006),Vector3.ZERO,0.030,"315662")
	G.cylinder(camera_model,Vector3(0,0,-0.002),Vector3(0,0,0.001),0.019,"233e46")
	for side in [-1,1]:
		for i in 5:
			G.box(camera_model,Vector3(side*0.130,0.036,-0.117-0.022*i),Vector3(0.003,0.042,0.008),"798780")
	meter.name = "LaserRangefinder"
	camera_model.add_child(meter)
	meter.position = Vector3.DOWN*OFFSET_M
	G.box(meter,Vector3(0,-0.015,-0.072),Vector3(0.096,0.055,0.14),"c88d4b")
	G.cylinder(meter,Vector3(0,0,-0.012),Vector3.ZERO,0.014,"ffbf58",true)

func target(i: int) -> Vector3:
	return Vector3(A_X+BASELINE_M*i,target_height,Room.BOARD_Z)

func truth_mm(position_3d: Vector3) -> Vector3:
	return (target(0)-position_3d)*1000.0

func move_rig() -> void:
	camera_model.rotation.x = pitch
	meter.rotation.y = yaw
	for i in 2:
		spots[i].position = target(i)
	var direction := meter.global_basis.z.normalized()
	var source := meter.global_position
	var length := (Room.BOARD_Z-source.z)/direction.z
	end_of_beam = source+direction*length
	hit_board = length>0 and absf(end_of_beam.x+0.25)<=2.31 and absf(end_of_beam.y-1.8)<=0.755
	reading = Vector2(1000.0*length,rad_to_deg(asin(clampf(-direction.y,-1,1))))
	beam.visible = hit_board
	if hit_board:
		beam.position = (source+end_of_beam)/2
		beam.quaternion = Quaternion(Vector3.UP,direction)
		beam.scale.y = length

func aim(i: int) -> void:
	# The yaw plane contains both targets. Its normal is the tilted local Y axis.
	var drop := OPTICAL_CENTER.y-target_height
	var depth := OPTICAL_CENTER.z-Room.BOARD_Z
	var new_pitch := atan2(drop,depth)-asin(OFFSET_M/Vector2(depth,drop).length())
	if not is_equal_approx(pitch,new_pitch):
		records = [null,null]
	pitch = new_pitch
	camera_model.rotation.x = pitch
	var direction := camera_model.to_local(target(i))-meter.position
	yaw = atan2(direction.x,direction.z)
	selected = i
	move_rig()
	if hit_board and end_of_beam.distance_to(target(i))<0.00001:
		records[i] = reading

func measure(i: int) -> void:
	aim(i)
	update_display()

func reset_experiment() -> void:
	target_height = DEFAULT_HEIGHT
	records = [null,null]
	aim(1)
	measure(0)
	reset_view()

func adjust(value: float,key: String) -> void:
	match key:
		"height":
			set_height_m(value/1000.0)
		"pitch":
			pitch = deg_to_rad(value)
			# Pitch also moves the origin of the laser. Old ranges cannot be paired.
			records = [null,null]
			selected = -1
			move_rig()
			update_display()
		"yaw":
			yaw = deg_to_rad(value)
			selected = -1
			move_rig()
			update_display()

func set_height_m(metres: float) -> void:
	var h := clampf(metres,1.1,2.48)
	if is_equal_approx(h,target_height):
		return
	target_height = h
	records = [null,null]
	if selected >= 0:
		aim(selected)
	else:
		move_rig()
	update_display()

func update_display() -> void:
	for pair in [["height",target_height*1000],["pitch",rad_to_deg(pitch)],["yaw",rad_to_deg(yaw)]]:
		hud.sliders[pair[0]].set_value_no_signal(pair[1])
		hud.values[pair[0]].text = ("%.0f mm" if pair[0]=="height" else "%.2f°") % pair[1]
	hud.aim_status.text = ("●  对准 "+["A","B"][selected]) if selected >= 0 else ("手动瞄准" if hit_board else "未照到黑板")
	hud.live_distance.text = "%.1f" % reading.x if hit_board else "—"
	hud.live_angle.text = "%.2f" % reading.y
	for i in 2:
		var sample = records[i]
		hud.record_values[i][0].text = "%.1f" % sample.x if sample != null else "—"
		hud.record_values[i][1].text = "%.2f" % sample.y if sample != null else "—"
	for i in 2:
		var v := truth_mm(meter.global_position if i==0 else camera_model.global_position)
		for j in 3:
			hud.coordinates[i][j].text = "%.1f" % v[j]
	overlay.queue_redraw()

func reset_view() -> void:
	close_up = false
	view_mode = 0
	azimuth = DEFAULT_AZIMUTH
	elevation = DEFAULT_ELEVATION
	zoom = 1.0
	update_view()

func front_view() -> void:
	close_up = false
	view_mode = 1
	azimuth = 0.0
	elevation = 6.0
	zoom = 1.0
	update_view()

func instrument_view() -> void:
	close_up = true
	view_mode = 2
	azimuth = 128.0
	elevation = 6.0
	zoom = 1.0
	update_view()

func update_view() -> void:
	if not is_instance_valid(overlay) or hud.scene_overlay.size.y < 1:
		return
	var a := deg_to_rad(azimuth)
	var e := deg_to_rad(elevation)
	var dir := Vector3(sin(a)*cos(e),sin(e),cos(a)*cos(e))
	# Fit the projection of the whole room, including the ceiling cross member.
	var center := OPTICAL_CENTER+Vector3(0,0.055,0.06) if close_up else Vector3(0,1.60,0)
	observer.global_position = center+dir*(0.95 if close_up else 14.0)
	observer.look_at(center)
	var extent := Vector3(3.83,1.90,3.18)
	var width := 2*observer.global_basis.x.abs().dot(extent)
	var height := 2*observer.global_basis.y.abs().dot(extent)
	var aspect := hud.scene_overlay.size.aspect()
	var beam_width := 0.15 if close_up else 1.0
	beam.scale = Vector3(beam_width,beam.scale.y,beam_width)
	observer.size = (maxf(0.53,0.70/aspect) if close_up else maxf(height,width/aspect)*1.085)*zoom
	for i in 2:
		hud.view_buttons[i].modulate = Color("b6d6bd") if i==view_mode else Color.WHITE
	overlay.queue_redraw()

func board_height_at(pos: Vector2) -> float:
	var ray := observer.project_ray_normal(pos)
	var origin := observer.project_ray_origin(pos)
	if absf(ray.z)<0.001:
		return target_height
	return (origin+ray*(Room.BOARD_Z-origin.z)/ray.z).y

func scene_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		zoom = clampf(zoom/event.factor,0.46,1.8)
		update_view()
	elif event is InputEventPanGesture:
		orbit(event.delta*4.0)
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			zoom = clampf(zoom*(0.91 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.10),0.46,1.8)
			update_view()
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			dragging_point = -1
			dragging_view = event.pressed
			if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and observer.position.z>Room.BOARD_Z:
				for i in 2:
					if overlay.on_target(event.position,i):
						dragging_point = i
						drag_height_offset = target_height-board_height_at(event.position)
						dragging_view = false
						break
	elif event is InputEventMouseMotion:
		if dragging_point>=0:
			set_height_m(board_height_at(event.position)+drag_height_offset)
		elif dragging_view:
			orbit(event.relative)

func orbit(delta: Vector2) -> void:
	view_mode = -1
	azimuth = wrapf(azimuth-delta.x*0.35,-180,180)
	elevation = clampf(elevation+delta.y*0.26,3,78)
	update_view()
