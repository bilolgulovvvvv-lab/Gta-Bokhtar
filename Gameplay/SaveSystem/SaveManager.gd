extends Node
class_name SaveManager

# GTA-BOKHTAR
# Gameplay/SaveSystem/SaveManager.gd
# Системаи сабт ва боркунии пешрафти бозӣ (Save & Load System)

const SAVE_FILE_PATH: String = "user://gta_bokhtar_save.json" # файли кӯҳна, то аккаунтҳо

# Аккаунтҳо (фармони Geniye 2026-12-31): GUEST — ҳеҷ чиз сохранит намешавад.
# Google/Facebook/VK/Twitter — ҳар кадом файли ҷудо дар телефон (user://),
# бо ҳамон аккаунт дароӣ, чизҳоят бармегарданд. Сохранит дар худи аккаунт
# (облако) баъд мешавад: калиди разработчик ва сервер лозим, қалбакӣ не.
const ACCOUNTS: Dictionary = {
	"guest": "GUEST",
	"google": "Google",
	"facebook": "Facebook",
	"vk": "VK",
	"twitter": "Twitter",
}
static var current_account: String = "guest"

static func set_account(account_id: String) -> void:
	current_account = account_id if ACCOUNTS.has(account_id) else "guest"
	# Пешрафти кӯҳна (пеш аз аккаунтҳо) ба аввалин аккаунти интихобшуда мегузарад
	if not is_guest() and not FileAccess.file_exists(save_path()) and FileAccess.file_exists(SAVE_FILE_PATH):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_FILE_PATH), ProjectSettings.globalize_path(save_path()))

static func is_guest() -> bool:
	return current_account == "guest"

static func account_label() -> String:
	return String(ACCOUNTS.get(current_account, "GUEST"))

static func save_path() -> String:
	return "" if is_guest() else "user://gta_bokhtar_save_%s.json" % current_account

static func has_save_file() -> bool:
	return not is_guest() and FileAccess.file_exists(save_path())

static func delete_save_file() -> void:
	if has_save_file():
		var error: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))
		if error != OK:
			push_error("Хатогӣ ҳангоми нест кардани файли сабти бозӣ: %d" % error)

static func save_game(player: PlayerController, mission_mgr: Node = null, show_notification: bool = true) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if is_guest():
		# GUEST: ҳеҷ чиз навишта намешавад
		if show_notification:
			var guest_hud: Node = player.get_tree().get_first_node_in_group("mobile_hud")
			if guest_hud != null and guest_hud.has_method("show_radio_banner"):
				guest_hud.call("show_radio_banner", "GUEST", "Guest — сохранит намешавад")
		return false

	var save_dict: Dictionary = {
		"version": "1.0",
		"account": current_account,
		"timestamp": Time.get_datetime_string_from_system(),
		"player": {
			"cash": player.cash,
			"stamina": player.stamina,
			"respect": player.respect,
			"health": player.health,
			"armor": player.armor,
			"wanted_level": player.wanted_level,
			"current_weapon": int(player.current_weapon),
			"weapon_ammo": {
				"0": player.weapon_ammo.get(PlayerController.WeaponType.FISTS, 999),
				"1": player.weapon_ammo.get(PlayerController.WeaponType.PISTOL, 60),
				"2": player.weapon_ammo.get(PlayerController.WeaponType.AK47, 180),
				"3": player.weapon_ammo.get(PlayerController.WeaponType.SHOTGUN, 30)
			},
			"position_x": player.global_position.x,
			"position_y": player.global_position.y,
			"position_z": player.global_position.z,
			"country": String(player.get_meta("country", "БОХТАР • ТОҶИКИСТОН")),
			"has_passport": bool(player.get_meta("has_passport", false)),
			"passport_number": String(player.get_meta("passport_number", "")),
			"has_car_docs": bool(player.get_meta("has_car_docs", false)),
			"owned_vehicles": player.owned_vehicle_ids.duplicate()
		},
		"missions": {
			# Рақами миссияи навбатӣ 1..100 (101 = ҳикоя тамом); фаъол бошад — ҳамон рақам
			"mission_number": clampi(int(mission_mgr.current_mission) if (mission_mgr != null and bool(mission_mgr.mission_active)) else (int(mission_mgr.next_mission) if (mission_mgr != null and "next_mission" in mission_mgr) else 1), 1, 101),
			"current_mission": int(mission_mgr.current_mission) if (mission_mgr != null and "current_mission" in mission_mgr) else 0,
			"mission_active": bool(mission_mgr.mission_active) if (mission_mgr != null and "mission_active" in mission_mgr) else false,
			"mission_timer": float(mission_mgr.mission_timer) if (mission_mgr != null and "mission_timer" in mission_mgr) else 0.0,
			"story_complete": bool(mission_mgr.story_complete) if (mission_mgr != null and "story_complete" in mission_mgr) else false,
			"endless_level": int(mission_mgr.endless_level) if (mission_mgr != null and "endless_level" in mission_mgr) else 0
		}
	}
	var activity_mgr: Node = player.get_tree().get_first_node_in_group("activity_manager")
	if activity_mgr != null and activity_mgr.has_method("get_save_data"):
		save_dict["activities"] = activity_mgr.call("get_save_data")

	var json_string: String = JSON.stringify(save_dict, "\t")
	var file: FileAccess = FileAccess.open(save_path(), FileAccess.WRITE)
	if file == null:
		push_error("Хатогӣ ҳангоми сохтани файли сабти бозӣ: %d" % FileAccess.get_open_error())
		return false

	file.store_string(json_string)
	file.close()

	if show_notification:
		var hud: Node = player.get_tree().get_first_node_in_group("mobile_hud")
		if hud != null and hud.has_method("show_radio_banner"):
			hud.call("show_radio_banner", "💾 ЗАХИРАИ БОЗӢ", "Дар аккаунти %s (телефон) сабт шуд!" % account_label())
	return true

static func load_game(player: PlayerController, mission_mgr: Node = null) -> bool:
	if not has_save_file() or player == null or not is_instance_valid(player):
		return false

	var file: FileAccess = FileAccess.open(save_path(), FileAccess.READ)
	if file == null:
		return false

	var content: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if not (parsed is Dictionary):
		return false

	var data: Dictionary = parsed as Dictionary
	var p_data: Dictionary = data.get("player", {})

	if p_data.has("cash"): player.cash = int(p_data["cash"])
	if p_data.has("stamina"): player.stamina = clampf(float(p_data["stamina"]), 0.0, player.max_stamina)
	if p_data.has("respect"): player.respect = maxi(int(p_data["respect"]), 0)
	if p_data.has("health"): player.health = float(p_data["health"])
	if p_data.has("armor"): player.armor = float(p_data["armor"])
	if p_data.has("wanted_level"):
		player.wanted_level = clampi(int(p_data["wanted_level"]), 0, 5)
		player.crime_cooldown_timer = 25.0 if player.wanted_level > 0 else 0.0

	if p_data.has("weapon_ammo"):
		var ammo_data: Dictionary = p_data["weapon_ammo"]
		player.weapon_ammo[PlayerController.WeaponType.FISTS] = int(ammo_data.get("0", 999))
		player.weapon_ammo[PlayerController.WeaponType.PISTOL] = int(ammo_data.get("1", 60))
		player.weapon_ammo[PlayerController.WeaponType.AK47] = int(ammo_data.get("2", 180))
		player.weapon_ammo[PlayerController.WeaponType.SHOTGUN] = int(ammo_data.get("3", 30))

	if p_data.has("current_weapon"):
		var w_idx: int = clampi(int(p_data["current_weapon"]), 0, 3)
		player.set_weapon(PlayerController.WeaponType.values()[w_idx])

	if p_data.has("position_x") and p_data.has("position_y") and p_data.has("position_z"):
		player.global_position = Vector3(
			float(p_data["position_x"]),
			float(p_data["position_y"]),
			float(p_data["position_z"])
		)

	if p_data.has("country"):
		player.set_meta("country", String(p_data["country"]))

	if p_data.has("has_passport"):
		player.set_meta("has_passport", bool(p_data["has_passport"]))
		player.set_meta("passport_number", String(p_data.get("passport_number", "")))
		player.set_meta("has_car_docs", bool(p_data.get("has_car_docs", false)))

	player.owned_vehicle_ids.clear()
	var owned_vehicles: Variant = p_data.get("owned_vehicles", [])
	if owned_vehicles is Array:
		for vehicle_id in owned_vehicles:
			if vehicle_id is String and ShopManager.is_vehicle_id_valid(vehicle_id):
				if not player.owned_vehicle_ids.has(vehicle_id):
					player.owned_vehicle_ids.append(vehicle_id)

	var mission_data: Variant = data.get("missions", {})
	if mission_mgr is MissionManager and mission_data is Dictionary:
		# Рақами миссияро ба MissionManager бармегардонем (save-и кӯҳна: current+1)
		var mission_number: int = int(mission_data.get("mission_number", 0))
		if mission_number <= 0:
			var legacy: int = int(mission_data.get("current_mission", 0))
			mission_number = legacy if bool(mission_data.get("mission_active", false)) else legacy + 1
		mission_mgr.call("restore_progress",
			clampi(mission_number, 1, 101),
			bool(mission_data.get("mission_active", false)),
			float(mission_data.get("mission_timer", 0.0)),
			bool(mission_data.get("story_complete", false)),
			int(mission_data.get("endless_level", 0))
		)

	var activity_data: Variant = data.get("activities", {})
	var activity_mgr: Node = player.get_tree().get_first_node_in_group("activity_manager")
	if activity_mgr != null and activity_data is Dictionary and activity_mgr.has_method("restore_save_data"):
		activity_mgr.call("restore_save_data", activity_data)

	var hud: Node = player.get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_radio_banner"):
		hud.call("show_radio_banner", "📂 БОРКУНИИ БОЗӢ", "Чизҳои аккаунти %s барқарор шуданд!" % account_label())
	return true
