extends Node3D

@export var army_one: Army
@export var army_two: Army

@export var army_one_deployment_zone: Area3D
@export var army_two_deployment_zone: Area3D
@export var army_one_deployment_zone_shape: CollisionShape3D
@export var army_two_deployment_zone_shape: CollisionShape3D
@export var battlefield_army_one: Node3D
@export var battlefield_army_two: Node3D
@export var start_game_button: Button
@export var end_game_display: Control
@export var result_label: Label
@export var camera: Camera3D
@export var unit_pickers: HBoxContainer
@export var ground_area_shape: CollisionShape3D

var battlefield_unit_scene: PackedScene = preload("res://scenes/battlefield_unit.tscn")
var unit_picker_scene: PackedScene = preload("res://scenes/unit_picker.tscn")

var selected_unit: BattlefieldUnit
var pivot_pos: Vector3
var is_placing: bool = false

#private methods
func _rematch():
	Battle.rematch()
	army_one.rematch()
	army_two.rematch()
	for unit in battlefield_army_one.get_children() as Array[BattlefieldUnit]:
		unit.queue_free()
	for unit in battlefield_army_two.get_children() as Array[BattlefieldUnit]:
		unit.queue_free()
	for unit_picker in unit_pickers.get_children() as Array[UnitPicker]:
		unit_picker.queue_free()
	_ready()

func _add_unit(army, unit, pos, is_player_unit):
	var battlefield_unit = battlefield_unit_scene.instantiate() as BattlefieldUnit
	battlefield_unit.resource = unit
	battlefield_unit.is_player_unit = is_player_unit
	battlefield_unit.camera = camera
	battlefield_unit.connect("selected", _select_unit)
	battlefield_unit.connect("targeted", _attack_unit)
	battlefield_unit.connect("request_target", _attack_random_enemy)
	army.add_child(battlefield_unit)
	battlefield_unit.global_position = pos
	
	if is_player_unit:
		var unit_picker = unit_picker_scene.instantiate()
		unit_picker.unit = battlefield_unit
		unit_picker.resource = unit
		unit_picker.connect("clicked", _select_unit)
		unit_pickers.add_child(unit_picker)

func _get_random_shape_pos(shape: Shape3D):
	return Vector3(randi_range(-shape.size.x/2, shape.size.x/2), 1, randi_range(-shape.size.z/2, shape.size.z/2))

func _select_unit(battlefield_unit: BattlefieldUnit):
	selected_unit = battlefield_unit
	for unit in battlefield_army_one.get_children() as Array[BattlefieldUnit]:
		unit.is_selected = false
	battlefield_unit.is_selected = true
	for unit in battlefield_army_two.get_children() as Array[BattlefieldUnit]:
		unit.input_ray_pickable = true

func _attack_unit(battlefield_unit: BattlefieldUnit):
	selected_unit.attack(battlefield_unit)

func _get_world_point(screen_pos: Vector2) -> Vector3:
	var cam = get_viewport().get_camera_3d()
	var from = cam.project_ray_origin(screen_pos)
	var to = from + cam.project_ray_normal(screen_pos) * 1000
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.new()
	query.from = from
	query.to = to
	var result = space_state.intersect_ray(query)
	if result:
		return result.position
	return to

func _get_normal(from: Vector3, to: Vector3):
	var dir = (to - from).normalized()
	var up = Vector3.UP
	var normal = dir.cross(up).normalized()
	if normal.length() == 0:
		up = Vector3.FORWARD
		normal = dir.cross(up).normalized()
	return normal

func _attack_random_enemy(unit: BattlefieldUnit):
	var enemy_army = battlefield_army_two if unit.is_player_unit else battlefield_army_one
	var rand_index = randi_range(0, enemy_army.get_child_count()-1)
	var rand_target = enemy_army.get_child(rand_index)
	unit.attack(rand_target)

#lifecycles
func _ready():
	var is_player_unit = true
	for unit in army_one.units:
		var random_pos = army_one_deployment_zone.position + _get_random_shape_pos(army_two_deployment_zone_shape.shape)
		_add_unit(battlefield_army_one, unit, random_pos, is_player_unit)
		
	is_player_unit = false
	for unit in army_two.units:
		var random_pos = army_two_deployment_zone.position + _get_random_shape_pos(army_two_deployment_zone_shape.shape)
		_add_unit(battlefield_army_two, unit, random_pos, is_player_unit)

func _process(_delta):
	var army_one_defeated = !army_one.units.any(func(u: Unit): return u.current_health > 0)
	var army_two_defeated = !army_two.units.any(func(u: Unit): return u.current_health > 0)
	if army_one_defeated:
		Battle.battle_state = Battle.BattleState.ARMY_TWO_VICTORY
		result_label.text = "Defeat"
		end_game_display.show()
	elif army_two_defeated:
		Battle.battle_state = Battle.BattleState.ARMY_ONE_VICTORY
		result_label.text = "Victory"
		end_game_display.show()
	else:
		end_game_display.hide()
	army_one_deployment_zone.visible = Battle.battle_state == Battle.BattleState.SETUP
	army_two_deployment_zone.visible = Battle.battle_state == Battle.BattleState.SETUP
	
	if Battle.battle_state == Battle.BattleState.SETUP:
		start_game_button.show()
		army_one_deployment_zone_shape.disabled = false
		army_two_deployment_zone_shape.disabled = false
		ground_area_shape.disabled = true
	else:
		start_game_button.hide()
		army_one_deployment_zone_shape.disabled = true
		army_two_deployment_zone_shape.disabled = true
		ground_area_shape.disabled = false

#events
func _input(event):
	if event is InputEventMouseButton and event.button_index == 2 :
		if is_placing and selected_unit != null and !event.pressed:
			var stretch_pos = _get_world_point(event.position)
			var place_pos = (pivot_pos + stretch_pos)/2
			if Battle.battle_state == Battle.BattleState.SETUP:
				selected_unit.global_position = Vector3(place_pos.x, 1, place_pos.z)
			else:
				selected_unit.move_to(Vector3(place_pos.x, 1, place_pos.z))
			if(pivot_pos.distance_to(stretch_pos) > 1):
				selected_unit.direction = _get_normal(stretch_pos, pivot_pos)
				selected_unit.length = pivot_pos.distance_to(stretch_pos)
			is_placing = false
		
		#re-enable mouse actions on units after click through resolved
		for unit in battlefield_army_one.get_children() as Array[BattlefieldUnit]:
			unit.detect_inputs = true

func _on_army_one_deployment_zone_input_event(_camera, event, _event_position, _normal, _shape_idx):
	if event is InputEventMouseButton and event.button_index == 2:
		if event.pressed and selected_unit != null:
			is_placing = true
			pivot_pos = _get_world_point(event.position)
	
		#re-enable mouse actions on units after click through resolved
		for unit in battlefield_army_one.get_children() as Array[BattlefieldUnit]:
			unit.detect_inputs = true

func _on_ground_area_input_event(_camera, event, _event_position, _normal, _shape_idx):
	if  event is InputEventMouseButton and event.button_index == 2:
		if event.pressed and selected_unit != null:
			is_placing = true
			pivot_pos = _get_world_point(event.position)
		
		#re-enable mouse actions on units after click through resolved
		for unit in battlefield_army_one.get_children() as Array[BattlefieldUnit]:
			unit.detect_inputs = true

func _on_start_game_button_pressed():
	Battle.battle_state = Battle.BattleState.BATTLE
	army_one.start_battle()
	army_two.start_battle()
	for unit in battlefield_army_two.get_children() as Array[BattlefieldUnit]:
		_attack_random_enemy(unit)

func _on_rematch_button_pressed():
	_rematch()
