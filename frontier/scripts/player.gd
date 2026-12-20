extends CharacterBody3D

const SPEED := 4.5
const ATTACK_RANGE := 2.4
const ATTACK_DAMAGE := 34
const ATTACK_COOLDOWN := 0.55

var health := 100
var attack_timer := 0.0
var alive := true
var camera: Camera3D
var game: Node3D


func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	camera = Camera3D.new()
	camera.position.y = 0.65
	add_child(camera)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and alive:
		rotate_y(-event.relative.x * 0.003)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.2, 1.2)


func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	if not alive:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(input.x, 0, input.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	velocity.y -= 20.0 * delta
	move_and_slide()
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("interact"):
		game.interact()


func attack() -> bool:
	if not alive or attack_timer > 0.0:
		return false
	attack_timer = ATTACK_COOLDOWN
	var closest: Node3D = null
	var closest_distance := ATTACK_RANGE
	var forward := -global_transform.basis.z
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance <= closest_distance and distance > 0.0 and forward.dot(offset.normalized()) > 0.65:
			closest = enemy
			closest_distance = distance
	if closest:
		closest.take_damage(ATTACK_DAMAGE)
		game.show_message("Hit!")
	else:
		game.show_message("Swing missed.")
	return true


func take_damage(amount: int) -> void:
	if not alive:
		return
	health = maxi(0, health - amount)
	if health == 0:
		alive = false
		velocity = Vector3.ZERO
		game.show_message("You were overwhelmed. Press R to try again.", 100000.0)
	game.update_hud()
