extends Node3D
## Game root: class select, then builds the dungeon, party, player and battle UI.

const PlayerScript := preload("res://scripts/player.gd")

const COMPANION_NAMES := {
	"warden": "Brenna",
	"ember_witch": "Ysolde",
	"shade_blade": "Vesper",
	"lantern_nun": "Marisol",
}

var classes: Dictionary
var skills: Dictionary
var enemy_defs: Dictionary
var party: Array[Unit] = []
var player: CharacterBody3D
var followers: Followers
var dungeon: Dungeon
var ui: BattleUI
var in_battle := false
var finished := false
var started := false
var fighting_node: Node3D

func _ready() -> void:
	classes = Combat.load_json("res://data/classes.json")
	skills = Combat.load_json("res://data/skills.json")
	enemy_defs = Combat.load_json("res://data/enemies.json")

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

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var select := ClassSelect.new()
	add_child(select)
	select.build(classes, skills)
	select.chosen.connect(_begin_run)

func _figure_for(class_id: String) -> Node3D:
	var c: Dictionary = classes[class_id]
	var col: Array = c["color"]
	var hair: Array = c["hair"]
	return PartyFigure.make(Color(col[0], col[1], col[2]), Color(hair[0], hair[1], hair[2]))

func _begin_run(class_id: String, hero_name: String) -> void:
	party.clear()
	party.append(Unit.from_class(class_id, classes, hero_name))
	var figures: Array[Node3D] = []
	for id in classes:
		if id != class_id:
			party.append(Unit.from_class(id, classes, COMPANION_NAMES[id]))
			figures.append(_figure_for(id))

	dungeon = Dungeon.new()
	add_child(dungeon)
	dungeon.generate(randi(), enemy_defs)

	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, 0)
	add_child(player)
	player.set_figure(_figure_for(class_id))

	followers = Followers.new()
	add_child(followers)
	followers.setup(player.position, figures)

	ui = BattleUI.new()
	add_child(ui)
	ui.battle_finished.connect(_on_battle_finished)
	ui.restart_requested.connect(func(): get_tree().reload_current_scene())
	ui.update_hud(party)
	started = true

func _physics_process(delta: float) -> void:
	if not started or finished:
		return
	followers.follow(player.position, delta)
	if in_battle:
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
