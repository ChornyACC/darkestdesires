extends CharacterBody3D

const SPEED := 1.8
const DETECTION_RANGE := 11.0
const ATTACK_RANGE := 1.35
const ATTACK_DAMAGE := 15
const ATTACK_INTERVAL := 1.2

var health := 100
var attack_timer := 0.0
var player: CharacterBody3D
var game: Node3D


func _ready() -> void:
	add_to_group("enemies")
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	var mesh := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.8
	mesh.mesh = body
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.31, 0.42, 0.25)
	mesh.material_override = material
	add_child(mesh)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not player.alive:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	var offset := player.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	var direction := offset.normalized() if distance > ATTACK_RANGE and distance < DETECTION_RANGE else Vector3.ZERO
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	velocity.y -= 20.0 * delta
	move_and_slide()
	if distance <= ATTACK_RANGE and attack_timer <= 0.0:
		attack_timer = ATTACK_INTERVAL
		player.take_damage(ATTACK_DAMAGE)


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health <= 0:
		remove_from_group("enemies")
		game.zombie_defeated()
		queue_free()
