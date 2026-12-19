extends SceneTree
## Run: godot --headless --path . --script res://tests/test_dungeon.gd

func _init() -> void:
	var defs := Combat.load_json("res://data/enemies.json")
	var failures := 0
	for s in 5:
		var d := Dungeon.new()
		d.generate(s, defs)
		var seen := {Vector2i.ZERO: true}
		var frontier: Array[Vector2i] = [Vector2i.ZERO]
		while not frontier.is_empty():
			var c: Vector2i = frontier.pop_back()
			for n in d.links[c]:
				if not seen.has(n):
					seen[n] = true
					frontier.append(n)
		var ok: bool = seen.size() == d.cols * d.rows and d.enemy_nodes.size() == 6
		print("seed %d: connected=%s enemies=%d" % [s, ok, d.enemy_nodes.size()])
		if not ok:
			failures += 1
		d.free()
	quit(1 if failures > 0 else 0)
