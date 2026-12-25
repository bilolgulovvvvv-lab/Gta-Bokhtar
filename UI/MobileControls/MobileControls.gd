extends CanvasLayer
class_name MobileHUD

signal fire_requested
signal interact_requested

const LAYOUT_PATH: String = "user://hud_layout.cfg"
const CONTROL_KEYS: Array[String] = ["joystick", "run", "jump", "crouch", "fire", "interact", "brake"]
const DEFAULT_POSITIONS: Dictionary = {
	"joystick": Vector2(0.025, 0.62),
	"run": Vector2(0.82, 0.57),
	"jump": Vector2(0.91, 0.57),
	"brake": Vector2(0.82, 0.70),
	"interact": Vector2(0.91, 0.70),
	"crouch": Vector2(0.82, 0.83),
	"fire": Vector2(0.91, 0.83),
}
const BUTTON_SIZE: Vector2 = Vector2(88.0, 88.0)
const JOYSTICK_SIZE: Vector2 = Vector2(150.0, 150.0)

class CustomVirtualJoystick extends Control:
	signal value_changed(value: Vector2)

	var finger_index: int = -1
	var mouse_active: bool = false
	var radius: float = 54.0
	var knob_offset: Vector2 = Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and finger_index == -1:
				finger_index = event.index
				_update_value(event.position)
				accept_event()
			elif not event.pressed and event.index == finger_index:
				finger_index = -1
				_set_value(Vector2.ZERO)
				accept_event()
		elif event is InputEventScreenDrag and event.index == finger_index:
			_update_value(event.position)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_active = true
				_update_value(event.position)
			else:
				mouse_active = false
				_set_value(Vector2.ZERO)
			accept_event()
		elif event is InputEventMouseMotion and mouse_active:
			_update_value(event.position)
			accept_event()

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		radius = minf(size.x, size.y) * 0.34
		draw_circle(center, radius + 18.0, Color(0.025, 0.055, 0.09, 0.88))
		draw_arc(center, radius + 17.0, 0.0, TAU, 64, Color(0.38, 0.74, 0.96, 0.72), 3.0, true)
		draw_circle(center, radius, Color(0.06, 0.12, 0.18, 0.62))
		draw_arc(center, radius, 0.0, TAU, 64, Color(0.52, 0.84, 1.0, 0.36), 2.0, true)
		draw_circle(center + knob_offset, radius * 0.48, Color(0.10, 0.51, 0.78, 0.96))
		draw_arc(center + knob_offset, radius * 0.48, 0.0, TAU, 48, Color(0.76, 0.92, 1.0, 0.98), 2.0, true)

	func _update_value(position: Vector2) -> void:
		var offset: Vector2 = position - size * 0.5
		if offset.length() > radius:
			offset = offset.normalized() * radius
		knob_offset = offset
		value_changed.emit(offset / radius)
		queue_redraw()

	func _set_value(value: Vector2) -> void:
		knob_offset = value
		value_changed.emit(value)
		queue_redraw()

var player: PlayerController
var hud_root: Control
var controls: Dictionary = {}
var positions: Dictionary = DEFAULT_POSITIONS.duplicate(true)
var scales: Dictionary = {}
var layout_mode: bool = false
var selected_control: String = ""
var active_touch_index: int = -1
var dragging_mouse: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var size_down_button: Button
var size_up_button: Button
var done_button: Button
var edit_button: Button

func _ready() -> void:
	layer = 10
	add_to_group("mobile_hud")
	_load_layout()
	_build_hud()
	_find_player()

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		_find_player()

func _input(event: InputEvent) -> void:
	if not layout_mode:
		return

	if event is InputEventScreenTouch:
		if event.pressed and active_touch_index == -1:
			_begin_drag(event.position)
			if selected_control != "":
				active_touch_index = event.index
				get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == active_touch_index:
			active_touch_index = -1
			drag_offset = Vector2.ZERO
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == active_touch_index:
		_drag_control(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not dragging_mouse:
			_begin_drag(event.position)
			dragging_mouse = selected_control != ""
			if dragging_mouse:
				get_viewport().set_input_as_handled()
		elif not event.pressed:
			dragging_mouse = false
			drag_offset = Vector2.ZERO
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and dragging_mouse:
		_drag_control(event.position)
		get_viewport().set_input_as_handled()

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.name = "HUD"
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(hud_root)
	hud_root.resized.connect(_layout_controls)

	var title_panel: Panel = Panel.new()
	title_panel.name = "PremiumHeader"
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(title_panel)

	var title_style: StyleBoxFlat = StyleBoxFlat.new()
	title_style.bg_color = Color(0.025, 0.055, 0.09, 0.82)
	title_style.corner_radius_top_left = 18
	title_style.corner_radius_top_right = 18
	title_style.corner_radius_bottom_left = 18
	title_style.corner_radius_bottom_right = 18
	title_style.border_width_left = 1
	title_style.border_width_top = 1
	title_style.border_width_right = 1
	title_style.border_width_bottom = 1
	title_style.border_color = Color(0.38, 0.74, 0.96, 0.28)
	title_panel.add_theme_stylebox_override("panel", title_style)

	var title: Label = Label.new()
	title.text = "BOKHTAR  /  CITY LIFE"
	title.position = Vector2(30.0, 24.0)
	title.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	title.add_theme_font_size_override("font_size", 18)
	hud_root.add_child(title)

	var status: Label = Label.new()
	status.text = "FREE ROAM  /  TOUCH CONTROLS"
	status.position = Vector2(30.0, 52.0)
	status.add_theme_color_override("font_color", Color(0.42, 0.74, 0.93))
	status.add_theme_font_size_override("font_size", 12)
	hud_root.add_child(status)
	title_panel.position = Vector2(18.0, 14.0)
	title_panel.size = Vector2(290.0, 58.0)

	var joystick: CustomVirtualJoystick = CustomVirtualJoystick.new()
	joystick.name = "MoveJoystick"
	joystick.custom_minimum_size = JOYSTICK_SIZE
	joystick.value_changed.connect(_on_move_input)
	_add_game_control("joystick", joystick)

	_add_action_button("run", "RUN", Color(0.08, 0.37, 0.55), _on_run_down, _on_run_up)
	_add_action_button("brake", "BRAKE", Color(0.62, 0.22, 0.16), _on_brake_down, _on_brake_up)
	_add_action_button("jump", "JUMP", Color(0.10, 0.50, 0.76), _on_jump)
	_add_action_button("crouch", "CROUCH", Color(0.20, 0.27, 0.39), _on_crouch_down, _on_crouch_up)
	_add_action_button("fire", "FIRE", Color(0.73, 0.22, 0.18), _on_fire)
	_add_action_button("interact", "USE", Color(0.10, 0.48, 0.39), _on_interact)

	edit_button = _make_button("LAYOUT", Color(0.08, 0.13, 0.21), Vector2(128.0, 44.0))
	edit_button.name = "LayoutButton"
	edit_button.pressed.connect(_toggle_layout_mode)
	hud_root.add_child(edit_button)

	size_down_button = _make_button("SIZE -", Color(0.08, 0.18, 0.28), Vector2(82.0, 44.0))
	size_down_button.pressed.connect(_change_selected_scale.bind(-0.1))
	hud_root.add_child(size_down_button)

	size_up_button = _make_button("SIZE +", Color(0.08, 0.18, 0.28), Vector2(82.0, 44.0))
	size_up_button.pressed.connect(_change_selected_scale.bind(0.1))
	hud_root.add_child(size_up_button)

	done_button = _make_button("DONE", Color(0.10, 0.48, 0.39), Vector2(76.0, 44.0))
	done_button.pressed.connect(_save_and_close_layout)
	hud_root.add_child(done_button)
	_set_layout_widgets_visible(false)
	_layout_controls()

func _add_game_control(key: String, control: Control) -> void:
	control.name = key.capitalize()
	controls[key] = control
	if not scales.has(key):
		scales[key] = 1.0
	hud_root.add_child(control)

func _add_action_button(key: String, text: String, color: Color, pressed: Callable, released: Callable = Callable()) -> void:
	var button: Button = _make_button(text, color, BUTTON_SIZE)
	button.name = key.capitalize() + "Button"
	button.button_down.connect(pressed)
	if released.is_valid():
		button.button_up.connect(released)
	_add_game_control(key, button)

func _make_button(text: String, color: Color, button_size: Vector2) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 24
	normal.corner_radius_top_right = 24
	normal.corner_radius_bottom_left = 24
	normal.corner_radius_bottom_right = 24
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.border_color = Color(0.68, 0.87, 1.0, 0.62)
	normal.shadow_color = Color(0.01, 0.03, 0.06, 0.64)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0.0, 3.0)
	button.add_theme_stylebox_override("normal", normal)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = color.lightened(0.26)
	pressed.border_color = Color(0.82, 0.95, 1.0, 0.92)
	pressed.shadow_size = 10
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", pressed)
	return button

func _layout_controls() -> void:
	if hud_root == null:
		return
	var available: Vector2 = hud_root.size
	var shortest_side: float = minf(available.x, available.y)
	var button_size: float = clampf(shortest_side * 0.16, 64.0, 96.0)
	var joystick_size: float = button_size * 1.55
	for key in controls:
		var control: Control = controls[key]
		var base_size: Vector2 = Vector2(joystick_size, joystick_size) if key == "joystick" else Vector2(button_size, button_size)
		var scale_value: float = scales.get(key, 1.0)
		control.size = base_size * scale_value
		var ratio: Vector2 = positions.get(key, DEFAULT_POSITIONS[key])
		var max_position: Vector2 = (available - control.size).max(Vector2.ZERO)
		control.position = Vector2(max_position.x * ratio.x, max_position.y * ratio.y)

	var setup_y: float = clampf(available.y * 0.12, 82.0, 120.0)
	var setup_x: float = 18.0
	if edit_button != null:
		edit_button.position = Vector2(setup_x, setup_y)
	if size_down_button != null:
		if available.x < 400.0:
			size_down_button.position = Vector2(setup_x + 132.0, setup_y)
		else:
			size_down_button.position = Vector2(setup_x + 136.0, setup_y)
	if size_up_button != null:
		if available.x < 400.0:
			size_up_button.position = Vector2(setup_x + 218.0, setup_y)
		else:
			size_up_button.position = Vector2(setup_x + 224.0, setup_y)
	if done_button != null:
		if available.x < 400.0:
			done_button.position = Vector2(setup_x, setup_y + 52.0)
		else:
			done_button.position = Vector2(setup_x + 312.0, setup_y)

func _find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as PlayerController

func _on_move_input(value: Vector2) -> void:
	if is_instance_valid(player):
		player.set_mobile_move_input(value)

func _on_run_down() -> void:
	if is_instance_valid(player):
		player.set_mobile_run_pressed(true)

func _on_run_up() -> void:
	if is_instance_valid(player):
		player.set_mobile_run_pressed(false)

func _on_brake_down() -> void:
	if is_instance_valid(player):
		player.set_mobile_brake_pressed(true)

func _on_brake_up() -> void:
	if is_instance_valid(player):
		player.set_mobile_brake_pressed(false)

func _on_jump() -> void:
	if is_instance_valid(player):
		player.queue_jump()

func _on_crouch_down() -> void:
	if is_instance_valid(player):
		player.set_mobile_crouch_pressed(true)

func _on_crouch_up() -> void:
	if is_instance_valid(player):
		player.set_mobile_crouch_pressed(false)

func _on_fire() -> void:
	fire_requested.emit()
	if is_instance_valid(player):
		player.fire()

func _on_interact() -> void:
	interact_requested.emit()
	if is_instance_valid(player):
		player.interact()

func _toggle_layout_mode() -> void:
	layout_mode = not layout_mode
	selected_control = ""
	_set_layout_widgets_visible(layout_mode)

func _set_layout_widgets_visible(visible: bool) -> void:
	size_down_button.visible = visible
	size_up_button.visible = visible
	done_button.visible = visible

func _begin_drag(pointer_position: Vector2) -> void:
	selected_control = ""
	for key in controls:
		var control: Control = controls[key]
		if control.get_global_rect().has_point(pointer_position):
			selected_control = key
			drag_offset = pointer_position - control.global_position
			return

func _drag_control(pointer_position: Vector2) -> void:
	if selected_control == "" or not controls.has(selected_control):
		return
	var control: Control = controls[selected_control]
	var max_position: Vector2 = (hud_root.size - control.size).max(Vector2.ZERO)
	control.position = (pointer_position - drag_offset).clamp(Vector2.ZERO, max_position)
	positions[selected_control] = Vector2(
		control.position.x / maxf(max_position.x, 1.0),
		control.position.y / maxf(max_position.y, 1.0)
	)

func _change_selected_scale(amount: float) -> void:
	if selected_control == "":
		return
	scales[selected_control] = clampf(scales.get(selected_control, 1.0) + amount, 0.7, 1.6)
	_layout_controls()

func _save_and_close_layout() -> void:
	var config: ConfigFile = ConfigFile.new()
	for key in controls:
		config.set_value("layout", key, positions[key])
		config.set_value("scale", key, scales[key])
	var error: Error = config.save(LAYOUT_PATH)
	if error != OK:
		push_error("Could not save HUD layout: %s" % error_string(error))
		return
	layout_mode = false
	selected_control = ""
	_set_layout_widgets_visible(false)

func _load_layout() -> void:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(LAYOUT_PATH)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_warning("Could not load HUD layout: %s" % error_string(error))
		return
	for key in CONTROL_KEYS:
		var saved_position: Variant = config.get_value("layout", key, DEFAULT_POSITIONS[key])
		var saved_scale: Variant = config.get_value("scale", key, 1.0)
		if saved_position is Vector2:
			positions[key] = saved_position.clamp(Vector2.ZERO, Vector2.ONE)
		if saved_scale is float or saved_scale is int:
			scales[key] = clampf(float(saved_scale), 0.7, 1.6)
