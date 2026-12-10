extends RefCounted

static var materials := {}

static func material(color: String, unlit := false) -> StandardMaterial3D:
	var key := color + str(unlit)
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.roughness = 0.85
		if unlit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = m
	return materials[key]

static func piece(parent: Node3D, mesh: Mesh, pos: Vector3, color: String, unlit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, unlit)
	parent.add_child(node)
	node.position = pos
	return node

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return piece(parent, mesh, pos, color)

static func cylinder(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: String, unlit := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 28
	var node := piece(parent, mesh, (a+b)*0.5, color, unlit)
	node.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return node

static func label(parent: Node3D, value: String, pos: Vector3, height: float, color: String) -> Label3D:
	var node := Label3D.new()
	node.text = value
	node.font_size = 64
	node.pixel_size = height / 64.0
	node.modulate = Color(color)
	node.outline_size = 0
	node.double_sided = false
	parent.add_child(node)
	node.position = pos
	return node
