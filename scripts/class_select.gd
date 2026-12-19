class_name ClassSelect
extends CanvasLayer
## Start screen: name your commander and pick a class.

signal chosen(class_id: String, hero_name: String)

var name_edit: LineEdit

func build(classes: Dictionary, skills: Dictionary) -> void:
	layer = 20
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var title := Label.new()
	title.text = "DUNGEON DESIRES"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := Label.new()
	sub.text = "Name your commander and choose your class.\nThe other three join you as companions."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	name_edit = LineEdit.new()
	name_edit.text = "Commander"
	name_edit.max_length = 16
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(260, 0)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(name_edit)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)
	for id in classes:
		var c: Dictionary = classes[id]
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(220, 0)
		var b := Button.new()
		b.text = "%s\nHP %d   SPD %d" % [c["name"], c["max_hp"], c["speed"]]
		b.custom_minimum_size = Vector2(0, 64)
		b.pressed.connect(_pick.bind(id))
		card.add_child(b)
		var names: Array[String] = []
		for s in c["skills"]:
			names.append(skills[s]["name"])
		var d := Label.new()
		d.text = "%s\n\nSkills: %s" % [c["desc"], ", ".join(names)]
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(220, 0)
		card.add_child(d)
		row.add_child(card)

func _pick(id: String) -> void:
	var n := name_edit.text.strip_edges()
	chosen.emit(id, n if n != "" else "Commander")
	queue_free()
