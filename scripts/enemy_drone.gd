extends CharacterBody3D

const PATROL_SPEED := 2.4
const CHASE_SPEED := 4.4
const DETECTION_RANGE := 10.0
const CONTACT_DAMAGE := 12

var patrol_points: Array[Vector3] = []
var active := true

var _patrol_index := 0
var _hover_base := 2.0
var _damage_cooldown := 0.0
var _body_mesh: MeshInstance3D
var _propellers: Array[MeshInstance3D] = []


func setup(points: Array) -> void:
	patrol_points.clear()
	for point in points:
		patrol_points.append(point)
	if patrol_points.size() > 0:
		global_position = patrol_points[0]
		_hover_base = global_position.y


func _ready() -> void:
	add_to_group("enemy")
	_build_drone()


func _process(delta: float) -> void:
	for propeller in _propellers:
		propeller.rotate_y(delta * 22.0)

	if _body_mesh != null:
		_body_mesh.rotation.z = sin(Time.get_ticks_msec() * 0.005 + float(_patrol_index)) * 0.08


func _physics_process(delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("is_game_running") and not game.is_game_running():
		velocity = Vector3.ZERO
		return

	_damage_cooldown = max(_damage_cooldown - delta, 0.0)

	var target := _get_target_position()
	var to_target := target - global_position
	var horizontal := Vector3(to_target.x, 0.0, to_target.z)
	var desired_speed := CHASE_SPEED if _is_chasing_player() else PATROL_SPEED

	if horizontal.length() > 0.15:
		var dir := horizontal.normalized()
		velocity.x = dir.x * desired_speed
		velocity.z = dir.z * desired_speed
		look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, PATROL_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, PATROL_SPEED)
		if not _is_chasing_player() and patrol_points.size() > 0:
			_patrol_index = (_patrol_index + 1) % patrol_points.size()

	var wanted_y := target.y + sin(Time.get_ticks_msec() * 0.002 + float(_patrol_index)) * 0.25
	velocity.y = (wanted_y - global_position.y) * 2.6

	move_and_slide()
	_check_player_collision()


func _get_target_position() -> Vector3:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and global_position.distance_to(player.global_position) <= DETECTION_RANGE:
		return player.global_position + Vector3.UP * 1.2

	if patrol_points.is_empty():
		return global_position
	return patrol_points[_patrol_index]


func _is_chasing_player() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	return player != null and global_position.distance_to(player.global_position) <= DETECTION_RANGE


func _check_player_collision() -> void:
	if _damage_cooldown > 0.0:
		return

	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider = collision.get_collider()
		if collider != null and collider.is_in_group("player"):
			_damage_cooldown = 1.0
			var game := get_tree().get_first_node_in_group("game")
			if game != null and game.has_method("damage_player"):
				game.damage_player(CONTACT_DAMAGE)
			return


func _build_drone() -> void:
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	collision.shape = shape
	add_child(collision)

	_body_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 0.8
	sphere.radial_segments = 16
	sphere.rings = 8
	_body_mesh.mesh = sphere
	_body_mesh.scale = Vector3(1.25, 0.65, 1.25)
	_body_mesh.material_override = _make_material(Color(0.55, 0.12, 0.16), Color(1.0, 0.05, 0.08), 0.9)
	add_child(_body_mesh)

	for offset in [Vector3(0.8, 0.18, 0.8), Vector3(-0.8, 0.18, 0.8), Vector3(0.8, 0.18, -0.8), Vector3(-0.8, 0.18, -0.8)]:
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.85, 0.08, 0.12)
		arm.mesh = arm_mesh
		arm.position = offset * 0.5
		arm.look_at(offset, Vector3.UP)
		arm.material_override = _make_material(Color(0.12, 0.13, 0.18), Color.BLACK, 0.0)
		add_child(arm)

		var propeller := MeshInstance3D.new()
		var prop_mesh := BoxMesh.new()
		prop_mesh.size = Vector3(0.9, 0.035, 0.13)
		propeller.mesh = prop_mesh
		propeller.position = offset
		propeller.material_override = _make_material(Color(0.08, 0.08, 0.09), Color(0.8, 0.0, 0.05), 0.2)
		add_child(propeller)
		_propellers.append(propeller)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.12, 0.08)
	light.light_energy = 0.9
	light.omni_range = 4.0
	add_child(light)


func _make_material(color: Color, emission: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.38
	material.metallic = 0.2
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material
