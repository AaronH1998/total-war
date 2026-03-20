extends Button
class_name UnitPicker

signal clicked(unit: BattlefieldUnit)

@export var unit: BattlefieldUnit
@export var outline: Control
@export var resource: Unit
@export var health_bar: ProgressBar

func _on_pressed():
	clicked.emit(unit)

func _process(_delta):
	outline.visible = unit != null and (unit.is_selected or unit.is_hovering)
	health_bar.value = resource.current_health
	health_bar.max_value = resource.max_health

func _on_mouse_entered():
	if unit != null:
		unit.toggle_hover(true)


func _on_mouse_exited():
	if unit != null:
		unit.toggle_hover(false)
