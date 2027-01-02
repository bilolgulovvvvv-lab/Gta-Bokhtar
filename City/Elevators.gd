extends Node3D
# Лифтҳои шишагӣ (GLB-и Geniye glass-phone-booth, айнан копӣ)
# дар биноҳои квартира/баланд: USE дарро мекушояд, этаж интихоб
# мешавад, кабина тез аз этаж ба этаж меравад, дар ҳар этаж
# майдонча + дари квартира ҳаст.

const CabinScript: GDScript = preload("res://City/ElevatorCabin.gd")
const DoorScript: GDScript = preload("res://City/ApartmentDoor.gd")
const CABIN_GLB := "res://City/Objects/glass_elevator.glb"
const FLOOR_H := [0.0, 3.2, 6.4, 9.6, 12.8]
const SPEED := 7.0 # м/с — тез
# ҷой, гардиш (рӯ ба кӯча), ном, дарунӣ барои этажҳо
const SHAFTS := [
	[Vector3(18.0, 0.0, -24.5), PI * 0.5, "ЛИФТ • LOFT"],
	[Vector3(39.4, 0.0, 48.5), -PI * 0.5, "ЛИФТ • VILLA"],
	[Vector3(75.0, 0.0, 16.0), PI * 0.5, "ЛИФТ • МАНОРА"],
	[Vector3(-23.0, 0.0, -16.0), -PI * 0.5, "ЛИФТ • СЕНТР"],
]
const INTERIORS := [
	Vector3(-64.0, -59.8, 223.0), Vector3(56.0, -59.8, 223.0)]

var cabins: Array = [] # {node, door, floor, busy, base, rot}
var _panel: PanelContainer
var _title: Label
var _active: int = -1
var _player: Node3D

var _hint_cd: float = 0.0

# Навиштаҷот доимӣ нест: танҳо назди лифт (4 м) нишон медиҳад
func _process(delta: float) -> void:
	_hint_cd -= delta
	if _hint_cd > 0.0 or _panel.visible:
		return
	var p: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	for c in cabins:
		var holder: Node3D = c["holder"]
		var door_pos: Vector3 = holder.to_global(Vector3(0.0, FLOOR_H[c["floor"]], 1.0))
		if p.global_position.distance_to(door_pos) < 4.0:
			_hint(" ЛИФТ — USE пахш кун")
			_hint_cd = 4.0
			return

func _ready() -> void:
	for i in range(SHAFTS.size()):
		_build_shaft(i, SHAFTS[i][0], SHAFTS[i][1], SHAFTS[i][2])
	_build_ui()
	print("ELEVATORS count=", cabins.size(), " floors=", FLOOR_H.size())

func _build_shaft(idx: int, base: Vector3, rot_y: float, title: String) -> void:
	var holder := Node3D.new()
	holder.position = base
	holder.rotation.y = rot_y
	add_child(holder)
	# Сутунҳои шахта + боло
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.35, 0.38, 0.42)
	steel.metallic = 0.85
	steel.roughness = 0.3
	for sx in [-0.85, 0.85]:
		for sz in [-0.75, 0.95]:
			var post := MeshInstance3D.new()
			var m := BoxMesh.new()
			m.size = Vector3(0.12, 15.6, 0.12)
			post.mesh = m
			post.material_override = steel
			post.position = Vector3(sx, 7.8, sz)
			post.visibility_range_end = 250.0
			holder.add_child(post)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.9, 0.25, 1.9)
	top.mesh = tm
	top.material_override = steel
	top.position = Vector3(0.0, 15.7, 0.1)
	holder.add_child(top)
	# Майдончаи ҳар этаж + дари квартира (этаж 2-5)
	for f in range(FLOOR_H.size()):
		var y: float = FLOOR_H[f]
		_slab(holder, Vector3(0.0, y - 0.08, 1.55), Vector3(2.2, 0.16, 1.6))
		if f > 0:
			_apt_door(holder, Vector3(-1.35, y, 1.55), PI * 0.5,
				INTERIORS[(idx + f) % 2], "ХОНА • ОШЁНАИ %d" % (f + 1))
	# Кабина: GLB айнан, миқёс 1.35 (1.28×3.1 м), поён ба фарш
	var cabin := Node3D.new()
	cabin.name = "ElevatorCabin%d" % idx
	holder.add_child(cabin)
	if ResourceLoader.exists(CABIN_GLB):
		var inst: Node3D = (load(CABIN_GLB) as PackedScene).instantiate()
		inst.scale = Vector3.ONE * 1.35
		cabin.add_child(inst)
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visibility_range_end = 250.0
	# Дари шишагии слайдинг: пӯшида, USE мекушояд
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.05, 2.5, 0.05)
	door.mesh = dm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.82, 0.9, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.4
	glass.roughness = 0.1
	door.material_override = glass
	door.position = Vector3(0.0, 1.45, 0.92)
	cabin.add_child(door)
	# Тугмаи USE (коллизия)
	var body: StaticBody3D = CabinScript.new()
	body.name = "ElevatorButton%d" % idx
	body.set("elevator_index", idx)
	body.set("system", self)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 3.0, 0.5)
	col.shape = shape
	col.position = Vector3(0.0, 1.5, 1.05)
	body.add_child(col)
	cabin.add_child(body)
	var lab := Label3D.new()
	lab.text = title
	lab.font_size = 48
	lab.pixel_size = 0.0035
	lab.modulate = Color(0.55, 0.9, 1.0)
	lab.outline_size = 10
	lab.position = Vector3(0.0, 3.6, 1.0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 7.0 # танҳо назди лифт
	holder.add_child(lab)
	cabins.append({"node": cabin, "door": door, "floor": 0, "busy": false,
		"base": base, "rot": rot_y, "holder": holder})

func _slab(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.63, 0.65)
	mat.roughness = 0.85
	mi.material_override = mat
	body.add_child(mi)
	parent.add_child(body)

func _apt_door(parent: Node3D, pos: Vector3, rot_y: float, target: Vector3, title: String) -> void:
	var body: StaticBody3D = DoorScript.new()
	body.name = "ElevatorAptDoor"
	body.position = pos
	body.rotation.y = rot_y
	body.set("target_position", target)
	body.set("hint_text", " " + title)
	body.set("apt_name", title)
	body.set("price", 0)
	body.set("owned", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 2.5, 0.35)
	col.shape = shape
	col.position = Vector3(0.0, 1.25, 0.0)
	body.add_child(col)
	var pivot := Node3D.new()
	pivot.position = Vector3(-0.55, 0.0, 0.0)
	body.add_child(pivot)
	var panel := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 2.3, 0.09)
	panel.mesh = mesh
	panel.position = Vector3(0.55, 1.15, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.2, 0.12)
	mat.roughness = 0.6
	panel.material_override = mat
	pivot.add_child(panel)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.76, 0.78)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.025
	hm.bottom_radius = 0.025
	hm.height = 0.32
	handle.mesh = hm
	handle.rotation.z = PI * 0.5
	handle.position = Vector3(0.93, 1.05, 0.10)
	handle.material_override = steel
	handle.visibility_range_end = 200.0
	pivot.add_child(handle)
	var kick := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.96, 0.2, 0.02)
	kick.mesh = km
	kick.position = Vector3(0.55, 0.13, 0.06)
	kick.material_override = steel
	kick.visibility_range_end = 200.0
	pivot.add_child(kick)
	body.set("panel_pivot", pivot)
	parent.add_child(body)
	var lab := Label3D.new()
	lab.text = title
	lab.font_size = 48
	lab.pixel_size = 0.004
	lab.modulate = Color(0.95, 0.85, 0.35)
	lab.outline_size = 8
	lab.position = pos + Vector3(0.0, 2.8, 0.0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 6.0 # танҳо назди дар
	parent.add_child(lab)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.offset_left = -205
	_panel.offset_right = -15
	_panel.offset_top = -185
	_panel.offset_bottom = 185
	_panel.custom_minimum_size = Vector2(170, 0)
	_panel.visible = false
	layer.add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)
	_title = Label.new()
	_title.text = "ЛИФТ"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	vb.add_child(_title)
	for f in range(FLOOR_H.size() - 1, -1, -1):
		var b := Button.new()
		b.text = "ЭТАЖ %d" % (f + 1)
		b.custom_minimum_size = Vector2(150, 52)
		b.add_theme_font_size_override("font_size", 24)
		var floor_idx := f
		b.pressed.connect(func() -> void: travel_to(_active, floor_idx))
		vb.add_child(b)
	var close := Button.new()
	close.text = "ПӮШИДАН ✕"
	close.custom_minimum_size = Vector2(150, 44)
	close.pressed.connect(_close_panel)
	vb.add_child(close)

func open_elevator(idx: int, player: Node3D) -> void:
	if idx < 0 or idx >= cabins.size() or cabins[idx]["busy"]:
		return
	_active = idx
	_player = player
	var c: Dictionary = cabins[idx]
	# Дар кушода мешавад, одам ба кабина медарояд
	var tw := create_tween()
	tw.tween_property(c["door"], "position:x", 0.95, 0.4)
	await tw.finished
	var holder: Node3D = c["holder"]
	player.global_position = holder.to_global(Vector3(0.0, FLOOR_H[c["floor"]] + 0.15, 0.15))
	if "velocity" in player:
		player.set("velocity", Vector3.ZERO)
	_title.text = "ЛИФТ • ЭТАЖ %d" % (int(c["floor"]) + 1)
	_panel.visible = true
	_hint(" Этажро интихоб кун")

func travel_to(idx: int, floor_idx: int) -> void:
	if idx < 0 or idx >= cabins.size() or _player == null:
		return
	var c: Dictionary = cabins[idx]
	if c["busy"]:
		return
	_panel.visible = false
	c["busy"] = true
	cabins[idx] = c
	# Дар пӯшида мешавад, баъд тез ҳаракат
	var tw := create_tween()
	tw.tween_property(c["door"], "position:x", 0.0, 0.4)
	await tw.finished
	var from_y: float = FLOOR_H[c["floor"]]
	var to_y: float = FLOOR_H[floor_idx]
	var dur: float = maxf(absf(to_y - from_y) / SPEED, 0.35)
	var cabin: Node3D = c["node"]
	var holder: Node3D = c["holder"]
	var start_player := _player.global_position
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(cabin, "position:y", to_y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(_player, "global_position:y", start_player.y + (to_y - from_y), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw2.finished
	c["floor"] = floor_idx
	cabins[idx] = c
	# Дар кушода, одам ба майдонча мебарояд
	var tw3 := create_tween()
	tw3.tween_property(c["door"], "position:x", 0.95, 0.4)
	await tw3.finished
	_player.global_position = holder.to_global(Vector3(0.0, to_y + 0.15, 1.7))
	if "velocity" in _player:
		_player.set("velocity", Vector3.ZERO)
	_hint(" Этаж %d" % (floor_idx + 1))
	await get_tree().create_timer(1.2).timeout
	var tw4 := create_tween()
	tw4.tween_property(c["door"], "position:x", 0.0, 0.4)
	await tw4.finished
	c["busy"] = false
	cabins[idx] = c

func _close_panel() -> void:
	_panel.visible = false
	if _active >= 0:
		var c: Dictionary = cabins[_active]
		var tw := create_tween()
		tw.tween_property(c["door"], "position:x", 0.0, 0.4)

func _hint(text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)
