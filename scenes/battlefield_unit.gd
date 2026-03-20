extends CharacterBody3D
class_name BattlefieldUnit

signal selected
signal targeted
signal request_target(unit: BattlefieldUnit)

@export var resource: Unit
@export var is_player_unit: bool = false
@export var navigation_agent: NavigationAgent3D
@export var navigation_timer: Timer
@export var collision_shape: CollisionShape3D
@export var attack_range_shape: CollisionShape3D
@export var attack_timer: Timer
@export var banner: MeshInstance3D
@export var camera: Camera3D
@export var banner_shape: CollisionShape3D
@export var ui_anchor: Control
@export var marker: Marker3D
@export var banner_area: Area3D
@export var is_selected: bool
@export var individuals: Node3D
@export var banner_outline: MeshInstance3D
@export var fire_at_will: bool = true
@export var direction: Vector3
@export var detect_inputs: bool = true
@export var length: float

var individual_scene: PackedScene = preload("res://scenes/individual.tscn")
var overhead_info_ui: OverHeadInfoUI = preload("res://scenes/ui/over_head_info_ui.tscn").instantiate()

var nav_loaded = false
var target: BattlefieldUnit
var safe_vel: Vector3
var desired_width = 5
var units_in_range: Array[BattlefieldUnit]
var banner_orignal_size: Vector2
var is_hovering: bool
var outline_material = StandardMaterial3D.new()
var last_direction: Vector3
var width: int

#public methods
func move_to(pos):
	navigation_agent.target_desired_distance = 0
	navigation_agent.target_position = pos
	navigation_timer.stop()
	var dir = global_position.direction_to(Vector3(pos.x, 1, pos.z))
	direction = dir

func attack(battlefield_unit: BattlefieldUnit):
	target = battlefield_unit
	if target in units_in_range:
		attack_timer.start()
	else:
		navigation_agent.target_desired_distance = resource.unit_range
		navigation_agent.target_position = target.global_position
		navigation_timer.start()

func hit() -> bool:
	#return bool for ability to continue hitting
	resource.current_health -= 100
	if resource.current_health <= 0:
		call_deferred("queue_free")
		return false
	return true

func toggle_hover(hovering: bool):
	is_hovering = hovering

#private methods
func _set_attack_range_shape():
	var shape = SphereShape3D.new()
	shape.radius = resource.unit_range
	attack_range_shape.shape = shape

func _setup_navigation():
	navigation_agent.target_desired_distance = resource.unit_range

func _style_ui_elements():
	overhead_info_ui.resource = resource
	overhead_info_ui.is_player_unit = is_player_unit
	overhead_info_ui.camera = camera
	overhead_info_ui.connect("click", _on_over_head_info_ui_click)
	overhead_info_ui.connect("toggle_hover", toggle_hover)
	ui_anchor.add_child(overhead_info_ui)
	overhead_info_ui.set_anchors_and_offsets_preset(Control.LayoutPreset.PRESET_CENTER_BOTTOM, Control.LayoutPresetMode.PRESET_MODE_KEEP_SIZE, 0)

func _get_unit_size():
	var height = float(resource.count) / width
	var loose_modifier = 1.0
	if resource.loose:
		loose_modifier = 2.0
	var size = Vector3(width * loose_modifier, 2, height)
	return size

func _set_collision_shape(size):
	var shape = BoxShape3D.new()
	shape.size = size
	collision_shape.shape = shape

func _create_individuals(size):
	for i in range(resource.count):
		var row = int(floor(float(i)/width))
		var rank = i - row * width
		var individual: Individual = _create_individual(resource.loose, rank, row, size)
		individuals.add_child(individual)
		if is_player_unit:
			individual.look_at(individual.global_position - Vector3.FORWARD)

func _create_individual(loose: bool, rank: int, row: int, size: Vector3) -> Individual:
	var individual = individual_scene.instantiate() as Individual
	if loose:
		rank *=2
		if row % 2 == 0:
			rank += 1
	
	var individual_pos = Vector3(0.5 + rank - size.x/2, 1, 0.5 + row - size.z/2)
	individual.desired_pos = individual_pos
	individual.outline_color = Color(0,1,0,1) if is_player_unit else Color(1,0,0,1)
	return individual

#lifecycles
func _ready():
	_setup_navigation()
	_style_ui_elements()
	width = desired_width if desired_width <= resource.count else resource.count
	length = width * 2
	var size = _get_unit_size()
	_set_collision_shape(size)
	_create_individuals(size)
	_set_attack_range_shape()
	banner_orignal_size = banner.mesh.size
	var outline_color = Color(0,1,0,1) if is_player_unit else Color(1,0,0,1)
	banner_outline.set_instance_shader_parameter("outline_color", outline_color)

func _physics_process(_delta):
	if !nav_loaded:
		nav_loaded = true
		return
	
	if(!navigation_agent.is_navigation_finished()):
		var next_path_pos: Vector3 = navigation_agent.get_next_path_position()
		var dir: Vector3 = (next_path_pos - global_position).normalized()
		var new_velocity = dir * resource.speed
		new_velocity.y = 0
		if navigation_agent.avoidance_enabled:
			navigation_agent.set_velocity(new_velocity)
		else:
			velocity = new_velocity
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	
	input_ray_pickable = detect_inputs
	banner_area.input_ray_pickable = detect_inputs
	if direction != last_direction:
		var look = global_transform.origin + direction.normalized()
		individuals.look_at(Vector3(look.x, individuals.global_position.y, look.z))
		collision_shape.look_at(Vector3(look.x, collision_shape.global_position.y, look.z))
		width = clamp(ceili(length/2), resource.min_width, resource.max_width)
		var size = _get_unit_size()
		var shape = collision_shape.shape as BoxShape3D
		shape.size = size
		last_direction = direction
		
		var center = (width - 1) / 2.0
		for i in individuals.get_child_count():
			var row = floori(float(i)/width)
			var col = i % width

			var offset = floori((col + 1) / 2.0)
			var rank = int(center) + (offset if col % 2 == 1 else -offset)
			var individual = individuals.get_child(i)
			if resource.loose:
				rank *=2
				if row % 2 == 0:
					rank += 1
			var individual_pos = Vector3(0.5 + rank - size.x/2, 1, 0.5 + row - size.z/2)
			individual.desired_pos = individual_pos

	for individual in individuals.get_children() as Array[Individual]:
		if Battle.battle_state == Battle.BattleState.SETUP:
			individual.position = individual.desired_pos
		else:
			create_tween().tween_property(individual, "position", individual.desired_pos, 1)

func _process(_delta):
	var banner_rotation = camera.rotation
	banner_rotation.x = 0
	banner_area.rotation = banner_rotation
	
	ui_anchor.position = camera.unproject_position(marker.global_position)
	var cam_to_npc = marker.global_position - camera.global_position
	overhead_info_ui.visible = cam_to_npc.dot(camera.global_transform.basis.z) < 0.0
	
	var distance = banner_area.global_position.distance_to(camera.global_position)
	var banner_scale = (distance - 25) * 0.05
	var clamped_scale = clamp(banner_scale /2, 1, 2)
	
	if !is_player_unit:
		clamped_scale *= 0.75
	banner_area.scale = Vector3.ONE * clamped_scale
	
	overhead_info_ui.z_index = int(-distance)
	
	overhead_info_ui.is_selected = is_selected or is_hovering
	for individual in individuals.get_children() as Array[Individual]:
		individual.is_selected = is_selected or is_hovering
	banner_outline.visible = is_selected or is_hovering
	
	if Battle.battle_state == Battle.BattleState.BATTLE and target == null:
		if fire_at_will and len(units_in_range) > 0:
			attack(units_in_range[0])
		elif !is_player_unit:
			navigation_timer.stop()
			attack_timer.stop()
			request_target.emit(self)

#event handlers
func _on_input_event(_camera, event: InputEvent, _event_position, _normal, _shape_idx):
	_handle_input_event(event)

func _on_navigation_timer_timeout():
	if target != null:
		navigation_agent.target_position = target.global_position

func _on_navigation_agent_3d_velocity_computed(safe_velocity):
	velocity = safe_velocity

func _on_attack_range_body_entered(body):
	if body is BattlefieldUnit:
		var unit = body as BattlefieldUnit
		if is_player_unit != unit.is_player_unit:
			units_in_range.push_back(unit)
		if unit == target:
			attack_timer.start()

func _on_attack_timer_timeout():
	var is_alive = target.hit()
	if !is_alive:
		target = null
		navigation_timer.stop()
		attack_timer.stop()

func _on_attack_range_body_exited(body):
	if body is BattlefieldUnit:
		units_in_range.erase(body)
		if body == target:
			attack_timer.stop()

func _on_over_head_info_ui_click(event: InputEvent):
	_handle_input_event(event)

func _on_banner_area_mouse_entered():
	is_hovering = true

func _on_banner_area_mouse_exited():
	is_hovering = false

func _on_banner_area_input_event(_camera, event, _event_position, _normal, _shape_idx):
	_handle_input_event(event)

func _handle_input_event(event):
	if event is InputEventMouseButton and event.button_mask == 1 and event.pressed:
		if is_player_unit:
			selected.emit(self)
	if event is InputEventMouseButton and event.button_mask == 2 and event.pressed:
		if !is_player_unit and Battle.battle_state != Battle.BattleState.SETUP:
			targeted.emit(self)
		else:
			detect_inputs = false
			input_ray_pickable = detect_inputs
			banner_area.input_ray_pickable = detect_inputs
			Input.parse_input_event(event)
