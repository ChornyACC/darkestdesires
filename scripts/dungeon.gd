class_name Dungeon
extends Node3D
## Procedural maze of cells. Placeholder art built from primitives.

const CELL := 4.0
const WALL_H := 3.2
const WALL_T := 0.3
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var cols := 7
var rows := 7
var links := {}                 # Vector2i -> Array of connected Vector2i
var enemy_nodes: Array[Node3D] = []
var enemy_ids := {}             # Node3D -> enemy id
var exit_pos := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var _time := 0.0

func generate(seed_: int, enemy_defs: Dictionary) -> void:
	rng.seed = seed_
	for x in cols:
		for y in rows:
			links[Vector2i(x, y)] = []
	_carve()
	_build_walls()
	_build_torches()
	_spawn_enemies(enemy_defs)
	var exit_cell := Vector2i(cols - 1, rows - 1)
	exit_pos = cell_center(exit_cell)
	_build_exit()

func cell_center(c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL, 0.0, c.y * CELL)

func _in(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows

func _link(a: Vector2i, b: Vector2i) -> void:
	links[a].append(b)
	links[b].append(a)

func _carve() -> void:
	var visited := {Vector2i.ZERO: true}
	var stack: Array[Vector2i] = [Vector2i.ZERO]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var opts: Array[Vector2i] = []
		for d in DIRS:
			var n: Vector2i = c + d
			if _in(n) and not visited.has(n):
				opts.append(n)
		if opts.is_empty():
			stack.pop_back()
			continue
		var pick: Vector2i = opts[rng.randi() % opts.size()]
		_link(c, pick)
		visited[pick] = true
		stack.append(pick)
	# knock out a few walls so the maze has loops
	for i in 8:
		var c := Vector2i(rng.randi() % cols, rng.randi() % rows)
		var n: Vector2i = c + DIRS[rng.randi() % 4]
		if _in(n) and not links[c].has(n):
			_link(c, n)

func _stone() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.28, 0.25, 0.27)
	m.roughness = 0.95
	return m

func _static_box(pos: Vector3, mesh: BoxMesh, shape: BoxShape3D) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(mi)
	body.add_child(col)
	add_child(body)

func _box_mesh(size: Vector3, mat: Material) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	return m

func _box_shape(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s

func _build_walls() -> void:
	var mat := _stone()
	var ns_size := Vector3(CELL + WALL_T, WALL_H, WALL_T)
	var ew_size := Vector3(WALL_T, WALL_H, CELL + WALL_T)
	var ns_mesh := _box_mesh(ns_size, mat)
	var ns_shape := _box_shape(ns_size)
	var ew_mesh := _box_mesh(ew_size, mat)
	var ew_shape := _box_shape(ew_size)
	var half := CELL / 2.0
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			var p := cell_center(c)
			var y_mid := WALL_H / 2.0
			if x == 0 or not links[c].has(c + Vector2i(-1, 0)):
				_static_box(p + Vector3(-half, y_mid, 0), ew_mesh, ew_shape)
			if y == 0 or not links[c].has(c + Vector2i(0, -1)):
				_static_box(p + Vector3(0, y_mid, -half), ns_mesh, ns_shape)
			if x == cols - 1:
				_static_box(p + Vector3(half, y_mid, 0), ew_mesh, ew_shape)
			if y == rows - 1:
				_static_box(p + Vector3(0, y_mid, half), ns_mesh, ns_shape)
	var w := cols * CELL + 2.0
	var d := rows * CELL + 2.0
	var mid := Vector3((cols - 1) * CELL / 2.0, 0, (rows - 1) * CELL / 2.0)
	var slab := Vector3(w, 1.0, d)
	var slab_mesh := _box_mesh(slab, mat)
	var slab_shape := _box_shape(slab)
	_static_box(mid + Vector3(0, -0.5, 0), slab_mesh, slab_shape)
	_static_box(mid + Vector3(0, WALL_H + 0.5, 0), slab_mesh, slab_shape)

func _build_torches() -> void:
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.6, 0.2)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.5, 0.1)
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.12
	flame_mesh.height = 0.24
	flame_mesh.material = flame
	var cells: Array = links.keys()
	cells.shuffle()
	for i in min(8, cells.size()):
		var c: Vector2i = cells[i]
		var p := cell_center(c) + Vector3(0, 2.3, 0)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.3)
		light.omni_range = 7.0
		light.position = p
		add_child(light)
		var mi := MeshInstance3D.new()
		mi.mesh = flame_mesh
		mi.position = p
		add_child(mi)

func _spawn_enemies(defs: Dictionary) -> void:
	var cells: Array = links.keys()
	cells.shuffle()
	var ids: Array = defs.keys()
	var made := 0
	for c in cells:
		if made >= 6:
			break
		if c == Vector2i.ZERO or c == Vector2i(cols - 1, rows - 1):
			continue
		var id: String = ids[rng.randi() % ids.size()]
		var node := _make_enemy_figure(defs[id])
		node.position = cell_center(c)
		node.set_meta("phase", rng.randf() * TAU)
		add_child(node)
		enemy_nodes.append(node)
		enemy_ids[node] = id
		made += 1

func _make_enemy_figure(def: Dictionary) -> Node3D:
	var root := Node3D.new()
	var col: Array = def["color"]
	var s := float(def["scale"])
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(col[0], col[1], col[2])
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35 * s
	cap.height = 1.5 * s
	cap.material = body_mat
	body.mesh = cap
	body.position = Vector3(0, 0.85 * s, 0)
	root.add_child(body)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 0.1, 0.1)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1, 0.1, 0.1)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.06 * s
	eye_mesh.height = 0.12 * s
	eye_mesh.material = eye_mat
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		eye.mesh = eye_mesh
		eye.position = Vector3(0.12 * s * side, 1.25 * s, -0.32 * s)
		root.add_child(eye)
	return root

func _build_exit() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.3, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.3, 1.0)
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 0.7
	cyl.height = 3.0
	cyl.material = mat
	mi.mesh = cyl
	mi.position = exit_pos + Vector3(0, 1.5, 0)
	add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.4, 1.0)
	light.omni_range = 6.0
	light.position = exit_pos + Vector3(0, 1.5, 0)
	add_child(light)

func update(player_pos: Vector3, delta: float) -> void:
	_time += delta
	for e in enemy_nodes:
		e.position.y = sin(_time * 2.0 + float(e.get_meta("phase"))) * 0.08
		var flat := Vector3(player_pos.x, e.global_position.y, player_pos.z)
		if e.global_position.distance_to(flat) < 9.0 and e.global_position.distance_to(flat) > 0.1:
			e.look_at(flat, Vector3.UP)

func enemy_near(player_pos: Vector3, radius: float = 1.8) -> Node3D:
	for e in enemy_nodes:
		var d := Vector2(e.position.x - player_pos.x, e.position.z - player_pos.z).length()
		if d < radius:
			return e
	return null

func near_exit(player_pos: Vector3, radius: float = 1.4) -> bool:
	return Vector2(exit_pos.x - player_pos.x, exit_pos.z - player_pos.z).length() < radius

func remove_enemy(node: Node3D) -> void:
	enemy_nodes.erase(node)
	enemy_ids.erase(node)
	node.queue_free()
