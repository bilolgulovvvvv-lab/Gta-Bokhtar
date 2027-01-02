extends CharacterBody3D
class_name Pedestrian

# GTA-BOKHTAR
# Gameplay/Pedestrians/Pedestrian.gd
# Пиёдагардони шаҳри Бохтар бо зеҳни сунъии гаштугузор (AI Wander) ва гурехтан аз хатар (Flee)

enum State { IDLE, WANDER, FLEE, DEAD, ENTER_CAR, CHAT, CROSS }

@export var walk_speed: float = 2.4
@export var run_speed: float = 6.2
@export var health: float = 40.0

var current_state: State = State.IDLE
var target_pos: Vector3 = Vector3.ZERO
var state_timer: float = 0.0
var danger_point: Vector3 = Vector3.ZERO
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
# Шаҳрванд метавонад ба мошини истода савор шуда, онро ронад (мисли GTA IV)
var target_vehicle: VehicleController
var home_area: Rect2 = Rect2() # агар холӣ набошад, танҳо дар ҳамин майдон мегардад (МОШИНБОЗОР)
# Шаҳри зинда: одамон меистанд ва бо ҳам гап мезананд
var chat_partner: Pedestrian = null
var chat_cooldown: float = 0.0
var chat_phrase_timer: float = 0.0
var chat_bubble: Label3D = null
var last_ground_y: float = 0.1
const CHAT_PHRASES: Array[String] = [
	"Салом! Чӣ ҳол дорӣ?", "Бозор имрӯз пур одам аст",
	"Бохтар зебо шудааст", "Мошинҳо зиёд шуданд",
	"Чой мехӯрем?", "Ҳаво имрӯз гарм аст",
	"Кори ту чӣ хел?", "Шаҳр зинда шудааст",
]

@onready var model: Node3D
@onready var anim_player: AnimationPlayer


const JACKET_COLORS: Array[Color] = [
	Color(0.85, 0.25, 0.20), # Сурх
	Color(0.20, 0.55, 0.35), # Сабз
	Color(0.25, 0.40, 0.70), # Кабуд
	Color(0.85, 0.75, 0.25), # Зард
	Color(0.40, 0.30, 0.50), # Бунафш
	Color(0.88, 0.88, 0.90), # Сафед
]

const PANTS_COLORS: Array[Color] = [
	Color(0.12, 0.15, 0.22), # Ҷинси торик
	Color(0.35, 0.30, 0.25), # Қаҳваранг
	Color(0.18, 0.20, 0.20), # Хокистарӣ
	Color(0.10, 0.10, 0.12), # Сиёҳ
]

# ҚОИДАИ САХТ (Geniye): одам дар роҳ НЕСТ — танҳо тротуар,
# аз роҳ танҳо аз зебра мегузарад.
const ROAD_VX: Array[float] = [-86.0, -30.0, 26.0, 82.0]
const ROAD_HZ: Array[float] = [-124.0, -88.0, -52.0, -16.0, 12.0, 48.0, 84.0, 108.0]
const ROAD_HALF: float = 3.5

static func is_on_road(pos: Vector3) -> bool:
	# Бохтар: шабакаи роҳҳо
	if pos.x > -95.0 and pos.x < 95.0 and pos.z > -135.0 and pos.z < 120.0:
		for vx in ROAD_VX:
			if absf(pos.x - vx) < ROAD_HALF and pos.z > -124.0 and pos.z < 108.0:
				return true
		for hz in ROAD_HZ:
			if absf(pos.z - hz) < ROAD_HALF and pos.x > -86.0 and pos.x < 82.0:
				return true
	# Дубай: роҳҳои васеъ (14 м) дар 620±56/0
	if pos.x > 520.0 and pos.x < 720.0:
		for gx in [564.0, 620.0, 676.0]:
			if absf(pos.x - gx) < 7.0 and absf(pos.z) < 90.0:
				return true
		for gz in [-56.0, 0.0, 56.0]:
			if absf(pos.z - gz) < 7.0 and absf(pos.x - 620.0) < 90.0:
				return true
	return false

static func is_on_zebra(pos: Vector3) -> bool:
	# Зебра дар чорроҳа: тасма дар hz±5.2 (афқӣ) ё vx±5.2 (амудӣ)
	for vx in ROAD_VX:
		for hz in ROAD_HZ:
			if absf(pos.x - vx) < ROAD_HALF + 0.6 and absf(absf(pos.z - hz) - 5.2) < 1.7:
				return true
			if absf(pos.z - hz) < ROAD_HALF + 0.6 and absf(absf(pos.x - vx) - 5.2) < 1.7:
				return true
	return false

func _ready() -> void:
	add_to_group("pedestrians")
	add_to_group("alertable")
	_build_body()
	_pick_new_target()

func _build_body() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)

	var j_col: Color = JACKET_COLORS[randi() % JACKET_COLORS.size()]
	var p_col: Color = PANTS_COLORS[randi() % PANTS_COLORS.size()]
	var s_col: Color = Color(0.85, 0.65, 0.50) if randf() > 0.5 else Color(0.78, 0.58, 0.44)
	var h_col: Color = Color(0.08, 0.06, 0.05) if randf() > 0.3 else Color(0.25, 0.18, 0.12)
	# Ҳама пиёдагардҳо — персонажҳои GLB-и Geniye (5 намуд омехта)
	model = HumanoidModel.create_humanoid(false, j_col, p_col, s_col, h_col, false)
	add_child(model)
	anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	chat_bubble = Label3D.new()
	chat_bubble.position = Vector3(0.0, 2.2, 0.0)
	chat_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chat_bubble.no_depth_test = true
	chat_bubble.pixel_size = 0.0045
	chat_bubble.font_size = 64
	chat_bubble.modulate = Color(1.0, 1.0, 1.0)
	chat_bubble.outline_size = 12
	chat_bubble.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
	chat_bubble.visible = false
	add_child(chat_bubble)

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	state_timer -= delta
	chat_cooldown = maxf(chat_cooldown - delta, 0.0)

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if anim_player != null and anim_player.current_animation != "idle":
				anim_player.play("idle")
			if state_timer <= 0.0:
				if not _try_start_chat():
					_pick_new_target()

		State.CHAT:
			if not is_instance_valid(chat_partner) or chat_partner.current_state != State.CHAT:
				_end_chat()
			else:
				var to_partner: Vector3 = chat_partner.global_position - global_position
				to_partner.y = 0.0
				var chat_dist: float = to_partner.length()
				if chat_dist > 1.7:
					var chat_dir: Vector3 = to_partner.normalized()
					var chat_speed: float = minf(walk_speed, chat_dist)
					velocity.x = chat_dir.x * chat_speed
					velocity.z = chat_dir.z * chat_speed
					rotation.y = lerp_angle(rotation.y, atan2(-chat_dir.x, -chat_dir.z), 8.0 * delta)
					if anim_player != null and anim_player.current_animation != "walk":
						anim_player.play("walk")
				else:
					velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
					if chat_dist > 0.05:
						var face_dir: Vector3 = to_partner.normalized()
						rotation.y = lerp_angle(rotation.y, atan2(-face_dir.x, -face_dir.z), 8.0 * delta)
					if anim_player != null and anim_player.current_animation != "idle":
						anim_player.play("idle")
					chat_phrase_timer -= delta
					if chat_phrase_timer <= 0.0:
						chat_phrase_timer = 2.4
						# Навбат ба навбат гап мезананд: танҳо як ҳубоб дида мешавад
						var my_turn: bool = not chat_bubble.visible
						chat_bubble.visible = my_turn
						chat_partner.chat_bubble.visible = not my_turn
						if my_turn:
							chat_bubble.text = CHAT_PHRASES[randi() % CHAT_PHRASES.size()]
						else:
							chat_partner.chat_bubble.text = CHAT_PHRASES[randi() % CHAT_PHRASES.size()]
				if state_timer <= 0.0:
					_end_chat()

		State.WANDER:
			var diff: Vector3 = target_pos - global_position
			diff.y = 0.0
			var dist: float = diff.length()
			if dist < 1.5 or state_timer <= 0.0:
				current_state = State.IDLE
				state_timer = randf_range(0.4, 1.2)
			else:
				var dir: Vector3 = diff.normalized()
				velocity.x = dir.x * walk_speed
				velocity.z = dir.z * walk_speed
				var target_angle: float = atan2(-dir.x, -dir.z)
				rotation.y = lerp_angle(rotation.y, target_angle, 6.0 * delta)
				if anim_player != null and anim_player.current_animation != "walk":
					anim_player.play("walk")

		State.FLEE:
			var flee_dir: Vector3 = (global_position - danger_point)
			flee_dir.y = 0.0
			if flee_dir.length_squared() < 0.1:
				flee_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			flee_dir = flee_dir.normalized()

			velocity.x = flee_dir.x * run_speed
			velocity.z = flee_dir.z * run_speed
			var target_angle: float = atan2(-flee_dir.x, -flee_dir.z)
			rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
			if anim_player != null and anim_player.current_animation != "run":
				anim_player.play("run")
			if state_timer <= 0.0:
				current_state = State.WANDER
				_pick_new_target()

		State.CROSS:
			# Аз зебра мегузарад; мошин наздик бошад, дар канори роҳ мунтазир
			var diff_c: Vector3 = target_pos - global_position
			diff_c.y = 0.0
			if diff_c.length() < 1.2 or state_timer <= 0.0:
				_pick_new_target()
			else:
				var on_road: bool = is_on_road(global_position)
				var car_near: bool = false
				for node in get_tree().get_nodes_in_group("drivable"):
					if node is Node3D and (node as Node3D).global_position.distance_to(global_position) < 15.0:
						car_near = true
						break
				if car_near and not on_road:
					velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
					if anim_player != null and anim_player.current_animation != "idle":
						anim_player.play("idle")
				else:
					var dir_c2: Vector3 = diff_c.normalized()
					var cross_speed: float = walk_speed * (1.35 if on_road else 1.0)
					velocity.x = dir_c2.x * cross_speed
					velocity.z = dir_c2.z * cross_speed
					rotation.y = lerp_angle(rotation.y, atan2(-dir_c2.x, -dir_c2.z), 8.0 * delta)
					if anim_player != null and anim_player.current_animation != "walk":
						anim_player.play("walk")

		State.ENTER_CAR:
			if not is_instance_valid(target_vehicle) or target_vehicle.is_controlled or target_vehicle.is_destroyed or target_vehicle.has_npc_driver or state_timer <= 0.0:
				target_vehicle = null
				_pick_new_target()
			else:
				var door: Vector3 = target_vehicle.global_position + target_vehicle.global_transform.basis.x * 1.6
				if is_on_road(door):
					# Дар дар роҳ аст — одам ба роҳ намебарояд, савор намешавад
					target_vehicle = null
					_pick_new_target()
					return
				var to_door: Vector3 = door - global_position
				to_door.y = 0.0
				if to_door.length() < 1.3:
					# Ба мошин савор мешавад ва ба роҳ мебарояд
					target_vehicle.set_npc_driver(true)
					target_vehicle.ai_traffic_enabled = true
					target_vehicle.traffic_speed_target = randf_range(9.0, 13.0)
					queue_free()
					return
				var dir_c: Vector3 = to_door.normalized()
				velocity.x = dir_c.x * walk_speed * 1.2
				velocity.z = dir_c.z * walk_speed * 1.2
				rotation.y = lerp_angle(rotation.y, atan2(-dir_c.x, -dir_c.z), 8.0 * delta)
				if anim_player != null and anim_player.current_animation != "walk":
					anim_player.play("walk")

	# Аз ҳамдигар дур меистанд, ҷамъ намешаванд (дар гапзанӣ не — ҷуфт меистад)
	for other in get_tree().get_nodes_in_group("pedestrians") if current_state != State.CHAT else []:
		if other != self and other != chat_partner and other is Node3D:
			var away: Vector3 = global_position - (other as Node3D).global_position
			away.y = 0.0
			if away.length() > 0.01 and away.length() < 2.2:
				velocity += away.normalized() * 1.6
	move_and_slide()
	_keep_off_roads()
	_keep_off_vehicles()

# Одам дар асфалт монд (spawn/гурехтан/бархӯрд) — фавран ба
# тротуари наздиктарини берун аз роҳ бароварда мешавад.
# Истисно танҳо: ҳолати CROSS дар тасмаи зебра.
func _keep_off_roads() -> void:
	if home_area.size.x > 0.0 and global_position.x < 520.0:
		return # МОШИНБОЗОР майдон аст, роҳ нест
	if not is_on_road(global_position):
		return
	if current_state == State.CROSS and is_on_zebra(global_position):
		return
	var pos: Vector3 = global_position
	var best: Vector3 = pos
	var best_d: float = 1e9
	# Номзадҳо: канори ҳар роҳ +0.6 м (тротуар)
	for vx in ROAD_VX:
		for side in [-1.0, 1.0]:
			var cand := Vector3(vx + side * (ROAD_HALF + 0.9), pos.y, pos.z)
			if not is_on_road(cand) and pos.distance_to(cand) < best_d:
				best_d = pos.distance_to(cand); best = cand
	for hz in ROAD_HZ:
		for side in [-1.0, 1.0]:
			var cand2 := Vector3(pos.x, pos.y, hz + side * (ROAD_HALF + 0.9))
			if not is_on_road(cand2) and pos.distance_to(cand2) < best_d:
				best_d = pos.distance_to(cand2); best = cand2
	for gx in [564.0, 620.0, 676.0]:
		for side in [-1.0, 1.0]:
			var cand3 := Vector3(gx + side * 8.5, pos.y, pos.z)
			if not is_on_road(cand3) and pos.distance_to(cand3) < best_d:
				best_d = pos.distance_to(cand3); best = cand3
	for gz in [-56.0, 0.0, 56.0]:
		for side in [-1.0, 1.0]:
			var cand4 := Vector3(pos.x, pos.y, gz + side * 8.5)
			if not is_on_road(cand4) and pos.distance_to(cand4) < best_d:
				best_d = pos.distance_to(cand4); best = cand4
	if best_d < 1e8:
		global_position = best
		velocity.x = 0.0
		velocity.z = 0.0
		if current_state == State.WANDER or current_state == State.FLEE:
			_pick_new_target()

# Одам ҳеҷ гоҳ дар болои мошин (бом/капот) ё дохили кузов намеистад:
# мошин ба ӯ расид — ба паҳлӯи мошин, ба замин бароварда мешавад.
func _keep_off_vehicles() -> void:
	for node in get_tree().get_nodes_in_group("drivable"):
		if not (node is Node3D):
			continue
		var car := node as Node3D
		var local: Vector3 = car.to_local(global_position)
		var size: Vector3 = car.get("body_size") if "body_size" in car else Vector3(1.8, 1.45, 4.2)
		if absf(local.x) < size.x * 0.5 + 0.35 and absf(local.z) < size.z * 0.5 + 0.35 \
				and local.y > -0.6 and local.y < size.y + 0.6:
			var side: float = 1.0 if local.x >= 0.0 else -1.0
			var out_pos: Vector3 = car.global_position + car.global_transform.basis.x.normalized() * side * (size.x * 0.5 + 0.75)
			out_pos.y = last_ground_y
			global_position = out_pos
			velocity.y = minf(velocity.y, 0.0)
			return
	if is_on_floor() and global_position.y < 2.0:
		last_ground_y = global_position.y

func _try_start_chat() -> bool:
	if chat_cooldown > 0.0 or randf() > 0.55:
		return false
	var best: Pedestrian = null
	var best_dist: float = 9.0
	for other in get_tree().get_nodes_in_group("pedestrians"):
		if other == self or not (other is Pedestrian):
			continue
		var ped := other as Pedestrian
		if ped.current_state != State.IDLE and ped.current_state != State.WANDER:
			continue
		if ped.chat_cooldown > 0.0 or ped.chat_partner != null:
			continue
		var d: float = global_position.distance_to(ped.global_position)
		if d > 2.0 and d < best_dist:
			best = ped
			best_dist = d
	if best == null:
		return false
	var dur: float = randf_range(6.0, 9.0)
	chat_partner = best
	best.chat_partner = self
	current_state = State.CHAT
	best.current_state = State.CHAT
	state_timer = dur
	best.state_timer = dur
	chat_phrase_timer = 0.1
	best.chat_phrase_timer = 999.0
	chat_bubble.text = CHAT_PHRASES[randi() % CHAT_PHRASES.size()]
	chat_bubble.visible = true
	best.chat_bubble.visible = false
	return true

func _end_chat() -> void:
	var partner: Pedestrian = chat_partner
	chat_partner = null
	chat_cooldown = randf_range(25.0, 45.0)
	if chat_bubble != null:
		chat_bubble.visible = false
	if is_instance_valid(partner) and partner.chat_partner == self:
		partner.chat_partner = null
		partner.chat_cooldown = randf_range(25.0, 45.0)
		if partner.chat_bubble != null:
			partner.chat_bubble.visible = false
		if partner.current_state == State.CHAT:
			partner._pick_new_target()
	if current_state == State.CHAT:
		_pick_new_target()

func _pick_new_target() -> void:
	current_state = State.WANDER
	state_timer = randf_range(10.0, 20.0)
	if home_area.size.x > 0.0:
		target_pos = Vector3(randf_range(home_area.position.x, home_area.end.x),
			global_position.y, randf_range(home_area.position.y, home_area.end.y))
	# Дар хиёбони марказӣ одам дар тротуар мемонад, ба асфалт намебарояд
	elif absf(global_position.x - 26.0) < 8.0 and global_position.z > -95.0 and global_position.z < 45.0:
		if randf() < 0.30:
			# Ба тарафи дигар аз зебраи назди чорроҳа мегузарад
			current_state = State.CROSS
			state_timer = 30.0
			var cross_z: float = -52.0
			for cz in [-88.0, -52.0, -16.0, 12.0, 48.0]:
				if absf(cz - global_position.z) < absf(cross_z - global_position.z):
					cross_z = cz
			var other_x: float = 31.0 if global_position.x < 26.0 else 21.0
			target_pos = Vector3(other_x, global_position.y, cross_z + 5.2)
		else:
			var walk_x: float = 21.0 if global_position.x < 26.0 else 31.0
			target_pos = Vector3(walk_x + randf_range(-0.8, 0.8), global_position.y, clampf(global_position.z + randf_range(-45.0, 45.0), -85.0, 35.0))
	else:
		# Танҳо тротуар: наздиктарини кӯчаи амудӣ, канори он ±5 м,
		# z аз роҳҳои кундаланг дур (дар чорроҳа намеистад)
		var vx_best: float = ROAD_VX[0]
		for vx in ROAD_VX:
			if absf(global_position.x - vx) < absf(global_position.x - vx_best):
				vx_best = vx
		var side_x2: float = vx_best + (5.0 if global_position.x >= vx_best else -5.0)
		var tz: float = clampf(global_position.z + randf_range(-50.0, 50.0), -118.0, 102.0)
		for hz in ROAD_HZ:
			if absf(tz - hz) < 5.0:
				tz = hz + (6.5 if tz >= hz else -6.5)
		target_pos = Vector3(side_x2 + randf_range(-0.7, 0.7), global_position.y, tz)

func go_to_vehicle(vehicle: VehicleController) -> void:
	if current_state == State.CHAT:
		_end_chat()
	target_vehicle = vehicle
	current_state = State.ENTER_CAR
	state_timer = 25.0

func flee_from(point: Vector3, duration: float) -> void:
	if current_state == State.CHAT:
		_end_chat()
	target_vehicle = null
	danger_point = point
	current_state = State.FLEE
	state_timer = duration

func on_gunshot_heard(gun_pos: Vector3) -> void:
	if global_position.distance_to(gun_pos) < 45.0:
		danger_point = gun_pos
		current_state = State.FLEE
		state_timer = randf_range(6.0, 10.0)

func take_damage(amount: float) -> void:
	health -= amount
	danger_point = global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
	current_state = State.FLEE
	state_timer = 8.0

	if health <= 0.0:
		current_state = State.DEAD
		# Мукофот ва ҷазо ба бозигар ҳангоми марги пиёдагард
		var player: PlayerController = get_tree().get_first_node_in_group("player") as PlayerController
		if player != null:
			player.cash += randi_range(25, 60)
			player.add_crime_stars(1)
		queue_free()
