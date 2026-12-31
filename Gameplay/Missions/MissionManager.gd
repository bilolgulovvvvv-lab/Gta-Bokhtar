extends Node3D
class_name MissionManager

const Catalog: GDScript = preload("res://Gameplay/Missions/MissionCatalog.gd")

# GTA-BOKHTAR
# Gameplay/Missions/MissionManager.gd
# Системаи миссияҳо ва супоришҳои шаҳри Бохтар (Такси, Боркашонӣ, Ҷанги Гуруҳҳо)

# 100 миссияи пайдарпайи ҳикоя дар Catalog.gd (10 боб × 10)
const HUB_POSITION: Vector3 = Vector3(4.0, 0.0, 16.0) # Майдони марказӣ, назди spawn, дар кушодагӣ

var current_mission: int = 0 # миссияи ҳозира/охирин (1..100)
var next_mission: int = 1 # миссияи навбатӣ (1..100, 101 = ҳикоя тамом)
var checkpoints: Array[Vector3] = []
var checkpoint_index: int = 0
var waves_left: int = 0
var wave_enemies: int = 0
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
# Ҷӯра (mission-giver) мисли GTA San Andreas: миссия аз пеши одам оғоз мешавад
var awaiting_giver: bool = true
var giver_node: Node3D
var giver_name: String = ""
var giver_color: Color = Color(0.15, 0.55, 0.25)
var dialogue_timer: float = 0.0
var _giver_frames: int = 0

func _ready() -> void:
	add_to_group("mission_manager")
	_create_beacon()
	beacon_root.visible = false # маркери ранга дар роҳ не (қоидаи Geniye)
	_setup_next_giver()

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
		beacon_root.visible = false # танҳо маркери миникарта, сутуни ранга не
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
	if not hub_placed:
		_giver_frames += 1
		if _giver_frames > 30:
			# Баъд аз бор шудани харита ҷӯраро дар тротуар/майдон мегузорем
			hub_placed = true
			_place_giver()
	if dialogue_timer > 0.0:
		dialogue_timer -= delta
		if dialogue_timer <= 0.0:
			_finish_dialogue()
	if giver_node != null and is_instance_valid(giver_node) and player != null:
		var to_player: Vector3 = player.global_position - giver_node.global_position
		if Vector2(to_player.x, to_player.z).length() > 0.5:
			giver_node.rotation.y = atan2(-to_player.x, -to_player.z)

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
			"collect":
				if _flat_distance(player.global_position, target_destination) < 4.0:
					_complete_mission()
			"race":
				if checkpoint_index < checkpoints.size() and _flat_distance(player.global_position, checkpoints[checkpoint_index]) < 8.0:
					checkpoint_index += 1
					if checkpoint_index >= checkpoints.size():
						_complete_mission()
					else:
						target_destination = checkpoints[checkpoint_index]
						set_beacon_position(target_destination)
						_show_hint("Чекпоинт %d/%d" % [checkpoint_index, checkpoints.size()])
			"escape":
				if player.wanted_level <= 0:
					_complete_mission()
	elif awaiting_giver and dialogue_timer <= 0.0 and player != null and giver_node != null and is_instance_valid(giver_node):
		if _flat_distance(player.global_position, giver_node.global_position) < 3.2:
			if player.current_vehicle != null:
				_show_hint("Аз мошин фаромада бо %s гап зан" % giver_name)
			else:
				talk_to_giver()

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _show_hint(text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)

func _next_mission_data() -> Dictionary:
	if story_complete or next_mission > Catalog.TOTAL:
		return {"giver": "Ҷӯра Бахтиёр", "giver_place": "square",
			"giver_color": Color(0.15, 0.55, 0.25),
			"dialogue": "Ҷӯра, боз кор ҳаст. Инро ҳам анҷом деҳ!"}
	return Catalog.get_mission(next_mission)

func _setup_next_giver() -> void:
	awaiting_giver = true
	dialogue_timer = 0.0
	var data: Dictionary = _next_mission_data()
	giver_name = String(data.get("giver", "Ҷӯра"))
	giver_color = data.get("giver_color", Color(0.15, 0.55, 0.25))
	if giver_node != null and is_instance_valid(giver_node):
		giver_node.queue_free()
	giver_node = Node3D.new()
	giver_node.name = "MissionGiver"
	var model: Node3D = HumanoidModel.create_humanoid(false, giver_color,
		Color(0.15, 0.16, 0.20), Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false)
	giver_node.add_child(model)
	var label := Label3D.new()
	label.text = giver_name
	label.position = Vector3(0.0, 2.15, 0.0)
	label.font_size = 48
	label.pixel_size = 0.008
	label.modulate = Color(1.0, 0.92, 0.55)
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	giver_node.add_child(label)
	add_child(giver_node)
	_place_giver()

func _place_giver() -> void:
	if giver_node == null or not is_instance_valid(giver_node):
		return
	var data: Dictionary = _next_mission_data()
	var base: Vector3 = HUB_POSITION if String(data.get("giver_place", "square")) == "square" \
		else WorldUtil.landmark_position(String(data.get("giver_place", "square")))
	if not is_inside_tree():
		giver_node.global_position = base
		return
	var world: World3D = get_world_3d()
	# Тротуар/майдон: ҷои бе роҳ дар назди ҷойи ҷӯра (дар роҳ не!)
	var best: Vector3 = base
	var found: bool = false
	for radius in [0.0, 4.0, 8.0, 12.0, 18.0, 26.0, 36.0]:
		for i in range(16):
			var angle: float = TAU * float(i) / 16.0
			var probe: Vector3 = base + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if not WorldUtil.is_road(world, probe):
				best = probe
				found = true
				break
		if found:
			break
	best.y = WorldUtil.ground_height(world, best, 0.0)
	giver_node.global_position = best

func giver_position() -> Vector3:
	return giver_node.global_position if giver_node != null and is_instance_valid(giver_node) else HUB_POSITION

# Ба пеши ҷӯра рафтӣ: аввал гап, баъд миссия оғоз мешавад (мисли San Andreas)
func talk_to_giver() -> void:
	if not awaiting_giver or dialogue_timer > 0.0 or mission_active:
		return
	var activity_mgr: Node = get_tree().get_first_node_in_group("activity_manager") if is_inside_tree() else null
	if activity_mgr != null and activity_mgr.has_method("is_busy") and bool(activity_mgr.call("is_busy")):
		_show_hint("Аввал кори ҳозираро тамом кунед")
		return
	dialogue_timer = 2.6
	var data: Dictionary = _next_mission_data()
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud") if is_inside_tree() else null
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", giver_name, "«%s»" % String(data.get("dialogue", "")), giver_color)

func _finish_dialogue() -> void:
	if not awaiting_giver:
		return
	awaiting_giver = false
	if story_complete or next_mission > Catalog.TOTAL:
		start_endless_mission()
	else:
		start_mission(next_mission)

func get_mission_count() -> int:
	return Catalog.TOTAL

func start_mission(index: int) -> void:
	var data: Dictionary = Catalog.get_mission(index)
	if data.is_empty():
		return
	current_mission = index
	next_mission = index
	endless_active = false
	_begin_mission(data, "Миссияи №%d/%d — %s" % [index, get_mission_count(), String(data["title"])])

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
	if data.has("giver"):
		giver_name = String(data["giver"])
		giver_color = data.get("giver_color", giver_color)
		mission_instruction = "%s: %s" % [giver_name, mission_instruction]
	var time_factor: float = float(data.get("time_factor", 1.0))
	checkpoints.clear()
	checkpoint_index = 0
	waves_left = 0

	var real_pos: Vector3 = WorldUtil.landmark_position(place_key)
	target_destination = WorldUtil.find_nearest_road(get_world_3d(), real_pos, 90.0) if mission_type in ["drive", "race"] else \
		Vector3(real_pos.x, WorldUtil.ground_height(get_world_3d(), real_pos, 0.0), real_pos.z)

	var start_pos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var distance: float = _flat_distance(start_pos, target_destination)
	match mission_type:
		"drive", "collect":
			# Вақт аз рӯи масофаи воқеӣ: ~11 м/с + захира, бо душворӣ кам мешавад
			mission_timer = (distance / 11.0 + 45.0) * time_factor
			set_beacon_position(target_destination)
			if String(data.get("kind", "")) == "escort" and player != null:
				player.add_crime_stars(clampi(int(data.get("stars", 1)), 1, 2))
		"race":
			mission_timer = (distance / 11.0 + 60.0) * time_factor
			var count: int = int(data.get("checkpoints", 3))
			var side: Vector3 = Vector3(-(target_destination.z - start_pos.z), 0.0, target_destination.x - start_pos.x).normalized()
			for i in range(1, count + 1):
				var t: float = float(i) / float(count)
				var point: Vector3 = start_pos.lerp(target_destination, t)
				if i < count:
					point += side * (30.0 if i % 2 == 0 else -30.0)
					point = WorldUtil.find_nearest_road(get_world_3d(), point, 90.0)
				checkpoints.append(point)
			target_destination = checkpoints[0]
			set_beacon_position(target_destination)
		"fight":
			mission_timer = (distance / 11.0 + 150.0) * time_factor
			wave_enemies = int(data.get("enemies", 4))
			enemies_to_defeat = wave_enemies
			waves_left = maxi(int(data.get("waves", 1)) - 1, 0)
			set_beacon_position(target_destination)
			_spawn_mission_targets(enemies_to_defeat)
		"escape":
			mission_timer = 240.0
			if player != null:
				player.add_crime_stars(int(data.get("stars", 3)))

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", mission_title, mission_instruction, giver_color)

# mission_number = рақами миссияи навбатӣ (1..100, 101 = ҳикоя тамом).
# SaveManager онро аз файл барқарор мекунад (Guest — save нест).
func restore_progress(mission_number: int, was_active: bool, time_remaining: float, completed: bool, saved_endless_level: int = 0) -> void:
	next_mission = clampi(mission_number, 1, Catalog.TOTAL + 1)
	current_mission = clampi(next_mission - (0 if was_active else 1), 0, Catalog.TOTAL)
	story_complete = completed or next_mission > Catalog.TOTAL
	endless_level = maxi(saved_endless_level, 0)
	if was_active and not story_complete:
		awaiting_giver = false
		start_mission(next_mission)
		mission_timer = maxf(time_remaining, 30.0)
	else:
		# Ба пеши ҷӯраи миссияи навбатӣ рав (мисли San Andreas)
		mission_active = false
		_setup_next_giver()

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
	if awaiting_giver:
		return giver_position()
	return null

func notify_enemy_killed() -> void:
	if mission_active and mission_type == "fight":
		enemies_to_defeat -= 1
		if enemies_to_defeat <= 0 and waves_left > 0:
			waves_left -= 1
			enemies_to_defeat = wave_enemies
			_show_hint("Мавҷи навбатӣ!")
			_spawn_mission_targets(enemies_to_defeat)
		elif enemies_to_defeat <= 0:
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
	elif current_mission >= Catalog.TOTAL:
		next_mission = Catalog.TOTAL + 1
		story_complete = true
	else:
		next_mission = current_mission + 1
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_completed"):
		hud.call("show_mission_completed", mission_title, mission_reward)
	_setup_next_giver() # миссияи навбатӣ аз пеши ҷӯра
	if player != null:
		SaveManager.save_game(player, self, false)

func _fail_mission(reason: String) -> void:
	mission_active = false
	_clear_mission_targets()
	if endless_active:
		endless_active = false # сатҳи беохир кам намешавад, аз нав кӯшиш кун
	else:
		next_mission = clampi(current_mission, 1, Catalog.TOTAL) # ҳамон миссия аз нав
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_failed"):
		hud.call("show_mission_failed", reason)
	_setup_next_giver() # ҳамон миссия аз пеши ҷӯра аз нав
	if player != null:
		SaveManager.save_game(player, self, false)
