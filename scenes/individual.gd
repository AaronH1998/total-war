extends CharacterBody3D
class_name Individual

@export var is_selected: bool = false
@export var outline_color: Color
@export var mesh: MeshInstance3D
@export var outline: MeshInstance3D
@export var mesh_override: Mesh
@export var desired_pos: Vector3

func _ready():
	if mesh_override != null:
		mesh.mesh = mesh_override
		outline.mesh = mesh.mesh
		outline.set_instance_shader_parameter("outline_color", outline_color)

func _process(_delta):
	outline.visible = is_selected

#func _physics_process(delta):
	#if not is_on_floor():
		#velocity.y += get_gravity().y * delta
	#move_and_slide()
