extends CharacterBody3D
class_name PoliceOfficer

# GTA-BOKHTAR
# Gameplay/Police/PoliceOfficer.gd
# Кормандони милитсия ва ОМОН барои таъқиби бозигар дар 1–5 ситора

enum State { PATROL, CHASE, ATTACK, DEAD }

@export var walk_speed: float = 2.8
@export var run_speed: float = 7.2
@export var health: float = 80.0
@export var attack_range: float = 18.0
@export var fire_interval: float = 1.05
@export var damage_per_shot: float = 11.0
@export var is_omon: bool = false
@export var is_reinforcement: bool = true

var current_state: State = State.PATROL
var target_player: PlayerController
var shoot_timer: float = 0.0
var patrol_target: Vector3 = Vector3.ZERO
var patrol_timer: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var model: Node3D
var anim_player: AnimationPlayer
var gun_audio: AudioStreamPlayer3D
var muzzle_light: OmniLight3D

func _ready() -> void:
	add_to_group("police_officers")
	add_to_group("police")
	add_to_group("alertable")
	if is_omon:
		health = 135.0
		run_speed = 7.8
		fire_interval = 0.45
		damage_per_shot = 14.0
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

	var jacket_col: Color = Color(0.05, 0.08, 0.14) if is_omon else Color(0.08, 0.16, 0.36)
	var pants_col: Color = Color(0.05, 0.06, 0.09) if is_omon else Color(0.07, 0.11, 0.24)
	model = HumanoidModel.create_humanoid(
		false,
		jacket_col,
		pants_col,
		Color(0.84, 0.64, 0.48),
		Color(0.05, 0.05, 0.06),
		true
	)
	add_child(model)

	var weapons_node: Node = model.find_child("Weapons", true, false)
	if weapons_node != null and is_omon:
		var pistol_node: Node3D = weapons_node.get_node_or_null("Pistol") as Node3D
		var ak_node: Node3D = weapons_node.get_node_or_null("AK47") as Node3D
		if pistol_node != null: pistol_node.visible = false
		if ak_node != null: ak_node.visible = true

	anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	muzzle_light = model.find_child("MuzzleLight", true, false) as OmniLight3D

func _setup_audio() -> void:
	gun_audio = AudioStreamPlayer3D.new()
	gun_audio.name = "PoliceGunAudio"
	var sound_path: String = "res://Audio/Weapons/ak47-shot.wav" if is_omon else "res://Audio/Weapons/pistol-shot.wav"
	if ResourceLoader.exists(sound_path):
		gun_audio.stream = load(sound_path)
	gun_audio.volume_db = 0.5
	gun_audio.max_distance = 55.0
	add_child(gun_audio)

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController

	shoot_timer = maxf(shoot_timer - delta, 0.0)

	if is_instance_valid(target_player) and target_player.wanted_level > 0:
		var target_pos: Vector3 = _get_target_pos()
		var dist: float = global_position.distance_to(target_pos)
		if dist < 2.4 and target_player.current_vehicle == null:
			target_player.get_arrested()
			return
		elif dist <= attack_range:
			current_state = State.ATTACK
		else:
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
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 6.0 * delta)
		if anim_player != null and anim_player.current_animation != "walk":
			anim_player.play("walk")

func _process_chase(delta: float) -> void:
	if not is_instance_valid(target_player):
		return
	var diff: Vector3 = _get_target_pos() - global_position
	diff.y = 0.0
	if diff.length_squared() < 0.01:
		return
	var dir: Vector3 = diff.normalized()
	velocity.x = dir.x * run_speed
	velocity.z = dir.z * run_speed
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
	if anim_player != null and anim_player.current_animation != "run":
		anim_player.play("run")

func _process_attack(delta: float) -> void:
	if not is_instance_valid(target_player):
		return
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	var diff: Vector3 = _get_target_pos() - global_position
	diff.y = 0.0
	if diff.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-diff.x, -diff.z), 14.0 * delta)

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
			target_player.take_damage(damage_per_shot * 0.55)

func _pick_patrol_target() -> void:
	patrol_timer = randf_range(5.0, 9.0)
	patrol_target = global_position + Vector3(randf_range(-16.0, 16.0), 0.0, randf_range(-16.0, 16.0))

func on_crime_committed(culprit: PlayerController) -> void:
	target_player = culprit
	if culprit != null and culprit.wanted_level > 0:
		current_state = State.CHASE

func on_gunshot_heard(gun_pos: Vector3) -> void:
	if is_instance_valid(target_player) and target_player.wanted_level > 0 and global_position.distance_to(gun_pos) < 60.0:
		current_state = State.CHASE

func apply_vehicle_knockback(impulse: Vector3) -> void:
	velocity += impulse

func take_damage(amount: float) -> void:
	health -= amount
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController
	current_state = State.CHASE
	if health <= 0.0:
		current_state = State.DEAD
		if is_instance_valid(target_player):
			target_player.cash += randi_range(80, 180)
			target_player.add_respect(20)
			if target_player.has_method("add_ammo"):
				target_player.add_ammo(PlayerController.WeaponType.AK47 if is_omon else PlayerController.WeaponType.PISTOL, 20)
		queue_free()
