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
const CHECKPOINT_POS := Vector3(20.5, 0.0, -60.0) # дар роҳ, канори хат — милитсия дар роҳ меистад
const SPEED_LIMIT := 11.1 # 40 км/соат
const FINE_SPEEDING := 150
const JAIL_POS := Vector3(8.0, 0.0, 52.0)

var _check_cooldown := 0.0
var _detention_left := 0.0
var _detained_player: Node3D = null
var _officer: Node3D = null
var _stop_state := 0 # 0 озод, 1 манъ кард, 2 ҳуҷҷат мегирад
var _stop_timer := 0.0
var _stopped_player: Node3D = null
var _stopped_vehicle: Node3D = null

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
	_build_office(OFFICE_POS, "ИДОРАИ ҲУҶҶАТ", "")
	_build_office(Vector3(620.0 - 19.0, 0.0, 62.0), "PASSPORT OFFICE", "")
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
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if _stop_state > 0:
		_stop_sequence(delta)
		return
	if _check_cooldown > 0.0:
		return
	var vehicle: Node3D = player.get("current_vehicle") as Node3D
	var flat := Vector2(player.global_position.x - CHECKPOINT_POS.x, player.global_position.z - CHECKPOINT_POS.z)
	if is_instance_valid(vehicle):
		# Тез аз пеши милитсия гузаштӣ — манъ мекунад
		var speed: float = (vehicle.get("linear_velocity") as Vector3).length()
		if flat.length() < 26.0 and speed > SPEED_LIMIT:
			_begin_stop(player, vehicle, speed)
	elif flat.length() < 5.0:
		_check_cooldown = 90.0
		police_check(player, false)

# Милитсия мошинро манъ мекунад: сигнал, тормоз, ба тиреза меояд,
# «Ҳуҷҷатҳоро нишон деҳ» мегӯяд ва худаш аз даст мегирад (USE лозим нест)
func _begin_stop(player: Node3D, vehicle: Node3D, speed: float) -> void:
	_stop_state = 1
	_stop_timer = 1.4
	_stopped_player = player
	_stopped_vehicle = vehicle
	_check_cooldown = 120.0
	vehicle.set("hold_brake", true)
	_banner("👮 ИСТ!", "Суръат %d км/соат! Манъ шудӣ." % int(speed * 3.6))
	var siren := AudioStreamPlayer3D.new()
	var stream: AudioStream = load("res://Audio/Police/siren.wav") as AudioStream
	if stream:
		siren.stream = stream
		siren.volume_db = -6.0
		add_child(siren)
		siren.global_position = CHECKPOINT_POS + Vector3(0, 2, 0)
		siren.play()
		siren.finished.connect(siren.queue_free)

func _stop_sequence(delta: float) -> void:
	if not is_instance_valid(_stopped_vehicle) or not is_instance_valid(_stopped_player):
		_release_stop()
		return
	# Мошин меистад
	var vel: Vector3 = _stopped_vehicle.get("linear_velocity")
	_stopped_vehicle.set("linear_velocity", vel.move_toward(Vector3.ZERO, 14.0 * delta))
	# Афсар ба тирезаи ронанда меояд
	if is_instance_valid(_officer):
		var target: Vector3 = _stopped_vehicle.global_position + Vector3(-2.2, 0.0, 0.0)
		target.y = 0.0
		_officer.global_position = _officer.global_position.move_toward(target, 3.2 * delta)
		_officer.look_at(_stopped_vehicle.global_position + Vector3(0, 1, 0), Vector3.UP)
	_stop_timer -= delta
	if _stop_timer > 0.0:
		return
	if _stop_state == 1:
		_stop_state = 2
		_stop_timer = 1.6
		_banner("👮 МИЛИТСИЯ", "Ҳуҷҷатҳоро нишон деҳ!")
		return
	# Худаш ҳуҷҷатро аз даст гирифт ва санҷид
	var player: Node3D = _stopped_player
	var fine: int = FINE_SPEEDING
	var reasons: Array[String] = ["суръат"]
	if not bool(player.get_meta("has_passport", false)):
		fine += FINE_NO_PASSPORT
		reasons.append("паспорт нест")
	if not bool(player.get_meta("has_car_docs", false)):
		fine += FINE_NO_CAR_DOCS
		reasons.append("ҳуҷҷати мошин нест")
	_release_stop()
	if int(player.get("cash")) >= fine:
		player.set("cash", int(player.get("cash")) - fine)
		_banner("👮 ҶАРИМА", "%s — ҷарима %d сомонӣ. Роҳи сафед!" % [", ".join(reasons), fine])
		SaveManager.save_game(player as PlayerController, null, false)
	else:
		_punish(player, fine, ", ".join(reasons) + "!")

func _release_stop() -> void:
	if is_instance_valid(_stopped_vehicle):
		_stopped_vehicle.set("hold_brake", false)
	_stop_state = 0
	_stopped_player = null
	_stopped_vehicle = null
	if is_instance_valid(_officer):
		_officer.global_position = CHECKPOINT_POS
		_officer.rotation.y = PI / 2.0

# Санҷиши милитсия: паспорт + ҳуҷҷати мошин (агар дар мошин бошад)
func police_check(player: Node3D, manual: bool) -> void:
	_banner("👮 МИЛИТСИЯ", "Ҳуҷҷатҳоро нишон деҳ!")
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
	var sc := Vector3(target.x / aabb.size.x, target.y / aabb.size.y, target.z / aabb.size.z)
	if absf(sin(rot_y)) > 0.5:
		sc = Vector3(target.z / aabb.size.x, target.y / aabb.size.y, target.x / aabb.size.z)
	holder.scale = sc
	holder.rotation.y = rot_y
	var c: Vector3 = aabb.get_center()
	var off := Vector3(c.x * sc.x, aabb.position.y * sc.y, c.z * sc.z).rotated(Vector3.UP, rot_y)
	holder.position = Vector3(centre.x - off.x, centre.y - target.y * 0.5 - off.y, centre.z - off.z)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = target
	shape.shape = col
	shape.position = centre
	body.add_child(shape)
	parent.add_child(body)
	return true

func _build_office(pos: Vector3, title: String, hint: String) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	# Бино поён ба замин, фасад ба кӯча (+x), тиреза ҳар ошёна
	_box(root, Vector3(-3.0, 0.06, 0), Vector3(14, 0.12, 16), _mat(Color(0.62, 0.60, 0.56), 0.95))
	# ҚУТТӢ НОБУД: идора бинои GLB-и Geniye аст
	if not _glb_shell(root, "res://City/Buildings/stalin_apartment.glb", Vector3(-4.0, 6.0, 0), Vector3(9, 12, 14), PI * 0.5):
		_box(root, Vector3(-4.0, 6.0, 0), Vector3(9, 12, 14), _mat(Color(0.82, 0.78, 0.68), 0.8), true)
	_box(root, Vector3(0.56, 1.5, 0), Vector3(0.2, 3.0, 2.2), _mat(Color(0.10, 0.22, 0.45), 0.4))
	_label(root, title, Vector3(1.2, 10.6, 0), 120, Color(1, 0.85, 0.2))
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
	# Афсар дар роҳ меистад, рӯ ба мошинҳо, ҷӯбдасти сигнал бардошта
	var officer: Node3D = HumanoidModel.create_humanoid(false, Color(0.08, 0.16, 0.38), Color(0.08, 0.10, 0.16), Color(0.82, 0.62, 0.48), Color(0.05, 0.05, 0.05), false)
	officer.position = Vector3.ZERO
	officer.rotation.y = PI / 2.0
	root.add_child(officer)
	_officer = officer
	var baton := _box(root, Vector3(0.45, 1.85, 0.35), Vector3(0.07, 0.55, 0.07), _mat(Color(0.95, 0.15, 0.12), 0.4, 0.7))
	baton.rotation.z = -0.5
	# Конусҳо дар канори роҳ (дар хат не)
	for i in range(4):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.28
		cm.height = 0.7
		cone.mesh = cm
		cone.material_override = _mat(Color(0.95, 0.45, 0.08), 0.6)
		cone.position = Vector3(1.4, 0.35, -4.5 + float(i) * 3.0) # дар роҳ, хатро танг мекунад
		root.add_child(cone)
	var booth := PoliceBooth.new()
	booth.name = "PoliceCheckpoint"
	booth.system = self
	booth.position = CHECKPOINT_POS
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
