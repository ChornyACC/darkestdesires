extends SceneTree

var failed := false


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var player = game.player
	var zombie = game.zombie
	zombie.set_physics_process(false)
	zombie.position = player.position + Vector3(0, 0, -1.5)
	check(player.attack(), "First attack should work")
	check(zombie.health == 66, "Attack should damage an enemy in front")
	check(not player.attack(), "Cooldown should prevent repeated attacks")
	check(zombie.health == 66, "Blocked attacks must not damage the enemy")
	player.attack_timer = 0
	zombie.position = player.position + Vector3(0, 0, 1.5)
	player.attack()
	check(zombie.health == 66, "Attack must not hit behind the player")
	player.take_damage(100)
	check(not player.alive and player.health == 0, "Lethal damage should stop the player")
	check(not player.attack(), "A defeated player cannot attack")
	print("Logic test: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
