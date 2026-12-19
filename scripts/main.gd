extends Node3D
## Game root: builds the dungeon, party, player and battle UI, and ties them together.

const PlayerScript := preload("res://scripts/player.gd")

const PARTY := [
	{"class": "warden", "name": "Brenna"},
	{"class": "ember_witch", "name": "Ysolde"},
	{"class": "shade_blade", "name": "Vesper"},
	{"class": "lantern_nun", "name": "Marisol"},
]

var classes: Dictionary
var skills: Dictionary
var enemy_defs: Dictionary
var party: Array[Unit] = []
var player: CharacterBody3D
var dungeon: Dungeon
var ui: BattleUI
var in_battle := false
var finished := false
var fighting_node: Node3D

func _ready() -> void:
	classes = Combat.load_json("res://data/classes.json")
	skills = Combat.load_json("res://data/skills.json")
	enemy_defs = Combat.load_json("res://data/enemies.json")
	for m in PARTY:
		party.append(Unit.from_class(m["class"], classes, m["name"]))

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.18, 0.14, 0.2)
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.04, 0.07)
	e.fog_density = 0.06
	env.environment = e
	add_child(env)

	dungeon = Dungeon.new()
	add_child(dungeon)
	dungeon.generate(randi(), enemy_defs)

	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, 0)
	add_child(player)

	ui = BattleUI.new()
	add_child(ui)
	ui.battle_finished.connect(_on_battle_finished)
	ui.restart_requested.connect(func(): get_tree().reload_current_scene())
	ui.update_hud(party)

func _physics_process(delta: float) -> void:
	if in_battle or finished:
		return
	dungeon.update(player.position, delta)
	var foe := dungeon.enemy_near(player.position)
	if foe != null:
		_start_battle(foe)
	elif dungeon.near_exit(player.position):
		_end_run("You escaped the Hollow, battered but alive.")

func _start_battle(node: Node3D) -> void:
	in_battle = true
	fighting_node = node
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var base_id: String = dungeon.enemy_ids[node]
	var foes: Array[Unit] = []
	for i in randi_range(1, 3):
		var id: String = base_id
		if i > 0 and randf() < 0.4:
			id = enemy_defs.keys()[randi() % enemy_defs.size()]
		var d: Dictionary = enemy_defs[id]
		foes.append(Unit.enemy(d["name"], int(d["hp"]), int(d["speed"]), float(d["dodge"]), d["skills"]))
	ui.start_battle(party, foes, skills)

func _on_battle_finished(result: String) -> void:
	if result == "victory":
		dungeon.remove_enemy(fighting_node)
		in_battle = false
		player.active = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		ui.update_hud(party)
	else:
		finished = true

func _end_run(text: String) -> void:
	finished = true
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_message(text)
