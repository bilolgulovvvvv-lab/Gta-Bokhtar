extends Node3D
class_name ShopManager

# GTA-BOKHTAR
# Gameplay/Economy/ShopManager.gd
# Системаи тиҷорат ва дӯконҳои шаҳри Бохтар (Аслиҳа, Автоусто ва Ошхона)

enum ShopType {
	GUN_SHOP,
	PAY_N_SPRAY,
	FOOD_CHAIKHANA,
	CAR_DEALERSHIP
}

const VEHICLE_CATALOG: Array[Dictionary] = [
	{"id": "bokhtar_sedan", "name": "Bokhtar Sedan", "price": 1500, "model": "res://Gameplay/Vehicles/realistic-modern-car.glb"},
	{"id": "red_sport", "name": "Red Sport", "price": 2600, "model": "res://Gameplay/Vehicles/red-sports-car.glb"},
	{"id": "black_sport", "name": "Black Sport", "price": 2800, "model": "res://Gameplay/Vehicles/black-sports-car.glb"},
	# Gullwing дар фурӯш нест: дараш дар GLB кушода сохта шудааст, GLB-и дари пӯшида лозим
	{"id": "gt_racer", "name": "GT Racer", "price": 5000, "model": "res://Gameplay/Vehicles/gt-race-car.glb", "respect": 100},
	{"id": "supra", "name": "Toyota Supra", "price": 6500, "model": "res://Gameplay/Vehicles/2025_kuhl_racing_a90_gr_supra_spec-d.glb", "respect": 300},
	{"id": "porsche_911", "name": "Porsche 911", "price": 8000, "model": "res://Gameplay/Vehicles/free_porsche_911_carrera_4s.glb", "respect": 300},
	{"id": "mclaren_f1", "name": "McLaren F1", "price": 12000, "model": "res://Gameplay/Vehicles/mclaren_f1_1993_by_alex.ka..glb", "respect": 800},
	{"id": "spy_hypersport", "name": "Spy Hypersport", "price": 15000, "model": "res://Gameplay/Vehicles/spy-hypersport.glb", "respect": 1800},
	{"id": "luxury_suv", "name": "Luxury SUV", "price": 9000, "model": "res://Gameplay/Vehicles/Cars10/luxury_suv.glb"},
	{"id": "sports_coupe", "name": "Sports Coupe", "price": 11000, "model": "res://Gameplay/Vehicles/Cars10/sports_coupe.glb"},
	{"id": "sport_sedan", "name": "Sport Sedan", "price": 7000, "model": "res://Gameplay/Vehicles/Cars10/sport_sedan.glb"},
	{"id": "limousine", "name": "Limousine", "price": 16000, "model": "res://Gameplay/Vehicles/Cars10/limousine.glb"},
	{"id": "off_roader", "name": "Off-Roader", "price": 8500, "model": "res://Gameplay/Vehicles/Cars10/off_roader.glb"},
	{"id": "grand_tourer", "name": "Grand Tourer", "price": 13000, "model": "res://Gameplay/Vehicles/Cars10/grand_tourer.glb"},
	{"id": "executive_sedan", "name": "Executive Sedan", "price": 9500, "model": "res://Gameplay/Vehicles/Cars10/executive_sedan.glb"},
	{"id": "electric_fastback", "name": "Electric Fastback", "price": 10000, "model": "res://Gameplay/Vehicles/Cars10/electric_fastback.glb"},
	{"id": "hot_hatchback", "name": "Hot Hatchback", "price": 6000, "model": "res://Gameplay/Vehicles/Cars10/hot_hatchback.glb"},
	{"id": "muscle_coupe", "name": "Muscle Coupe", "price": 10500, "model": "res://Gameplay/Vehicles/Cars10/muscle_coupe.glb"},
]

class ShopLocation:
	var type: ShopType
	var name: String
	var position: Vector3
	var root: Node3D
	var beacon_light: OmniLight3D
	var beacon_mesh: MeshInstance3D

	func _init(t: ShopType, n: String, pos: Vector3):
		type = t
		name = n
		position = pos

var shops: Array[ShopLocation] = []
var player: PlayerController
var active_shop: ShopLocation = null
var current_rotation: float = 0.0

func _ready() -> void:
	add_to_group("shop_manager")
	_setup_shops()

func _setup_shops() -> void:
	# 1. Дӯкони Аслиҳа (Ammu-Nation)
	var gun_shop = ShopLocation.new(
		ShopType.GUN_SHOP,
		"🔫 ДӮКОНИ АСЛИҲА (AMMU-NATION)",
		Vector3(-14.0, 0.2, 12.0)
	)
	_build_shop_marker(gun_shop, Color(0.95, 0.45, 0.1))
	shops.append(gun_shop)

	# 2. Таъмиргоҳ ва Рангкунӣ (Pay 'n' Spray)
	var garage = ShopLocation.new(
		ShopType.PAY_N_SPRAY,
		"🚗 АВТОУСТО ВА РАНГКУНӢ (PAY 'N' SPRAY)",
		Vector3(-24.0, 0.2, -18.0)
	)
	_build_shop_marker(garage, Color(0.15, 0.75, 0.95))
	shops.append(garage)

	# 3. Ошхонаи Миллӣ (Chaikhana)
	var food = ShopLocation.new(
		ShopType.FOOD_CHAIKHANA,
		"🥟 ОШХОНАИ МИЛЛИИ БОХТАР (CHAIKHANA)",
		Vector3(20.5, 0.2, -10.0)
	)
	_build_shop_marker(food, Color(0.2, 0.85, 0.3))
	shops.append(food)

	var dealership = ShopLocation.new(
		ShopType.CAR_DEALERSHIP,
		"🚘 МОШИНБОЗОР",
		Vector3(56.0, 0.2, 20.0) # даромадгоҳи шимолии майдон аз кӯчаи кундаланг
	)
	_build_shop_marker(dealership, Color(0.95, 0.72, 0.18))
	shops.append(dealership)
	_build_car_market()

# МОШИНБОЗОР (фармони Geniye 2026-12-31): майдони асфалтӣ дар замини
# холӣ шарқи хиёбон (x 43..69, z 18..42 — дар роҳ не, қатори биноҳо
# x≈37.5-ро намепӯшонад), қатори мошинҳои фурӯшӣ бо лавҳаи нарх,
# лавҳаи калон, панҷара бо даромадгоҳ ва одамони тамошобин.
# Харид — ҳамон менюи CAR_DEALERSHIP (buy_vehicle), витрина қулф аст.
const MARKET_CENTRE := Vector3(56.0, 0.0, 30.0)

func _market_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rough: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _market_label(parent: Node3D, text: String, pos: Vector3, font: int, color: Color) -> Label3D:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = font
	lab.pixel_size = 0.01
	lab.modulate = color
	lab.outline_size = 12
	lab.outline_modulate = Color(0.05, 0.05, 0.08)
	lab.position = pos
	lab.rotation.y = PI # рӯ ба шимол, ба кӯчаи кундаланг ва даромадгоҳ
	parent.add_child(lab)
	return lab

func _build_car_market() -> void:
	var root := Node3D.new()
	root.name = "CarMarket"
	add_child(root)
	var gy: float = WorldUtil.ground_height(get_world_3d(), MARKET_CENTRE + Vector3(0, 2, 0), 0.0)
	if gy > 1.6 or gy < -1.0:
		gy = 0.0
	# Майдон, роҳи даромад аз кӯчаи кундаланг (z=12) ва хатҳои ҷой
	_market_box(root, MARKET_CENTRE + Vector3(0, gy + 0.06, 0), Vector3(26.0, 0.12, 24.0), Color(0.16, 0.16, 0.18))
	_market_box(root, Vector3(56.0, gy + 0.05, 15.2), Vector3(8.0, 0.1, 5.6), Color(0.16, 0.16, 0.18))
	# Кӯчаи кундаланг аз хиёбон (тротуари шарқӣ x=32.5) то даромадгоҳ:
	# пеш даромадгоҳ ба алаф мерасид, роҳ набуд. Асфалт z 8.5..15.5,
	# тротуарҳо дар ҳар ду канор, ҷанубӣ то даромадгоҳ (x=52) қатъ мешавад.
	_market_box(root, Vector3(46.25, gy + 0.05, 12.0), Vector3(27.5, 0.1, 7.0), Color(0.16, 0.16, 0.18))
	_market_box(root, Vector3(46.25, gy + 0.07, 7.0), Vector3(27.5, 0.14, 3.0), Color(0.72, 0.70, 0.66))
	_market_box(root, Vector3(42.25, gy + 0.07, 17.0), Vector3(19.5, 0.14, 3.0), Color(0.72, 0.70, 0.66))
	for dash_x in range(35, 59, 4):
		_market_box(root, Vector3(float(dash_x), gy + 0.11, 12.0),
			Vector3(2.0, 0.02, 0.18), Color(0.92, 0.92, 0.9))
	for lx in [-4.0, 4.0]:
		_market_box(root, MARKET_CENTRE + Vector3(lx, gy + 0.13, 0),
			Vector3(0.18, 0.02, 20.0), Color(0.92, 0.92, 0.9))
	# Панҷараи паст гирди майдон, шимол — даромадгоҳи кушод дар мобайн
	var fence := Color(0.55, 0.58, 0.62)
	_market_box(root, MARKET_CENTRE + Vector3(13.0, gy + 0.55, 0), Vector3(0.15, 1.1, 24.0), fence, 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(-13.0, gy + 0.55, 0), Vector3(0.15, 1.1, 24.0), fence, 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(0, gy + 0.55, 12.0), Vector3(26.0, 1.1, 0.15), fence, 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(-8.5, gy + 0.55, -12.0), Vector3(9.0, 1.1, 0.15), fence, 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(8.5, gy + 0.55, -12.0), Vector3(9.0, 1.1, 0.15), fence, 0.5)
	# Лавҳаи калон болои даромадгоҳи шимолӣ, аз кӯча дида мешавад
	_market_box(root, MARKET_CENTRE + Vector3(-4.2, gy + 2.6, -12.0), Vector3(0.35, 5.2, 0.35), Color(0.2, 0.2, 0.24), 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(4.2, gy + 2.6, -12.0), Vector3(0.35, 5.2, 0.35), Color(0.2, 0.2, 0.24), 0.5)
	_market_box(root, MARKET_CENTRE + Vector3(0, gy + 5.6, -12.0), Vector3(10.5, 1.7, 0.4), Color(0.08, 0.28, 0.55), 0.6)
	_market_label(root, "МОШИНБОЗОР", MARKET_CENTRE + Vector3(0, gy + 5.6, -12.45), 110, Color(1.0, 0.85, 0.25))
	# 10 мошини фурӯшӣ дар ду қатор (кӯҳна + нав, бе иваз), нарх пеши ҳар кадом
	var shown: int = 0
	var market_idx: Array[int] = [0, 1, 8, 9, 10, 11, 12, 13, 14, 15]
	for row in range(2):
		for col in range(5):
			var entry: Dictionary = VEHICLE_CATALOG[market_idx[shown]]
			var car_pos := MARKET_CENTRE + Vector3(-10.4 + float(col) * 5.2, gy + 0.75, -5.0 + float(row) * 11.0)
			var car := VehicleController.new()
			car.name = "MarketCar_" + String(entry["id"])
			car.catalog_vehicle_id = String(entry["id"])
			car.model_resource_path = String(entry["model"])
			car.ai_traffic_enabled = false
			car.for_sale = true
			car.freeze = true
			get_parent().add_child(car)
			car.global_position = car_pos
			car.rotation.y = 0.0
			_market_box(root, car_pos + Vector3(0, -0.1, -3.4), Vector3(0.14, 1.3, 0.14), Color(0.2, 0.2, 0.24), 0.5)
			_market_box(root, car_pos + Vector3(0, 0.65, -3.4), Vector3(4.6, 1.3, 0.1), Color(0.95, 0.94, 0.9), 0.7)
			_market_label(root, "%s\n%d смн" % [entry["name"], int(entry["price"])],
				car_pos + Vector3(0, 0.65, -3.5), 56, Color(0.1, 0.12, 0.2))
			shown += 1
	# Одамони тамошобин танҳо дар майдон мегарданд
	for i in range(4):
		var ped := Pedestrian.new()
		ped.name = "MarketVisitor%d" % i
		ped.home_area = Rect2(MARKET_CENTRE.x - 10.0, MARKET_CENTRE.z - 9.0, 20.0, 18.0)
		get_parent().add_child(ped)
		ped.global_position = MARKET_CENTRE + Vector3(-9.0 + float(i) * 5.0, gy + 1.0, -7.0 + float(i % 2) * 13.0)
	print("CAR_MARKET cars=", shown, " ground_y=", gy)

func _build_shop_marker(shop: ShopLocation, color: Color) -> void:
	var root: Node3D = Node3D.new()
	root.name = "ShopMarker_" + str(shop.type)
	root.position = shop.position
	add_child(root)
	root.add_to_group("shop_markers")
	shop.root = root

	# Маркери ранга/сутун НЕСТ (қоидаи Geniye): танҳо нуқта барои
	# миникарта ва prompt мемонад, мағоза аз лавҳааш шинохта мешавад.
	shop.beacon_mesh = null
	shop.beacon_light = null

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
		return

	current_rotation += delta * 2.0
	for s in shops:
		if s.beacon_mesh != null:
			s.beacon_mesh.rotation.y = current_rotation

	var nearest: ShopLocation = null
	var min_dist: float = 3.8
	for s in shops:
		var dist: float = player.global_position.distance_to(s.position)
		if dist < min_dist:
			min_dist = dist
			nearest = s

	if nearest != active_shop:
		active_shop = nearest
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		if hud != null and hud.has_method("set_shop_prompt"):
			if active_shop != null:
				hud.call("set_shop_prompt", true, active_shop.name, int(active_shop.type))
			else:
				hud.call("set_shop_prompt", false, "", 0)

# Харид дар Дӯкони Аслиҳа
func buy_gun_item(item_id: int) -> bool:
	if player == null: return false
	match item_id:
		0: # 30 тири пистолет ($50)
			if player.cash >= 50:
				player.cash -= 50
				player.add_ammo(PlayerController.WeaponType.PISTOL, 30)
				_save_progress()
				return true
		1: # Автомати AK-47 бо 90 тир ($750)
			if player.cash >= 750:
				player.cash -= 750
				player.add_ammo(PlayerController.WeaponType.AK47, 90)
				player.set_weapon(PlayerController.WeaponType.AK47)
				_save_progress()
				return true
		2: # Дробовик бо 25 тир ($450)
			if player.cash >= 450:
				player.cash -= 450
				player.add_ammo(PlayerController.WeaponType.SHOTGUN, 25)
				player.set_weapon(PlayerController.WeaponType.SHOTGUN)
				_save_progress()
				return true
		4: # SNIPER GLB
			if player.cash >= 1800:
				player.cash -= 1800
				player.add_ammo(PlayerController.WeaponType.SNIPER, 20)
				player.set_weapon(PlayerController.WeaponType.SNIPER)
				_save_progress()
				return true
		5: # ENERGY_SHOTGUN GLB
			if player.cash >= 1400:
				player.cash -= 1400
				player.add_ammo(PlayerController.WeaponType.ENERGY_SHOTGUN, 24)
				player.set_weapon(PlayerController.WeaponType.ENERGY_SHOTGUN)
				_save_progress()
				return true
		6: # FREEZE_GUN GLB
			if player.cash >= 1200:
				player.cash -= 1200
				player.add_ammo(PlayerController.WeaponType.FREEZE_GUN, 40)
				player.set_weapon(PlayerController.WeaponType.FREEZE_GUN)
				_save_progress()
				return true
		7: # RAIL_GUN GLB
			if player.cash >= 3000:
				player.cash -= 3000
				player.add_ammo(PlayerController.WeaponType.RAIL_GUN, 12)
				player.set_weapon(PlayerController.WeaponType.RAIL_GUN)
				_save_progress()
				return true
		8: # ROTARY_GUN GLB
			if player.cash >= 2500:
				player.cash -= 2500
				player.add_ammo(PlayerController.WeaponType.ROTARY_GUN, 300)
				player.set_weapon(PlayerController.WeaponType.ROTARY_GUN)
				_save_progress()
				return true
		3: # Бронежилет 100% ($200)
			if player.cash >= 200:
				player.cash -= 200
				player.armor = 100.0
				_save_progress()
				return true
	return false

# Харид дар Таъмиргоҳ (Pay 'n' Spray)
func buy_garage_service() -> bool:
	if player == null: return false
	var cost: int = 150
	if player.cash >= cost:
		player.cash -= cost
		player.wanted_level = 0 # Тоза кардани ситораҳои милитсия!
		player.crime_cooldown_timer = 0.0
		if player.current_vehicle != null:
			# Таъмир ва рангкунии тасодуфии мошин
			var colors: Array[Color] = [Color.RED, Color.DODGER_BLUE, Color.GOLD, Color.WEB_GREEN, Color.WHITE, Color.BLACK]
			var rnd_col: Color = colors[randi() % colors.size()]
			var body_mesh: MeshInstance3D = player.current_vehicle.get_node_or_null("VehicleModel/Body") as MeshInstance3D
			if body_mesh != null and body_mesh.material_override is StandardMaterial3D:
				# Нусхаи нави материал, то мошинҳои дигар ранг иваз накунанд
				var paint: StandardMaterial3D = (body_mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
				paint.albedo_color = rnd_col
				body_mesh.material_override = paint
		_save_progress()
		return true
	return false

# Харид дар Ошхона (Food)
func buy_food_item(item_id: int) -> bool:
	if player == null: return false
	match item_id:
		0: # Самбӯса ($15) -> +35 Health
			if player.cash >= 15:
				player.cash -= 15
				player.health = minf(player.max_health, player.health + 35.0)
				_save_progress()
				return true
		1: # Оши палав ($45) -> 100% Health
			if player.cash >= 45:
				player.cash -= 45
				player.health = player.max_health
				_save_progress()
				return true
		2: # Чойи кабуд ($8) -> +20 Armor
			if player.cash >= 8:
				player.cash -= 8
				player.armor = minf(100.0, player.armor + 20.0)
				_save_progress()
				return true
	return false

func buy_vehicle(vehicle_id: String) -> bool:
	if not is_instance_valid(player) or player.owned_vehicle_ids.has(vehicle_id):
		return false

	var entry: Dictionary = _get_vehicle_entry(vehicle_id)
	if entry.is_empty():
		return false
	var price: int = int(entry["price"])
	if player.respect < int(entry.get("respect", 0)):
		return false
	if player.cash < price:
		return false

	player.cash -= price
	player.owned_vehicle_ids.append(vehicle_id)
	player.set_meta("has_car_docs", true) # харид бо ҳуҷҷати мошин
	_spawn_owned_vehicle(vehicle_id, player.global_position + Vector3(3.0, -0.5, 1.0))
	_save_progress()
	return true

func restore_owned_vehicles() -> void:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
	if not is_instance_valid(player):
		return

	var parking_position: Vector3 = player.global_position + Vector3(3.0, -0.5, 1.0)
	var activity_mgr: Node = get_tree().get_first_node_in_group("activity_manager")
	for vehicle_id in player.owned_vehicle_ids:
		# Мошинҳое, ки дар гараж ҳастанд, дар кӯча пайдо намешаванд
		if activity_mgr != null and activity_mgr.has_method("is_catalog_in_garage") and bool(activity_mgr.call("is_catalog_in_garage", vehicle_id)):
			continue
		var already_spawned: bool = false
		for vehicle in get_tree().get_nodes_in_group("drivable"):
			if vehicle is VehicleController and vehicle.catalog_vehicle_id == vehicle_id:
				already_spawned = true
				break
		if not already_spawned:
			_spawn_owned_vehicle(vehicle_id, parking_position)
			parking_position.x += 3.0

static func is_vehicle_id_valid(vehicle_id: String) -> bool:
	return not _get_vehicle_entry(vehicle_id).is_empty()

static func _get_vehicle_entry(vehicle_id: String) -> Dictionary:
	for entry in VEHICLE_CATALOG:
		if String(entry["id"]) == vehicle_id:
			return entry
	return {}

func _spawn_owned_vehicle(vehicle_id: String, spawn_position: Vector3) -> void:
	var entry: Dictionary = _get_vehicle_entry(vehicle_id)
	if entry.is_empty():
		return
	var vehicle: VehicleController = VehicleController.new()
	vehicle.name = "OwnedVehicle_" + vehicle_id
	vehicle.catalog_vehicle_id = vehicle_id
	vehicle.model_resource_path = String(entry["model"])
	vehicle.ai_traffic_enabled = false
	vehicle.plate_text = WorldUtil.format_tajik_plate(String(MainMenu.get_setting("plate", WorldUtil.DEFAULT_PLATE)))
	get_parent().add_child(vehicle)
	vehicle.global_position = spawn_position

func _save_progress() -> void:
	var mission_manager: Node = get_tree().get_first_node_in_group("mission_manager")
	SaveManager.save_game(player, mission_manager)
