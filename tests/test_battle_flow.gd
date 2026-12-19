extends SceneTree
## Smoke test: starts a battle in the real game scene and auto-plays it.

func _init() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	main._begin_run("lantern_nun", "Tester")
	await create_timer(0.3).timeout
	main._start_battle(main.dungeon.enemy_nodes[0])
	var ui: BattleUI = main.ui
	var guard := 0
	while main.in_battle and not main.finished and guard < 400:
		await create_timer(0.1).timeout
		guard += 1
		if ui.pending_skill == "" and not ui.busy and ui.skill_box.get_child_count() > 0:
			var btn: Button = ui.skill_box.get_child(0)
			btn.pressed.emit()
		if ui.pending_skill != "" and not ui.busy:
			var kind: String = ui.combat.skills[ui.pending_skill]["target"]
			for u in ui.widgets:
				if u.is_alive() and ((kind == "enemy" and not u.is_player) or (kind == "ally" and u.is_player)):
					ui._on_unit_clicked(u)
					break
	print("battle ended: in_battle=%s finished=%s steps=%d" % [main.in_battle, main.finished, guard])
	print(ui.hud.text)
	quit(0 if guard < 400 else 1)
