extends Control

# Танзими мобилӣ: ин скриптро ба Control-и сахна пайваст кунед.
# Номи гиреҳҳо метавонад чунин бошад:
# - "MoveJoystick"
# - "RunButton"
# - "JumpButton"
# - "CrouchButton"
#
# Баъд аз MouseMotion ё Touch screen, PlayerController.input-ҳоро навсозӣ мекунад.

@onready var move_joystick: Control = get_node_or_null("MoveJoystick")
@onready var run_button: BaseButton = get_node_or_null("RunButton")
@onready var jump_button: BaseButton = get_node_or_null("JumpButton")
@onready var crouch_button: BaseButton = get_node_or_null("CrouchButton")

var player: PlayerController
var move_input: Vector2 = Vector2.ZERO
var joystick_touch_index: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_radius: float = 80.0

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as PlayerController

	if run_button != null:
		run_button.button_down.connect(_on_run_pressed)
		run_button.button_up.connect(_on_run_released)
	if jump_button != null:
		jump_button.pressed.connect(_on_jump_pressed)
	if crouch_button != null:
		crouch_button.button_down.connect(_on_crouch_pressed)
		crouch_button.button_up.connect(_on_crouch_released)

func _process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as PlayerController
	if player != null:
		player.set_mobile_move_input(move_input)

func _gui_input(event: InputEvent) -> void:
	if move_joystick == null:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if move_joystick.get_global_rect().has_point(event.position):
				joystick_touch_index = event.index
				joystick_center = move_joystick.global_position + move_joystick.size * 0.5
				_update_joystick(event.position)
		elif event.index == joystick_touch_index:
			joystick_touch_index = -1
			move_input = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joystick_touch_index:
		_update_joystick(event.position)

func _update_joystick(position: Vector2) -> void:
	var offset: Vector2 = position - joystick_center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	move_input = offset / joystick_radius

func _on_run_pressed() -> void:
	if player != null:
		player.set_mobile_run_pressed(true)

func _on_run_released() -> void:
	if player != null:
		player.set_mobile_run_pressed(false)

func _on_jump_pressed() -> void:
	if player != null:
		player.set_mobile_jump_pressed(true)

func _on_crouch_pressed() -> void:
	if player != null:
		player.set_mobile_crouch_pressed(true)

func _on_crouch_released() -> void:
	if player != null:
		player.set_mobile_crouch_pressed(false)
