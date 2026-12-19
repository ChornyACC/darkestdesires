class_name Unit
extends RefCounted
## A combatant. Stress builds from fear and crits; at 100 an affliction
## appears, at 200 the unit collapses (a "breakdown").

const STRESS_AFFLICT := 100
const STRESS_COLLAPSE := 200

var name: String
var class_id: String = ""
var is_player: bool
var max_hp: int
var hp: int
var speed: int
var dodge: float
var skills: Array = []
var stress: int = 0
var affliction: String = ""
var collapsed := false

static func from_class(class_id: String, classes: Dictionary, display_name: String = "") -> Unit:
	var c: Dictionary = classes[class_id]
	var u := Unit.new()
	u.name = display_name if display_name != "" else c["name"]
	u.is_player = true
	u.class_id = class_id
	u.max_hp = c["max_hp"]
	u.hp = u.max_hp
	u.speed = c["speed"]
	u.dodge = c["dodge"]
	u.skills = c["skills"].duplicate()
	return u

static func enemy(n: String, hp_: int, spd: int, dodge_: float = 0.05, skills_: Array = []) -> Unit:
	var u := Unit.new()
	u.skills = skills_.duplicate()
	u.name = n
	u.is_player = false
	u.max_hp = hp_
	u.hp = hp_
	u.speed = spd
	u.dodge = dodge_
	return u

func is_alive() -> bool:
	return hp > 0 and not collapsed

func take_damage(amount: int) -> void:
	hp = max(0, hp - amount)

func heal(amount: int) -> void:
	if hp > 0:
		hp = min(max_hp, hp + amount)

## Returns "affliction", "collapse" or "" so callers can show events.
func add_stress(amount: int, rng: RandomNumberGenerator) -> String:
	if not is_player or amount <= 0:
		return ""
	var before := stress
	stress = min(STRESS_COLLAPSE, stress + amount)
	if stress >= STRESS_COLLAPSE and not collapsed:
		collapsed = true
		return "collapse"
	if before < STRESS_AFFLICT and stress >= STRESS_AFFLICT and affliction == "":
		affliction = ["fearful", "selfish", "masochistic", "hopeless"][rng.randi() % 4]
		return "affliction"
	return ""

func reduce_stress(amount: int) -> void:
	stress = max(0, stress - amount)
	if stress < STRESS_AFFLICT:
		affliction = ""
