extends VBoxContainer
class_name OverHeadInfoUI

signal click(event: InputEvent)
signal toggle_hover(is_hovering: bool)

@export var resource: Unit
@export var camera: Camera3D
@export var health_bar: ProgressBar
@export var head_container: Control
@export var head: TextureButton
@export var is_player_unit: bool
@export var circle: Texture
@export var is_selected: bool = false
@export var head_outline: Control

var red_health_bar = preload("res://resources/red_health_bar.tres")
var green_health_bar = preload("res://resources/green_health_bar.tres")

func _ready():
	var image: Image = circle.get_image()
	image.decompress()
	var bitmap = BitMap.new()
	bitmap.create_from_image_alpha(image)
	head.texture_click_mask = bitmap
	
	if is_player_unit:
		health_bar.add_theme_stylebox_override("fill", green_health_bar)
	else:
		health_bar.add_theme_stylebox_override("fill", red_health_bar)

func _process(_delta):
	head_container.visible = resource.is_lord
	health_bar.value = resource.current_health
	health_bar.max_value = resource.max_health
	
	head_outline.visible = is_selected

func _on_head_button_mouse_entered():
	toggle_hover.emit(true)


func _on_head_button_mouse_exited():
	toggle_hover.emit(false)


func _on_head_button_gui_input(event):
	if event is InputEventMouseButton and (event.button_index == 1 or event.button_index == 2) and event.pressed == true:
		click.emit(event)

func _on_bars_gui_input(event):
	if event is InputEventMouseButton and (event.button_index == 1 or event.button_index == 2) and event.pressed == true:
		click.emit(event)
