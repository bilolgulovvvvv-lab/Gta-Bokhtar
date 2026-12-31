extends Node3D
class_name ShopManager

# GTA-BOKHTAR
# Gameplay/Economy/ShopManager.gd
# Системаи тиҷорат ва дӯконҳои шаҳри Бохтар (Аслиҳа, Автоусто ва Ошхона)

enum ShopType {
	GUN_SHOP,
	PAY_N_SPRAY,
	FOOD_CHAIKHANA,
	SAFE_HOUSE,
	GARAGE_PROPERTY
}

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

const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")

var shops: Array[ShopLocation] = []
var player: PlayerController
var active_shop: ShopLocation = null
var current_rotation: float = 0.0
var personal_car: VehicleController = null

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
		Vector3(18.0, 0.2, -10.0)
	)
	_build_shop_marker(food, Color(0.2, 0.85, 0.3))
	shops.append(food)

	# 4. Хонаи шахсӣ (Safe House)
	var safehouse = ShopLocation.new(
		ShopType.SAFE_HOUSE,
		"🏠 ХОНАИ ШАХСӢ (SAFE HOUSE)",
		Vector3(28.0, 0.2, 16.0)
	)
	_build_shop_marker(safehouse, Color(1.0, 0.85, 0.2))
	shops.append(safehouse)

	# 5. Гаражи шахсӣ (Personal Garage)
	var personal_garage = ShopLocation.new(
		ShopType.GARAGE_PROPERTY,
		"🚘 ГАРАЖИ ШАХСӢ (PERSONAL GARAGE)",
		Vector3(35.0, 0.2, 16.0)
	)
	_build_shop_marker(personal_garage, Color(0.65, 0.35, 0.95))
	shops.append(personal_garage)

func _build_shop_marker(shop: ShopLocation, color: Color) -> void:
	var root: Node3D = Node3D.new()
	root.name = "ShopMarker_" + str(shop.type)
	root.position = shop.position
	add_child(root)
	shop.root = root

	# Сутуни равшани 3D (Cylinder marker)
	var cyl: MeshInstance3D = MeshInstance3D.new()
	var cyl_mesh: CylinderMesh = CylinderMesh.new()
	cyl_mesh.top_radius = 1.9
	cyl_mesh.bottom_radius = 1.9
	cyl_mesh.height = 3.2
	cyl.mesh = cyl_mesh
	cyl.position.y = 1.6

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	cyl.material_override = mat
	root.add_child(cyl)
	shop.beacon_mesh = cyl

	# Равшании шабона
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.5
	light.omni_range = 10.0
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

	var player_pos: Vector3 = player.current_vehicle.global_position if is_instance_valid(player.current_vehicle) else player.global_position
	var nearest: ShopLocation = null
	var min_dist: float = 4.2
	for s in shops:
		var dist: float = player_pos.distance_to(s.position)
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
				hud.call("set_shop_prompt", false, "", -1)

# Харид дар Дӯкони Аслиҳа
func buy_gun_item(item_id: int) -> bool:
	if player == null: return false
	match item_id:
		0: # 30 тири пистолет ($50)
			if player.cash >= 50:
				player.cash -= 50
				player.add_ammo(PlayerController.WeaponType.PISTOL, 30)
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
		1: # Автомати AK-47 бо 90 тир ($750)
			if player.cash >= 750:
				player.cash -= 750
				player.add_ammo(PlayerController.WeaponType.AK47, 90)
				player.set_weapon(PlayerController.WeaponType.AK47)
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
		2: # Дробовик бо 25 тир ($450)
			if player.cash >= 450:
				player.cash -= 450
				player.add_ammo(PlayerController.WeaponType.SHOTGUN, 25)
				player.set_weapon(PlayerController.WeaponType.SHOTGUN)
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
		3: # Бронежилет 100% ($200)
			if player.cash >= 200:
				player.cash -= 200
				player.armor = 100.0
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
	return false

# Харид дар Таъмиргоҳ (Pay 'n' Spray)
func buy_garage_service() -> bool:
	if player == null: return false
	var cost: int = 150
	if player.cash >= cost:
		player.cash -= cost
		player.wanted_level = 0 # Тоза кардани ситораҳои милитсия!
		if is_instance_valid(player.current_vehicle):
			player.current_vehicle.repair_and_respray()
		SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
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
				player.stamina = player.max_stamina
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
		1: # Оши палав ($45) -> 100% Health
			if player.cash >= 45:
				player.cash -= 45
				player.health = player.max_health
				player.stamina = player.max_stamina
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
		2: # Чойи кабуд ($8) -> +20 Armor
			if player.cash >= 8:
				player.cash -= 8
				player.armor = minf(100.0, player.armor + 20.0)
				player.stamina = minf(player.max_stamina, player.stamina + 40.0)
				SaveManager.save_game(player, get_tree().get_first_node_in_group("mission_manager"))
				return true
	return false

# Амалиёт дар Хонаи Шахсӣ (Safe House)
func buy_safehouse_action(action_id: int) -> bool:
	if player == null: return false
	var mm: Node = get_tree().get_first_node_in_group("mission_manager")
	if not player.owns_safehouse:
		if action_id == 0 and player.cash >= 1500:
			player.cash -= 1500
			player.owns_safehouse = true
			player.add_respect(250)
			SaveManager.save_game(player, mm)
			return true
		return false

	match action_id:
		1: # Истироҳат, пур кардани ҷону қувват ва захира
			player.health = player.max_health
			player.stamina = player.max_stamina
			player.wanted_level = 0
			var dnc: Node = get_parent().get_node_or_null("DayNightCycle")
			if dnc != null and "time_of_day" in dnc:
				dnc.time_of_day = fmod(float(dnc.time_of_day) + 0.25, 1.0)
			SaveManager.save_game(player, mm)
			return true
		2: # Иваз кардани либос
			player.apply_outfit(player.outfit_index + 1)
			SaveManager.save_game(player, mm)
			return true
	return false

# Амалиёт дар Гаражи Шахсӣ (Personal Garage)
func buy_garage_action(action_id: int) -> bool:
	if player == null: return false
	var mm: Node = get_tree().get_first_node_in_group("mission_manager")
	if not player.owns_garage:
		if action_id == 0 and player.cash >= 1000:
			player.cash -= 1000
			player.owns_garage = true
			player.add_respect(150)
			SaveManager.save_game(player, mm)
			return true
		return false

	match action_id:
		1: # Овардани Суперкари шахсӣ
			var spawn_pos: Vector3 = Vector3(35.0, 1.2, 22.0)
			if not is_instance_valid(personal_car):
				personal_car = VehicleControllerScript.new()
				personal_car.name = "PersonalSupercar"
				personal_car.model_resource_path = "res://Gameplay/Vehicles/gullwing-door-supercar.glb"
				personal_car.ai_traffic_enabled = false
				personal_car.engine_power = 2800.0
				personal_car.position = spawn_pos
				get_parent().add_child(personal_car)
			else:
				personal_car.global_position = spawn_pos
				personal_car.linear_velocity = Vector3.ZERO
				personal_car.angular_velocity = Vector3.ZERO
				personal_car.rotation = Vector3.ZERO
			return true
		2: # Таъмири ройгон дар гараж
			if is_instance_valid(player.current_vehicle):
				player.current_vehicle.repair_and_respray()
				return true
	return false
