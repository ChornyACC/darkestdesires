class_name Combat
extends RefCounted
## Turn-based combat engine. Pure logic, no nodes, so it can be tested headless.

signal log_line(text: String)

var rng := RandomNumberGenerator.new()
var skills: Dictionary
var party: Array[Unit] = []
var enemies: Array[Unit] = []

func _init(skills_: Dictionary, seed_: int = 0) -> void:
	skills = skills_
	rng.seed = seed_

static func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())

func turn_order() -> Array[Unit]:
	var all: Array[Unit] = []
	for u in party + enemies:
		if u.is_alive():
			all.append(u)
	var init := {}
	for u in all:
		init[u] = u.speed + rng.randi_range(0, 3)
	all.sort_custom(func(a: Unit, b: Unit): return init[a] > init[b])
	return all

## Afflicted units sometimes lose their turn.
func affliction_skips(u: Unit) -> bool:
	var chance := 0.0
	match u.affliction:
		"hopeless": chance = 0.3
		"fearful": chance = 0.2
	return rng.randf() < chance

func outcome() -> String:
	if party.all(func(u): return not u.is_alive()):
		return "defeat"
	if enemies.all(func(u): return not u.is_alive()):
		return "victory"
	return ""

func use_skill(user: Unit, skill_id: String, target: Unit) -> void:
	var s: Dictionary = skills[skill_id]
	match s["target"]:
		"enemy":
			_attack(user, s, target)
		"all_enemies":
			for t in (enemies if user.is_player else party):
				if t.is_alive():
					_attack(user, s, t)
		_:
			_support(user, s, target)

func _attack(user: Unit, s: Dictionary, target: Unit) -> void:
	if rng.randf() < target.dodge:
		log_line.emit("%s dodges %s." % [target.name, s["name"]])
		return
	var d: Array = s.get("dmg", [1, 1])
	var dmg := rng.randi_range(d[0], d[1])
	var crit: bool = rng.randf() < float(s.get("crit", 0.05))
	if crit:
		dmg = int(dmg * 1.5)
	target.take_damage(dmg)
	log_line.emit("%s hits %s for %d%s." % [user.name, target.name, dmg, " (CRIT)" if crit else ""])
	if crit and target.is_player:
		_stress(target, 10)
	var st: int = int(s.get("stress_target", 0))
	if st > 0 and target.is_player and target.is_alive():
		_stress(target, st)
	if not target.is_alive() and not target.is_player:
		for ally in party:
			if ally.is_alive():
				ally.reduce_stress(2)

func _support(user: Unit, s: Dictionary, target: Unit) -> void:
	var t := user if s["target"] == "self" else target
	if s.has("heal"):
		var h: Array = s["heal"]
		t.heal(rng.randi_range(h[0], h[1]))
	if s.has("stress_heal"):
		var h: Array = s["stress_heal"]
		t.reduce_stress(rng.randi_range(h[0], h[1]))
	log_line.emit("%s uses %s on %s." % [user.name, s["name"], t.name])

func _stress(u: Unit, amount: int) -> void:
	var result := u.add_stress(amount, rng)
	if result == "affliction":
		log_line.emit("%s becomes %s!" % [u.name, u.affliction])
	elif result == "collapse":
		log_line.emit("%s collapses under the pressure!" % u.name)
