class_name Followers
extends Node3D
## Companions that trail the commander along the path the commander walked.

const SPACING := 1.3
const MAX_TRAIL := 300

var members: Array[Node3D] = []
var trail: Array[Vector3] = []   # newest first

func setup(start: Vector3, figures: Array[Node3D]) -> void:
	members = figures
	var p := Vector3(start.x, 0.0, start.z)
	trail = [p, p]
	for f in figures:
		f.position = p
		add_child(f)

func follow(player_pos: Vector3, delta: float) -> void:
	var p := Vector3(player_pos.x, 0.0, player_pos.z)
	if p.distance_to(trail[0]) > 0.2:
		trail.push_front(p)
		if trail.size() > MAX_TRAIL:
			trail.resize(MAX_TRAIL)
	for i in members.size():
		var target := point_at((i + 1) * SPACING)
		var m := members[i]
		var old := m.position
		m.position = old.lerp(target, clampf(delta * 8.0, 0.0, 1.0))
		var mv := m.position - old
		if mv.length() > 0.001:
			m.rotation.y = lerp_angle(m.rotation.y, atan2(-mv.x, -mv.z), clampf(delta * 10.0, 0.0, 1.0))

## Point on the walked path at the given distance behind the leader.
func point_at(dist: float) -> Vector3:
	var acc := 0.0
	for j in trail.size() - 1:
		var seg := trail[j].distance_to(trail[j + 1])
		if seg < 0.0001:
			continue
		if acc + seg >= dist:
			return trail[j].lerp(trail[j + 1], (dist - acc) / seg)
		acc += seg
	return trail.back()
