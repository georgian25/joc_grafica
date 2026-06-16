extends StaticBody3D

var terminal_id := 0
var activated := false

var _body_mesh: MeshInstance3D
var _orb: MeshInstance3D
var _label: Label3D
var _idle_material: StandardMaterial3D
var _active_material: StandardMaterial3D


func setup(id: int) -> void:
	terminal_id = id


func _ready() -> void:
	add_to_group("interactable")
	_build_terminal()


func _process(delta: float) -> void:
	if _orb == null:
		return

	_orb.rotate_y(delta * (2.8 if activated else 1.0))
	_orb.position.y = 1.65 + sin(Time.get_ticks_msec() * 0.003 + terminal_id) * 0.08


func interact(_player: Node) -> void:
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("activate_terminal"):
		game.activate_terminal(self)


func activate() -> void:
	if activated:
		return

	activated = true
	if _body_mesh != null:
		_body_mesh.material_override = _active_material
	if _orb != null:
		_orb.material_override = _active_material
	if _label != null:
		_label.text = "ONLINE"
		_label.modulate = Color(0.3, 1.0, 0.65)

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3(1.12, 1.12, 1.12), 0.18)
	tween.tween_property(self, "scale", Vector3.ONE, 0.18)


func get_prompt() -> String:
	if activated:
		return "Terminal activat"
	return "Apasa E pentru a activa terminalul %d" % (terminal_id + 1)


func _build_terminal() -> void:
	_idle_material = _make_material(Color(0.16, 0.17, 0.24), Color(0.1, 0.2, 0.7), 0.35)
	_active_material = _make_material(Color(0.08, 0.34, 0.24), Color(0.2, 1.0, 0.55), 1.4)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 0.8)
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)

	_body_mesh = MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.2, 1.6, 0.8)
	_body_mesh.mesh = body_mesh
	_body_mesh.position.y = 0.8
	_body_mesh.material_override = _idle_material
	add_child(_body_mesh)

	var top := MeshInstance3D.new()
	var top_mesh := CylinderMesh.new()
	top_mesh.top_radius = 0.75
	top_mesh.bottom_radius = 0.75
	top_mesh.height = 0.25
	top_mesh.radial_segments = 12
	top.mesh = top_mesh
	top.position.y = 1.65
	top.material_override = _idle_material
	add_child(top)

	_orb = MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.28
	orb_mesh.height = 0.56
	orb_mesh.radial_segments = 12
	orb_mesh.rings = 6
	_orb.mesh = orb_mesh
	_orb.position.y = 1.65
	_orb.material_override = _idle_material
	add_child(_orb)

	_label = Label3D.new()
	_label.text = "OFFLINE"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 2.25, 0.0)
	_label.font_size = 46
	_label.modulate = Color(0.95, 0.55, 0.35)
	add_child(_label)


func _make_material(color: Color, emission: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.15
	material.roughness = 0.45
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material
