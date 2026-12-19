extends CharacterBody3D
## Commander controller: WASD to move, mouse to look, V toggles third person,
## Esc frees the mouse.

const SPEED := 4.0
const SENSITIVITY := 0.003
const THIRD_PERSON_DISTANCE := 3.2

var active := true
var third_person := false
var figure: Node3D

var _pivot: Node3D
var _arm: SpringArm3D
var _camera: Camera3D

func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	add_child(col)

	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 0.7, 0)
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = 0.0
	_arm.margin = 0.3
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	_camera = Camera3D.new()
	_arm.add_child(_camera)
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.8, 0.5)
	lantern.omni_range = 6.0
	_camera.add_child(lantern)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_figure(f: Node3D) -> void:
	figure = f
	f.position = Vector3(0, -1.0, 0)
	f.visible = third_person
	add_child(f)

func _toggle_view() -> void:
	third_person = not third_person
	_arm.spring_length = THIRD_PERSON_DISTANCE if third_person else 0.0
	if figure != null:
		figure.visible = third_person

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENSITIVITY)
		_pivot.rotation.x = clamp(_pivot.rotation.x - event.relative.y * SENSITIVITY, -1.2, 1.2)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_V:
		_toggle_view()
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
