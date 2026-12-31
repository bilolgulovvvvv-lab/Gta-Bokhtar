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
	{"id": "gullwing", "name": "Gullwing Supercar", "price": 4200, "model": "res://Gameplay/Vehicles/gullwing-door-supercar.glb", "respect": 100},
	{"id": "gt_racer", "name": "GT Racer", "price": 5000, "model": "res://Gameplay/Vehicles/gt-race-car.glb", "respect": 100},
	{"id": "supra", "name": "Toyota Supra", "price": 6500, "model": "res://Gameplay/Vehicles/2025_kuhl_racing_a90_gr_supra_spec-d.glb", "respect": 300},
	{"id": "porsche_911", "name": "Porsche 911", "price": 8000, "model": "res://Gameplay/Vehicles/free_porsche_911_carrera_4s.glb", "respect": 300},
	{"id": "mclaren_f1", "name": "McLaren F1", "price": 12000, "model": "res://Gameplay/Vehicles/mclaren_f1_1993_by_alex.ka..glb", "respect": 800},
	{"id": "spy_hypersport", "name": "Spy Hypersport", "price": 15000, "model": "res://Gameplay/Vehicles/spy-hypersport.glb", "respect": 1800},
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
		"🚘 ФУРӮШГОҲИ МОШИНҲО",
		Vector3(31.5, 0.2, 14.0)
	)
	_build_shop_marker(dealership, Color(0.95, 0.72, 0.18))
	shops.append(dealership)

func _build_shop_marker(shop: ShopLocation, color: Color) -> void:
	var root: Node3D = Node3D.new()
	root.name = "ShopMarker_" + str(shop.type)
	root.position = shop.position
	add_child(root)
	root.add_to_group("shop_markers")
	shop.root = root

	# Сутуни равшани 3D (Cylinder marker)
	var cyl: MeshInstance3D = MeshInstance3D.new()
	var cyl_mesh: CylinderMesh = CylinderMesh.new()
	cyl_mesh.top_radius = 1.15
	cyl_mesh.bottom_radius = 1.15
	cyl_mesh.height = 2.6
	cyl.mesh = cyl_mesh
	cyl.position.y = 1.3

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.2
	cyl.material_override = mat
	root.add_child(cyl)
	shop.beacon_mesh = cyl

	# Равшании шабона
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 6.0
	light.position.y = 1.8
	root.add_child(light)
	shop.beacon_light = light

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
