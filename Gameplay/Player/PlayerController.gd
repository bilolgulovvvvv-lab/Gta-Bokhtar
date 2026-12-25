extends CharacterBody3D
class_name PlayerController

const MOBILE_HUD_SCENE: PackedScene = preload("res://UI/MobileControls/MobileHUD.tscn")

signal shot_fired(target)
signal interaction_completed(target)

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
@export var mouse_sensitivity: float = 0.0028
@export var touch_sensitivity: float = 0.0045
@export var fire_range: float = 100.0
@export var fire_cooldown: float = 0.2
@export var interaction_range: float = 3.0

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
	if not OS.has_feature("pc") and get_tree().get_first_node_in_group("mobile_hud") == null:
		var mobile_hud: CanvasLayer = MOBILE_HUD_SCENE.instantiate() as CanvasLayer
		get_tree().root.add_child(mobile_hud)
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	rotate_camera_with_mouse(event)
	rotate_camera_with_touch(event)
	
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("ui_accept"):
		jump_buffer_timer = 0.12
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		interact()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		fire()

func _physics_process(delta: float) -> void:
	fire_cooldown_timer = maxf(fire_cooldown_timer - delta, 0.0)
	if is_instance_valid(current_vehicle):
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
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)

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

func process_queued_actions() -> void:
	if fire_queued and fire_cooldown_timer <= 0.0:
		fire_queued = false
		fire_cooldown_timer = fire_cooldown
		_fire_in_camera_direction()
	if interaction_queued:
		interaction_queued = false
		if is_instance_valid(current_vehicle):
			current_vehicle.exit_vehicle()
		else:
			_interact_in_camera_direction()

func _fire_in_camera_direction() -> void:
	var camera: Camera3D = _get_player_camera()
	if camera == null:
		return

	var ray_end: Vector3 = camera.global_position - camera.global_transform.basis.z * fire_range
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, ray_end)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var target: Object = hit.get("collider") as Object
	if target != null and target.has_method("take_damage"):
		target.call("take_damage", 25.0)
	shot_fired.emit(target)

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
