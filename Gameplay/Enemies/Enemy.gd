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

var current_state: State = State.PATROL
var target_player: PlayerController
var patrol_target: Vector3 = Vector3.ZERO
var patrol_timer: float = 0.0
var shoot_timer: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var model: Node3D
var anim_player: AnimationPlayer
var gun_audio: AudioStreamPlayer3D
var muzzle_light: OmniLight3D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("alertable")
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
	model = HumanoidModel.create_humanoid(
		false,
		Color(0.55, 0.12, 0.12), # Сурхи торики гангстерӣ
		Color(0.08, 0.08, 0.10), # Сиёҳи сирф
		Color(0.80, 0.60, 0.45), # Пӯст
		Color(0.05, 0.05, 0.05), # Мӯй
		true # Бо пистолет мусаллаҳ
	)
	add_child(model)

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

	if is_instance_valid(target_player):
		var target_node: Node3D = target_player.current_vehicle if is_instance_valid(target_player.current_vehicle) else target_player
		var dist_to_player: float = global_position.distance_to(target_node.global_position)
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

func _get_target_pos() -> Vector3:
	if is_instance_valid(target_player.current_vehicle):
		return target_player.current_vehicle.global_position
	return target_player.global_position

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

func _process_chase(delta: float) -> void:
	if not is_instance_valid(target_player):
		return
	var diff: Vector3 = _get_target_pos() - global_position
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
	var diff: Vector3 = _get_target_pos() - global_position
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

	# Рентген (Raycast) ба сӯи қаҳрамон ё мошини ӯ
	if is_instance_valid(target_player):
		var ray_origin: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
		var ray_target: Vector3 = _get_target_pos() + Vector3(0.0, 1.0, 0.0)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_target)
		query.exclude = [get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		var collider: Object = hit.get("collider") as Object
		if collider == target_player:
			target_player.take_damage(damage_per_shot)
		elif is_instance_valid(target_player.current_vehicle) and collider == target_player.current_vehicle:
			target_player.take_damage(damage_per_shot * 0.65)

func _pick_patrol_target() -> void:
	patrol_timer = randf_range(5.0, 9.0)
	var offset: Vector3 = Vector3(randf_range(-18.0, 18.0), 0.0, randf_range(-18.0, 18.0))
	patrol_target = global_position + offset

func on_gunshot_heard(gun_pos: Vector3) -> void:
	if global_position.distance_to(gun_pos) < 55.0:
		current_state = State.CHASE

func apply_vehicle_knockback(impulse: Vector3) -> void:
	velocity += impulse

func take_damage(amount: float) -> void:
	health -= amount
	current_state = State.CHASE
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController

	if health <= 0.0:
		current_state = State.DEAD
		# Мукофот: Пул, тир ва Эҳтиром (Respect) барои қаҳрамон
		if is_instance_valid(target_player):
			target_player.cash += randi_range(150, 320)
			target_player.add_respect(15)
			target_player.aim_skill = minf(target_player.aim_skill + 0.04, 3.0)
			if target_player.has_method("add_ammo"):
				target_player.add_ammo(target_player.current_weapon, 20)
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		if mm != null and mm.has_method("notify_enemy_killed"):
			mm.call("notify_enemy_killed")
		queue_free()
