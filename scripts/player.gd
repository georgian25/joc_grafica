extends CharacterBody3D

const WALK_SPEED := 6.5
const SPRINT_SPEED := 9.0
const JUMP_VELOCITY := 6.2
const MOUSE_SENSITIVITY := 0.0025
const INTERACT_DISTANCE := 3.2

var active := false
var health := 100

var _gravity := ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _pitch := 0.0
var _camera: Camera3D
var _raycast: RayCast3D


func _ready() -> void:
	add_to_group("player")
	_build_player_nodes()


func _input(event: InputEvent) -> void:
	if not active:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_pitch = clamp(_pitch - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-78.0), deg_to_rad(78.0))
		_camera.rotation.x = _pitch

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_try_interact()
		elif event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not active:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED)
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY

	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0
	input_dir = input_dir.normalized()

	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED

	if direction.length() > 0.0:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
	_update_interact_prompt()


func apply_damage(amount: int) -> void:
	health = max(health - amount, 0)


func _build_player_nodes() -> void:
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	capsule.shape = shape
	capsule.position.y = 0.9
	add_child(capsule)

	var body_mesh := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	body_mesh.mesh = mesh
	body_mesh.position.y = 0.9
	body_mesh.material_override = _make_material(Color(0.18, 0.42, 0.85), Color(0.03, 0.08, 0.22), 0.2)
	add_child(body_mesh)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = Vector3(0.0, 1.55, 0.0)
	_camera.current = true
	add_child(_camera)

	_raycast = RayCast3D.new()
	_raycast.name = "InteractRay"
	_raycast.enabled = true
	_raycast.target_position = Vector3(0.0, 0.0, -INTERACT_DISTANCE)
	_camera.add_child(_raycast)


func _try_interact() -> void:
	_raycast.force_raycast_update()
	if not _raycast.is_colliding():
		return

	var collider = _raycast.get_collider()
	if collider != null and collider.is_in_group("interactable") and collider.has_method("interact"):
		collider.interact(self)


func _update_interact_prompt() -> void:
	var game := get_tree().get_first_node_in_group("game")
	if game == null or not game.has_method("set_interact_prompt"):
		return

	_raycast.force_raycast_update()
	var collider = _raycast.get_collider()
	if collider != null and collider.is_in_group("interactable"):
		if collider.has_method("get_prompt"):
			game.set_interact_prompt(collider.get_prompt())
		else:
			game.set_interact_prompt("Apasa E pentru interactiune")
	else:
		game.set_interact_prompt("")


func _make_material(color: Color, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.65
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material
