class_name PartyFigure
extends RefCounted
## Placeholder humanoid built from primitives. Faces -Z. Origin is at the feet.
## Swap for imported Blender models later.

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m

static func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	return mi

static func make(color: Color, hair: Color) -> Node3D:
	var root := Node3D.new()
	var dress := _mat(color)
	var skin := _mat(Color(0.90, 0.74, 0.65))
	var hair_mat := _mat(hair)

	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.18
	skirt.bottom_radius = 0.36
	skirt.height = 0.7
	root.add_child(_part(skirt, dress, Vector3(0, 0.55, 0)))

	var torso := CapsuleMesh.new()
	torso.radius = 0.2
	torso.height = 0.6
	root.add_child(_part(torso, dress, Vector3(0, 1.1, 0)))

	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	root.add_child(_part(head, skin, Vector3(0, 1.6, 0)))

	var hair_back := SphereMesh.new()
	hair_back.radius = 0.2
	hair_back.height = 0.42
	root.add_child(_part(hair_back, hair_mat, Vector3(0, 1.58, 0.05)))

	var ponytail := CapsuleMesh.new()
	ponytail.radius = 0.07
	ponytail.height = 0.5
	root.add_child(_part(ponytail, hair_mat, Vector3(0, 1.4, 0.22)))

	var eye_mat := _mat(Color(0.1, 0.1, 0.15))
	for side in [-1, 1]:
		var eye := SphereMesh.new()
		eye.radius = 0.025
		eye.height = 0.05
		root.add_child(_part(eye, eye_mat, Vector3(0.06 * side, 1.62, -0.15)))
	return root
