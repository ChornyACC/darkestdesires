extends SceneTree
## Run: godot --headless --path . --script res://tests/test_combat.gd

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)
	else:
		print("ok: ", msg)

func _init() -> void:
	var classes := Combat.load_json("res://data/classes.json")
	var skills := Combat.load_json("res://data/skills.json")

	var c := Combat.new(skills, 42)
	var nun := Unit.from_class("lantern_nun", classes)
	c.party.append(nun)
	var rat := Unit.enemy("Crypt Rat", 10, 5, 0.0)
	c.enemies.append(rat)

	check(c.turn_order().size() == 2, "turn order includes both units")

	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	check(nun.add_stress(100, rng) == "affliction" and nun.affliction != "", "100 stress gives affliction")
	nun.reduce_stress(30)
	check(nun.affliction == "", "affliction clears below 100")
	check(nun.add_stress(200, rng) == "collapse" and not nun.is_alive(), "200 stress collapses")
	nun.collapsed = false
	nun.stress = 0

	c.use_skill(nun, "mend", nun)
	nun.take_damage(10)
	var before := nun.hp
	c.use_skill(nun, "mend", nun)
	check(nun.hp > before, "mend heals")

	var guard := 0
	while rat.is_alive() and guard < 50:
		c.use_skill(nun, "holy_light", rat)
		guard += 1
	check(not rat.is_alive() and c.outcome() == "victory", "enemy dies, victory")

	quit(1 if failures > 0 else 0)
