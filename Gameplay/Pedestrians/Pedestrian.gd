extends CharacterBody3D
class_name Pedestrian

# GTA-BOKHTAR
# Gameplay/Pedestrians/Pedestrian.gd
# Пиёдагардони шаҳри Бохтар бо зеҳни сунъии гаштугузор (AI Wander) ва гурехтан аз хатар (Flee)

enum State { IDLE, WANDER, FLEE, DEAD, ENTER_CAR }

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

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	state_timer -= delta

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if anim_player != null and anim_player.current_animation != "idle":
				anim_player.play("idle")
			if state_timer <= 0.0:
				_pick_new_target()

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

		State.ENTER_CAR:
			if not is_instance_valid(target_vehicle) or target_vehicle.is_controlled or target_vehicle.is_destroyed or target_vehicle.has_npc_driver or state_timer <= 0.0:
				target_vehicle = null
				_pick_new_target()
			else:
				var door: Vector3 = target_vehicle.global_position + target_vehicle.global_transform.basis.x * 1.6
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

	# Аз ҳамдигар дур меистанд, ҷамъ намешаванд
	for other in get_tree().get_nodes_in_group("pedestrians"):
		if other != self and other is Node3D:
			var away: Vector3 = global_position - (other as Node3D).global_position
			away.y = 0.0
			if away.length() > 0.01 and away.length() < 2.2:
				velocity += away.normalized() * 1.6
	move_and_slide()

func _pick_new_target() -> void:
	current_state = State.WANDER
	state_timer = randf_range(10.0, 20.0)
	if home_area.size.x > 0.0:
		target_pos = Vector3(randf_range(home_area.position.x, home_area.end.x),
			global_position.y, randf_range(home_area.position.y, home_area.end.y))
	# Дар хиёбони марказӣ одам дар тротуар мемонад, ба асфалт намебарояд
	elif absf(global_position.x - 26.0) < 8.0 and global_position.z > -95.0 and global_position.z < 45.0:
		var walk_x: float = 21.0 if global_position.x < 26.0 else 31.0
		target_pos = Vector3(walk_x + randf_range(-0.8, 0.8), global_position.y, clampf(global_position.z + randf_range(-45.0, 45.0), -85.0, 35.0))
	else:
		var offset: Vector3 = Vector3(randf_range(-70.0, 70.0), 0.0, randf_range(-70.0, 70.0))
		target_pos = global_position + offset

func go_to_vehicle(vehicle: VehicleController) -> void:
	target_vehicle = vehicle
	current_state = State.ENTER_CAR
	state_timer = 25.0

func flee_from(point: Vector3, duration: float) -> void:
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
