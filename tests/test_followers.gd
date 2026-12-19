extends SceneTree
## Run: godot --headless --path . --script res://tests/test_followers.gd

func _init() -> void:
	var f := Followers.new()
	var figs: Array[Node3D] = [Node3D.new(), Node3D.new(), Node3D.new()]
	f.setup(Vector3(0, 1, 0), figs)
	# walk the leader 10 units along -Z, then 5 along +X
	var pos := Vector3(0, 1, 0)
	for i in 100:
		pos.z -= 0.1
		f.follow(pos, 0.5)
	for i in 50:
		pos.x += 0.1
		f.follow(pos, 0.5)
	var ok := true
	for i in 3:
		var d := Vector2(figs[i].position.x - pos.x, figs[i].position.z - pos.z).length()
		print("follower %d distance %.2f" % [i, d])
		if absf(d - 1.3 * (i + 1)) > 0.3:
			ok = false
	print("followers ok=", ok)
	quit(0 if ok else 1)
