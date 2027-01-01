extends Node3D
# Системаи паспорт (фармони Geniye 2027-01-01):
# ҳар шахс паспорт дорад, мошин ҳуҷҷат дорад; милитсия дар роҳ месанҷад;
# паспорт набошад — ҷарима ё 1-2 рӯз ҳабс; ба дигар давлат бе паспорт намешавад.
# Паспорт аз идораи ҳуҷҷат гирифта мешавад (USE), ҳуҷҷати мошин ҳам ҳамон ҷо.

const PASSPORT_PRICE := 200
const CAR_DOCS_PRICE := 150
const FINE_NO_PASSPORT := 300
const FINE_NO_CAR_DOCS := 200
const OFFICE_POS := Vector3(14.5, 0.0, 34.0) # канори хиёбон, фасад ба кӯча
const CHECKPOINT_POS := Vector3(17.0, 0.0, -60.0) # чорроҳа, тротуар
const JAIL_POS := Vector3(8.0, 0.0, 52.0)

var _check_cooldown := 0.0
var _detention_left := 0.0
var _detained_player: Node3D = null

class OfficeBooth:
	extends StaticBody3D
	func interact(player: Node3D) -> void:
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		if not bool(player.get_meta("has_passport", false)):
			if int(player.get("cash")) < PASSPORT_PRICE:
				_hint(hud, "Пул намерасад! Паспорт %d сомонӣ." % PASSPORT_PRICE)
				return
			player.set("cash", int(player.get("cash")) - PASSPORT_PRICE)
			player.set_meta("has_passport", true)
			player.set_meta("passport_number", "TJ-%06d" % randi_range(100000, 999999))
			_banner(hud, "🛂 ПАСПОРТ ГИРИФТӢ", "Рақам: " + String(player.get_meta("passport_number")))
		elif not bool(player.get_meta("has_car_docs", false)) and (player.get("owned_vehicle_ids") as Array).size() > 0:
			if int(player.get("cash")) < CAR_DOCS_PRICE:
				_hint(hud, "Пул намерасад! Ҳуҷҷати мошин %d сомонӣ." % CAR_DOCS_PRICE)
				return
			player.set("cash", int(player.get("cash")) - CAR_DOCS_PRICE)
			player.set_meta("has_car_docs", true)
			_banner(hud, "🚗 ҲУҶҶАТИ МОШИН", "Мошинат ҳуҷҷатдор шуд.")
		else:
			_banner(hud, "🛂 ҲУҶҶАТҲО", "Паспорт: " + String(player.get_meta("passport_number", "—")) + (" • Мошин: ҳаст" if bool(player.get_meta("has_car_docs", false)) else " • Мошин: нест"))
		SaveManager.save_game(player as PlayerController, null, false)
	func _hint(hud: Node, text: String) -> void:
		if hud and hud.has_method("show_interaction_hint"):
			hud.call("show_interaction_hint", text)
	func _banner(hud: Node, title: String, text: String) -> void:
		if hud and hud.has_method("show_radio_banner"):
			hud.call("show_radio_banner", title, text)

class PoliceBooth:
	extends StaticBody3D
	var system: Node = null
	func interact(player: Node3D) -> void:
		if system and system.has_method("police_check"):
			system.call("police_check", player, true)

func _ready() -> void:
	name = "PassportSystem"
	_build_office(OFFICE_POS, "ИДОРАИ ҲУҶҶАТ", "🛂 ПАСПОРТ %d смн [USE]" % PASSPORT_PRICE)
	_build_office(Vector3(620.0 - 19.0, 0.0, 62.0), "PASSPORT OFFICE", "🛂 PASSPORT [USE]")
	_build_checkpoint()
	_build_jail()
	print("PASSPORT_SYSTEM ready office=", OFFICE_POS, " checkpoint=", CHECKPOINT_POS)

func _process(delta: float) -> void:
	_check_cooldown = maxf(_check_cooldown - delta, 0.0)
	if _detention_left > 0.0:
		_detention_left -= delta
		if _detention_left <= 0.0 and is_instance_valid(_detained_player):
			_detained_player.global_position = JAIL_POS + Vector3(6.0, 1.2, 0.0)
			if "velocity" in _detained_player:
				_detained_player.set("velocity", Vector3.ZERO)
			_banner("🔓 ОЗОД ШУДӢ", "Ҳабс тамом. Паспорт гир, то боз наафтӣ!")
			_detained_player = null
		return
	if _check_cooldown > 0.0:
		return
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var flat := Vector2(player.global_position.x - CHECKPOINT_POS.x, player.global_position.z - CHECKPOINT_POS.z)
	if flat.length() < 7.0:
		_check_cooldown = 90.0
		police_check(player, false)

# Санҷиши милитсия: паспорт + ҳуҷҷати мошин (агар дар мошин бошад)
func police_check(player: Node3D, manual: bool) -> void:
	var driving: bool = is_instance_valid(player.get("current_vehicle"))
	if not bool(player.get_meta("has_passport", false)):
		_punish(player, FINE_NO_PASSPORT, "Паспорт надори!")
		return
	if driving and not bool(player.get_meta("has_car_docs", false)):
		_punish(player, FINE_NO_CAR_DOCS, "Ҳуҷҷати мошин надори!")
		return
	_banner("👮 МИЛИТСИЯ", "Ҳуҷҷатҳо дурустанд. Роҳи сафед! " + String(player.get_meta("passport_number", "")))

func _punish(player: Node3D, fine: int, reason: String) -> void:
	if int(player.get("cash")) >= fine:
		player.set("cash", int(player.get("cash")) - fine)
		_banner("👮 ҶАРИМА", "%s Ҷарима %d сомонӣ. Паспорт аз идора гир!" % [reason, fine])
	else:
		var days: int = randi_range(1, 2)
		_detention_left = float(days) * 15.0 # 1 рӯзи бозӣ = 15 сония
		_detained_player = player
		if is_instance_valid(player.get("current_vehicle")):
			(player.get("current_vehicle") as Node).call("exit_vehicle")
		player.global_position = JAIL_POS + Vector3(0.0, 1.2, 0.0)
		if "velocity" in player:
			player.set("velocity", Vector3.ZERO)
		_banner("🚔 ҲАБС", "%s Пул нест — %d рӯз ҳабс!" % [reason, days])
	SaveManager.save_game(player as PlayerController, null, false)

func _banner(title: String, text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud and hud.has_method("show_radio_banner"):
		hud.call("show_radio_banner", title, text)

func _mat(c: Color, rough := 0.85, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collide := false) -> MeshInstance3D:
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

func _label(parent: Node3D, text: String, pos: Vector3, size: int, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_modulate = Color(0.02, 0.02, 0.08)
	l.position = pos
	parent.add_child(l)

func _build_office(pos: Vector3, title: String, hint: String) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	# Бино поён ба замин, фасад ба кӯча (+x), тиреза ҳар ошёна
	_box(root, Vector3(-3.0, 0.06, 0), Vector3(14, 0.12, 16), _mat(Color(0.62, 0.60, 0.56), 0.95))
	_box(root, Vector3(-4.0, 6.0, 0), Vector3(9, 12, 14), _mat(Color(0.82, 0.78, 0.68), 0.8), true)
	_box(root, Vector3(-4.0, 12.3, 0), Vector3(9.6, 0.6, 14.6), _mat(Color(0.12, 0.30, 0.55), 0.5), true)
	for floor_i in range(3):
		for wz in [-4.5, -1.5, 1.5, 4.5]:
			_box(root, Vector3(0.53, 2.6 + float(floor_i) * 3.4, wz), Vector3(0.12, 1.7, 1.5), _mat(Color(0.95, 0.95, 0.92), 0.6))
			_box(root, Vector3(0.60, 2.6 + float(floor_i) * 3.4, wz), Vector3(0.12, 1.45, 1.25), _mat(Color(0.20, 0.50, 0.85), 0.15, 0.4))
	_box(root, Vector3(0.56, 1.5, 0), Vector3(0.2, 3.0, 2.2), _mat(Color(0.10, 0.22, 0.45), 0.4))
	_label(root, title, Vector3(1.2, 10.6, 0), 120, Color(1, 0.85, 0.2))
	_label(root, hint, Vector3(2.6, 3.6, 0), 80, Color(0.3, 1, 0.6))
	var booth := OfficeBooth.new()
	booth.name = "PassportOffice"
	booth.position = pos + Vector3(2.2, 0, 4.6)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(1.6, 2.6, 3.2)
	shape.shape = col
	shape.position.y = 1.3
	booth.add_child(shape)
	add_child(booth)
	_box(booth, Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 3.0), _mat(Color(0.10, 0.32, 0.62), 0.4))
	_box(booth, Vector3(0, 2.15, 0), Vector3(1.6, 0.3, 3.4), _mat(Color(0.95, 0.75, 0.15), 0.4, 0.8))

func _build_checkpoint() -> void:
	var root := Node3D.new()
	root.position = CHECKPOINT_POS
	add_child(root)
	_label(root, "👮 МИЛИТСИЯ", Vector3(0, 4.6, 0), 110, Color(0.4, 0.8, 1))
	_label(root, "ҲУҶҶАТҲОРО НИШОН ДЕҲ [USE]", Vector3(0, 3.7, 0), 70, Color(1, 1, 1))
	# Афсар дар тротуар, рӯ ба роҳ
	var officer: Node3D = HumanoidModel.create_humanoid(false, Color(0.08, 0.16, 0.38), Color(0.08, 0.10, 0.16), Color(0.82, 0.62, 0.48), Color(0.05, 0.05, 0.05), false)
	officer.position = Vector3(0, 0, 1.6)
	officer.rotation.y = PI / 2.0
	root.add_child(officer)
	# Конусҳо дар канори роҳ (дар хат не)
	for i in range(4):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.28
		cm.height = 0.7
		cone.mesh = cm
		cone.material_override = _mat(Color(0.95, 0.45, 0.08), 0.6)
		cone.position = Vector3(2.2, 0.35, -4.5 + float(i) * 3.0)
		root.add_child(cone)
	var booth := PoliceBooth.new()
	booth.name = "PoliceCheckpoint"
	booth.system = self
	booth.position = CHECKPOINT_POS + Vector3(0, 0, 1.6)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(1.2, 2.4, 1.2)
	shape.shape = col
	shape.position.y = 1.2
	booth.add_child(shape)
	add_child(booth)

func _build_jail() -> void:
	var root := Node3D.new()
	root.position = JAIL_POS
	add_child(root)
	_box(root, Vector3(0, 0.06, 0), Vector3(10, 0.12, 10), _mat(Color(0.45, 0.45, 0.47), 0.95))
	_box(root, Vector3(-4.8, 2.5, 0), Vector3(0.4, 5, 10), _mat(Color(0.55, 0.53, 0.50)), true)
	_box(root, Vector3(0, 2.5, -4.8), Vector3(10, 5, 0.4), _mat(Color(0.55, 0.53, 0.50)), true)
	_box(root, Vector3(0, 2.5, 4.8), Vector3(10, 5, 0.4), _mat(Color(0.55, 0.53, 0.50)), true)
	_box(root, Vector3(0, 5.2, 0), Vector3(10.4, 0.4, 10.4), _mat(Color(0.30, 0.30, 0.33)), true)
	for i in range(9): # панҷара
		_box(root, Vector3(4.8, 2.5, -4.0 + float(i)), Vector3(0.12, 5, 0.12), _mat(Color(0.15, 0.15, 0.18), 0.4), true)
	_label(root, "🚔 ҲАБСХОНА", Vector3(0, 6.2, 0), 110, Color(1, 0.5, 0.4))
