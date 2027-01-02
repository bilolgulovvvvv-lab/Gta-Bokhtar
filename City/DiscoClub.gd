extends Node3D
# DISCO CLUB (фармони Geniye 2026-12-31, 18+): бино дар қатори хиёбон,
# лавҳаи неон, дар бо USE, дохил: майдони рақси ранга, тӯби диско,
# мусиқӣ, рақсандаҳо (персонажҳои GLB-и Geniye), бар, мизҳо, баромад.

const DoorScript: GDScript = preload("res://City/DiscoDoor.gd")
const RomanceScript: GDScript = preload("res://City/DiscoRomance.gd")

const CLUB_POS := Vector3(37.5, 0.0, -33.6) # қатори рост, фасад ба хиёбон (-X)
const INSIDE_POS := Vector3(37.5, -40.0, -33.6) # толори дохилӣ (зери замин)
const DOOR_OUT := Vector3(32.6, 1.0, -33.6) # пеши дар, дар тротуар
const DOOR_IN := Vector3(37.5, -39.0, -27.6) # даромади толор

var _tiles: Array[StandardMaterial3D] = []
var _lights: Array[OmniLight3D] = []
var _dancers: Array[Dictionary] = []
var _ball: MeshInstance3D
var _sign_mat: StandardMaterial3D
var _music: AudioStreamPlayer3D
var _time: float = 0.0
var _flash_step: int = -1
var _hint_cooldown: float = 0.0
var _romance: Node3D

const PALETTE: Array[Color] = [
	Color(1.0, 0.2, 0.6), Color(0.2, 0.6, 1.0), Color(0.6, 0.2, 1.0),
	Color(0.2, 1.0, 0.7), Color(1.0, 0.8, 0.2), Color(1.0, 0.35, 0.2),
]

func _ready() -> void:
	name = "DiscoClub"
	# Дарахти хиёбон пеши дарро нагирад
	for n in get_parent().find_children("AvenueTree*", "Node3D", true, false):
		var t := n as Node3D
		if Vector2(t.global_position.x - 32.6, t.global_position.z + 33.6).length() < 4.5:
			t.visible = false
	_build_exterior()
	_build_interior()
	print("DISCO_CLUB ready at ", CLUB_POS)

func _mat(color: Color, rough: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = size
		shape.shape = col
		body.add_child(shape)
		mi.add_child(body)
	return mi

func _cyl(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _label(parent: Node3D, text: String, pos: Vector3, rot_y: float, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.0, 0.1)
	l.position = pos
	l.rotation.y = rot_y
	parent.add_child(l)
	return l

func _door(pos: Vector3, size: Vector3, target: Vector3, hint: String,
		pivot: Node3D = null, angle: float = -1.7) -> void:
	var body: StaticBody3D = DoorScript.new()
	body.name = "ClubDoor"
	body.position = pos
	body.set("target_position", target)
	body.set("hint_text", hint)
	body.set("panel_pivot", pivot)
	body.set("open_angle", angle)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = size
	shape.shape = col
	body.add_child(shape)
	add_child(body)

# Лавҳаи дар дар петля (hinge): пӯшида мемонад, танҳо бо USE кушода мешавад
func _door_panel(parent: Node3D, hinge: Vector3, offset: Vector3,
		size: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "DoorPanelPivot"
	pivot.position = hinge
	parent.add_child(pivot)
	_box(pivot, offset, size, mat)
	# Дастак
	_box(pivot, offset * 1.72 + Vector3(0, 0, 0), Vector3(0.16, 0.08, 0.16),
		_mat(Color(0.85, 0.85, 0.9), 0.3))
	return pivot


func _glb_shell(parent: Node3D, path: String, centre: Vector3, target: Vector3, rot_y: float) -> bool:
	# Қуттии процедуралӣ нест: бинои GLB-и Geniye айнан, ба андозаи ҷой
	if not ResourceLoader.exists(path):
		return false
	var holder := Node3D.new()
	holder.name = "GlbShellNoBox"
	var inst: Node = (load(path) as PackedScene).instantiate()
	holder.add_child(inst)
	parent.add_child(holder)
	var aabb := AABB()
	var have := false
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi != null and mi.mesh != null:
			var rel: Transform3D = holder.global_transform.affine_inverse() * mi.global_transform
			var bx: AABB = rel * mi.get_aabb()
			aabb = bx if not have else aabb.merge(bx)
			have = true
	if not have:
		holder.queue_free()
		return false
	# БЕЗЕБ НОБУД: кашиш (stretch) нест — масштаби якхела, GLB айнан
	var fp := Vector2(aabb.size.z, aabb.size.x) if absf(sin(rot_y)) > 0.5 else Vector2(aabb.size.x, aabb.size.z)
	var s: float = minf(minf(target.x / maxf(fp.x, 0.01), target.z / maxf(fp.y, 0.01)), target.y / maxf(aabb.size.y, 0.01))
	holder.scale = Vector3.ONE * s
	holder.rotation.y = rot_y
	var c: Vector3 = aabb.get_center()
	var off := Vector3(c.x * s, aabb.position.y * s, c.z * s).rotated(Vector3.UP, rot_y)
	holder.position = Vector3(centre.x - off.x, centre.y - target.y * 0.5 - off.y, centre.z - off.z)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(fp.x * s, aabb.size.y * s, fp.y * s)
	shape.shape = col
	shape.position = Vector3(centre.x, centre.y - target.y * 0.5 + col.size.y * 0.5, centre.z)
	body.add_child(shape)
	parent.add_child(body)
	return true

func _build_exterior() -> void:
	var root := Node3D.new()
	root.position = CLUB_POS
	add_child(root)
	var wall := _mat(Color(0.16, 0.10, 0.28), 0.85)
	var trim := _mat(Color(0.85, 0.15, 0.55), 0.4, 1.6)
	# ҚУТТӢ НОБУД: бинои GLB-и Geniye, поён ба замин, фасад ба хиёбон
	if not _glb_shell(root, "res://City/Buildings/stalin_apartment.glb", Vector3(0, 8.0, 0), Vector3(8.0, 16.0, 12.6), -PI * 0.5):
		_box(root, Vector3(0, 8.0, 0), Vector3(8.0, 16.0, 12.6), wall, true)
	_box(root, Vector3(-3.22, 6.4, 0), Vector3(0.15, 0.35, 12.6), trim)
	_box(root, Vector3(-3.22, 0.25, 0), Vector3(0.15, 0.5, 12.6), _mat(Color(0.25, 0.22, 0.30)))
	# Сангфарш пеши фасад (дар роҳ не)
	_box(root, Vector3(-5.2, 0.05, 0), Vector3(2.6, 0.1, 13.0), _mat(Color(0.55, 0.53, 0.50), 0.95))
	# Тирезаи ҳамвори неонӣ нобуд: тирезаи худи GLB мемонад
	# Дар: шишаи торик дар петля, пӯшида + чорчӯбаи неон
	var ext_pivot := _door_panel(root, Vector3(-3.22, 1.35, -0.95),
		Vector3(0, 0, 0.95), Vector3(0.12, 2.7, 1.9), _mat(Color(0.08, 0.12, 0.22), 0.2, 0.35))
	_box(root, Vector3(-3.26, 2.85, 0), Vector3(0.12, 0.18, 2.2), trim)
	_box(root, Vector3(-3.26, 1.35, -1.05), Vector3(0.12, 2.9, 0.18), trim)
	_box(root, Vector3(-3.26, 1.35, 1.05), Vector3(0.12, 2.9, 0.18), trim)
	_box(root, Vector3(-4.7, 0.09, 0), Vector3(1.4, 0.18, 2.6), _mat(Color(0.45, 0.43, 0.42), 0.95), true)
	# Лавҳаи неон
	_sign_mat = _mat(Color(1.0, 0.25, 0.75), 0.4, 2.2)
	_box(root, Vector3(-3.28, 5.0, 0), Vector3(0.18, 1.5, 8.6), _mat(Color(0.05, 0.03, 0.10)))
	_label(root, "DISCO CLUB", Vector3(-3.45, 5.0, 0), -PI * 0.5, 150, Color(1.0, 0.35, 0.85))
	_label(root, "18+", Vector3(-3.45, 3.55, 2.6), -PI * 0.5, 90, Color(1.0, 0.85, 0.25))
	# Чароғҳои неон пеши дар
	for side in [-1.0, 1.0]:
		var omni := OmniLight3D.new()
		omni.position = Vector3(-5.0, 3.2, side * 3.0)
		omni.light_color = Color(1.0, 0.3, 0.8)
		omni.light_energy = 1.4
		omni.omni_range = 9.0
		root.add_child(omni)
	# Зебо: соябон, қолин сурх, навбати арғамчин, сутунҳои неон, прожектор
	var canopy := _box(root, Vector3(-4.35, 3.15, 0), Vector3(2.4, 0.16, 4.6), _mat(Color(0.10, 0.05, 0.18), 0.35, 0.4))
	canopy.rotation.z = deg_to_rad(7.0)
	_box(root, Vector3(-5.55, 3.02, 0), Vector3(0.14, 0.14, 4.6), trim)
	_box(root, Vector3(-5.6, 0.07, 0), Vector3(3.6, 0.06, 2.2), _mat(Color(0.55, 0.04, 0.10), 0.9))
	for side in [-1.0, 1.0]:
		for i in range(3):
			_cyl(root, Vector3(-4.4 - float(i) * 1.3, 0.45, side * 1.45), 0.05, 0.9, _mat(Color(0.85, 0.70, 0.30), 0.25))
		var rope := _box(root, Vector3(-5.7, 0.82, side * 1.45), Vector3(2.7, 0.07, 0.07), _mat(Color(0.70, 0.05, 0.25), 0.6, 0.5))
		rope.rotation.z = deg_to_rad(4.0)
		_box(root, Vector3(-3.30, 2.6, side * 5.9), Vector3(0.14, 5.2, 0.22), _mat(Color(0.25, 0.65, 1.0), 0.4, 2.0))
		var spot := SpotLight3D.new()
		spot.position = Vector3(-6.4, 0.25, side * 3.4)
		spot.rotation_degrees = Vector3(-55.0, 90.0, 0.0)
		spot.light_color = Color(1.0, 0.35, 0.85) if side < 0.0 else Color(0.35, 0.65, 1.0)
		spot.light_energy = 6.0
		spot.spot_range = 22.0
		spot.spot_angle = 24.0
		root.add_child(spot)
	# Лавҳа: чаҳорчӯбаи неони дугона, ҳарф равшан (чаппа не — рӯ ба хиёбон -X)
	_box(root, Vector3(-3.42, 5.82, 0), Vector3(0.10, 0.12, 8.8), _mat(Color(0.35, 0.80, 1.0), 0.4, 2.2))
	_box(root, Vector3(-3.42, 4.18, 0), Vector3(0.10, 0.12, 8.8), _mat(Color(0.35, 0.80, 1.0), 0.4, 2.2))
	_door(CLUB_POS + Vector3(-4.1, 1.35, 0), Vector3(0.6, 2.7, 2.0),
		DOOR_IN, "DISCO CLUB  USE — баромадан", ext_pivot, -1.7)

func _build_interior() -> void:
	var root := Node3D.new()
	root.position = INSIDE_POS
	add_child(root)
	var wall := _mat(Color(0.10, 0.07, 0.18), 0.9)
	# Фарш/шифт/деворҳо: толор 16 (x) × 12 (z), баландӣ 5
	_box(root, Vector3(0, -0.1, 0), Vector3(16.4, 0.2, 12.4), _mat(Color(0.12, 0.10, 0.16), 0.6), true)
	_box(root, Vector3(0, 5.1, 0), Vector3(16.4, 0.2, 12.4), wall, true)
	_box(root, Vector3(-8.1, 2.5, 0), Vector3(0.2, 5.0, 12.4), wall, true)
	_box(root, Vector3(8.1, 2.5, 0), Vector3(0.2, 5.0, 12.4), wall, true)
	_box(root, Vector3(0, 2.5, -6.1), Vector3(16.4, 5.0, 0.2), wall, true)
	_box(root, Vector3(0, 2.5, 6.1), Vector3(16.4, 5.0, 0.2), wall, true)
	# Майдони рақс: плиткаҳои рангаи дурахшон
	for ix in range(6):
		for iz in range(4):
			var c: Color = PALETTE[(ix + iz) % PALETTE.size()]
			var m := _mat(c, 0.35, 1.2)
			_tiles.append(m)
			_box(root, Vector3(-3.75 + float(ix) * 1.5, 0.03, -2.25 + float(iz) * 1.5),
				Vector3(1.42, 0.06, 1.42), m)
	# Тӯби диско
	_ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	_ball.mesh = sphere
	var ball_mat := _mat(Color(0.9, 0.9, 1.0), 0.15, 0.8)
	ball_mat.metallic = 0.9
	_ball.material_override = ball_mat
	_ball.position = Vector3(0, 4.2, 0)
	root.add_child(_ball)
	_cyl(root, Vector3(0, 4.85, 0), 0.03, 0.5, _mat(Color(0.3, 0.3, 0.35)))
	# Чароғҳои ранга
	for i in range(3):
		var omni := OmniLight3D.new()
		omni.position = Vector3(-4.0 + float(i) * 4.0, 4.4, 0)
		omni.light_color = PALETTE[i]
		omni.light_energy = 2.2
		omni.omni_range = 13.0
		root.add_child(omni)
		_lights.append(omni)
	# Бар: пештахта + шишаҳо + рафи неон
	_box(root, Vector3(6.6, 0.55, 0), Vector3(1.1, 1.1, 7.0), _mat(Color(0.20, 0.12, 0.30), 0.5), true)
	_box(root, Vector3(6.6, 1.16, 0), Vector3(1.3, 0.1, 7.2), _mat(Color(0.85, 0.75, 0.55), 0.35))
	_box(root, Vector3(7.85, 2.6, 0), Vector3(0.15, 0.12, 7.0), _mat(Color(0.2, 0.7, 1.0), 0.4, 1.8))
	for i in range(10):
		_cyl(root, Vector3(7.7, 1.55, -3.0 + float(i) * 0.66), 0.09, 0.55,
			_mat(PALETTE[i % PALETTE.size()], 0.2, 0.9))
	_label(root, "BAR", Vector3(7.9, 3.5, 0), -PI * 0.5, 110, Color(0.35, 0.85, 1.0))
	# DJ + колонкаҳо
	_box(root, Vector3(-6.8, 0.6, 0), Vector3(1.4, 1.2, 3.4), _mat(Color(0.08, 0.08, 0.12), 0.5), true)
	_box(root, Vector3(-6.8, 1.3, 0), Vector3(1.2, 0.15, 3.0), _mat(Color(0.6, 0.2, 1.0), 0.4, 1.4))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(-7.4, 1.5, side * 4.6), Vector3(0.9, 3.0, 0.9), _mat(Color(0.05, 0.05, 0.07), 0.7), true)
		_cyl(root, Vector3(-6.9, 1.9, side * 4.6), 0.32, 0.1, _mat(Color(0.25, 0.25, 0.3), 0.6)).rotation.z = PI * 0.5
	# Мизҳо
	for i in range(4):
		var tx: float = -4.5 + float(i % 2) * 9.0
		var tz: float = -4.8 + float(i / 2) * 9.6
		_cyl(root, Vector3(tx, 0.75, tz), 0.65, 0.08, _mat(Color(0.75, 0.72, 0.78), 0.4))
		_cyl(root, Vector3(tx, 0.37, tz), 0.08, 0.74, _mat(Color(0.3, 0.3, 0.35), 0.5))
	# Лавҳаи дохилӣ + дари баромад
	_label(root, "DISCO CLUB", Vector3(0, 4.0, -5.95), 0.0, 130, Color(1.0, 0.35, 0.85))
	var in_pivot := _door_panel(root, Vector3(-0.95, 1.35, 5.95),
		Vector3(0.95, 0, 0), Vector3(1.9, 2.7, 0.15), _mat(Color(0.08, 0.12, 0.22), 0.2, 0.35))
	_label(root, "EXIT / БАРОМАД", Vector3(0, 3.1, 5.9), PI, 70, Color(0.3, 1.0, 0.6))
	_door(INSIDE_POS + Vector3(0, 1.35, 5.9), Vector3(2.0, 2.7, 0.6),
		DOOR_OUT, "Ба кӯча баромадӣ", in_pivot, 1.7)
	# Зебои дохил: LED-девор паси DJ, панелҳои девор, курсӣ бар, кабинаҳо
	for ix in range(5):
		for iy in range(3):
			_box(root, Vector3(-7.92, 1.6 + float(iy) * 1.05, -2.4 + float(ix) * 1.2),
				Vector3(0.10, 0.92, 1.05), _mat(PALETTE[(ix + iy) % PALETTE.size()], 0.4, 1.5))
	for i in range(6):
		_box(root, Vector3(-6.0 + float(i) * 2.4, 4.92, -5.95), Vector3(0.18, 0.18, 0.18), _mat(PALETTE[i % PALETTE.size()], 0.4, 2.0))
		_box(root, Vector3(-6.0 + float(i) * 2.4, 4.92, 5.95), Vector3(0.18, 0.18, 0.18), _mat(PALETTE[(i + 3) % PALETTE.size()], 0.4, 2.0))
	for i in range(5):
		_cyl(root, Vector3(5.55, 0.72, -2.8 + float(i) * 1.4), 0.34, 0.10, _mat(Color(0.45, 0.10, 0.35), 0.5, 0.4))
		_cyl(root, Vector3(5.55, 0.35, -2.8 + float(i) * 1.4), 0.06, 0.7, _mat(Color(0.8, 0.8, 0.85), 0.3))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(2.5, 0.45, side * 5.35), Vector3(4.6, 0.9, 1.0), _mat(Color(0.30, 0.08, 0.28), 0.7, 0.3), true)
		_box(root, Vector3(2.5, 1.05, side * 5.75), Vector3(4.6, 1.3, 0.25), _mat(Color(0.22, 0.05, 0.22), 0.7), true)
	# Рақсандаҳо: персонажҳои GLB-и Geniye (5 намуд омехта)
	var spots: Array[Vector3] = [
		Vector3(-2.6, 0, -1.6), Vector3(-0.9, 0, 0.8), Vector3(0.8, 0, -1.2),
		Vector3(2.5, 0, 1.4), Vector3(-1.8, 0, 2.0), Vector3(1.9, 0, -2.4),
		Vector3(-3.4, 0, 0.4), Vector3(3.3, 0, -0.4),
	]
	for i in range(spots.size()):
		# Нисфи рақсандаҳо зан (мӯйи дароз + юбкаи ранга)
		var dancer: Node3D = HumanoidModel.create_humanoid(false,
			Color(0.8, 0.3, 0.6), Color(0.15, 0.15, 0.2),
			Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false, i % 2 == 0)
		dancer.position = spots[i]
		dancer.rotation.y = float(i) * 0.8
		root.add_child(dancer)
		var anim: AnimationPlayer = dancer.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim != null and anim.has_animation("walk"):
			anim.speed_scale = 1.7
			anim.play("walk")
		_dancers.append({"node": dancer, "base": spots[i], "phase": float(i) * 1.37})
	# DJ паси пульт
	var dj: Node3D = HumanoidModel.create_humanoid(false,
		Color(0.1, 0.1, 0.15), Color(0.1, 0.1, 0.12),
		Color(0.82, 0.62, 0.48), Color(0.05, 0.05, 0.05), false)
	dj.position = Vector3(-7.5, 0.0, 0)
	dj.rotation.y = PI * 0.5
	root.add_child(dj)
	_dancers.append({"node": dj, "base": dj.position, "phase": 0.5})
	# Романтика: Мадина назди бар мерақсад, USE — гап/рақс/нӯшокӣ/date
	var madina: Node3D = HumanoidModel.create_humanoid(false,
		Color(0.85, 0.35, 0.55), Color(0.15, 0.15, 0.2),
		Color(0.85, 0.65, 0.50), Color(0.08, 0.05, 0.04), false, true)
	madina.name = "Madina"
	madina.position = Vector3(4.7, 0.0, 3.3)
	madina.rotation.y = -PI * 0.5 # рӯ ба майдони рақс
	root.add_child(madina)
	var madina_anim: AnimationPlayer = madina.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if madina_anim != null and madina_anim.has_animation("walk"):
		madina_anim.speed_scale = 1.7
		madina_anim.play("walk")
	var romance_body: StaticBody3D = RomanceScript.new()
	romance_body.position = Vector3(4.7, 0.9, 3.3)
	romance_body.set("girl", madina)
	var romance_shape := CollisionShape3D.new()
	var romance_col := CylinderShape3D.new()
	romance_col.radius = 0.45
	romance_col.height = 1.8
	romance_shape.shape = romance_col
	romance_body.add_child(romance_shape)
	root.add_child(romance_body)
	_romance = romance_body
	# Мусиқӣ: танҳо вақте бозигар дохил аст
	_music = AudioStreamPlayer3D.new()
	_music.position = Vector3(0, 3.5, 0)
	_music.unit_size = 14.0
	_music.volume_db = -4.0
	var stream_path := "res://Audio/Radio/station3-hiphop.wav"
	if ResourceLoader.exists(stream_path):
		var stream: AudioStream = load(stream_path)
		if stream is AudioStreamWAV:
			var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
			stream = wav
		_music.stream = stream
	root.add_child(_music)

func _process(delta: float) -> void:
	_time += delta
	# Плитка ва чароғ ҳар 0.35с ранг иваз мекунанд
	var step: int = int(_time / 0.35)
	if step != _flash_step:
		_flash_step = step
		for i in range(_tiles.size()):
			var c: Color = PALETTE[(i + step) % PALETTE.size()]
			_tiles[i].albedo_color = c
			_tiles[i].emission = c
		for i in range(_lights.size()):
			_lights[i].light_color = PALETTE[(i * 2 + step) % PALETTE.size()]
	if _ball != null:
		_ball.rotation.y += delta * 1.6
	if _sign_mat != null:
		_sign_mat.emission_energy_multiplier = 1.8 + sin(_time * 4.0) * 0.7
	# Рақс: ҷаҳиши сабук + гардиш, пой ба фарш наздик
	for d in _dancers:
		var node: Node3D = d["node"]
		var base: Vector3 = d["base"]
		var phase: float = d["phase"]
		node.position = base + Vector3(0, absf(sin(_time * 5.2 + phase)) * 0.14, 0)
		node.rotation.y += delta * 0.9 * sin(_time * 1.3 + phase)
	# Мусиқӣ ва маслиҳати дар
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var inside: bool = player.global_position.distance_to(INSIDE_POS) < 14.0
	if _music != null and _music.stream != null:
		if inside and not _music.playing:
			_music.play()
		elif not inside and _music.playing:
			_music.stop()
	if _hint_cooldown <= 0.0:
		var near_out: bool = player.global_position.distance_to(DOOR_OUT) < 3.2
		var near_in: bool = player.global_position.distance_to(DOOR_IN) < 3.2
		var near_madina: bool = _romance != null and is_instance_valid(_romance) \
			and player.global_position.distance_to(_romance.global_position) < 3.0
		if near_out or near_in or near_madina:
			_hint_cooldown = 6.0
			var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
			if hud != null and hud.has_method("show_interaction_hint"):
				var hint: String = "USE — DISCO CLUB даро " if near_out else "USE — ба кӯча баро"
				if near_madina:
					hint = "USE — бо Мадина гап зан "
				hud.call("show_interaction_hint", hint)
