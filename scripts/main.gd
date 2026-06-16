extends Node3D

const PlayerScript := preload("res://scripts/player.gd")
const CrystalScript := preload("res://scripts/crystal.gd")
const TerminalScript := preload("res://scripts/terminal.gd")
const EnemyDroneScript := preload("res://scripts/enemy_drone.gd")

var crystals_total := 0
var crystals_collected := 0
var terminals_total := 0
var terminals_active := 0

var _player
var _game_started := false
var _game_finished := false
var _message_time := 0.0
var _rng := RandomNumberGenerator.new()

var _materials := {}
var _bridge: StaticBody3D
var _gate: StaticBody3D
var _hud_label: Label
var _prompt_label: Label
var _message_label: Label
var _health_bar: ProgressBar
var _start_panel: Control
var _finish_panel: Control
var _finish_label: Label


func _ready() -> void:
	add_to_group("game")
	_rng.seed = 74421
	_create_materials()
	_build_environment()
	_spawn_player()
	_spawn_crystals()
	_spawn_terminals()
	_spawn_drones()
	_create_ui()
	_update_hud()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0 and _message_label != null:
			_message_label.text = ""
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER:
			if _game_finished:
				get_tree().reload_current_scene()
			elif not _game_started:
				_start_game()
		elif event.keycode == KEY_R and _game_finished:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE and _game_started:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func is_game_running() -> bool:
	return _game_started and not _game_finished


func set_interact_prompt(text: String) -> void:
	if _prompt_label != null:
		_prompt_label.text = text


func collect_crystal(crystal: Node) -> void:
	crystals_collected += 1
	_show_message("Cristal colectat! %d/%d" % [crystals_collected, crystals_total], 1.8)
	crystal.queue_free()


func activate_terminal(terminal: Node) -> void:
	if terminal.get("activated"):
		_show_message("Terminalul este deja online.", 1.5)
		return

	terminal.call("activate")
	terminals_active += 1
	_show_message("Terminal %d/%d activat." % [terminals_active, terminals_total], 2.0)

	if terminals_active == 1:
		_raise_bridge()
	elif terminals_active == terminals_total:
		_open_gate()


func damage_player(amount: int) -> void:
	if not is_game_running() or _player == null:
		return

	if _player.has_method("apply_damage"):
		_player.call("apply_damage", amount)
	var health := int(_player.get("health"))
	_show_message("Drona te-a lovit! Viata: %d" % health, 1.2)
	if health <= 0:
		_finish_game(false)


func _start_game() -> void:
	_game_started = true
	if _start_panel != null:
		_start_panel.visible = false
	if _player != null:
		_player.set("active", true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_message("Misiune inceputa: activeaza terminalele si colecteaza cristalele.", 3.0)


func _finish_game(won: bool) -> void:
	_game_finished = true
	_game_started = false
	if _player != null:
		_player.set("active", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if _finish_panel != null:
		_finish_panel.visible = true
	if _finish_label != null:
		if won:
			_finish_label.text = "Misiune completa!\nAi stabilizat gradina cristalelor.\nApasa ENTER sau R pentru restart."
		else:
			_finish_label.text = "Misiune esuata.\nDronele au capturat paznicul.\nApasa ENTER sau R pentru restart."


func _build_environment() -> void:
	_add_lighting()

	_create_box("Platforma principala", Vector3(0.0, -0.3, 0.0), Vector3(44.0, 0.6, 44.0), _materials["floor"])
	_create_box("Perete nord", Vector3(0.0, 1.5, 22.0), Vector3(44.0, 3.0, 0.8), _materials["wall"])
	_create_box("Perete sud", Vector3(0.0, 1.5, -22.0), Vector3(44.0, 3.0, 0.8), _materials["wall"])
	_create_box("Perete est", Vector3(22.0, 1.5, 0.0), Vector3(0.8, 3.0, 44.0), _materials["wall"])
	_create_box("Perete vest", Vector3(-22.0, 1.5, 0.0), Vector3(0.8, 3.0, 44.0), _materials["wall"])

	_create_box("Platforma laborator vest", Vector3(-12.0, 0.35, 4.0), Vector3(8.0, 0.7, 6.0), _materials["platform"])
	_create_box("Platforma laborator est", Vector3(12.0, 0.35, 4.0), Vector3(8.0, 0.7, 6.0), _materials["platform"])
	_create_box("Platforma portal", Vector3(0.0, 0.45, 17.0), Vector3(9.0, 0.9, 5.0), _materials["platform"])

	_create_energy_trench()
	_bridge = _create_box("Pod reactivabil", Vector3(0.0, -2.6, 8.6), Vector3(6.0, 0.45, 7.2), _materials["bridge"])
	_gate = _create_box("Poarta finala", Vector3(0.0, 2.0, 18.8), Vector3(6.5, 4.0, 0.7), _materials["gate"])

	_generate_obstacles()
	_create_rigid_crates()
	_create_guardian_statue()
	_create_extraction_zone()


func _add_lighting() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.018, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.28, 0.42)
	environment.ambient_light_energy = 0.85
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.name = "Lumina principala"
	sun.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)

	for data in [
		[Vector3(-15.0, 4.0, -12.0), Color(0.2, 0.65, 1.0)],
		[Vector3(15.0, 4.0, 4.0), Color(0.55, 0.35, 1.0)],
		[Vector3(0.0, 5.0, 16.0), Color(0.1, 1.0, 0.7)]
	]:
		var light := OmniLight3D.new()
		light.position = data[0]
		light.light_color = data[1]
		light.light_energy = 1.5
		light.omni_range = 11.0
		add_child(light)


func _generate_obstacles() -> void:
	# The obstacle field is deterministic procedural content: same seed, same map for presentation.
	for x in [-16, -10, -4, 4, 10, 16]:
		for z in [-14, -8, -2, 4, 10]:
			if abs(x) < 6 and z > 4:
				continue
			if _rng.randf() < 0.35:
				continue

			var height := _rng.randf_range(1.0, 3.7)
			var size := Vector3(_rng.randf_range(1.1, 2.4), height, _rng.randf_range(1.1, 2.4))
			var pos := Vector3(float(x) + _rng.randf_range(-0.8, 0.8), height * 0.5, float(z) + _rng.randf_range(-0.8, 0.8))
			_create_box("Obstacol procedural", pos, size, _materials["obstacle"])


func _create_energy_trench() -> void:
	var trench := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.0, 0.05, 7.5)
	trench.mesh = mesh
	trench.position = Vector3(0.0, 0.03, 8.6)
	trench.material_override = _materials["energy"]
	add_child(trench)


func _create_rigid_crates() -> void:
	for index in range(5):
		var crate := RigidBody3D.new()
		crate.name = "Lada fizica %d" % (index + 1)
		crate.mass = 2.0
		crate.position = Vector3(-6.0 + index * 3.0, 2.5 + index * 0.25, -5.5 + (index % 2) * 2.0)
		add_child(crate)

		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3.ONE
		shape_node.shape = shape
		crate.add_child(shape_node)

		var mesh_node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh_node.mesh = mesh
		mesh_node.material_override = _materials["crate"]
		crate.add_child(mesh_node)


func _create_guardian_statue() -> void:
	var pedestal := _create_box("Soclu model propriu", Vector3(-17.0, 0.45, 17.0), Vector3(3.0, 0.9, 3.0), _materials["platform"])

	var mesh_resource := load("res://models/guardian_statue.obj")
	if mesh_resource is Mesh:
		var statue := MeshInstance3D.new()
		statue.name = "Model 3D propriu - gardian"
		statue.mesh = mesh_resource
		statue.position = Vector3(-17.0, 1.05, 17.0)
		statue.rotation_degrees.y = 35.0
		statue.scale = Vector3(1.35, 1.35, 1.35)
		statue.material_override = _materials["statue"]
		add_child(statue)
	else:
		pedestal.name = "Soclu model propriu lipsa import"


func _create_extraction_zone() -> void:
	var zone := Area3D.new()
	zone.name = "Zona extractie"
	zone.position = Vector3(0.0, 1.1, 20.2)
	zone.body_entered.connect(_on_extraction_body_entered)
	add_child(zone)

	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.4, 2.1, 1.6)
	shape_node.shape = shape
	zone.add_child(shape_node)

	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.4
	mesh.bottom_radius = 2.4
	mesh.height = 0.12
	mesh.radial_segments = 32
	mesh_node.mesh = mesh
	mesh_node.position.y = -1.04
	mesh_node.material_override = _materials["portal"]
	zone.add_child(mesh_node)

	var label := Label3D.new()
	label.text = "EXTRACTIE"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, 1.45, 0.0)
	label.font_size = 54
	label.modulate = Color(0.3, 1.0, 0.75)
	zone.add_child(label)


func _spawn_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Jucator"
	_player.set_script(PlayerScript)
	_player.position = Vector3(0.0, 1.2, -17.0)
	add_child(_player)


func _spawn_crystals() -> void:
	var positions := [
		Vector3(-15.0, 1.2, -13.0),
		Vector3(14.0, 1.2, -11.0),
		Vector3(-11.5, 1.55, 4.0),
		Vector3(11.5, 1.55, 4.0),
		Vector3(0.0, 1.2, 12.5),
		Vector3(17.0, 1.2, 14.0)
	]

	crystals_total = positions.size()
	for index in range(positions.size()):
		var crystal := Area3D.new()
		crystal.name = "Cristal %d" % (index + 1)
		crystal.set_script(CrystalScript)
		crystal.call("setup", index)
		crystal.position = positions[index]
		add_child(crystal)


func _spawn_terminals() -> void:
	var terminal_data := [
		[Vector3(-18.0, 0.0, -14.0), 35.0],
		[Vector3(18.0, 0.0, -3.0), -55.0],
		[Vector3(0.0, 0.0, 14.0), 180.0]
	]

	terminals_total = terminal_data.size()
	for index in range(terminal_data.size()):
		var terminal := StaticBody3D.new()
		terminal.name = "Terminal %d" % (index + 1)
		terminal.set_script(TerminalScript)
		terminal.call("setup", index)
		terminal.position = terminal_data[index][0]
		terminal.rotation_degrees.y = terminal_data[index][1]
		add_child(terminal)


func _spawn_drones() -> void:
	var patrols := [
		[Vector3(-14.0, 2.7, -6.0), Vector3(-6.0, 2.7, -12.0), Vector3(-3.0, 2.7, -2.0)],
		[Vector3(14.0, 2.9, -1.0), Vector3(8.0, 2.9, 7.0), Vector3(17.0, 2.9, 9.5)],
		[Vector3(-9.0, 3.0, 12.0), Vector3(4.0, 3.0, 13.0), Vector3(8.0, 3.0, 18.0)]
	]

	for index in range(patrols.size()):
		var drone := CharacterBody3D.new()
		drone.name = "Drona patrula %d" % (index + 1)
		drone.set_script(EnemyDroneScript)
		add_child(drone)
		drone.call("setup", patrols[index])


func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var hud_panel := Panel.new()
	hud_panel.position = Vector2(16.0, 16.0)
	hud_panel.size = Vector2(530.0, 130.0)
	layer.add_child(hud_panel)

	_hud_label = Label.new()
	_hud_label.position = Vector2(16.0, 10.0)
	_hud_label.size = Vector2(500.0, 72.0)
	_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_panel.add_child(_hud_label)

	_health_bar = ProgressBar.new()
	_health_bar.position = Vector2(16.0, 92.0)
	_health_bar.size = Vector2(490.0, 22.0)
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	hud_panel.add_child(_health_bar)

	_prompt_label = Label.new()
	_prompt_label.position = Vector2(0.0, 610.0)
	_prompt_label.size = Vector2(1280.0, 40.0)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_prompt_label)

	_message_label = Label.new()
	_message_label.position = Vector2(0.0, 160.0)
	_message_label.size = Vector2(1280.0, 60.0)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 24)
	layer.add_child(_message_label)

	_start_panel = _create_overlay(layer, "Paznicul Cristalelor 3D\n\nWASD: miscare | Mouse: privire | SPACE: saritura | SHIFT: sprint\nE: activeaza terminale | ESC/Click: cursor\n\nObiectiv: colecteaza cristalele, activeaza cele 3 terminale si intra in zona de extractie.\nApasa ENTER pentru start.")
	_finish_panel = _create_overlay(layer, "")
	_finish_panel.visible = false
	_finish_label = _finish_panel.get_node("OverlayLabel") as Label


func _create_overlay(parent: Node, text: String) -> Control:
	var overlay := ColorRect.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	parent.add_child(overlay)

	var label := Label.new()
	label.name = "OverlayLabel"
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	overlay.add_child(label)
	return overlay


func _update_hud() -> void:
	if _hud_label == null:
		return

	var health := 0
	if _player != null:
		health = int(_player.get("health"))
	_hud_label.text = "Cristale: %d/%d\nTerminale: %d/%d\nViata: %d\nFinal: toate obiectivele + zona EXTRACTIE" % [
		crystals_collected,
		crystals_total,
		terminals_active,
		terminals_total,
		health
	]
	if _health_bar != null:
		_health_bar.value = health


func _show_message(text: String, seconds: float) -> void:
	if _message_label == null:
		return
	_message_label.text = text
	_message_time = seconds


func _raise_bridge() -> void:
	if _bridge == null:
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_bridge, "position:y", 0.25, 1.3)
	_show_message("Podul energetic se ridica.", 2.0)


func _open_gate() -> void:
	if _gate == null:
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_gate, "position:y", 6.0, 1.7)
	_show_message("Poarta finala este deschisa. Cauta zona EXTRACTIE.", 2.5)


func _on_extraction_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or not is_game_running():
		return

	if crystals_collected >= crystals_total and terminals_active >= terminals_total:
		_finish_game(true)
	else:
		_show_message("Zona blocata: ai nevoie de toate cristalele si terminalele.", 2.5)


func _create_box(node_name: String, position: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	add_child(body)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	body.add_child(mesh_node)
	return body


func _create_materials() -> void:
	_materials["floor"] = _make_material(Color(0.09, 0.1, 0.14), Color(0.0, 0.0, 0.0), 0.0)
	_materials["wall"] = _make_material(Color(0.12, 0.13, 0.2), Color(0.04, 0.05, 0.14), 0.15)
	_materials["platform"] = _make_material(Color(0.18, 0.2, 0.28), Color(0.0, 0.1, 0.2), 0.25)
	_materials["obstacle"] = _make_material(Color(0.22, 0.22, 0.29), Color(0.02, 0.02, 0.06), 0.05)
	_materials["bridge"] = _make_material(Color(0.08, 0.42, 0.48), Color(0.0, 0.9, 1.0), 0.7)
	_materials["gate"] = _make_material(Color(0.42, 0.13, 0.18), Color(1.0, 0.1, 0.2), 0.55)
	_materials["energy"] = _make_material(Color(0.03, 0.5, 0.95, 0.58), Color(0.0, 0.75, 1.0), 1.2, true)
	_materials["portal"] = _make_material(Color(0.05, 0.95, 0.55, 0.72), Color(0.1, 1.0, 0.55), 1.7, true)
	_materials["crate"] = _make_material(Color(0.5, 0.35, 0.18), Color(0.0, 0.0, 0.0), 0.0)
	_materials["statue"] = _make_material(Color(0.63, 0.68, 0.82), Color(0.08, 0.12, 0.2), 0.2)


func _make_material(color: Color, emission: Color, emission_energy: float, alpha := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	material.metallic = 0.08
	if alpha:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material
