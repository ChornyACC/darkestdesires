extends Node3D

const Player = preload("res://scripts/player.gd")
const Zombie = preload("res://scripts/zombie.gd")
const SHELTER_POSITION := Vector3(0, 0, 6)
const SUPPLIES_POSITION := Vector3(3, 0, -7)
const INTERACT_RANGE := 2.2

var player: CharacterBody3D
var zombie: CharacterBody3D
var supplies: Node3D
var has_supplies := false
var defeated_zombie := false
var finished := false
var message_timer := 0.0
var message_label: Label
var hud: Label
var survivors: Array[Dictionary] = [
	{"name": "Mara", "position": Vector3(-3, 0, 5), "dialogue": "Mara: The shelter needs supplies. Please be careful out there."},
	{"name": "Leah", "position": Vector3(3, 0, 5), "dialogue": "Leah: I can patch people up, but we're running low on medicine."},
]


func _ready() -> void:
	_build_world()
	_build_ui()
	player = Player.new()
	player.game = self
	player.position = SHELTER_POSITION + Vector3(0, 0.9, 0)
	add_child(player)
	zombie = Zombie.new()
	zombie.player = player
	zombie.game = self
	zombie.position = Vector3(0, 0.9, -10)
	add_child(zombie)
	update_hud()
	show_message("Find the supplies in the ruins, then return to the shelter.", 7.0)


func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()


func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color(0.16, 0.19, 0.20)
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color(0.55, 0.58, 0.56)
	settings.ambient_light_energy = 0.8
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.8
	add_child(sun)
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), Color(0.24, 0.27, 0.22), true)
	_box(Vector3(-5, 1.5, 6), Vector3(0.4, 3, 7), Color(0.35, 0.31, 0.27), true)
	_box(Vector3(5, 1.5, 6), Vector3(0.4, 3, 7), Color(0.35, 0.31, 0.27), true)
	_box(Vector3(0, 1.5, 9.5), Vector3(10, 3, 0.4), Color(0.35, 0.31, 0.27), true)
	_box(Vector3(-5, 1.5, -9), Vector3(0.5, 3, 7), Color(0.38, 0.38, 0.35), true)
	_box(Vector3(5, 1.5, -11), Vector3(0.5, 3, 5), Color(0.38, 0.38, 0.35), true)
	_box(Vector3(0, 1.5, -14), Vector3(10, 3, 0.5), Color(0.38, 0.38, 0.35), true)
	for survivor in survivors:
		_box(survivor.position + Vector3(0, 0.9, 0), Vector3(0.65, 1.8, 0.65), Color(0.35, 0.43, 0.52), false)
	supplies = _box(SUPPLIES_POSITION + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8), Color(0.8, 0.57, 0.18), false)


func _box(pos: Vector3, size: Vector3, color: Color, solid: bool) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.position = pos
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	visual.material_override = material
	node.add_child(visual)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		node.add_child(collision)
	add_child(node)
	return node


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 20)
	layer.add_child(hud)
	message_label = Label.new()
	message_label.position = Vector2(20, 100)
	layer.add_child(message_label)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-4, -12)
	layer.add_child(crosshair)


func _distance_to(pos: Vector3) -> float:
	var offset := player.global_position - pos
	offset.y = 0
	return offset.length()


func interact() -> void:
	if not player.alive:
		return
	if not has_supplies and _distance_to(SUPPLIES_POSITION) <= INTERACT_RANGE:
		has_supplies = true
		supplies.queue_free()
		show_message("Supplies collected! Return to the shelter.")
		update_hud()
		return
	for survivor in survivors:
		if _distance_to(survivor.position) <= INTERACT_RANGE:
			show_message(survivor.dialogue, 6.0)
			return
	if has_supplies and _distance_to(SHELTER_POSITION) <= INTERACT_RANGE:
		finished = true
		show_message("Supplies delivered! Prototype complete. Press R to play again.", 100000.0)
		update_hud()
		return
	show_message("Nothing nearby to interact with.")


func zombie_defeated() -> void:
	defeated_zombie = true
	update_hud()


func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_timer = duration


func update_hud() -> void:
	var objective := "Return supplies to the shelter" if has_supplies else "Find supplies in the ruins"
	if finished:
		objective = "Supplies delivered"
	hud.text = "Health: %d   |   %s\nWASD: move  Mouse: look  Left click: attack  E: interact  Esc: release mouse  R: restart" % [player.health, objective]
