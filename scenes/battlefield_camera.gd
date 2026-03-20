extends Camera3D

@export var speed: int = 100
var pivot: bool = false
var fast_camera: bool = false

func _input(event):
	if event is InputEventMouseMotion and pivot:
		rotate(Vector3.UP, -event.relative.x * 0.001)
		rotate((transform.basis * Vector3.LEFT).normalized(), event.relative.y * 0.001)
	
	if event.is_action_pressed("pivot"):
		pivot = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_released("pivot"):
		pivot = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event.is_action_pressed("fast camera"):
		fast_camera = true
	if event.is_action_released("fast camera"):
		fast_camera = false
	
	if event.is_action_pressed("down"):
		global_position.y -= 4
	if event.is_action_pressed("up"):
		global_position.y += 4

func _process(delta):
	var input_dir = Input.get_vector("left", "right", "forward","backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	direction.y = 0
	var modifier = direction * delta * speed
	if fast_camera:
		modifier *=2
	global_position += modifier
