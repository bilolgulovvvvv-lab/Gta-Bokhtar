extends Node3D
class_name MissionManager

# GTA-BOKHTAR
# Gameplay/Missions/MissionManager.gd
# Системаи миссияҳо ва супоришҳои шаҳри Бохтар (Такси, Боркашонӣ, Ҷанги Гуруҳҳо)

enum MissionType {
	NONE,
	TAXI_PASSENGER,
	CARGO_DELIVERY,
	TURF_WAR
}

var current_mission: MissionType = MissionType.NONE
var mission_active: bool = false
var mission_timer: float = 0.0
var mission_reward: int = 0
var mission_title: String = ""
var mission_instruction: String = ""
var target_destination: Vector3 = Vector3.ZERO
var start_location: Vector3 = Vector3(10.0, 0.5, -5.0)
var story_complete: bool = false

var player: PlayerController
var beacon_root: Node3D
var beacon_cylinder: MeshInstance3D
var beacon_arrow: MeshInstance3D
var beacon_light: OmniLight3D
var beacon_rotation: float = 0.0
var enemies_to_defeat: int = 0

func _ready() -> void:
	add_to_group("mission_manager")
	_create_beacon()
	# Мавқеи аввалини оғози миссия дар маркази шаҳр
	set_beacon_position(Vector3(14.0, 0.2, 5.0))

func _create_beacon() -> void:
	beacon_root = Node3D.new()
	beacon_root.name = "MissionBeacon"
	add_child(beacon_root)

	# Сутуни рӯшноии 3D (Glowing cylinder)
	beacon_cylinder = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.8
	cyl.bottom_radius = 1.8
	cyl.height = 3.5
	beacon_cylinder.mesh = cyl
	beacon_cylinder.position.y = 1.75
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.15, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.15)
	mat.emission_energy_multiplier = 2.0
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
	beacon_light.light_energy = 3.0
	beacon_light.omni_range = 10.0
	beacon_light.position.y = 2.0
	beacon_root.add_child(beacon_light)

func set_beacon_position(pos: Vector3) -> void:
	if beacon_root != null:
		beacon_root.global_position = pos

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController

	# Аниматсияи чархиш ва боло-поён рафтани тирчаи 3D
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

		# Санҷиши расидан ба мақсад
		if player != null and current_mission != MissionType.TURF_WAR:
			var dist: float = player.global_position.distance_to(target_destination)
			if dist < 4.5:
				_complete_mission()
	else:
		# Санҷиши ворид шудан ба нуқтаи оғоз
		if player != null and beacon_root != null:
			var dist_to_start: float = player.global_position.distance_to(beacon_root.global_position)
			if dist_to_start < 3.2:
				_prompt_start_next_mission()

func _prompt_start_next_mission() -> void:
	if story_complete:
		return
	if current_mission == MissionType.NONE:
		start_mission(MissionType.TAXI_PASSENGER)
	elif current_mission == MissionType.TAXI_PASSENGER:
		start_mission(MissionType.CARGO_DELIVERY)
	elif current_mission == MissionType.CARGO_DELIVERY:
		start_mission(MissionType.TURF_WAR)

func start_mission(type: MissionType) -> void:
	current_mission = type
	mission_active = true

	match current_mission:
		MissionType.TAXI_PASSENGER:
			mission_title = "🚖 Таксии Бохтар: Мусофир"
			mission_instruction = "Мусофирро аз марказ ба Донишгоҳи Бохтар расонед!"
			mission_timer = 95.0
			mission_reward = 350
			target_destination = Vector3(25.0, 0.5, -45.0) # Мавқеи Донишгоҳ
			set_beacon_position(target_destination)

		MissionType.CARGO_DELIVERY:
			mission_title = "📦 Боркашонии Махсус"
			mission_instruction = "Борро бе осеб ба Фурудгоҳи Бохтар расонед!"
			mission_timer = 120.0
			mission_reward = 600
			target_destination = Vector3(-35.0, 0.5, 55.0) # Мавқеи фурудгоҳ
			set_beacon_position(target_destination)

		MissionType.TURF_WAR:
			mission_title = "⚔️ Ҷанги Гуруҳҳо дар Маҳалла"
			mission_instruction = "Авбошони мусаллаҳро дар маҳалла мағлуб кунед!"
			mission_timer = 140.0
			mission_reward = 1200
			enemies_to_defeat = 3
			target_destination = Vector3(-20.0, 0.5, -30.0)
			set_beacon_position(target_destination)
			_spawn_mission_targets()

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_banner"):
		hud.call("show_mission_banner", mission_title, mission_instruction)

func restore_progress(mission_id: int, was_active: bool, time_remaining: float, completed: bool) -> void:
	var clamped_mission: int = clampi(mission_id, int(MissionType.NONE), int(MissionType.TURF_WAR))
	current_mission = MissionType.values()[clamped_mission]
	story_complete = completed
	if story_complete:
		mission_active = false
		beacon_root.visible = false
	elif was_active and current_mission != MissionType.NONE:
		start_mission(current_mission)
		mission_timer = maxf(time_remaining, 1.0)
	else:
		mission_active = false
		set_beacon_position(Vector3(10.0, 0.2, 8.0))

func _spawn_mission_targets() -> void:
	_clear_mission_targets()
	var offsets: Array[Vector3] = [
		Vector3(-5.0, 0.0, 0.0),
		Vector3(5.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 6.0),
	]
	for i in range(offsets.size()):
		var enemy: Enemy = Enemy.new()
		enemy.name = "TurfWarTarget%d" % i
		enemy.is_mission_target = true
		# Мавқеъро пеш аз add_child медиҳем, то патрул аз ҳамин ҷо сар шавад
		enemy.position = target_destination + offsets[i]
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
		hud.call("update_mission_status", mission_title, time_str, mission_reward)

func notify_enemy_killed() -> void:
	if mission_active and current_mission == MissionType.TURF_WAR:
		enemies_to_defeat -= 1
		if enemies_to_defeat <= 0:
			_complete_mission()

func _complete_mission() -> void:
	mission_active = false
	_clear_mission_targets()
	if player != null:
		player.cash += mission_reward
	if current_mission == MissionType.TURF_WAR:
		story_complete = true
		beacon_root.visible = false
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_completed"):
		hud.call("show_mission_completed", mission_title, mission_reward)

	if not story_complete:
		set_beacon_position(Vector3(10.0, 0.2, 8.0))
	if player != null:
		SaveManager.save_game(player, self, false)

func _fail_mission(reason: String) -> void:
	mission_active = false
	_clear_mission_targets()
	var retry_stage: int = maxi(int(current_mission) - 1, int(MissionType.NONE))
	current_mission = MissionType.values()[retry_stage]
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_mission_failed"):
		hud.call("show_mission_failed", reason)
	set_beacon_position(Vector3(10.0, 0.2, 8.0))
	if player != null:
		SaveManager.save_game(player, self, false)
