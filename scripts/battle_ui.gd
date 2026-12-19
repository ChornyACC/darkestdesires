class_name BattleUI
extends CanvasLayer
## Party HUD plus the turn-based battle screen. Built in code, driven by Combat.

signal battle_finished(result: String)
signal restart_requested

var combat: Combat
var queue: Array[Unit] = []
var current: Unit
var pending_skill := ""
var busy := false
var widgets := {}   # Unit -> {"button", "hp", "stress"}

var hud: Label
var root: Control
var enemy_box: HBoxContainer
var party_box: HBoxContainer
var skill_box: HBoxContainer
var banner: Label
var log_label: RichTextLabel
var msg: ColorRect
var msg_label: Label

func _ready() -> void:
	layer = 10
	hud = Label.new()
	hud.position = Vector2(12, 10)
	hud.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	add_child(hud)

	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	vb.add_theme_constant_override("separation", 10)
	root.add_child(vb)

	enemy_box = HBoxContainer.new()
	enemy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_box.add_theme_constant_override("separation", 16)
	vb.add_child(enemy_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	banner = Label.new()
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size", 22)
	vb.add_child(banner)

	log_label = RichTextLabel.new()
	log_label.custom_minimum_size = Vector2(0, 100)
	log_label.scroll_following = true
	vb.add_child(log_label)

	skill_box = HBoxContainer.new()
	skill_box.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_box.custom_minimum_size = Vector2(0, 44)
	vb.add_child(skill_box)

	party_box = HBoxContainer.new()
	party_box.alignment = BoxContainer.ALIGNMENT_CENTER
	party_box.add_theme_constant_override("separation", 16)
	vb.add_child(party_box)

	msg = ColorRect.new()
	msg.color = Color(0, 0, 0, 0.85)
	msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	msg.visible = false
	add_child(msg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	msg.add_child(center)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 20)
	center.add_child(mv)
	msg_label = Label.new()
	msg_label.add_theme_font_size_override("font_size", 32)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(msg_label)
	var rb := Button.new()
	rb.text = "Try again"
	rb.pressed.connect(func(): restart_requested.emit())
	mv.add_child(rb)

func update_hud(party: Array[Unit]) -> void:
	var lines: Array[String] = []
	for u in party:
		var state := "" if u.is_alive() else (" [COLLAPSED]" if u.collapsed else " [FALLEN]")
		var aff := "" if u.affliction == "" else " (%s)" % u.affliction
		lines.append("%s  HP %d/%d  Stress %d%s%s" % [u.name, u.hp, u.max_hp, u.stress, aff, state])
	hud.text = "\n".join(lines)

func show_message(text: String) -> void:
	msg_label.text = text
	msg.visible = true

func start_battle(party: Array[Unit], foes: Array[Unit], skills: Dictionary) -> void:
	combat = Combat.new(skills, randi())
	combat.party = party
	combat.enemies = foes
	combat.log_line.connect(_on_log)
	log_label.clear()
	widgets.clear()
	for c in enemy_box.get_children():
		c.queue_free()
	for c in party_box.get_children():
		c.queue_free()
	for u in foes:
		enemy_box.add_child(_make_widget(u))
	for u in party:
		party_box.add_child(_make_widget(u))
	queue.clear()
	current = null
	pending_skill = ""
	busy = false
	root.visible = true
	_on_log("Something stirs in the dark...")
	_next_turn()

func _make_widget(u: Unit) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(170, 0)
	var b := Button.new()
	b.pressed.connect(_on_unit_clicked.bind(u))
	v.add_child(b)
	var hp := ProgressBar.new()
	hp.show_percentage = false
	hp.custom_minimum_size = Vector2(0, 12)
	hp.max_value = u.max_hp
	hp.modulate = Color(0.9, 0.25, 0.25)
	v.add_child(hp)
	var st: ProgressBar = null
	if u.is_player:
		st = ProgressBar.new()
		st.show_percentage = false
		st.custom_minimum_size = Vector2(0, 12)
		st.max_value = Unit.STRESS_COLLAPSE
		st.modulate = Color(0.7, 0.4, 1.0)
		v.add_child(st)
	widgets[u] = {"button": b, "hp": hp, "stress": st}
	return v

func _refresh() -> void:
	for u in widgets:
		var w: Dictionary = widgets[u]
		var b: Button = w["button"]
		var txt := "%s\n%d/%d HP" % [u.name, u.hp, u.max_hp]
		if u.is_player:
			txt += "  Stress %d" % u.stress
			if u.affliction != "":
				txt += "\n[%s]" % u.affliction
		if u.collapsed:
			txt += "\nCOLLAPSED"
		elif u.hp <= 0:
			txt += "\nFALLEN"
		b.text = txt
		b.modulate = Color(1, 1, 1) if u.is_alive() else Color(0.5, 0.5, 0.5)
		if u == current:
			b.modulate = Color(1.0, 0.9, 0.4)
		(w["hp"] as ProgressBar).value = u.hp
		if w["stress"] != null:
			(w["stress"] as ProgressBar).value = u.stress
	update_hud(combat.party)

func _on_log(text: String) -> void:
	log_label.append_text(text + "\n")

func _clear_skills() -> void:
	for c in skill_box.get_children():
		c.queue_free()

func _next_turn() -> void:
	_clear_skills()
	var res := combat.outcome()
	if res != "":
		_refresh()
		_finish(res)
		return
	if queue.is_empty():
		queue = combat.turn_order()
	current = queue.pop_front()
	_refresh()
	if not current.is_alive():
		_next_turn()
		return
	if current.is_player:
		if combat.affliction_skips(current):
			_on_log("%s is overcome by %s and loses the turn." % [current.name, current.affliction])
			banner.text = ""
			await get_tree().create_timer(0.8).timeout
			_next_turn()
			return
		_show_skills(current)
	else:
		banner.text = "%s acts..." % current.name
		await get_tree().create_timer(0.8).timeout
		_enemy_act(current)

func _show_skills(u: Unit) -> void:
	banner.text = "%s's turn - choose a skill" % u.name
	for id in u.skills:
		var b := Button.new()
		b.text = combat.skills[id]["name"]
		b.pressed.connect(_on_skill.bind(id))
		skill_box.add_child(b)

func _on_skill(id: String) -> void:
	if busy:
		return
	var kind: String = combat.skills[id]["target"]
	if kind == "enemy":
		pending_skill = id
		banner.text = "Choose an enemy target"
	elif kind == "ally":
		pending_skill = id
		banner.text = "Choose an ally"
	else:
		_execute(id, current)

func _on_unit_clicked(u: Unit) -> void:
	if busy or pending_skill == "":
		return
	var kind: String = combat.skills[pending_skill]["target"]
	if not u.is_alive():
		return
	if kind == "enemy" and u.is_player:
		return
	if kind == "ally" and not u.is_player:
		return
	_execute(pending_skill, u)

func _execute(id: String, target: Unit) -> void:
	busy = true
	pending_skill = ""
	_clear_skills()
	combat.use_skill(current, id, target)
	_refresh()
	await get_tree().create_timer(0.8).timeout
	busy = false
	_next_turn()

func _enemy_act(e: Unit) -> void:
	var targets: Array[Unit] = []
	for p in combat.party:
		if p.is_alive():
			targets.append(p)
	if not targets.is_empty() and not e.skills.is_empty():
		var t: Unit = targets[randi() % targets.size()]
		combat.use_skill(e, e.skills[randi() % e.skills.size()], t)
		_refresh()
		await get_tree().create_timer(0.8).timeout
	_next_turn()

func _finish(res: String) -> void:
	banner.text = "Victory!" if res == "victory" else "Your party has been broken..."
	await get_tree().create_timer(1.0).timeout
	root.visible = false
	if res == "defeat":
		show_message("The dungeon claims another expedition.")
	battle_finished.emit(res)
