extends Node3D
class_name ActivityManager

# GTA-BOKHTAR
# Gameplay/Activities/ActivityManager.gd
# Корҳои иловагӣ мисли GTA:
#  1. Таксӣ ва Ёрии таъҷилӣ (GTA San Andreas) — ба мошини махсус савор шавед ва кор кунед
#  2. Хона ва гараж (GTA Vice City) — харидан, сабт кардан, нигоҳ доштани мошинҳо
#  3. Пойгаҳои кӯчагӣ бо мукофоти пулӣ (GTA SA)
#  5. Телефон: паёмҳо, тамосҳо ва супоришҳо (GTA IV/V) — бо UI/Phone/PhoneUI.gd

const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const PhoneUIScript: GDScript = preload("res://UI/Phone/PhoneUI.gd")
const JOB_MODELS: Dictionary = {
	"taxi": "res://Gameplay/Vehicles/realistic-modern-car.glb",
	"ambulance": "res://Gameplay/Vehicles/black-car.glb",
}
const JOB_SPAWNS: Dictionary = {
	"taxi": Vector3(24.0, 0.0, -14.0),
	"ambulance": Vector3(-22.0, 0.0, 22.0),
}
const RACER_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gold-sports-car.glb",
	"res://Gameplay/Vehicles/gt-race-car.glb",
]
# Хона ва гаражҳо. base = ҷои тахминӣ, ҷои аниқ дар роҳи наздик ҳисоб мешавад
const PROPERTIES: Array[Dictionary] = [
	{"id": "house_center", "name": "Хонаи маркази шаҳр", "price": 5000, "base": Vector3(-45.0, 0.0, 45.0), "slots": 2},
	{"id": "house_farovon", "name": "Ҳавлӣ дар назди Бозори Фаровон", "price": 12000, "base": Vector3(40.0, 0.0, 620.0), "slots": 3},
	{"id": "villa_university", "name": "Виллаи назди Донишгоҳ", "price": 25000, "base": Vector3(520.0, 0.0, -260.0), "slots": 4},
]
const RACES: Array[Dictionary] = [
	{"id": "avenue", "name": "Пойгаи хиёбони марказӣ", "base": Vector3(40.0, 0.0, -136.0), "checkpoints": 10, "step": 45.0, "fee": 100, "prize": 900, "rival_speed": 21.0, "seed": 11},
	{"id": "night_run", "name": "Пойгаи калони Бохтар", "base": Vector3(-150.0, 0.0, -150.0), "checkpoints": 18, "step": 50.0, "fee": 300, "prize": 2500, "rival_speed": 24.0, "seed": 11},
]
const CONTACTS: Array[Dictionary] = [
	{"id": "taxi_park", "name": "🚖 Таксопарки Бохтар", "desc": "Мошини таксиро назди шумо меоранд"},
	{"id": "ambulance", "name": "🚑 Ёрии таъҷилӣ 103", "desc": "Мошини ёрии таъҷилиро меоранд"},
	{"id": "mechanic", "name": "🔧 Механик Саид", "desc": "Мошинро аз гараж меорад — 100 смн"},
	{"id": "police", "name": "🚔 Милитсия 102", "desc": "Ситораҳоро бо ҷарима пок кардан"},
	{"id": "racer", "name": "🏁 Пойгачӣ Фаррух", "desc": "Ҷои пойгаро дар GPS нишон медиҳад"},
	{"id": "realtor", "name": "🏠 Агенти амлок Нигина", "desc": "Хонаи наздиктаринро нишон медиҳад"},
]
const SENDERS: Array[String] = ["Ҷамшед", "Фаррух", "Шоҳин", "Бобо Карим", "Дилшод", "Нозим"]

var player: PlayerController
var phone: CanvasLayer
var tick: float = 0.0
var started_time: float = 0.0

# Фаъолияти ҷорӣ: "" | "taxi" | "ambulance" | "race" | "contract"
var activity: String = ""
var stage: String = ""
var activity_title: String = ""
var target: Vector3 = Vector3.ZERO
var timer: float = 0.0
var reward: int = 0
var taxi_trip_dist: float = 1.0
const TAXI_BASE_FARE: float = 10.0
var job_vehicle: VehicleController
var away_timer: float = 0.0
var shift_earned: int = 0
var job_marker: Node3D
var waypoint: Variant = null
var mission_hint_shown: bool = false

# Омор
var taxi_fares: int = 0
var ambulance_patients: int = 0
var race_wins: Dictionary = {}

# Хона ва гараж
var owned_properties: Array[String] = []
var garages: Dictionary = {} # id -> Array[Dictionary]
var property_spots: Array[Dictionary] = []

# Мошинҳои корӣ
var job_vehicles: Dictionary = {} # "taxi"/"ambulance" -> VehicleController

# Пойга
var race_data: Dictionary = {}
var race_points: Array[Vector3] = []
var race_index: int = 0
var race_rivals: Array[VehicleController] = []
var race_countdown: float = 0.0
var race_finish_order: Array = []
var race_starts: Array[Dictionary] = []
var race_wait: float = 0.0
var checkpoint_marker: Node3D

# Супориши телефонӣ
var contract: Dictionary = {}
var contract_enemies: Array[Node] = []

# Телефон
var messages: Array[Dictionary] = []
var message_timer: float = 25.0
var unread: int = 0

# Тугмаи амал (F)
var prompt_text: String = ""
var prompt_action: Callable = Callable()

func _ready() -> void:
	add_to_group("activity_manager")
	phone = PhoneUIScript.new()
	phone.name = "PhoneUI"
	add_child(phone)
	phone.set("manager", self)
	add_message("📱 Система", "Салом! Ин телефони шумост. Tab ё 📱 — кушодан. Дар ин ҷо паёмҳо, тамосҳо ва корҳо ҳастанд.", {})

func _process(delta: float) -> void:
	started_time += delta
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
		if player == null:
			return
		player.died.connect(on_player_died_or_arrested)
		player.arrested.connect(on_player_died_or_arrested)
	if started_time < 2.0:
		return
	if property_spots.is_empty():
		_setup_world_spots()

	_update_activity(delta)
	_update_checkpoint_visual(delta)

	tick -= delta
	if tick <= 0.0:
		tick = 0.25
		_ensure_job_vehicles()
		_update_prompt()
		_update_auto_start()

	message_timer -= delta
	if message_timer <= 0.0:
		message_timer = randf_range(90.0, 150.0)
		_send_random_offer()

# ======================================================================
# Ёрдамчиҳо
# ======================================================================
func _hud() -> Node:
	return get_tree().get_first_node_in_group("mobile_hud")

func _banner(title: String, text: String) -> void:
	var hud: Node = _hud()
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", title, text)

func _hint(text: String) -> void:
	var hud: Node = _hud()
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)

func _story_mission_active() -> bool:
	var mm: Node = get_tree().get_first_node_in_group("mission_manager")
	return mm != null and "mission_active" in mm and bool(mm.mission_active)

func is_busy() -> bool:
	return activity != ""

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _speed() -> float:
	if player != null and is_instance_valid(player.current_vehicle):
		return player.current_vehicle.linear_velocity.length()
	return player.velocity.length() if player != null else 0.0

func _random_road_point(center: Vector3, min_dist: float, max_dist: float) -> Vector3:
	var world: World3D = get_world_3d()
	var fallback: Vector3 = center
	for attempt in range(30):
		var angle: float = randf() * TAU
		var dist: float = randf_range(min_dist, max_dist)
		var probe: Vector3 = center + Vector3(cos(angle), 0.0, sin(angle)) * dist
		var road: Vector3 = WorldUtil.find_nearest_road(world, probe, 36.0)
		if WorldUtil.is_road(world, road):
			var d: float = _flat(road, center)
			if d >= min_dist * 0.75:
				return road
			fallback = road
	return fallback

func _make_marker(pos: Vector3, color: Color, text: String, map_label: String, radius: float = 1.8, height: float = 2.6) -> Node3D:
	var root: Node3D = Node3D.new()
	add_child(root)
	root.global_position = pos
	root.add_to_group("activity_markers")
	root.set_meta("map_color", color)
	root.set_meta("map_label", map_label)
	var cyl: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	cyl.mesh = mesh
	cyl.position.y = height * 0.5
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cyl.material_override = mat
	cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cyl)
	if not text.is_empty():
		var label: Label3D = Label3D.new()
		label.text = text
		label.font_size = 56
		label.pixel_size = 0.008
		label.outline_size = 10
		label.modulate = color.lightened(0.3)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = false
		label.position.y = height + 0.9
		root.add_child(label)
	return root

func _ground(pos: Vector3) -> Vector3:
	return Vector3(pos.x, WorldUtil.ground_height(get_world_3d(), pos, pos.y), pos.z)

func _spawn_vehicle(model_path: String, pos: Vector3, yaw: float) -> VehicleController:
	var car: VehicleController = VehicleControllerScript.new()
	car.name = "ActivityCar_%d" % randi()
	car.model_resource_path = model_path
	car.ai_traffic_enabled = false
	get_parent().add_child(car)
	car.global_position = pos + Vector3.UP * 0.8
	car.rotation.y = yaw
	return car

func get_target_position() -> Variant:
	if activity != "":
		return target
	return waypoint

func set_waypoint(pos: Variant) -> void:
	waypoint = pos

# ======================================================================
# Ҷойҳо: хонаҳо, гаражҳо ва оғози пойгаҳо
# ======================================================================
func _setup_world_spots() -> void:
	var world: World3D = get_world_3d()
	for data in PROPERTIES:
		var garage: Vector3 = WorldUtil.find_nearest_road(world, data["base"], 90.0)
		var dir: Vector3 = WorldUtil.road_direction(world, garage)
		var side: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		var house: Vector3 = garage + side * 8.0
		if WorldUtil.is_road(world, house):
			house = garage - side * 8.0
		house = _ground(house)
		var spot: Dictionary = {"data": data, "house": house, "garage": garage}
		spot["house_marker"] = _make_marker(house, Color(0.3, 1.0, 0.45), "", "🏠", 1.2, 2.2)
		spot["garage_marker"] = _make_marker(garage, Color(0.3, 0.75, 1.0), "", "🅿", 2.6, 0.6)
		property_spots.append(spot)
		_refresh_property_labels(spot)
	for data in RACES:
		var start: Vector3 = WorldUtil.find_nearest_road(world, data["base"], 90.0)
		var marker: Node3D = _make_marker(start, Color(1.0, 0.35, 0.85), "🏁 %s\n%d смн → %d смн" % [data["name"], int(data["fee"]), int(data["prize"])], "🏁", 3.2, 1.2)
		race_starts.append({"data": data, "pos": start, "marker": marker})

func _refresh_property_labels(spot: Dictionary) -> void:
	var data: Dictionary = spot["data"]
	var owned: bool = owned_properties.has(String(data["id"]))
	for key in ["house_marker", "garage_marker"]:
		var marker: Node3D = spot[key]
		for child in marker.get_children():
			if child is Label3D:
				child.queue_free()
		var label: Label3D = Label3D.new()
		label.font_size = 52
		label.pixel_size = 0.008
		label.outline_size = 10
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 3.2 if key == "house_marker" else 1.6
		if key == "house_marker":
			label.text = ("🏠 Хонаи шумо\n%s" % data["name"]) if owned else ("🏠 %s\nФурӯш: %d смн" % [data["name"], int(data["price"])])
			label.modulate = Color(0.5, 1.0, 0.6)
		else:
			var stored: int = (garages.get(String(data["id"]), []) as Array).size()
			label.text = ("🅿 Гараж %d/%d" % [stored, int(data["slots"])]) if owned else "🅿 Гараж (бо хона)"
			label.modulate = Color(0.55, 0.85, 1.0)
		marker.add_child(label)
		marker.visible = owned or key == "house_marker"

func _update_prompt() -> void:
	prompt_text = ""
	prompt_action = Callable()
	if player == null or activity == "race":
		_push_prompt()
		return
	var in_car: bool = is_instance_valid(player.current_vehicle)
	for spot in property_spots:
		var data: Dictionary = spot["data"]
		var id: String = String(data["id"])
		var owned: bool = owned_properties.has(id)
		if not in_car and _flat(player.global_position, spot["house"]) < 3.0:
			if owned:
				prompt_text = "💾 Истироҳат ва сабт"
				prompt_action = _rest_at_house
			else:
				prompt_text = "🏠 Харидани хона — %d смн" % int(data["price"])
				prompt_action = _buy_property.bind(id)
			break
		if owned and _flat(player.global_position, spot["garage"]) < 4.5:
			var stored: Array = garages.get(id, [])
			if in_car:
				var v: VehicleController = player.current_vehicle
				if v is PoliceCar or not v.job_type.is_empty():
					prompt_text = "🅿 Ин мошинро ба гараж гузоштан мумкин нест"
				elif stored.size() >= int(data["slots"]):
					prompt_text = "🅿 Гараж пур аст (%d/%d)" % [stored.size(), int(data["slots"])]
				else:
					prompt_text = "🅿 Мошинро ба гараж гузоред"
					prompt_action = _store_vehicle.bind(id)
			elif not stored.is_empty():
				prompt_text = "🚗 Мошинро аз гараж бароред (%d)" % stored.size()
				prompt_action = _take_vehicle.bind(id)
			break
	_push_prompt()

func _push_prompt() -> void:
	if phone != null and phone.has_method("set_prompt"):
		phone.call("set_prompt", prompt_text, prompt_action.is_valid())

func run_prompt_action() -> void:
	if prompt_action.is_valid():
		prompt_action.call()
		tick = 0.0

func _buy_property(id: String) -> void:
	var data: Dictionary = _property_data(id)
	if data.is_empty() or owned_properties.has(id):
		return
	if player.cash < int(data["price"]):
		_hint("Пули кофӣ нест: %d смн лозим аст" % int(data["price"]))
		return
	player.cash -= int(data["price"])
	owned_properties.append(id)
	garages[id] = []
	for spot in property_spots:
		_refresh_property_labels(spot)
	_banner("🏠 ХОНА ХАРИДА ШУД!", "%s — акнун аз они шумост. Дар ин ҷо сабт кунед ва мошинҳоро дар гараж нигоҳ доред." % data["name"])
	add_message("🏠 Агенти амлок Нигина", "Табрик! Калиди «%s» дар дасти шумост." % data["name"], {})
	_save()

func _rest_at_house() -> void:
	player.health = player.max_health
	player.armor = maxf(player.armor, 50.0)
	player.wanted_level = 0
	player.crime_cooldown_timer = 0.0
	var cycle: Node = get_tree().get_first_node_in_group("day_night")
	if cycle != null and "current_hour" in cycle:
		cycle.current_hour = fmod(float(cycle.current_hour) + 6.0, 24.0)
	_save()
	_banner("💤 ИСТИРОҲАТ", "Шумо дар хона хобидед: ҷон пур шуд, ситораҳо пок шуданд ва бозӣ сабт шуд.")

func _store_vehicle(id: String) -> void:
	var v: VehicleController = player.current_vehicle
	if not is_instance_valid(v):
		return
	var record: Dictionary = {"model": v.model_resource_path, "catalog": v.catalog_vehicle_id, "plate": v.plate_text}
	v.exit_vehicle()
	v.queue_free()
	var list: Array = garages.get(id, [])
	list.append(record)
	garages[id] = list
	for spot in property_spots:
		_refresh_property_labels(spot)
	_hint("Мошин дар гараж нигоҳ дошта шуд")
	_save()

func _take_vehicle(id: String) -> void:
	var list: Array = garages.get(id, [])
	if list.is_empty():
		return
	var spot: Dictionary = _property_spot(id)
	var pos: Vector3 = spot.get("garage", player.global_position)
	_spawn_from_record(list.pop_front(), pos)
	garages[id] = list
	for s in property_spots:
		_refresh_property_labels(s)
	_save()

func _spawn_from_record(record: Dictionary, pos: Vector3) -> VehicleController:
	var dir: Vector3 = WorldUtil.road_direction(get_world_3d(), pos)
	var car: VehicleController = VehicleControllerScript.new()
	car.name = "GarageCar_%d" % randi()
	car.model_resource_path = String(record.get("model", ""))
	car.catalog_vehicle_id = String(record.get("catalog", ""))
	car.plate_text = String(record.get("plate", ""))
	car.ai_traffic_enabled = false
	car.set_meta("player_used", true)
	get_parent().add_child(car)
	car.global_position = pos + Vector3.UP * 0.8
	car.rotation.y = atan2(dir.x, dir.z)
	return car

func is_catalog_in_garage(vehicle_id: String) -> bool:
	for id in garages:
		for record in garages[id]:
			if String((record as Dictionary).get("catalog", "")) == vehicle_id:
				return true
	return false

func _property_data(id: String) -> Dictionary:
	for data in PROPERTIES:
		if String(data["id"]) == id:
			return data
	return {}

func _property_spot(id: String) -> Dictionary:
	for spot in property_spots:
		if String((spot["data"] as Dictionary)["id"]) == id:
			return spot
	return {}

# ======================================================================
# 1. Таксӣ ва Ёрии таъҷилӣ
# ======================================================================
func _ensure_job_vehicles() -> void:
	for kind in ["taxi", "ambulance"]:
		var v: VehicleController = job_vehicles.get(kind) as VehicleController
		var alive: bool = is_instance_valid(v) and not v.is_destroyed
		if alive:
			continue
		if is_instance_valid(v) and v.is_destroyed:
			continue # мошини сӯхта баъд аз 25 сония худаш нест мешавад
		var base: Vector3 = JOB_SPAWNS[kind]
		var pos: Vector3 = WorldUtil.find_nearest_road(get_world_3d(), base, 60.0)
		if player != null and _flat(pos, player.global_position) < 12.0:
			continue
		job_vehicles[kind] = _create_job_vehicle(kind, pos)

func _create_job_vehicle(kind: String, pos: Vector3) -> VehicleController:
	var dir: Vector3 = WorldUtil.road_direction(get_world_3d(), pos)
	var side: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var car: VehicleController = _spawn_vehicle(JOB_MODELS[kind], pos + side * 2.4, atan2(dir.x, dir.z))
	car.name = "TaxiCar" if kind == "taxi" else "AmbulanceCar"
	car.setup_job_vehicle(kind)
	return car

func call_job_vehicle(kind: String) -> void:
	if player == null:
		return
	var old: VehicleController = job_vehicles.get(kind) as VehicleController
	if is_instance_valid(old):
		if old.is_controlled:
			_hint("Шумо аллакай дар ин мошин ҳастед")
			return
		old.queue_free()
	var pos: Vector3 = _random_road_point(player.global_position, 12.0, 35.0)
	var car: VehicleController = _create_job_vehicle(kind, pos)
	job_vehicles[kind] = car
	waypoint = car.global_position
	add_message("🚖 Таксопарки Бохтар" if kind == "taxi" else "🚑 Ёрии таъҷилӣ 103", "Мошин назди шумо омад. Нуқтаи GPS гузошта шуд.", {})

func _update_auto_start() -> void:
	if player == null or activity != "":
		return
	var v: VehicleController = player.current_vehicle
	if not is_instance_valid(v) or v.job_type.is_empty():
		mission_hint_shown = false
		return
	if _story_mission_active():
		if not mission_hint_shown:
			mission_hint_shown = true
			_hint("Аввал супориши асосиро тамом кунед, баъд кор кунед")
		return
	_start_job(v)

func _start_job(v: VehicleController) -> void:
	activity = v.job_type
	job_vehicle = v
	shift_earned = 0
	away_timer = 0.0
	waypoint = null
	if activity == "taxi":
		activity_title = "🚖 Кори таксӣ"
		_banner("🚖 КОРИ ТАКСӢ ОҒОЗ ШУД", "Мусофирро гиред (нуқтаи сабз). Барои тамом кардан аз мошин фароед.")
	else:
		activity_title = "🚑 Ёрии таъҷилӣ"
		_banner("🚑 КОРИ ЁРИИ ТАЪҶИЛӢ", "Беморро гиред ва зуд ба беморхона расонед!")
	_next_pickup()

func _next_pickup() -> void:
	stage = "pickup"
	_clear_job_marker()
	var min_d: float = 80.0 if activity == "taxi" else 120.0
	var max_d: float = 300.0 if activity == "taxi" else 380.0
	target = _random_road_point(player.global_position, min_d, max_d)
	var dir: Vector3 = WorldUtil.road_direction(get_world_3d(), target)
	var curb: Vector3 = _ground(target + Vector3(-dir.z, 0.0, dir.x) * 4.0)
	job_marker = _make_marker(target, Color(0.3, 1.0, 0.4), "🧍 Мусофир" if activity == "taxi" else "🤕 Бемор", "🧍", 2.5, 1.0)
	var person: Node3D = HumanoidModel.create_humanoid(false, Color(0.9, 0.9, 0.95) if activity == "ambulance" else Color(0.25, 0.4, 0.7), Color(0.15, 0.15, 0.2), Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false)
	job_marker.add_child(person)
	person.global_position = curb
	if activity == "ambulance":
		person.rotation.x = -PI * 0.5 # бемор дар замин хобидааст
		person.position.y += 0.25
		timer = _flat(player.global_position, target) / 9.0 + 45.0
	else:
		timer = 0.0
	reward = 0

func _clear_job_marker() -> void:
	if is_instance_valid(job_marker):
		job_marker.queue_free()
	job_marker = null

func _update_job(delta: float) -> void:
	var in_job_car: bool = is_instance_valid(job_vehicle) and player.current_vehicle == job_vehicle and not job_vehicle.is_destroyed
	if not in_job_car:
		away_timer += delta
		if not is_instance_valid(job_vehicle) or job_vehicle.is_destroyed or away_timer > 8.0:
			_end_job("Шумо аз мошин фаромадед — кор тамом шуд.")
			return
	else:
		away_timer = 0.0
	if timer > 0.0:
		timer -= delta
		if timer <= 0.0:
			if activity == "taxi":
				_hint("Мусофир хафа шуд ва рафт. Мусофири нав!")
				_next_pickup()
			else:
				_end_job("Бемор бе ёрӣ монд — вақт тамом шуд.", true)
			return
	var arrived: bool = in_job_car and _flat(player.global_position, target) < 8.0 and _speed() < 4.5
	match stage:
		"pickup":
			if arrived:
				_clear_job_marker()
				stage = "dropoff"
				if activity == "taxi":
					target = _random_road_point(player.global_position, 180.0, 550.0)
					var dist: float = _flat(player.global_position, target)
					timer = dist / 9.0 + 35.0
					reward = int(60.0 + dist * 0.6)
					taxi_trip_dist = maxf(dist, 1.0)
					_hint("Мусофир савор шуд. Ӯро ба ҷои зард расонед!")
				else:
					target = _nearest_hospital_road()
					var dist_h: float = _flat(player.global_position, target)
					timer += dist_h / 12.0 + 25.0
					reward = int(150.0 + dist_h * 0.35)
					_hint("Бемор дар мошин. Зуд ба беморхона!")
				job_marker = _make_marker(target, Color(1.0, 0.85, 0.2), "🏁 Ҷои расондан", "🎯", 3.0, 1.2)
		"dropoff":
			if arrived:
				_clear_job_marker()
				var bonus: int = int(maxf(timer, 0.0) * 2.0)
				var pay: int = reward + bonus
				if activity == "taxi":
					taxi_fares += 1
					if taxi_fares % 5 == 0:
						pay += 250
						_banner("🚖 5 МУСОФИРИ ПАЙДАРПАЙ!", "Бонус +250 смн. Ҳамагӣ мусофирон: %d" % taxi_fares)
				else:
					ambulance_patients += 1
					player.health = player.max_health
					if ambulance_patients % 5 == 0:
						pay += 400
						_banner("🚑 5 ҶОНИ НАҶОТЁФТА!", "Бонус +400 смн. Ҳамагӣ беморон: %d" % ambulance_patients)
				player.cash += pay
				player.add_respect(2)
				shift_earned += pay
				_hint("+%d смн (бонуси суръат %d смн)" % [pay, bonus])
				_next_pickup()
	_update_status()

func _nearest_hospital_road() -> Vector3:
	var best: Vector3 = WorldUtil.landmark_position("city_hospital")
	for key in ["medical_center"]:
		var p: Vector3 = WorldUtil.landmark_position(key)
		if _flat(p, player.global_position) < _flat(best, player.global_position):
			best = p
	return WorldUtil.find_nearest_road(get_world_3d(), best, 90.0)

func _end_job(reason: String, failed: bool = false) -> void:
	var title: String = activity_title
	_clear_job_marker()
	activity = ""
	stage = ""
	job_vehicle = null
	var hud: Node = _hud()
	if hud != null:
		if failed and hud.has_method("show_mission_failed"):
			hud.call("show_mission_failed", reason + " Даромад: %d смн" % shift_earned)
		elif hud.has_method("show_mission_completed"):
			hud.call("show_mission_completed", title + " — " + reason, shift_earned)
	_save()

func taxi_meter_value() -> float:
	# Таксометр аз кироя-и аввал то нархи пурра бо масофаи тайшуда меафзояд
	if activity != "taxi" or stage != "dropoff":
		return 0.0
	var left: float = _flat(player.global_position, target)
	var done: float = clampf(1.0 - left / taxi_trip_dist, 0.0, 1.0)
	return lerpf(TAXI_BASE_FARE, float(reward), done)

func _update_status() -> void:
	var hud: Node = _hud()
	if hud == null or not hud.has_method("update_mission_status"):
		return
	var dist: int = int(_flat(player.global_position, target))
	var t: String = "%02d:%02d" % [int(timer) / 60, int(timer) % 60] if timer > 0.0 else "--:--"
	var label: String = activity_title
	match activity:
		"taxi":
			label += " | " + ("гирифтан" if stage == "pickup" else "расондан") + " | мусофирон: %d" % taxi_fares
			if stage == "dropoff":
				label += " | 🚕 Таксометр: %.2f смн" % taxi_meter_value()
		"ambulance":
			label += " | " + ("бемор" if stage == "pickup" else "беморхона") + " | наҷот: %d" % ambulance_patients
	hud.call("update_mission_status", label, "%s  |  %d м" % [t, dist], reward)
	if activity == "taxi" and player.current_vehicle != null:
		var meter: Label3D = player.current_vehicle.get_node_or_null("TaxiMeter") as Label3D
		if meter != null:
			meter.text = ("%.2f смн" % taxi_meter_value()) if stage == "dropoff" else "ОЗОД"


# ======================================================================
# 3. Пойгаҳои кӯчагӣ
# ======================================================================
func _update_race_start(delta: float) -> void:
	if activity != "" or player == null or not is_instance_valid(player.current_vehicle):
		race_wait = 0.0
		return
	for entry in race_starts:
		if _flat(player.global_position, entry["pos"]) < 6.0:
			var data: Dictionary = entry["data"]
			if _story_mission_active():
				_hint("Аввал супориши асосиро тамом кунед")
				return
			if player.current_vehicle.job_type != "":
				_hint("Бо мошини корӣ ба пойга намеҷанганд!")
				return
			if _speed() > 2.0:
				_hint("Истед, то пойга оғоз шавад — ҳаққи иштирок %d смн" % int(data["fee"]))
				race_wait = 0.0
				return
			race_wait += delta
			if race_wait > 1.2:
				race_wait = 0.0
				_start_race(entry)
			return
	race_wait = 0.0

func _start_race(entry: Dictionary) -> void:
	var data: Dictionary = entry["data"]
	if player.cash < int(data["fee"]):
		_hint("Барои пойга %d смн лозим аст" % int(data["fee"]))
		return
	var route: Array[Vector3] = _build_race_route(entry["pos"], int(data["checkpoints"]), float(data["step"]), int(data["seed"]))
	if route.size() < 3:
		_hint("Роҳи пойга ёфт нашуд")
		return
	player.cash -= int(data["fee"])
	race_data = data
	race_points = route
	race_index = 0
	race_finish_order = []
	activity = "race"
	activity_title = "🏁 " + String(data["name"])
	stage = "countdown"
	race_countdown = 3.5
	timer = 60.0 + float(race_points.size()) * 11.0
	reward = int(data["prize"])
	target = race_points[0]
	waypoint = null
	player.current_vehicle.hold_brake = true
	# Рақибон дар паҳлӯ ва қафо
	var start: Vector3 = entry["pos"]
	var dir: Vector3 = (race_points[0] - start)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var spawns: Array[Vector3] = _rival_spawn_points(start, dir)
	race_rivals.clear()
	for i in range(spawns.size()):
		var pos: Vector3 = spawns[i]
		var rival: VehicleController = _spawn_vehicle(RACER_MODELS[i % RACER_MODELS.size()], pos, atan2(dir.x, dir.z))
		rival.name = "Racer%d" % i
		rival.set_npc_driver(true)
		rival.engine_power = 2600.0 + 150.0 * i
		rival.set_meta("player_used", true)
		race_rivals.append(rival)
	_banner("🏁 " + String(data["name"]), "%d нуқта. Ҷойи 1: %d смн. Тайёр шавед..." % [race_points.size(), int(data["prize"])])

func _build_race_route(start: Vector3, count: int, step: float, seed_value: int) -> Array[Vector3]:
	# Аз рӯи асфалт қадам ба қадам (12 м) меравем ва ҳар step метр нуқтаи назоратӣ мегузорем
	var world: World3D = get_world_3d()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var sub: float = 8.0
	var pts: Array[Vector3] = []
	var visited: Array[Vector3] = [start]
	var pos: Vector3 = start
	var dir: Vector3 = WorldUtil.road_direction(world, start)
	var travelled: float = 0.0
	var guard: int = 0
	while pts.size() < count and guard < count * 40:
		guard += 1
		var options: Array = [0.0, 0.2, -0.2, 0.4, -0.4, 0.7, -0.7, 1.0, -1.0, 1.3, -1.3, 1.57, -1.57]
		if rng.randf() < 0.06:
			# Гоҳо дар чорроҳа ба чап ё рост мегардем
			options = [1.57, 1.3, 1.0, 0.0, 0.2, -0.2, 0.4, -0.4, 0.7, -0.7, -1.0, -1.3, -1.57] if rng.randf() < 0.5 else [-1.57, -1.3, -1.0, 0.0, -0.2, 0.2, -0.4, 0.4, -0.7, 0.7, 1.0, 1.3, 1.57]
		var moved: bool = false
		for off in options:
			var d: Vector3 = dir.rotated(Vector3.UP, float(off))
			var probe: Vector3 = pos + d * sub
			if not WorldUtil.is_road(world, probe):
				continue
			var seen: bool = false
			for v in visited:
				if _flat(v, probe) < sub * 0.8:
					seen = true
					break
			if seen:
				continue
			pos = probe
			dir = d
			moved = true
			break
		if not moved:
			if pts.size() >= 5:
				break
			# Роҳи бумбаст: ба қафо мегардем
			dir = -dir
			visited = [pos]
			continue
		visited.append(pos)
		travelled += sub
		if travelled >= step:
			travelled = 0.0
			pts.append(_ground(pos))
	return pts

func _rival_spawn_points(start: Vector3, dir: Vector3) -> Array[Vector3]:
	var world: World3D = get_world_3d()
	var side: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var candidates: Array[Vector3] = [
		start + side * 3.5, start - side * 3.5, start - dir * 8.0, start - dir * 8.0 + side * 3.5,
		start - dir * 8.0 - side * 3.5, start - dir * 16.0, start - dir * 16.0 + side * 3.5, start - dir * 24.0,
	]
	var result: Array[Vector3] = []
	for c in candidates:
		if result.size() >= 3:
			break
		if not WorldUtil.is_road(world, c):
			continue
		var ok: bool = _flat(c, player.global_position) > 4.5
		for r in result:
			if _flat(r, c) < 5.0:
				ok = false
		if ok:
			result.append(_ground(c))
	return result

func _update_race(delta: float) -> void:
	var v: VehicleController = player.current_vehicle
	if not is_instance_valid(v) or v.is_destroyed:
		_finish_race(false, "Шумо аз мошин фаромадед — пойга бохт.")
		return
	if stage == "countdown":
		var before: int = int(ceil(race_countdown))
		race_countdown -= delta
		var now: int = int(ceil(race_countdown))
		if now != before and now > 0:
			_banner("🏁 %d" % now, "Тайёр шавед!")
		if race_countdown <= 0.0:
			stage = "racing"
			v.hold_brake = false
			for i in range(race_rivals.size()):
				if is_instance_valid(race_rivals[i]):
					race_rivals[i].start_race_ai(race_points, float(race_data["rival_speed"]) + randf_range(-1.5, 1.5))
			_banner("🏁 БА РОҲ!", "Аз нуқтаҳои назоратӣ гузаред!")
		return
	timer -= delta
	if timer <= 0.0:
		_finish_race(false, "Вақт тамом шуд.")
		return
	for rival in race_rivals:
		if is_instance_valid(rival) and rival.race_finished and not race_finish_order.has(rival):
			race_finish_order.append(rival)
	if _flat(v.global_position, race_points[race_index]) < 10.0:
		race_index += 1
		if race_index >= race_points.size():
			race_finish_order.append(player)
			_finish_race(true, "")
			return
		target = race_points[race_index]
	var hud: Node = _hud()
	if hud != null and hud.has_method("update_mission_status"):
		hud.call("update_mission_status", "%s | Ҷой %d/%d" % [activity_title, _race_position(), race_rivals.size() + 1],
			"%02d:%02d | Нуқта %d/%d" % [int(timer) / 60, int(timer) % 60, race_index + 1, race_points.size()], reward)

func _race_position() -> int:
	var mine: float = float(race_index) * 10000.0 - player.global_position.distance_to(race_points[mini(race_index, race_points.size() - 1)])
	var pos: int = 1
	for rival in race_rivals:
		if is_instance_valid(rival) and rival.race_progress_value() > mine:
			pos += 1
	return pos

func _finish_race(finished: bool, reason: String) -> void:
	var data: Dictionary = race_data
	var place: int = race_finish_order.find(player) + 1 if finished else 0
	var prize: int = 0
	if finished:
		match place:
			1: prize = int(data["prize"])
			2: prize = int(float(data["prize"]) * 0.35)
			3: prize = int(data["fee"])
	player.cash += prize
	if finished:
		player.add_respect({1: 15, 2: 6, 3: 3}.get(place, 0))
	if is_instance_valid(player.current_vehicle):
		player.current_vehicle.hold_brake = false
	activity = ""
	stage = ""
	var hud: Node = _hud()
	if finished and place == 1:
		var id: String = String(data["id"])
		race_wins[id] = int(race_wins.get(id, 0)) + 1
		if hud != null and hud.has_method("show_mission_completed"):
			hud.call("show_mission_completed", "🥇 ҒОЛИБ! " + activity_title, prize)
	elif finished:
		if hud != null and hud.has_method("show_mission_completed"):
			hud.call("show_mission_completed", "Ҷойи %d — %s" % [place, activity_title], prize)
	elif hud != null and hud.has_method("show_mission_failed"):
		hud.call("show_mission_failed", reason)
	var refs: Array[WeakRef] = []
	for r in race_rivals:
		refs.append(weakref(r))
	race_rivals.clear()
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		for ref in refs:
			var r: VehicleController = ref.get_ref() as VehicleController
			if r != null and not r.is_controlled:
				r.queue_free()
	)
	_save()

func _update_checkpoint_visual(delta: float) -> void:
	var show: bool = activity == "race" and race_index < race_points.size()
	if show and not is_instance_valid(checkpoint_marker):
		checkpoint_marker = _make_marker(Vector3.ZERO, Color(1.0, 0.85, 0.15), "", "", 4.0, 7.0)
		checkpoint_marker.remove_from_group("activity_markers")
	if is_instance_valid(checkpoint_marker):
		checkpoint_marker.visible = show
		if show:
			checkpoint_marker.global_position = race_points[race_index]
			checkpoint_marker.rotation.y += delta

# ======================================================================
# 5. Телефон: паёмҳо, тамосҳо ва супоришҳо
# ======================================================================
func add_message(from: String, text: String, offer: Dictionary) -> void:
	messages.push_front({"from": from, "text": text, "offer": offer, "time": _clock_text()})
	if messages.size() > 20:
		messages.resize(20)
	unread += 1
	if phone != null and phone.has_method("on_new_message"):
		phone.call("on_new_message", from)

func _clock_text() -> String:
	var cycle: Node = get_tree().get_first_node_in_group("day_night")
	if cycle != null and "current_hour" in cycle:
		var h: float = float(cycle.current_hour)
		return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]
	var t: Dictionary = Time.get_time_dict_from_system()
	return "%02d:%02d" % [t["hour"], t["minute"]]

func _send_random_offer() -> void:
	if player == null:
		return
	var sender: String = SENDERS[randi() % SENDERS.size()]
	var roll: float = randf()
	if roll < 0.3:
		var dest: Vector3 = _random_road_point(player.global_position, 250.0, 700.0)
		var pay: int = randi_range(300, 700)
		add_message(sender, "Салом бародар! Бастаро ба ҷое, ки дар GPS нишон медиҳам, расонед. Мукофот %d смн." % pay,
			{"type": "delivery", "pos": dest, "reward": pay, "title": "📦 Бастаи " + sender})
	elif roll < 0.55:
		var dest2: Vector3 = _random_road_point(player.global_position, 250.0, 650.0)
		var pay2: int = randi_range(500, 1100)
		add_message(sender, "Ба ман мошин лозим аст — ҳар мошинро ба анбор биёред. Барои мошини солим %d смн медиҳам." % pay2,
			{"type": "car", "pos": dest2, "reward": pay2, "title": "🚗 Мошин барои " + sender})
	elif roll < 0.75:
		var dest3: Vector3 = _random_road_point(player.global_position, 200.0, 500.0)
		var pay3: int = randi_range(700, 1300)
		add_message(sender, "Авбошон маҳалли моро тарсонданд. Онҳоро пеш кунед — %d смн." % pay3,
			{"type": "hit", "pos": dest3, "reward": pay3, "title": "⚔️ Кумак ба " + sender})
	elif roll < 0.88 and not race_starts.is_empty():
		var race: Dictionary = race_starts[randi() % race_starts.size()]
		add_message("🏁 Пойгачӣ Фаррух", "Имшаб «%s»! Ҳаққи иштирок %d смн, ҷойи аввал %d смн. Ба GPS нигоҳ кунед." % [race["data"]["name"], int(race["data"]["fee"]), int(race["data"]["prize"])],
			{"type": "waypoint", "pos": race["pos"], "title": "Ҷои пойга"})
	else:
		for spot in property_spots:
			if not owned_properties.has(String(spot["data"]["id"])):
				add_message("🏠 Агенти амлок Нигина", "«%s» ба фурӯш аст — %d смн. Гараж ҳам дорад!" % [spot["data"]["name"], int(spot["data"]["price"])],
					{"type": "waypoint", "pos": spot["house"], "title": "Хона"})
				return
		add_message(sender, "Чӣ хел? Дар шаҳр ҳама дар бораи шумо гап мезананд 😎", {})

func accept_offer(index: int) -> void:
	if index < 0 or index >= messages.size():
		return
	var offer: Dictionary = messages[index].get("offer", {})
	if offer.is_empty():
		return
	if String(offer["type"]) == "waypoint":
		waypoint = offer["pos"]
		_hint("Нуқта дар GPS гузошта шуд")
		return
	if activity != "" or _story_mission_active():
		_hint("Аввал кори ҳозираро тамом кунед")
		return
	messages[index]["offer"] = {}
	contract = offer
	activity = "contract"
	activity_title = String(offer["title"])
	stage = "go"
	target = offer["pos"]
	reward = int(offer["reward"])
	waypoint = null
	var dist: float = _flat(player.global_position, target)
	timer = dist / 9.0 + 60.0
	_clear_job_marker()
	match String(offer["type"]):
		"delivery":
			job_marker = _make_marker(target, Color(1.0, 0.85, 0.2), "📦 Ҷои расондан", "📦", 2.5, 1.2)
		"car":
			job_marker = _make_marker(target, Color(1.0, 0.6, 0.2), "🚗 Анбор", "🚗", 3.2, 1.0)
		"hit":
			timer = dist / 9.0 + 180.0
			job_marker = _make_marker(target, Color(1.0, 0.25, 0.2), "⚔️ Авбошон", "⚔", 2.0, 1.0)
			contract_enemies.clear()
			for i in range(3):
				var e: Enemy = Enemy.new()
				e.name = "ContractEnemy%d" % i
				get_parent().add_child(e)
				e.global_position = _ground(target + Vector3(cos(i * 2.1), 0.0, sin(i * 2.1)) * 5.0) + Vector3.UP
				contract_enemies.append(e)
	_banner(activity_title, "Супориш қабул шуд! Ба нуқтаи GPS равед.")

func _update_contract(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		_end_contract(false, "Вақт тамом шуд.")
		return
	var dist: float = _flat(player.global_position, target)
	match String(contract.get("type", "")):
		"delivery":
			if dist < 7.0:
				_end_contract(true, "")
				return
		"car":
			if dist < 8.0:
				var v: VehicleController = player.current_vehicle
				if not is_instance_valid(v):
					_hint("Бо мошин биёед!")
				elif not v.catalog_vehicle_id.is_empty() or not v.job_type.is_empty():
					_hint("Мошини худатонро не — мошини дигарро биёред!")
				elif _speed() < 3.0:
					var health_ratio: float = v.vehicle_health / v.max_vehicle_health
					reward = int(float(reward) * clampf(health_ratio + 0.2, 0.4, 1.0))
					v.exit_vehicle()
					v.queue_free()
					_end_contract(true, "")
					return
		"hit":
			var alive: int = 0
			for e in contract_enemies:
				if is_instance_valid(e):
					alive += 1
			if alive == 0:
				_end_contract(true, "")
				return
	_update_status()

func _end_contract(success: bool, reason: String) -> void:
	_clear_job_marker()
	for e in contract_enemies:
		if is_instance_valid(e) and not success:
			e.queue_free()
	contract_enemies.clear()
	var hud: Node = _hud()
	if success:
		player.cash += reward
		player.add_respect(maxi(reward / 25, 4))
		if hud != null and hud.has_method("show_mission_completed"):
			hud.call("show_mission_completed", activity_title, reward)
		add_message(String(contract.get("title", "")), "Раҳмат! %d смн ба ҳисоби шумо гузаронида шуд." % reward, {})
	elif hud != null and hud.has_method("show_mission_failed"):
		hud.call("show_mission_failed", reason)
	contract = {}
	activity = ""
	stage = ""
	_save()

func call_contact(id: String) -> void:
	if player == null:
		return
	match id:
		"taxi_park":
			call_job_vehicle("taxi")
		"ambulance":
			call_job_vehicle("ambulance")
		"mechanic":
			for prop_id in garages:
				var list: Array = garages[prop_id]
				if not list.is_empty():
					if player.cash < 100:
						add_message("🔧 Механик Саид", "Барои овардан 100 смн лозим аст.", {})
						return
					player.cash -= 100
					var pos: Vector3 = _random_road_point(player.global_position, 10.0, 30.0)
					var car: VehicleController = _spawn_from_record(list.pop_front(), pos)
					garages[prop_id] = list
					waypoint = car.global_position
					for s in property_spots:
						_refresh_property_labels(s)
					add_message("🔧 Механик Саид", "Мошинатонро овардам. Дар GPS нишон додам.", {})
					_save()
					return
			add_message("🔧 Механик Саид", "Дар гаражи шумо мошин нест. Аввал хона харед ва мошинро ба гараж гузоред.", {})
		"police":
			if player.wanted_level <= 0:
				add_message("🚔 Милитсия 102", "Шумо дар қайди мо нестед. Роҳи сафед!", {})
				return
			var fine: int = 300 * player.wanted_level
			if player.cash < fine:
				add_message("🚔 Милитсия 102", "Ҷарима %d смн аст. Пули шумо намерасад!" % fine, {})
				return
			player.cash -= fine
			player.wanted_level = 0
			player.crime_cooldown_timer = 0.0
			add_message("🚔 Милитсия 102", "Ҷарима %d смн пардохт шуд. Ситораҳо пок шуданд." % fine, {})
		"racer":
			var best: Variant = null
			for entry in race_starts:
				if best == null or _flat(entry["pos"], player.global_position) < _flat(best, player.global_position):
					best = entry["pos"]
			waypoint = best
			add_message("🏁 Пойгачӣ Фаррух", "Ҷои пойгаи наздикро дар GPS гузоштам. Дар доираи гулобӣ бо мошин истед!", {})
		"realtor":
			var best_h: Variant = null
			for spot in property_spots:
				if owned_properties.has(String(spot["data"]["id"])):
					continue
				if best_h == null or _flat(spot["house"], player.global_position) < _flat(best_h, player.global_position):
					best_h = spot["house"]
			if best_h == null:
				add_message("🏠 Агенти амлок Нигина", "Шумо ҳамаи хонаҳоро харидед! 👑", {})
			else:
				waypoint = best_h
				add_message("🏠 Агенти амлок Нигина", "Хонаи наздикро дар GPS нишон додам.", {})

func get_status_lines() -> Array[String]:
	var lines: Array[String] = []
	if activity != "":
		lines.append("▶ Ҳозир: " + activity_title)
	else:
		lines.append("▶ Ҳозир кор нест")
	lines.append("🚖 Мусофирон: %d    🚑 Беморон: %d" % [taxi_fares, ambulance_patients])
	var wins: int = 0
	for k in race_wins:
		wins += int(race_wins[k])
	lines.append("🏁 Ғалаба дар пойга: %d" % wins)
	if owned_properties.is_empty():
		lines.append("🏠 Хона надоред")
	for id in owned_properties:
		var data: Dictionary = _property_data(id)
		lines.append("🏠 %s — гараж %d/%d" % [data.get("name", id), (garages.get(id, []) as Array).size(), int(data.get("slots", 0))])
	return lines

# ======================================================================
# Навсозии умумӣ
# ======================================================================
func _update_activity(delta: float) -> void:
	match activity:
		"taxi", "ambulance":
			_update_job(delta)
		"race":
			_update_race(delta)
		"contract":
			_update_contract(delta)
		_:
			_update_race_start(delta)
			if waypoint is Vector3 and _flat(player.global_position, waypoint) < 8.0:
				waypoint = null

func on_player_died_or_arrested() -> void:
	match activity:
		"taxi", "ambulance":
			_end_job("Кор қатъ шуд.", true)
		"race":
			_finish_race(false, "Пойга қатъ шуд.")
		"contract":
			_end_contract(false, "Супориш ноком шуд.")

func _save() -> void:
	if player != null:
		SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"), false)

func get_save_data() -> Dictionary:
	return {
		"properties": owned_properties.duplicate(),
		"garages": garages.duplicate(true),
		"taxi_fares": taxi_fares,
		"ambulance_patients": ambulance_patients,
		"race_wins": race_wins.duplicate(),
	}

func restore_save_data(data: Dictionary) -> void:
	owned_properties.clear()
	for id in data.get("properties", []):
		if not _property_data(String(id)).is_empty():
			owned_properties.append(String(id))
	garages = {}
	var g: Variant = data.get("garages", {})
	if g is Dictionary:
		for id in g:
			if g[id] is Array:
				garages[String(id)] = (g[id] as Array).duplicate(true)
	taxi_fares = int(data.get("taxi_fares", 0))
	ambulance_patients = int(data.get("ambulance_patients", 0))
	var w: Variant = data.get("race_wins", {})
	race_wins = (w as Dictionary).duplicate() if w is Dictionary else {}
	for spot in property_spots:
		_refresh_property_labels(spot)
