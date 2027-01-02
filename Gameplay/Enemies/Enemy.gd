extends CharacterBody3D
class_name Enemy

# GTA-BOKHTAR
# Gameplay/Enemies/Enemy.gd
# Душманони мусаллаҳи шаҳри Бохтар (Мафия / Гангстерҳо) бо пистолет, тирпарронӣ ва ҳуҷум

enum State { PATROL, CHASE, ATTACK, DEAD }

@export var walk_speed: float = 2.6
@export var run_speed: float = 6.8
@export var health: float = 70.0
@export var aggro_range: float = 26.0
@export var attack_range: float = 14.0
@export var fire_interval: float = 1.3
@export var damage_per_shot: float = 12.0

var is_mission_target: bool = false
var is_police: bool = false # Милитсияи пиёда: танҳо вақте ҳамла мекунад, ки бозигар ситора дорад
var duty_post: Vector3 = Vector3(9999.0, 0.0, 9999.0) # Пости милитсия дар тротуар: патрул танҳо дар ҳамин хат
var arrest_distance: float = 2.2
var current_state: State = State.PATROL
var target_player: PlayerController
var patrol_target: Vector3 = Vector3.ZERO
var patrol_timer: float = 0.0
var shoot_timer: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var last_ground_y: float = 0.1

var model: Node3D
var anim_player: AnimationPlayer
var gun_audio: AudioStreamPlayer3D
var muzzle_light: OmniLight3D

func _ready() -> void:
	if is_police:
		add_to_group("police_officers")
		add_to_group("police")
		health = 90.0
	else:
		add_to_group("enemies")
	add_to_group("alertable")
	if is_mission_target:
		add_to_group("mission_targets")
	_build_body()
	_setup_audio()
	_pick_patrol_target()

func _build_body() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)

	# Либоси хоси гурӯҳҳои ҷиноӣ (Куртаи чармии сурху сиёҳ ва ҷинси сиёҳ)
	var jacket: Color = Color(0.10, 0.16, 0.32) if is_police else Color(0.55, 0.12, 0.12) # Либоси милитсия / гангстер
	var pants: Color = Color(0.08, 0.10, 0.18) if is_police else Color(0.08, 0.08, 0.10)
	model = HumanoidModel.create_humanoid(
		false,
		jacket,
		pants,
		Color(0.80, 0.60, 0.45), # Пӯст
		Color(0.05, 0.05, 0.05), # Мӯй
		true # Бо пистолет мусаллаҳ
	)
	add_child(model)
	if is_police:
		# Кулоҳи милитсия — аз одами одӣ фарқ кунад (текстураи GLB якхела аст)
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = Color(0.08, 0.14, 0.34)
		cap_mat.roughness = 0.6
		var cap_top := MeshInstance3D.new()
		cap_top.name = "PoliceCap"
		var cap_cyl := CylinderMesh.new()
		cap_cyl.top_radius = 0.13
		cap_cyl.bottom_radius = 0.145
		cap_cyl.height = 0.09
		cap_top.mesh = cap_cyl
		cap_top.material_override = cap_mat
		cap_top.position = Vector3(0.0, 1.76, 0.0)
		add_child(cap_top)
		var brim := MeshInstance3D.new()
		brim.name = "PoliceCapBrim"
		var brim_box := BoxMesh.new()
		brim_box.size = Vector3(0.20, 0.02, 0.14)
		brim.mesh = brim_box
		brim.material_override = cap_mat
		brim.position = Vector3(0.0, 1.72, -0.16) # модел рӯ ба -Z
		add_child(brim)

	anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	muzzle_light = model.find_child("MuzzleLight", true, false) as OmniLight3D

func _setup_audio() -> void:
	gun_audio = AudioStreamPlayer3D.new()
	gun_audio.name = "EnemyGunAudio"
	if ResourceLoader.exists("res://Audio/Weapons/pistol-shot.wav"):
		gun_audio.stream = load("res://Audio/Weapons/pistol-shot.wav")
	gun_audio.volume_db = 1.0
	gun_audio.max_distance = 50.0
	add_child(gun_audio)

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController

	shoot_timer = maxf(shoot_timer - delta, 0.0)

	# Бозигар дар мошин бошад ҳам ҳадаф аст: мошинро таъқиб ва тир мезанем

	if is_police and is_instance_valid(target_player):
		_process_police_officer(delta)
		move_and_slide()
		_keep_off_vehicles()
		return

	if is_instance_valid(target_player):
		var dist_to_player: float = global_position.distance_to(_target_position())
		if dist_to_player <= attack_range:
			current_state = State.ATTACK
		elif dist_to_player <= aggro_range or current_state == State.CHASE:
			current_state = State.CHASE
		else:
			current_state = State.PATROL

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)

	move_and_slide()
	_keep_off_vehicles()

# Одам ҳеҷ гоҳ дар болои мошин ё дохили кузов намеистад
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

func _process_patrol(delta: float) -> void:
	patrol_timer -= delta
	var diff: Vector3 = patrol_target - global_position
	diff.y = 0.0
	if diff.length() < 1.5 or patrol_timer <= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		if anim_player != null and anim_player.current_animation != "idle":
			anim_player.play("idle")
		if patrol_timer <= -2.0:
			_pick_patrol_target()
	else:
		var dir: Vector3 = diff.normalized()
		velocity.x = dir.x * walk_speed
		velocity.z = dir.z * walk_speed
		var target_angle: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 6.0 * delta)
		if anim_player != null and anim_player.current_animation != "walk":
			anim_player.play("walk")

func _target_position() -> Vector3:
	if is_instance_valid(target_player) and is_instance_valid(target_player.current_vehicle):
		return target_player.current_vehicle.global_position
	return target_player.global_position if is_instance_valid(target_player) else global_position

func _process_chase(delta: float) -> void:
	if not is_instance_valid(target_player):
		return
	var diff: Vector3 = _target_position() - global_position
	diff.y = 0.0
	var dir: Vector3 = diff.normalized()
	velocity.x = dir.x * run_speed
	velocity.z = dir.z * run_speed
	var target_angle: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
	if anim_player != null and anim_player.current_animation != "run":
		anim_player.play("run")

func _process_attack(delta: float) -> void:
	if not is_instance_valid(target_player):
		return
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)

	# Рӯ ба сӯи қаҳрамон гардондан
	var diff: Vector3 = _target_position() - global_position
	diff.y = 0.0
	var target_angle: float = atan2(-diff.x, -diff.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 14.0 * delta)

	# Тирпарронӣ ба қаҳрамон
	if shoot_timer <= 0.0:
		shoot_timer = fire_interval
		_fire_at_player()

func _fire_at_player() -> void:
	if gun_audio != null:
		gun_audio.play()

	if muzzle_light != null:
		muzzle_light.visible = true
		var tween: Tween = create_tween()
		tween.tween_callback(func(): muzzle_light.visible = false).set_delay(0.06)

	if anim_player != null and anim_player.has_animation("shoot"):
		anim_player.play("shoot")

	# Рентген (Raycast) ба сӯи қаҳрамон
	if is_instance_valid(target_player):
		var ray_origin: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
		var ray_target: Vector3 = _target_position() + Vector3(0.0, 1.2, 0.0)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_target)
		query.exclude = [get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		var collider: Object = hit.get("collider") as Object
		if collider == target_player:
			target_player.take_damage(damage_per_shot)
		elif is_instance_valid(target_player.current_vehicle) and collider == target_player.current_vehicle:
			# Тир ба мошин: мошин вайрон мешавад, бозигар каме осеб мебинад
			target_player.current_vehicle.take_damage(damage_per_shot * 1.5)
			target_player.take_damage(damage_per_shot * 0.35)

func _process_police_officer(delta: float) -> void:
	var wanted: int = target_player.wanted_level
	if wanted <= 0:
		current_state = State.PATROL
		_process_patrol(delta)
		return
	var dist: float = global_position.distance_to(_target_position())
	if wanted <= 2:
		# 1–2 ситора: давида меояд ва дастгир мекунад, тир намепаронад
		if dist < arrest_distance and target_player.current_vehicle == null:
			velocity.x = 0.0
			velocity.z = 0.0
			target_player.get_arrested()
		else:
			_process_chase(delta)
	elif dist <= attack_range:
		# 3+ ситора: тирандозӣ
		if dist < arrest_distance and target_player.current_vehicle == null and wanted <= 3:
			target_player.get_arrested()
		else:
			_process_attack(delta)
	else:
		_process_chase(delta)

func _pick_patrol_target() -> void:
	patrol_timer = randf_range(5.0, 9.0)
	if is_police and duty_post.x < 9000.0:
		# Дар пости худ мемонад: танҳо дар тротуар, ба роҳ намебарояд
		patrol_target = duty_post + Vector3(0.0, 0.0, randf_range(-6.0, 6.0))
		return
	var offset: Vector3 = Vector3(randf_range(-18.0, 18.0), 0.0, randf_range(-18.0, 18.0))
	patrol_target = global_position + offset

func on_gunshot_heard(gun_pos: Vector3) -> void:
	if is_police:
		return
	if global_position.distance_to(gun_pos) < 55.0:
		current_state = State.CHASE

func take_damage(amount: float) -> void:
	health -= amount
	current_state = State.CHASE
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController

	if is_police and is_instance_valid(target_player):
		target_player.add_crime_stars(2 if health <= 0.0 else 1)

	if health <= 0.0:
		current_state = State.DEAD
		# Мукофот: Пул ва тир барои қаҳрамон
		if is_instance_valid(target_player):
			target_player.cash += randi_range(150, 320)
			if not is_police:
				target_player.add_respect(2)
			if target_player.has_method("add_ammo"):
				target_player.add_ammo(target_player.current_weapon, 20)
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		if is_mission_target and mm != null and mm.has_method("notify_enemy_killed"):
			mm.call("notify_enemy_killed")
		queue_free()
