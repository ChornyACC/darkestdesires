extends SceneTree

var failed := false


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func walk_to(player: CharacterBody3D, target: Vector3, distance: float = 1.5) -> bool:
	Input.action_press("move_forward")
	for i in range(100):
		var offset := target - player.global_position
		offset.y = 0
		if offset.length() <= distance:
			Input.action_release("move_forward")
			return true
		player.rotation.y = atan2(-offset.x, -offset.z)
		await create_timer(0.1).timeout
		if not player.alive:
			break
	Input.action_release("move_forward")
	return false


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var player = game.player
	var zombie = game.zombie
	check(await walk_to(player, Vector3(0, 0, -6), 1.0), "Player should reach the ruins")
	check(zombie.position.z > -10.0, "Zombie should pursue a nearby player")
	check(await walk_to(player, zombie.global_position, 1.8), "Player should reach the zombie")
	for i in range(3):
		var offset: Vector3 = zombie.global_position - player.global_position
		player.rotation.y = atan2(-offset.x, -offset.z)
		Input.action_press("attack")
		await physics_frame
		Input.action_release("attack")
		await create_timer(0.6).timeout
	check(game.defeated_zombie, "Three weapon hits should defeat the zombie")
	check(await walk_to(player, game.SUPPLIES_POSITION), "Player should reach the supplies")
	Input.action_press("interact")
	await physics_frame
	Input.action_release("interact")
	await physics_frame
	check(game.has_supplies, "Interacting near the crate should collect supplies")
	check(await walk_to(player, game.SHELTER_POSITION), "Player should return to the shelter")
	Input.action_press("interact")
	await physics_frame
	Input.action_release("interact")
	await physics_frame
	check(game.finished, "Returning supplies should complete the prototype")
	print("Auto-play flow test: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
