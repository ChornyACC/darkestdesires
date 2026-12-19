extends Node3D
## Milestone 0: a lit dungeon corridor you can walk through in first person.
## Everything is built in code from primitives so no art is needed yet.

const PlayerScript := preload("res://scripts/player.gd")

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.15, 0.12, 0.2)
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.04, 0.07)
	e.fog_density = 0.06
	env.environment = e
	add_child(env)

	_build_corridor(Vector3.ZERO, 40.0, 4.0, 4.0)

	var player := CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, 0)
	add_child(player)

	for z in range(-5, -40, -8):
		var torch := OmniLight3D.new()
		torch.light_color = Color(1.0, 0.6, 0.3)
		torch.omni_range = 8.0
		torch.position = Vector3(1.6, 2.5, z)
		add_child(torch)

func _build_corridor(origin: Vector3, length: float, width: float, height: float) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.25, 0.23, 0.26)
	stone.roughness = 0.95
	_box(origin + Vector3(0, -0.5, -length / 2), Vector3(width, 1, length), stone)          # floor
	_box(origin + Vector3(0, height + 0.5, -length / 2), Vector3(width, 1, length), stone)  # ceiling
	_box(origin + Vector3(-width / 2 - 0.5, height / 2, -length / 2), Vector3(1, height, length), stone)
	_box(origin + Vector3(width / 2 + 0.5, height / 2, -length / 2), Vector3(1, height, length), stone)
	_box(origin + Vector3(0, height / 2, -length - 0.5), Vector3(width, height, 1), stone)
	_box(origin + Vector3(0, height / 2, 3.5), Vector3(width, height, 1), stone)

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(mesh)
	body.add_child(col)
	add_child(body)
