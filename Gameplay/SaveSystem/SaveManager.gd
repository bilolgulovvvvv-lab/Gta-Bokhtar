extends Node
class_name SaveManager

# GTA-BOKHTAR
# Gameplay/SaveSystem/SaveManager.gd
# Системаи сабт ва боркунии пешрафти бозӣ (Save & Load System)

const SAVE_FILE_PATH: String = "user://gta_bokhtar_save.json"

static func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_FILE_PATH)

static func delete_save_file() -> void:
	if has_save_file():
		DirAccess.remove_absolute(SAVE_FILE_PATH)

static func save_game(player: PlayerController, mission_mgr: Node = null) -> bool:
	if player == null or not is_instance_valid(player):
		return false

	var save_dict: Dictionary = {
		"version": "1.1",
		"timestamp": Time.get_datetime_string_from_system(),
		"player": {
			"cash": player.cash,
			"health": player.health,
			"armor": player.armor,
			"stamina": player.stamina,
			"stamina_level": player.stamina_level,
			"respect": player.respect,
			"aim_skill": player.aim_skill,
			"owns_safehouse": player.owns_safehouse,
			"owns_garage": player.owns_garage,
			"outfit_index": player.outfit_index,
			"current_weapon": int(player.current_weapon),
			"weapon_ammo": {
				"0": player.weapon_ammo.get(PlayerController.WeaponType.FISTS, 999),
				"1": player.weapon_ammo.get(PlayerController.WeaponType.PISTOL, 60),
				"2": player.weapon_ammo.get(PlayerController.WeaponType.AK47, 180),
				"3": player.weapon_ammo.get(PlayerController.WeaponType.SHOTGUN, 30)
			},
			"position_x": player.global_position.x,
			"position_y": player.global_position.y,
			"position_z": player.global_position.z
		},
		"missions": {
			"current_mission": int(mission_mgr.current_mission) if (mission_mgr != null and "current_mission" in mission_mgr) else 0
		}
	}

	var json_string: String = JSON.stringify(save_dict, "\t")
	var file: FileAccess = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Хатогӣ ҳангоми сохтани файли сабти бозӣ: %d" % FileAccess.get_open_error())
		return false

	file.store_string(json_string)
	file.close()

	var hud: Node = player.get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", "💾 ЗАХИРАИ БОЗӢ", "Пешрафти бозӣ бо муваффақият сабт шуд!")
	return true

static func load_game(player: PlayerController, mission_mgr: Node = null) -> bool:
	if not has_save_file() or player == null or not is_instance_valid(player):
		return false

	var file: FileAccess = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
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
	if p_data.has("health"): player.health = float(p_data["health"])
	if p_data.has("armor"): player.armor = float(p_data["armor"])
	if p_data.has("stamina"): player.stamina = float(p_data["stamina"])
	if p_data.has("stamina_level"): player.stamina_level = float(p_data["stamina_level"])
	if p_data.has("respect"): player.respect = int(p_data["respect"])
	if p_data.has("aim_skill"): player.aim_skill = float(p_data["aim_skill"])
	if p_data.has("owns_safehouse"): player.owns_safehouse = bool(p_data["owns_safehouse"])
	if p_data.has("owns_garage"): player.owns_garage = bool(p_data["owns_garage"])
	if p_data.has("outfit_index"): player.apply_outfit(int(p_data["outfit_index"]))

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

	var m_data: Dictionary = data.get("missions", {})
	if mission_mgr != null and m_data.has("current_mission") and "current_mission" in mission_mgr:
		mission_mgr.current_mission = clampi(int(m_data["current_mission"]), 0, 3)

	var hud: Node = player.get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", "📂 БОРКУНИИ БОЗӢ", "Бозии захирашуда барқарор гардид!")
	return true
