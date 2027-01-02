extends CharacterBody3D
class_name PlayerController

const MOBILE_HUD_SCENE: PackedScene = preload("res://UI/MobileControls/MobileHUD.tscn")

signal shot_fired(target)
signal interaction_completed(target)
signal died
signal arrested

# GTA-BOKHTAR
# Gameplay/Player/PlayerController.gd
# Godot 4.x

@export var walk_speed: float = 5.0
@export var run_speed: float = 9.5
@export var crouch_speed: float = 2.5
@export var jump_velocity: float = 5.2
@export var acceleration: float = 12.0
@export var friction: float = 14.0
@export var rotation_speed: float = 12.0
enum WeaponType { FISTS, PISTOL, AK47, SHOTGUN, SNIPER, ENERGY_SHOTGUN, FREEZE_GUN, RAIL_GUN, ROTARY_GUN }

@export var mouse_sensitivity: float = 0.0028
@export var touch_sensitivity: float = 0.0045
@export var fire_range: float = 100.0
@export var fire_cooldown: float = 0.2
@export var interaction_range: float = 3.0

@export var max_health: float = 100.0
@export var health: float = 100.0
@export var armor: float = 50.0
@export var cash: int = 2500
@export var wanted_level: int = 0
# Тавонмандӣ (Stamina) ва обрӯ (Respect) — мисли GTA San Andreas
@export var max_stamina: float = 100.0
var stamina: float = 100.0
var exhausted: bool = false
var stamina_regen_delay: float = 0.0
const STAMINA_DRAIN: float = 16.0
const STAMINA_REGEN: float = 11.0
const STAMINA_JUMP_COST: float = 7.0
var respect: int = 0
const RESPECT_RANKS: Array = [
	[0, "Навкор"], [100, "Ошнои маҳалла"], [300, "Бародари кӯча"],
	[800, "Обрӯманд"], [1800, "Калони маҳалла"], [3500, "Шоҳи Бохтар"]
]
@export var current_weapon: WeaponType = WeaponType.PISTOL
var owned_vehicle_ids: Array[String] = []

var weapon_ammo: Dictionary = {
	WeaponType.FISTS: 999,
	WeaponType.PISTOL: 60,
	WeaponType.AK47: 180,
	WeaponType.SHOTGUN: 30,
	WeaponType.SNIPER: 20,
	WeaponType.ENERGY_SHOTGUN: 24,
	WeaponType.FREEZE_GUN: 40,
	WeaponType.RAIL_GUN: 12,
	WeaponType.ROTARY_GUN: 300
}
var ammo: int:
	get:
		return weapon_ammo.get(current_weapon, 0)
	set(val):
		weapon_ammo[current_weapon] = val

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_yaw: float = 0.0
var camera_pitch: float = -0.28
var is_running: bool = false
var is_crouching: bool = false
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var fire_cooldown_timer: float = 0.0
var fire_queued: bool = false
var interaction_queued: bool = false
var current_vehicle: VehicleController
var last_ground_y: float = 0.1
var gunshot_sound_player: AudioStreamPlayer3D
var crime_cooldown_timer: float = 0.0
var respawn_position: Vector3 = Vector3(0.0, 1.5, 8.0)
const ARREST_POSITION: Vector3 = Vector3(12.0, 1.5, 4.0) # Пойгоҳи шӯъбаи милитсия
const FALL_LIMIT_Y: float = -60.0

# Садоҳои аслиҳа
var weapon_sounds: Dictionary = {}
var footstep_player: AudioStreamPlayer3D
var footstep_timer: float = 0.0

# Аз MobileControls меояд
var mobile_move_input: Vector2 = Vector2.ZERO
var mobile_run_pressed: bool = false
var mobile_brake_pressed: bool = false
var mobile_jump_pressed: bool = false
var mobile_crouch_pressed: bool = false

@onready var camera_pivot: Node3D = get_node_or_null("CameraPivot")
@onready var model: Node3D = get_node_or_null("Model")
@onready var animation_player: AnimationPlayer = get_node_or_null("Model/AnimationPlayer")

func _ready() -> void:
	add_to_group("player")
	var sensitivity_scale: float = float(MainMenu.get_setting("sensitivity", 1.0))
	mouse_sensitivity *= sensitivity_scale
	touch_sensitivity *= sensitivity_scale
	_setup_audio()
	# Ҳамеша HUD-ро барои Crosshair, Health, ва Назорати бозӣ бор мекунем
	if get_tree().get_first_node_in_group("mobile_hud") == null:
		var mobile_hud: CanvasLayer = MOBILE_HUD_SCENE.instantiate() as CanvasLayer
		get_tree().root.add_child(mobile_hud)
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	set_weapon(current_weapon)

func _setup_audio() -> void:
	gunshot_sound_player = AudioStreamPlayer3D.new()
	gunshot_sound_player.name = "GunshotAudio"
	gunshot_sound_player.volume_db = 2.0
	gunshot_sound_player.max_distance = 65.0
	add_child(gunshot_sound_player)

	if ResourceLoader.exists("res://Audio/Weapons/pistol-shot.wav"):
		weapon_sounds[WeaponType.PISTOL] = load("res://Audio/Weapons/pistol-shot.wav")
	if ResourceLoader.exists("res://Audio/Weapons/ak47-shot.wav"):
		weapon_sounds[WeaponType.AK47] = load("res://Audio/Weapons/ak47-shot.wav")
	if ResourceLoader.exists("res://Audio/Weapons/shotgun-shot.wav"):
		weapon_sounds[WeaponType.SHOTGUN] = load("res://Audio/Weapons/shotgun-shot.wav")
	footstep_player = AudioStreamPlayer3D.new()
	footstep_player.name = "FootstepAudio"
	footstep_player.volume_db = -8.0
	footstep_player.max_distance = 20.0
	if ResourceLoader.exists("res://Audio/Player/footstep.wav"):
		footstep_player.stream = load("res://Audio/Player/footstep.wav")
	add_child(footstep_player)
	if ResourceLoader.exists("res://Audio/Weapons/punch.wav"):
		weapon_sounds[WeaponType.FISTS] = load("res://Audio/Weapons/punch.wav")

func set_weapon(type: WeaponType) -> void:
	current_weapon = type
	match current_weapon:
		WeaponType.FISTS:
			fire_cooldown = 0.35
		WeaponType.PISTOL:
			fire_cooldown = 0.22
		WeaponType.AK47:
			fire_cooldown = 0.10
		WeaponType.SHOTGUN:
			fire_cooldown = 0.75
		WeaponType.SNIPER:
			fire_cooldown = 1.1
		WeaponType.ENERGY_SHOTGUN:
			fire_cooldown = 0.65
		WeaponType.FREEZE_GUN:
			fire_cooldown = 0.3
		WeaponType.RAIL_GUN:
			fire_cooldown = 1.4
		WeaponType.ROTARY_GUN:
			fire_cooldown = 0.07

	if model != null:
		var weapons_node: Node = model.find_child("Weapons", true, false)
		if weapons_node != null:
			var pistol_node: Node3D = weapons_node.get_node_or_null("Pistol") as Node3D
			var ak_node: Node3D = weapons_node.get_node_or_null("AK47") as Node3D
			var shot_node: Node3D = weapons_node.get_node_or_null("Shotgun") as Node3D
			if pistol_node != null: pistol_node.visible = (current_weapon == WeaponType.PISTOL)
			if ak_node != null: ak_node.visible = (current_weapon == WeaponType.AK47)
			if shot_node != null: shot_node.visible = (current_weapon == WeaponType.SHOTGUN)
			var glb_names := {WeaponType.SNIPER: "SniperRifle", WeaponType.ENERGY_SHOTGUN: "EnergyShotgun", WeaponType.FREEZE_GUN: "FreezeGun", WeaponType.RAIL_GUN: "RailGun", WeaponType.ROTARY_GUN: "RotaryGun"}
			for wt in glb_names:
				var wn: Node3D = weapons_node.get_node_or_null(glb_names[wt]) as Node3D
				if wn != null: wn.visible = (current_weapon == wt)
	var cam := _get_player_camera()
	if cam != null:
		cam.fov = 32.0 if current_weapon == WeaponType.SNIPER else 70.0

func add_ammo(type: WeaponType, count: int) -> void:
	if weapon_ammo.has(type):
		weapon_ammo[type] += count

func cycle_weapon() -> void:
	var next_type: int = (int(current_weapon) + 1) % 9
	set_weapon(WeaponType.values()[next_type])

func _unhandled_input(event: InputEvent) -> void:
	rotate_camera_with_mouse(event)
	rotate_camera_with_touch(event)
	
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("ui_accept"):
		jump_buffer_timer = 0.12
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			interact()
		elif event.keycode == KEY_1:
			set_weapon(WeaponType.FISTS)
		elif event.keycode == KEY_2:
			set_weapon(WeaponType.PISTOL)
		elif event.keycode == KEY_3:
			set_weapon(WeaponType.AK47)
		elif event.keycode == KEY_4:
			set_weapon(WeaponType.SHOTGUN)
		elif event.keycode == KEY_5:
			set_weapon(WeaponType.SNIPER)
		elif event.keycode == KEY_6:
			set_weapon(WeaponType.ENERGY_SHOTGUN)
		elif event.keycode == KEY_7:
			set_weapon(WeaponType.FREEZE_GUN)
		elif event.keycode == KEY_8:
			set_weapon(WeaponType.RAIL_GUN)
		elif event.keycode == KEY_9:
			set_weapon(WeaponType.ROTARY_GUN)
		elif event.keycode == KEY_Q:
			cycle_weapon()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Ламси экран (touch) дар мобилӣ тир намепаррад — барои он тугмаи FIRE ҳаст
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if OS.has_feature("pc") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		fire()

func _physics_process(delta: float) -> void:
	fire_cooldown_timer = maxf(fire_cooldown_timer - delta, 0.0)
	if crime_cooldown_timer > 0.0:
		crime_cooldown_timer = maxf(crime_cooldown_timer - delta, 0.0)
		if crime_cooldown_timer <= 0.0 and wanted_level > 0:
			wanted_level -= 1
			if wanted_level > 0:
				crime_cooldown_timer = 20.0

	if is_instance_valid(current_vehicle):
		# Бозигар бо мошин ҳаракат мекунад (барои миссия, дӯкон, полис, радар ва сабт)
		global_position = current_vehicle.global_position
		velocity = Vector3.ZERO
		current_vehicle.set_mobile_move_input(mobile_move_input)
		current_vehicle.set_mobile_run_pressed(mobile_run_pressed)
		current_vehicle.set_mobile_brake_pressed(mobile_brake_pressed)
		process_queued_actions()
		update_camera()
		return
	update_timers(delta)
	apply_gravity(delta)
	jump()
	move(delta)
	process_queued_actions()
	update_camera()
	update_animation()
	move_and_slide()
	_keep_off_vehicles()
	_update_footsteps(delta)
	if global_position.y < FALL_LIMIT_Y:
		_teleport_to(respawn_position)

# Бозигар ҳеҷ гоҳ дар болои мошин (бом/капот) ё дохили кузов намеистад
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

# ---------- Функсияҳои худи Player ----------

func rotate_camera_with_mouse(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * mouse_sensitivity
		camera_pitch = clamp(camera_pitch - event.relative.y * mouse_sensitivity, -1.15, 0.65)

func rotate_camera_with_touch(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var screen_w: float = get_viewport().get_visible_rect().size.x
		if event.position.x > screen_w * 0.45:
			camera_yaw -= event.relative.x * touch_sensitivity
			camera_pitch = clamp(camera_pitch - event.relative.y * touch_sensitivity, -1.15, 0.65)

func update_timers(delta: float) -> void:
	if is_on_floor():
		coyote_timer = 0.12
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)
	jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		var multiplier: float = 1.6 if velocity.y < 0.0 else 1.0
		velocity.y -= gravity * multiplier * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5

func jump() -> void:
	if mobile_jump_pressed:
		jump_buffer_timer = 0.12
		mobile_jump_pressed = false
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0 and not is_crouching:
		velocity.y = jump_velocity
		stamina = maxf(stamina - STAMINA_JUMP_COST, 0.0)
		stamina_regen_delay = 0.8
		coyote_timer = 0.0
		jump_buffer_timer = 0.0

func get_move_input() -> Vector2:
	var input_dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	if mobile_move_input.length() > 0.1:
		input_dir = mobile_move_input
	return input_dir.limit_length(1.0)

func move(delta: float) -> void:
	var input_dir: Vector2 = get_move_input()
	var direction: Vector3 = Basis(Vector3.UP, camera_yaw) * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.001 else Vector3.ZERO

	is_crouching = mobile_crouch_pressed or Input.is_key_pressed(KEY_CTRL)
	is_running = (mobile_run_pressed or Input.is_key_pressed(KEY_SHIFT)) and not is_crouching
	_update_stamina(delta, direction != Vector3.ZERO)

	var target_speed: float = walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif is_running:
		target_speed = run_speed

	var target_velocity: Vector3 = direction * target_speed
	var blend: float = friction if direction == Vector3.ZERO else acceleration
	velocity.x = move_toward(velocity.x, target_velocity.x, blend * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, blend * delta)

	if model != null and direction != Vector3.ZERO:
		var target_angle: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, 1.0 - exp(-rotation_speed * delta))

func update_camera() -> void:
	if camera_pivot == null:
		return
	var yaw: float = camera_yaw
	if is_instance_valid(current_vehicle):
		# Мошин ба +Z меравад, камера бояд аз қафои мошин нигоҳ кунад
		yaw += PI
	camera_pivot.rotation = Vector3(camera_pitch, yaw, 0.0)

func get_view_forward() -> Vector3:
	var camera: Camera3D = _get_player_camera()
	if camera == null:
		return Vector3.FORWARD
	return -camera.global_transform.basis.z

func update_animation() -> void:
	if animation_player == null:
		return

	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var animation_name: String = "idle"

	if not is_on_floor():
		animation_name = "jump"
	elif is_crouching:
		animation_name = "crouch"
	elif is_running and horizontal_speed > 0.5:
		animation_name = "run"
	elif horizontal_speed > 0.1:
		animation_name = "walk"

	if animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name:
			animation_player.play(animation_name)

func set_mobile_move_input(value: Vector2) -> void:
	mobile_move_input = value.limit_length(1.0)

func set_mobile_run_pressed(value: bool) -> void:
	mobile_run_pressed = value

func set_mobile_brake_pressed(value: bool) -> void:
	mobile_brake_pressed = value

func set_mobile_jump_pressed(value: bool) -> void:
	mobile_jump_pressed = value
	if value and is_instance_valid(current_vehicle):
		current_vehicle.set_mobile_jump_pressed(true)

func set_mobile_crouch_pressed(value: bool) -> void:
	mobile_crouch_pressed = value

func queue_jump() -> void:
	if is_instance_valid(current_vehicle):
		current_vehicle.exit_vehicle()
		return
	jump_buffer_timer = 0.12

func fire() -> void:
	fire_queued = true

func interact() -> void:
	interaction_queued = true

func nearest_vehicle() -> Node3D:
	# Кнопкаи мошин танҳо назди мошини саворшаванда: масофа аз
	# канори кузов (на марказ), фурӯшӣ/вайрон ҳисоб намешавад.
	var best: Node3D = null
	var best_dist: float = 3.2
	for node in get_tree().get_nodes_in_group("drivable"):
		if node is Node3D:
			if bool(node.get("for_sale")) or bool(node.get("is_destroyed")):
				continue
			var car := node as Node3D
			var local: Vector3 = car.to_local(global_position)
			var size: Vector3 = car.get("body_size") if "body_size" in car else Vector3(1.8, 1.45, 4.2)
			var dx: float = maxf(absf(local.x) - size.x * 0.5, 0.0)
			var dz: float = maxf(absf(local.z) - size.z * 0.5, 0.0)
			var d: float = sqrt(dx * dx + dz * dz)
			if d < best_dist:
				best_dist = d
				best = car
	return best

func enter_nearest_vehicle() -> bool:
	var car: Node3D = nearest_vehicle()
	if car != null and car.has_method("interact"):
		car.call("interact", self)
		return current_vehicle != null
	return false

func process_queued_actions() -> void:
	if fire_queued and fire_cooldown_timer <= 0.0:
		fire_queued = false
		fire_cooldown_timer = fire_cooldown
		_fire_in_camera_direction()
	if interaction_queued:
		interaction_queued = false
		if is_instance_valid(current_vehicle):
			current_vehicle.exit_vehicle()
		elif not enter_nearest_vehicle():
			_interact_in_camera_direction()

func _fire_in_camera_direction() -> void:
	if current_weapon != WeaponType.FISTS:
		if weapon_ammo[current_weapon] <= 0:
			return
		weapon_ammo[current_weapon] -= 1

	# Садои аслиҳаи фаъол
	if gunshot_sound_player != null and weapon_sounds.has(current_weapon):
		gunshot_sound_player.stream = weapon_sounds[current_weapon]
		gunshot_sound_player.play()

	# Оташи мили таппонча (барои пистолет, АК-47 ва шикорӣ)
	if current_weapon != WeaponType.FISTS and model != null:
		var weapons_node: Node = model.find_child("Weapons", true, false)
		if weapons_node != null:
			var active_gun: Node = null
			if current_weapon == WeaponType.PISTOL: active_gun = weapons_node.get_node_or_null("Pistol")
			elif current_weapon == WeaponType.AK47: active_gun = weapons_node.get_node_or_null("AK47")
			elif current_weapon == WeaponType.SHOTGUN: active_gun = weapons_node.get_node_or_null("Shotgun")
			if active_gun != null:
				var muzzle_light: OmniLight3D = active_gun.find_child("MuzzleLight", true, false) as OmniLight3D
				if muzzle_light != null:
					muzzle_light.visible = true
					var tween: Tween = create_tween()
					tween.tween_callback(func(): muzzle_light.visible = false).set_delay(0.06)

	# Аниматсияи зарба/тирпарронӣ
	if animation_player != null and animation_player.has_animation("shoot"):
		animation_player.play("shoot")

	if current_weapon != WeaponType.FISTS:
		get_tree().call_group("alertable", "on_gunshot_heard", global_position)

	var camera: Camera3D = _get_player_camera()
	if camera == null:
		return

	var pellets_count: int = 8 if current_weapon == WeaponType.ENERGY_SHOTGUN else (6 if current_weapon == WeaponType.SHOTGUN else 1)
	var damage: float = 35.0
	match current_weapon:
		WeaponType.FISTS: damage = 22.0
		WeaponType.PISTOL: damage = 35.0
		WeaponType.AK47: damage = 28.0
		WeaponType.SHOTGUN: damage = 16.0
		WeaponType.SNIPER: damage = 150.0
		WeaponType.ENERGY_SHOTGUN: damage = 18.0
		WeaponType.FREEZE_GUN: damage = 12.0
		WeaponType.RAIL_GUN: damage = 220.0
		WeaponType.ROTARY_GUN: damage = 14.0

	var hit_enemy: bool = false
	var hit_pedestrian: bool = false
	for p in range(pellets_count):
		var spread: Vector3 = Vector3.ZERO
		if current_weapon == WeaponType.SHOTGUN:
			spread = Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), 0.0)
		elif current_weapon == WeaponType.AK47:
			spread = Vector3(randf_range(-0.015, 0.015), randf_range(-0.015, 0.015), 0.0)

		var ray_dir: Vector3 = (-camera.global_transform.basis.z + spread).normalized()
		var ray_dist: float = 2.8 if current_weapon == WeaponType.FISTS else fire_range
		var ray_end: Vector3 = camera.global_position + ray_dir * ray_dist

		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, ray_end)
		query.exclude = [get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		var target: Object = hit.get("collider") as Object
		if target != null and target.has_method("take_damage"):
			target.call("take_damage", damage)
			if current_weapon == WeaponType.FREEZE_GUN and target is Node:
				(target as Node).set_meta("frozen_until", Time.get_ticks_msec() + 3000)
			hit_enemy = true
			if target is Pedestrian:
				hit_pedestrian = true

	if hit_pedestrian:
		add_crime_stars(1)
	elif current_weapon != WeaponType.FISTS and wanted_level == 0 and _police_nearby(35.0):
		add_crime_stars(1) # Тирпарронӣ дар назди милитсия # Зарба ба шаҳрвандон = як ситора барои ҳар тир (на барои ҳар сочма)

	if hit_enemy:
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		if hud != null and hud.has_method("notify_hit"):
			hud.call("notify_hit")

func _update_footsteps(delta: float) -> void:
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or horizontal_speed < 1.0 or footstep_player == null:
		footstep_timer = 0.0
		return
	footstep_timer -= delta
	if footstep_timer <= 0.0:
		footstep_timer = 0.3 if horizontal_speed > walk_speed + 0.5 else 0.48
		footstep_player.pitch_scale = randf_range(0.9, 1.1)
		footstep_player.play()

func add_crime_stars(amount: int) -> void:
	wanted_level = clampi(wanted_level + amount, 0, 5)
	crime_cooldown_timer = 25.0
	get_tree().call_group("police", "on_crime_committed", self)

func take_damage(amount: float) -> void:
	if armor > 0.0:
		var absorbed: float = minf(armor, amount * 0.6)
		armor -= absorbed
		amount -= absorbed
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_on_player_died()

func _update_stamina(delta: float, moving: bool) -> void:
	if exhausted and stamina >= max_stamina * 0.3:
		exhausted = false
	if exhausted:
		is_running = false
	if is_running and moving:
		stamina = maxf(stamina - STAMINA_DRAIN * delta, 0.0)
		stamina_regen_delay = 1.0
		if stamina <= 0.0:
			exhausted = true
			is_running = false
			_hud_hint_banner("‍ ХАСТА ШУДЕД", "Каме дам гиред — тавонмандӣ барқарор мешавад.")
	else:
		stamina_regen_delay = maxf(stamina_regen_delay - delta, 0.0)
		if stamina_regen_delay <= 0.0:
			stamina = minf(stamina + STAMINA_REGEN * delta, max_stamina)

func get_respect_rank() -> int:
	var rank: int = 0
	for i in range(RESPECT_RANKS.size()):
		if respect >= int(RESPECT_RANKS[i][0]):
			rank = i
	return rank

func get_respect_title() -> String:
	return String(RESPECT_RANKS[get_respect_rank()][1])

func get_next_rank_respect() -> int:
	var rank: int = get_respect_rank()
	if rank >= RESPECT_RANKS.size() - 1:
		return respect
	return int(RESPECT_RANKS[rank + 1][0])

func add_respect(amount: int) -> void:
	if amount == 0:
		return
	var old_rank: int = get_respect_rank()
	respect = maxi(respect + amount, 0)
	var new_rank: int = get_respect_rank()
	if new_rank > old_rank:
		_hud_hint_banner("⭐ ОБРӮИ НАВ: " + get_respect_title().to_upper(), "Мошинҳо ва миссияҳои нав кушода шуданд.")

func _hud_hint_banner(title: String, text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_radio_banner"):
		hud.call("show_radio_banner", title, text)

func _on_player_died() -> void:
	# Беморхонаи Бохтар (Respawn)
	health = max_health
	armor = 50.0
	cash = maxi(cash - 100, 0)
	stamina = max_stamina
	exhausted = false
	add_respect(-5)
	wanted_level = 0
	crime_cooldown_timer = 0.0
	_teleport_to(respawn_position)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_wasted_banner"):
		hud.call("show_wasted_banner")
	died.emit()

func get_arrested() -> void:
	# Бозигар аз тарафи полис дастгир шуд (BUSTED)
	wanted_level = 0
	crime_cooldown_timer = 0.0
	cash = maxi(cash - 250, 0)
	add_respect(-3)
	health = max_health
	armor = 25.0
	_teleport_to(ARREST_POSITION)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_busted_banner"):
		hud.call("show_busted_banner")
	arrested.emit()

func _teleport_to(target_position: Vector3) -> void:
	if is_instance_valid(current_vehicle):
		current_vehicle.exit_vehicle()
	global_position = target_position
	velocity = Vector3.ZERO

func _interact_in_camera_direction() -> void:
	var camera: Camera3D = _get_player_camera()
	if camera == null:
		return

	var ray_end: Vector3 = camera.global_position - camera.global_transform.basis.z * interaction_range
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, ray_end)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var target: Object = hit.get("collider") as Object
	if target != null:
		if target.has_method("interact"):
			target.call("interact", self)
		interaction_completed.emit(target)

func _get_player_camera() -> Camera3D:
	if camera_pivot == null:
		return null
	return camera_pivot.get_node_or_null("Camera3D") as Camera3D

func _police_nearby(radius: float) -> bool:
	for node in get_tree().get_nodes_in_group("police"):
		if node is Node3D and (node as Node3D).global_position.distance_to(global_position) < radius:
			return true
	return false
