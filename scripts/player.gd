extends CharacterBody3D
## First-person controller: WASD to move, mouse to look, Esc to free the mouse.

const SPEED := 4.0
const SENSITIVITY := 0.003

var _camera: Camera3D
var active := true

func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	add_child(col)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 0.7, 0)
	add_child(_camera)
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.8, 0.5)
	lantern.omni_range = 6.0
	_camera.add_child(lantern)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENSITIVITY)
		_camera.rotation.x = clamp(_camera.rotation.x - event.relative.y * SENSITIVITY, -1.4, 1.4)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(_delta: float) -> void:
	if not active:
		velocity = Vector3.ZERO
		return
	var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := transform.basis * Vector3(dir.x, 0, dir.y)
	velocity = move * SPEED
	move_and_slide()
