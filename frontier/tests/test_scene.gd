extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.3).timeout
	var ok: bool = is_instance_valid(game.player.camera) and is_instance_valid(game.zombie) and game.survivors.size() == 2 and not game.has_supplies
	print("Scene boot test: ", "PASS" if ok else "FAILED")
	quit(0 if ok else 1)
