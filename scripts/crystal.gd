extends Area3D

var crystal_id := 0
var collected := false

var _base_y := 0.0
var _mesh: MeshInstance3D
var _light: OmniLight3D
var _phase := 0.0


func setup(id: int) -> void:
	crystal_id = id


func _ready() -> void:
	add_to_group("crystal")
	monitoring = true
	_build_crystal()
	body_entered.connect(_on_body_entered)
	_base_y = position.y
	_phase = float(crystal_id) * 0.6


func _process(delta: float) -> void:
	rotate_y(delta * 1.7)
	position.y = _base_y + sin(Time.get_ticks_msec() * 0.002 + _phase) * 0.18
	if _light != null:
		_light.light_energy = 1.2 + sin(Time.get_ticks_msec() * 0.004 + _phase) * 0.35


func _on_body_entered(body: Node3D) -> void:
	if collected or not body.is_in_group("player"):
		return

	collected = true
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("collect_crystal"):
		game.collect_crystal(self)


func _build_crystal() -> void:
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.75
	shape_node.shape = sphere
	add_child(shape_node)

	_mesh = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 4
	mesh.radius = 0.45
	mesh.height = 1.15
	_mesh.mesh = mesh
	_mesh.scale = Vector3(0.75, 1.2, 0.75)
	_mesh.material_override = _make_material(Color(0.1, 0.95, 1.0, 0.92), Color(0.0, 0.7, 1.0), 1.6)
	add_child(_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.25, 0.95, 1.0)
	_light.light_energy = 1.2
	_light.omni_range = 5.0
	add_child(_light)


func _make_material(color: Color, emission: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.05
	material.roughness = 0.2
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = emission_energy
	return material
