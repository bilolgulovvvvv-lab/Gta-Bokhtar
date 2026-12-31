extends Node3D
class_name MissionManager

# GTA-BOKHTAR
# Gameplay/Missions/MissionManager.gd
# Системаи миссияҳо ва супоришҳои шаҳри Бохтар (Такси, Боркашонӣ, Ҷанги Гуруҳҳо)

# Миссияҳо дар ҷойҳои воқеии Бохтар (координатаҳо аз OpenStreetMap, ниг. WorldUtil.LANDMARKS)
# type: "drive" = бо мошин ба ҷой расонед, "fight" = душманонро мағлуб кунед, "escape" = аз милитсия гурезед
const MISSIONS: Array[Dictionary] = [
	{},
	{"type": "drive", "title": "🚖 Таксии Бохтар: Донишҷӯ", "place": "university", "reward": 350,
		"text": "Донишҷӯро ба %s расонед!"},
	{"type": "drive", "title": "🚑 Ёрии таъҷилӣ", "place": "city_hospital", "reward": 450,
		"text": "Беморро зуд ба %s расонед!"},
	{"type": "drive", "title": "📦 Боркашонӣ ба бозор", "place": "bazaar", "reward": 650,
		"text": "Борро ба %s расонед — роҳ дур аст!"},
	{"type": "fight", "title": "⚔️ Ҷанги гурӯҳҳо дар стадион", "place": "stadium", "reward": 900, "enemies": 4,
		"text": "Авбошони мусаллаҳро дар назди %s мағлуб кунед!"},
	{"type": "escape", "title": "🚨 Гурез аз милитсия", "place": "police_hq", "reward": 1000, "stars": 3,
		"text": "Милитсия шуморо таъқиб мекунад! Ситораҳоро нест кунед ва дастгир нашавед."},
	{"type": "drive", "title": "🚌 Бастаи махфӣ", "place": "bus_station", "reward": 1200,
		"text": "Бастаро ба %s расонед — касе набояд бинад!"},
	{"type": "fight", "title": "👑 Ҷанги охирин дар Фаровон", "place": "farovon", "reward": 2500, "enemies": 6,
		"text": "Сардори гурӯҳро дар %s мағлуб кунед ва шаҳрро озод кунед!"},
]
const HUB_POSITION: Vector3 = Vector3(14.0, 0.0, 5.0) # Майдони марказӣ

var current_mission: int = 0
var mission_active: bool = false
var mission_timer: float = 0.0
var mission_reward: int = 0
var mission_title: String = ""
var mission_instruction: String = ""
var mission_type: String = ""
var target_destination: Vector3 = Vector3.ZERO
var story_complete: bool = false
var endless_level: int = 0 # чанд миссияи беохир тамом шуд
var endless_active: bool = false # миссияи ҳозира беохир аст, на ҳикоя

var player: PlayerController
var beacon_root: Node3D
var beacon_cylinder: MeshInstance3D
var beacon_arrow: MeshInstance3D
var beacon_light: OmniLight3D
var beacon_rotation: float = 0.0
var enemies_to_defeat: int = 0
var signals_connected: bool = false
var hub_placed: bool = false

func _ready() -> void:
	add_to_group("mission_manager")
	_create_beacon()
	# Мавқеи аввалини оғози миссия дар маркази шаҳр
	set_beacon_position(HUB_POSITION)

func _create_beacon() -> void:
	beacon_root = Node3D.new()
	beacon_root.name = "MissionBeacon"
	add_child(beacon_root)

	# Сутуни рӯшноии 3D (Glowing cylinder)
	beacon_cylinder = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 1.2
	cyl.height = 2.8
	beacon_cylinder.mesh = cyl
	beacon_cylinder.position.y = 1.4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.15, 0.30)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.15)
	mat.emission_energy_multiplier = 1.2
	beacon_cylinder.material_override = mat
	beacon_root.add_child(beacon_cylinder)

	# Тирчаи ҳаракаткунандаи боло (Floating Arrow)
	beacon_arrow = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.9, 1.1, 0.4)
	beacon_arrow.mesh = prism
	beacon_arrow.position.y = 4.0
	beacon_arrow.rotation_degrees.z = 180.0 # Тирча ба поён нигаронида шудааст
	var arrow_mat: StandardMaterial3D = StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(1.0, 0.9, 0.2)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(1.0, 0.9, 0.2)
	arrow_mat.emission_energy_multiplier = 3.0
	beacon_arrow.material_override = arrow_mat
	beacon_root.add_child(beacon_arrow)

	beacon_light = OmniLight3D.new()
	beacon_light.light_color = Color(1.0, 0.85, 0.2)
	beacon_light.light_energy = 1.0
	beacon_light.omni_range = 7.0
	beacon_light.position.y = 2.0
	beacon_root.add_child(beacon_light)

	# Сутуни баланди рӯшноӣ, ки аз дур намоён аст
	var pillar: MeshInstance3D = MeshInstance3D.new()
	var pillar_mesh: CylinderMesh = CylinderMesh.new()
	pillar_mesh.top_radius = 0.6
	pillar_mesh.bottom_radius = 0.6
	pillar_mesh.height = 90.0
	pillar.mesh = pillar_mesh
	pillar.position.y = 45.0
	var pillar_mat: StandardMaterial3D = mat.duplicate()
	pillar_mat.albedo_color = Color(1.0, 0.85, 0.15, 0.12)
	pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar.material_override = pillar_mat
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon_root.add_child(pillar)

func set_beacon_position(pos: Vector3) -> void:
	if beacon_root != null:
		if is_inside_tree():
			pos.y = WorldUtil.ground_height(get_world_3d(), pos, pos.y)
		beacon_root.global_position = pos

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
	if player != null and not signals_connected:
		signals_connected = true
		player.died.connect(_on_player_died)
		player.arrested.connect(_on_player_arrested)
	if not hub_placed and not mission_active:
		# Баъд аз бор шудани харита баландии заминро дубора месанҷем
		hub_placed = true
		set_beacon_position(HUB_POSITION)

	if beacon_arrow != null:
		beacon_rotation += delta * 2.5
		beacon_arrow.rotation.y = beacon_rotation
		beacon_arrow.position.y = 4.0 + sin(beacon_rotation * 2.0) * 0.25

	if mission_active:
		mission_timer = maxf(mission_timer - delta, 0.0)
		_update_hud()
		if mission_timer <= 0.0:
			_fail_mission("Вақт ба охир расид! Вазифа ноком шуд.")
			return
		if player == null:
			return
		match mission_type:
			"drive":
				var dist: float = _flat_distance(player.global_position, target_destination)
				if dist < 6.0:
					if player.current_vehicle == null:
						_show_hint("Бо мошин биёед!")
					else:
						_complete_mission()
			"escape":
				if player.wanted_level <= 0:
					_complete_mission()
	elif player != null and beacon_root != null and beacon_root.visible:
		if _flat_distance(player.global_position, beacon_root.global_position) < 3.5:
			_prompt_start_next_mission()

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _show_hint(text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)

func _prompt_start_next_mission() -> void:
	var activity_mgr: Node = get_tree().get_first_node_in_group("activity_manager")
	if activity_mgr != null and activity_mgr.has_method("is_busy") and bool(activity_mgr.call("is_busy")):
		_show_hint("Аввал кори ҳозираро тамом кунед")
		return
	if story_complete:
		start_endless_mission()
	else:
		start_mission(clampi(current_mission + 1, 1, MISSIONS.size() - 1))

func get_mission_count() -> int:
	return MISSIONS.size() - 1

func start_mission(index: int) -> void:
	if index <= 0 or index >= MISSIONS.size():
		return
	current_mission = index
	endless_active = false
	_begin_mission(MISSIONS[index], "%s (%d/%d)" % [String(MISSIONS[index]["title"]), index, get_mission_count()])

# Миссияҳои беохир: баъди ҳикоя ҳар бор миссияи нав худкор сохта мешавад —
# навъ ва ҷой тасодуфӣ, мукофот ва душворӣ бо сатҳ меафзояд. Тамом намешавад.
const ENDLESS_TEMPLATES: Array[Dictionary] = [
	{"type": "drive", "title": "🚖 Таксӣ", "text": "Мусофирро ба %s расонед!"},
	{"type": "drive", "title": "📦 Боркашонӣ", "text": "Борро ба %s расонед!"},
	{"type": "drive", "title": "🚑 Ёрии таъҷилӣ", "text": "Беморро зуд ба %s расонед!"},
	{"type": "drive", "title": "🚌 Бастаи махфӣ", "text": "Бастаро ба %s расонед — касе набояд бинад!"},
	{"type": "fight", "title": "⚔️ Ҷанги гурӯҳҳо", "text": "Авбошонро дар назди %s мағлуб кунед!"},
	{"type": "escape", "title": "🚨 Гурез аз милитсия", "text": "Милитсия шуморо таъқиб мекунад! Ситораҳоро нест кунед."},
]

func start_endless_mission() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var tpl: Dictionary = ENDLESS_TEMPLATES[rng.randi_range(0, ENDLESS_TEMPLATES.size() - 1)].duplicate()
	var places: Array = WorldUtil.LANDMARKS.keys()
	places.erase("square")
	tpl["place"] = String(places[rng.randi_range(0, places.size() - 1)])
	var base: int = {"drive": 400, "fight": 800, "escape": 900}[String(tpl["type"])]
	tpl["reward"] = base + endless_level * 50
	tpl["enemies"] = 3 + mini(endless_level / 2, 5)
	tpl["stars"] = 2 + mini(endless_level / 3, 3)
	endless_active = true
	_begin_mission(tpl, "♾️ Миссияи беохир №%d: %s" % [endless_level + 1, String(tpl["title"])])

func _begin_mission(data: Dictionary, title: String) -> void:
	mission_active = true
	mission_type = String(data["type"])
	mission_title = title
	mission_reward = int(data["reward"])
	var place_key: String = String(data["place"])
	var place_name: String = WorldUtil.landmark_name(place_key)
	var text: String = String(data["text"])
	mission_instruction = text % place_name if text.contains("%s") else text

	var real_pos: Vector3 = WorldUtil.landmark_position(place_key)
	target_destination = WorldUtil.find_nearest_road(get_world_3d(), real_pos, 90.0) if mission_type == "drive" else \
		Vector3(real_pos.x, WorldUtil.ground_height(get_world_3d(), real_pos, 0.0), real_pos.z)

	var start_pos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var distance: float = _flat_distance(start_pos, target_destination)
	match mission_type:
		"drive":
			# Вақт аз рӯи масофаи воқеӣ: ~11 м/с + захира
			mission_timer = distance / 11.0 + 45.0
			set_beacon_position(target_destination)
		"fight":
			mission_timer = distance / 11.0 + 150.0
			enemies_to_defeat = int(data.get("enemies", 4))
			set_beacon_position(target_destination)
			_spawn_mission_targets(enemies_to_defeat)
		"escape":
			mission_timer = 240.0
			beacon_root.visible = false
			if player != null:
				player.add_crime_stars(int(data.get("stars", 3)))

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", mission_title, mission_instruction)

func restore_progress(mission_id: int, was_active: bool, time_remaining: float, completed: bool, saved_endless_level: int = 0) -> void:
	current_mission = clampi(mission_id, 0, MISSIONS.size() - 1)
	story_complete = completed
	endless_level = maxi(saved_endless_level, 0)
	if story_complete:
		# Ҳикоя тамом — миссияҳои беохир аз ҳамон ҷо давом меёбанд
		mission_active = false
		beacon_root.visible = true
		set_beacon_position(HUB_POSITION)
	elif was_active and current_mission > 0:
		start_mission(current_mission)
		mission_timer = maxf(time_remaining, 30.0)
	else:
		mission_active = false
		set_beacon_position(HUB_POSITION)

func _spawn_mission_targets(count: int) -> void:
	_clear_mission_targets()
	var world: World3D = get_world_3d()
	for i in range(count):
		var angle: float = TAU * float(i) / float(count)
		var spot: Vector3 = target_destination + Vector3(cos(angle), 0.0, sin(angle)) * 6.0
		spot.y = WorldUtil.ground_height(world, spot, target_destination.y) + 1.0
		var enemy: Enemy = Enemy.new()
		enemy.name = "MissionTarget%d" % i
		enemy.is_mission_target = true
		enemy.position = spot
		get_parent().add_child(enemy)

func _clear_mission_targets() -> void:
	for enemy in get_tree().get_nodes_in_group("mission_targets"):
		enemy.queue_free()

func _update_hud() -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("update_mission_status"):
		var minutes: int = int(mission_timer) / 60
		var seconds: int = int(mission_timer) % 60
		var time_str: String = "%02d:%02d" % [minutes, seconds]
		if player != null and mission_type != "escape":
			time_str += "  |  %d м" % int(_flat_distance(player.global_position, target_destination))
		elif player != null:
			time_str += "  |  " + "★".repeat(player.wanted_level)
		hud.call("update_mission_status", mission_title, time_str, mission_reward)

func get_target_position() -> Variant:
	if mission_active and mission_type != "escape":
		return target_destination
	if not mission_active and beacon_root != null and beacon_root.visible:
		return beacon_root.global_position
	return null

func notify_enemy_killed() -> void:
	if mission_active and mission_type == "fight":
		enemies_to_defeat -= 1
		if enemies_to_defeat <= 0:
			_complete_mission()

func _on_player_died() -> void:
	if mission_active:
		_fail_mission("Шумо мурдед! Вазифа ноком шуд.")

func _on_player_arrested() -> void:
	if mission_active:
		_fail_mission("Шуморо дастгир карданд! Вазифа ноком шуд.")

func _complete_mission() -> void:
	mission_active = false
	_clear_mission_targets()
	if player != null:
		player.cash += mission_reward
	if endless_active:
		endless_level += 1
		endless_active = false
	elif current_mission >= MISSIONS.size() - 1:
		story_complete = true
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_completed"):
		hud.call("show_mission_completed", mission_title, mission_reward)
	# Маяк ҳамеша ба марказ бармегардад: миссияи навбатӣ ё беохири навбатӣ
	beacon_root.visible = true
	set_beacon_position(HUB_POSITION)
	if player != null:
		SaveManager.save_game(player, self, false)

func _fail_mission(reason: String) -> void:
	mission_active = false
	_clear_mission_targets()
	if endless_active:
		endless_active = false # сатҳи беохир кам намешавад, аз нав кӯшиш кун
	else:
		current_mission = maxi(current_mission - 1, 0)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_failed"):
		hud.call("show_mission_failed", reason)
	beacon_root.visible = true
	set_beacon_position(HUB_POSITION)
	if player != null:
		SaveManager.save_game(player, self, false)
