extends CanvasLayer
class_name MobileHUD

# GTA-BOKHTAR
# UI/MobileControls/MobileControls.gd
# Интерфейси мукаммали бозӣ: Прицел, Омор, Ситораҳои полис, Радар, Харитаи калон, Баннери миссияҳо ва Радио

signal fire_requested
signal interact_requested

const LAYOUT_PATH: String = "user://hud_layout.cfg"
const CONTROL_KEYS: Array[String] = ["joystick", "run", "jump", "crouch", "fire", "interact", "brake", "weapon", "map", "save", "pause"]
const DEFAULT_POSITIONS: Dictionary = {
	"joystick": Vector2(0.025, 0.62),
	"run": Vector2(0.82, 0.57),
	"jump": Vector2(0.91, 0.57),
	"brake": Vector2(0.82, 0.70),
	"interact": Vector2(0.91, 0.70),
	"crouch": Vector2(0.82, 0.83),
	"fire": Vector2(0.91, 0.83),
	"weapon": Vector2(0.73, 0.83),
	"map": Vector2(0.025, 0.15),
	"save": Vector2(0.025, 0.26),
	"pause": Vector2(0.025, 0.37),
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

	func _update_value(pos: Vector2) -> void:
		var offset: Vector2 = pos - size * 0.5
		if offset.length() > radius:
			offset = offset.normalized() * radius
		knob_offset = offset
		value_changed.emit(offset / radius)
		queue_redraw()

	func _set_value(val: Vector2) -> void:
		knob_offset = val
		value_changed.emit(val)
		queue_redraw()

class CrosshairView extends Control:
	var hit_timer: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func notify_hit() -> void:
		hit_timer = 0.16
		queue_redraw()

	func _process(delta: float) -> void:
		if hit_timer > 0.0:
			hit_timer = maxf(hit_timer - delta, 0.0)
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var col: Color = Color(1.0, 0.2, 0.2, 0.95) if hit_timer > 0.0 else Color(1.0, 1.0, 1.0, 0.85)
		var gap: float = 5.0
		var length: float = 10.0
		draw_circle(c, 2.0, col)
		draw_line(c - Vector2(gap + length, 0.0), c - Vector2(gap, 0.0), col, 2.0)
		draw_line(c + Vector2(gap, 0.0), c + Vector2(gap + length, 0.0), col, 2.0)
		draw_line(c - Vector2(0.0, gap + length), c - Vector2(0.0, gap), col, 2.0)
		draw_line(c + Vector2(0.0, gap), c + Vector2(0.0, gap + length), col, 2.0)

class RadarView extends Control:
	var hud: MobileHUD

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(130.0, 130.0)

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.46
		draw_circle(center, radius, Color(0.02, 0.04, 0.08, 0.85))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.28, 0.65, 0.92, 0.8), 2.5, true)
		draw_arc(center, radius * 0.5, 0.0, TAU, 32, Color(0.28, 0.65, 0.92, 0.25), 1.0, true)
		draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), Color(0.28, 0.65, 0.92, 0.2), 1.0)
		draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(0.28, 0.65, 0.92, 0.2), 1.0)
		draw_string(ThemeDB.fallback_font, center - Vector2(4, radius - 14), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.95, 0.9, 0.25))

		if hud == null or not is_instance_valid(hud.player):
			return

		var p_pos: Vector3 = hud.player.global_position
		var radar_scale: float = radius / 75.0

		# Нишонаи супориш (Миссия)
		var mm = get_tree().get_first_node_in_group("mission_manager")
		if mm != null and mm.mission_active:
			var diff_m: Vector2 = Vector2(mm.target_destination.x - p_pos.x, mm.target_destination.z - p_pos.z)
			var off_m: Vector2 = diff_m * radar_scale
			if off_m.length() > radius - 6.0:
				off_m = off_m.normalized() * (radius - 6.0)
			draw_circle(center + off_m, 4.5, Color(1.0, 0.85, 0.2, 0.95))

		# Мошинҳо
		for car in get_tree().get_nodes_in_group("drivable"):
			if car == hud.player.current_vehicle:
				continue
			var diff_c: Vector2 = Vector2(car.global_position.x - p_pos.x, car.global_position.z - p_pos.z)
			var off_c: Vector2 = diff_c * radar_scale
			if off_c.length() < radius - 4.0:
				if car.is_in_group("police_vehicles"):
					draw_circle(center + off_c, 3.5, Color(0.2, 0.5, 1.0))
				else:
					draw_rect(Rect2(center + off_c - Vector2(2, 2), Vector2(4, 4)), Color(0.2, 0.8, 0.9))

		# Кормандони полис
		for officer in get_tree().get_nodes_in_group("police_officers"):
			var diff_p: Vector2 = Vector2(officer.global_position.x - p_pos.x, officer.global_position.z - p_pos.z)
			var off_p: Vector2 = diff_p * radar_scale
			if off_p.length() < radius - 4.0:
				draw_circle(center + off_p, 3.0, Color(0.25, 0.55, 1.0))

		# Душманон
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var diff_e: Vector2 = Vector2(enemy.global_position.x - p_pos.x, enemy.global_position.z - p_pos.z)
			var off_e: Vector2 = diff_e * radar_scale
			if off_e.length() < radius - 4.0:
				draw_circle(center + off_e, 3.0, Color(1.0, 0.2, 0.2))

		# Нишондиҳандаи бозигар
		var cam_yaw: float = hud.player.camera_yaw
		var arrow_dir: Vector2 = Vector2(sin(cam_yaw), -cos(cam_yaw)).normalized()
		var p1: Vector2 = center + arrow_dir * 8.0
		var p2: Vector2 = center + Vector2(-arrow_dir.y, arrow_dir.x) * 4.0 - arrow_dir * 5.0
		var p3: Vector2 = center - Vector2(-arrow_dir.y, arrow_dir.x) * 4.0 - arrow_dir * 5.0
		draw_colored_polygon(PackedVector2Array([p1, p2, center, p3]), Color(1.0, 1.0, 1.0, 0.95))

var player: PlayerController
var hud_root: Control
var crosshair: CrosshairView
var radar: RadarView
var cash_label: Label
var ammo_label: Label
var respect_label: Label
var wanted_stars_label: Label
var health_bar: ProgressBar
var armor_bar: ProgressBar
var stamina_bar: ProgressBar

# Панели иттилоотӣ ва супоришҳо (Banners)
var notification_banner: Panel
var notification_title: Label
var notification_desc: Label
var banner_timer: float = 0.0

# Харитаи калон (Big Map Modal)
var map_modal: Panel
var map_is_open: bool = false
var map_canvas: Control

# Менюи таваққуф (Pause Menu Modal)
var pause_modal: Panel
var pause_is_open: bool = false
var pause_info_label: Label

# Дӯконҳо ва тиҷорат (Shops Modal)
var shop_modal: Panel
var shop_title_label: Label
var shop_items_container: VBoxContainer
var shop_prompt_button: Button
var active_shop_type: int = -1
var active_shop_name: String = ""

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
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("mobile_hud")
	_load_layout()
	_build_hud()
	_find_player()

func notify_hit() -> void:
	if crosshair != null:
		crosshair.notify_hit()

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		_find_player()
	else:
		if cash_label != null:
			cash_label.text = "$%d" % player.cash
		if ammo_label != null:
			var w_name: String = "Мушт"
			match player.current_weapon:
				PlayerController.WeaponType.FISTS: w_name = "👊 Мушт"
				PlayerController.WeaponType.PISTOL: w_name = "🔫 Пистолет"
				PlayerController.WeaponType.AK47: w_name = "🪖 AK-47"
				PlayerController.WeaponType.SHOTGUN: w_name = "💥 Дробовик"
			ammo_label.text = "%s: %d" % [w_name, player.ammo]
		if respect_label != null:
			respect_label.text = "⭐ Respect: %d | 🏃 Lvl %.1f" % [player.respect, player.stamina_level]
		if health_bar != null:
			health_bar.value = player.health
		if armor_bar != null:
			armor_bar.value = player.armor
		if stamina_bar != null:
			stamina_bar.value = player.stamina
		if wanted_stars_label != null:
			var stars: String = ""
			for i in range(5):
				stars += "★ " if i < player.wanted_level else "☆ "
			wanted_stars_label.text = stars.strip_edges()
			if player.wanted_level > 0:
				var flash: bool = int(Time.get_ticks_msec() / 300) % 2 == 0
				wanted_stars_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2) if flash else Color(1.0, 0.85, 0.2))
			else:
				wanted_stars_label.add_theme_color_override("font_color", Color(0.45, 0.50, 0.55))

	if radar != null:
		radar.queue_redraw()

	if banner_timer > 0.0 and not pause_is_open:
		banner_timer -= delta
		if banner_timer <= 0.0 and notification_banner != null:
			notification_banner.visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if shop_modal != null and shop_modal.visible:
				close_shop()
			elif map_is_open:
				toggle_map()
			else:
				toggle_pause()
			get_viewport().set_input_as_handled()
			return
		if pause_is_open:
			return
		if event.keycode == KEY_M:
			toggle_map()
		elif event.keycode == KEY_Q:
			_on_weapon_cycle()
		elif event.keycode == KEY_F5:
			_on_save_pressed()
		elif event.keycode == KEY_E and shop_prompt_button != null and shop_prompt_button.visible:
			open_shop()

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

	# Crosshair
	crosshair = CrosshairView.new()
	crosshair.name = "Crosshair"
	hud_root.add_child(crosshair)

	# Радар дар кунҷи поён-чап
	radar = RadarView.new()
	radar.name = "MinimapRadar"
	radar.hud = self
	radar.position = Vector2(20.0, get_viewport().get_visible_rect().size.y - 150.0)
	radar.size = Vector2(130.0, 130.0)
	hud_root.add_child(radar)

	# Панели омор (StatsBox) дар GTA Style
	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.name = "StatsBox"
	stats_box.position = Vector2(get_viewport().get_visible_rect().size.x - 240.0, 16.0)
	stats_box.size = Vector2(220.0, 130.0)
	hud_root.add_child(stats_box)

	cash_label = Label.new()
	cash_label.text = "$2500"
	cash_label.add_theme_font_size_override("font_size", 22)
	cash_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.35))
	stats_box.add_child(cash_label)

	ammo_label = Label.new()
	ammo_label.text = "🔫 Пистолет: 60"
	ammo_label.add_theme_font_size_override("font_size", 14)
	ammo_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.25))
	stats_box.add_child(ammo_label)

	respect_label = Label.new()
	respect_label.text = "⭐ Respect: 0 | 🏃 Lvl 1.0"
	respect_label.add_theme_font_size_override("font_size", 13)
	respect_label.add_theme_color_override("font_color", Color(0.72, 0.88, 1.0))
	stats_box.add_child(respect_label)

	wanted_stars_label = Label.new()
	wanted_stars_label.text = "☆ ☆ ☆ ☆ ☆"
	wanted_stars_label.add_theme_font_size_override("font_size", 18)
	wanted_stars_label.add_theme_color_override("font_color", Color(0.45, 0.50, 0.55))
	stats_box.add_child(wanted_stars_label)

	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(180.0, 12.0)
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	var hb_style: StyleBoxFlat = StyleBoxFlat.new()
	hb_style.bg_color = Color(0.85, 0.18, 0.18)
	health_bar.add_theme_stylebox_override("fill", hb_style)
	stats_box.add_child(health_bar)

	armor_bar = ProgressBar.new()
	armor_bar.custom_minimum_size = Vector2(180.0, 10.0)
	armor_bar.max_value = 100.0
	armor_bar.value = 50.0
	armor_bar.show_percentage = false
	var ab_style: StyleBoxFlat = StyleBoxFlat.new()
	ab_style.bg_color = Color(0.20, 0.55, 0.92)
	armor_bar.add_theme_stylebox_override("fill", ab_style)
	stats_box.add_child(armor_bar)

	stamina_bar = ProgressBar.new()
	stamina_bar.custom_minimum_size = Vector2(180.0, 8.0)
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	var sb_style: StyleBoxFlat = StyleBoxFlat.new()
	sb_style.bg_color = Color(0.95, 0.78, 0.18)
	stamina_bar.add_theme_stylebox_override("fill", sb_style)
	stats_box.add_child(stamina_bar)

	# Сарлавҳаи боло (Header)
	var title_panel: Panel = Panel.new()
	title_panel.name = "Header"
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_style: StyleBoxFlat = StyleBoxFlat.new()
	title_style.bg_color = Color(0.02, 0.05, 0.09, 0.85)
	title_style.corner_radius_top_left = 14
	title_style.corner_radius_top_right = 14
	title_style.corner_radius_bottom_left = 14
	title_style.corner_radius_bottom_right = 14
	title_style.border_width_left = 1
	title_style.border_width_top = 1
	title_style.border_width_right = 1
	title_style.border_width_bottom = 1
	title_style.border_color = Color(0.38, 0.74, 0.96, 0.3)
	title_panel.add_theme_stylebox_override("panel", title_style)
	hud_root.add_child(title_panel)

	var title: Label = Label.new()
	title.text = "GTA BOKHTAR / БОХТАР"
	title.position = Vector2(28.0, 20.0)
	title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	title.add_theme_font_size_override("font_size", 16)
	hud_root.add_child(title)
	title_panel.position = Vector2(18.0, 12.0)
	title_panel.size = Vector2(240.0, 42.0)

	# Панели иттилооти супоришҳо (Notification Banner)
	_build_notification_banner()

	# Харитаи калон (Big Map Modal)
	_build_map_modal()

	# Joystick
	var joystick: CustomVirtualJoystick = CustomVirtualJoystick.new()
	joystick.name = "MoveJoystick"
	joystick.custom_minimum_size = JOYSTICK_SIZE
	joystick.value_changed.connect(_on_move_input)
	_add_game_control("joystick", joystick)

	# Action Buttons
	_add_action_button("run", "RUN", Color(0.08, 0.37, 0.55), _on_run_down, _on_run_up)
	_add_action_button("brake", "BRAKE", Color(0.62, 0.22, 0.16), _on_brake_down, _on_brake_up)
	_add_action_button("jump", "JUMP", Color(0.10, 0.50, 0.76), _on_jump)
	_add_action_button("crouch", "CROUCH", Color(0.20, 0.27, 0.39), _on_crouch_down, _on_crouch_up)
	_add_action_button("fire", "FIRE", Color(0.73, 0.22, 0.18), _on_fire)
	_add_action_button("interact", "USE", Color(0.10, 0.48, 0.39), _on_interact)
	_add_action_button("weapon", "🔫 Q", Color(0.48, 0.35, 0.12), _on_weapon_cycle)
	_add_action_button("map", "🗺️ MAP", Color(0.16, 0.42, 0.65), toggle_map)
	_add_action_button("save", "💾 SAVE", Color(0.10, 0.45, 0.32), _on_save_pressed)
	_add_action_button("pause", "⏸ PAUSE", Color(0.28, 0.32, 0.42), toggle_pause)

	shop_prompt_button = _make_button("🛒 ВОРИД ШУДАН БА ДӮКОН [E]", Color(0.12, 0.52, 0.38), Vector2(340.0, 44.0))
	shop_prompt_button.name = "ShopPromptButton"
	shop_prompt_button.position = Vector2((get_viewport().get_visible_rect().size.x - 340.0) * 0.5, get_viewport().get_visible_rect().size.y - 120.0)
	shop_prompt_button.visible = false
	shop_prompt_button.pressed.connect(open_shop)
	hud_root.add_child(shop_prompt_button)

	_build_shop_modal()
	_build_pause_modal()

	edit_button = _make_button("LAYOUT", Color(0.08, 0.13, 0.21), Vector2(100.0, 36.0))
	edit_button.name = "LayoutButton"
	edit_button.pressed.connect(_toggle_layout_mode)
	hud_root.add_child(edit_button)

	size_down_button = _make_button("SIZE -", Color(0.08, 0.18, 0.28), Vector2(74.0, 36.0))
	size_down_button.pressed.connect(_change_selected_scale.bind(-0.1))
	hud_root.add_child(size_down_button)

	size_up_button = _make_button("SIZE +", Color(0.08, 0.18, 0.28), Vector2(74.0, 36.0))
	size_up_button.pressed.connect(_change_selected_scale.bind(0.1))
	hud_root.add_child(size_up_button)

	done_button = _make_button("DONE", Color(0.10, 0.48, 0.39), Vector2(70.0, 36.0))
	done_button.pressed.connect(_save_and_close_layout)
	hud_root.add_child(done_button)
	_set_layout_widgets_visible(false)
	_layout_controls()

func _build_notification_banner() -> void:
	notification_banner = Panel.new()
	notification_banner.name = "NotificationBanner"
	notification_banner.visible = false
	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = Color(0.04, 0.08, 0.14, 0.92)
	banner_style.border_width_left = 2
	banner_style.border_width_top = 2
	banner_style.border_width_right = 2
	banner_style.border_width_bottom = 2
	banner_style.border_color = Color(1.0, 0.85, 0.2, 0.85)
	banner_style.corner_radius_top_left = 12
	banner_style.corner_radius_top_right = 12
	banner_style.corner_radius_bottom_left = 12
	banner_style.corner_radius_bottom_right = 12
	notification_banner.add_theme_stylebox_override("panel", banner_style)
	hud_root.add_child(notification_banner)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.position = Vector2(16.0, 10.0)
	vb.size = Vector2(360.0, 50.0)
	notification_banner.add_child(vb)

	notification_title = Label.new()
	notification_title.text = "СУПОРИШИ НАВ"
	notification_title.add_theme_font_size_override("font_size", 16)
	notification_title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	vb.add_child(notification_title)

	notification_desc = Label.new()
	notification_desc.text = "Тафсилот..."
	notification_desc.add_theme_font_size_override("font_size", 12)
	notification_desc.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	vb.add_child(notification_desc)

func _build_map_modal() -> void:
	map_modal = Panel.new()
	map_modal.name = "BigMapModal"
	map_modal.visible = false
	map_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modal_style: StyleBoxFlat = StyleBoxFlat.new()
	modal_style.bg_color = Color(0.03, 0.06, 0.10, 0.94)
	map_modal.add_theme_stylebox_override("panel", modal_style)
	hud_root.add_child(map_modal)

	var title: Label = Label.new()
	title.text = "🗺️ ХАРИТАИ РАСМИИ ШАҲРИ БОХТАР (BOKHTAR CITY MAP)"
	title.position = Vector2(35.0, 25.0)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	map_modal.add_child(title)

	var close_btn: Button = _make_button("ПӮШИДАН [M]", Color(0.65, 0.2, 0.2), Vector2(140.0, 42.0))
	close_btn.position = Vector2(get_viewport().get_visible_rect().size.x - 170.0, 22.0)
	close_btn.pressed.connect(toggle_map)
	map_modal.add_child(close_btn)

	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.position = Vector2(35.0, 75.0)
	info_box.size = Vector2(300.0, 400.0)
	map_modal.add_child(info_box)

	var landmarks: Array[String] = [
		"📍 Нишонаи кабуд: Шумо дар инҷо ҳастед",
		"⭐ Нишонаи зард: Нуқтаи супориш (Миссия)",
		"🔫 Дӯкони аслиҳа (Ammu-Nation): Ғарби марказ",
		"🚗 Автоусто (Pay 'n' Spray): Ҷануби ғарбӣ",
		"🥟 Чойхонаи Бохтар: Шарқи марказ",
		"🏠 Хонаи шахсӣ (Safe House) ва 🚘 Гараж: Шарқ",
		"🏢 Шимол: Донишгоҳи Давлатии Бохтар",
		"✈️ Ғарб: Фурудгоҳи Бохтар",
		"🚓 Ҷануб: Шӯъбаи Милитсия (Полис)"
	]
	for lm in landmarks:
		var lbl: Label = Label.new()
		lbl.text = lm
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 0.98))
		info_box.add_child(lbl)

func toggle_map() -> void:
	map_is_open = not map_is_open
	if map_modal != null:
		map_modal.visible = map_is_open
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map_is_open else Input.MOUSE_MODE_CAPTURED

func _on_save_pressed() -> void:
	if is_instance_valid(player):
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		SaveManager.save_game(player, mm)

func _build_pause_modal() -> void:
	pause_modal = Panel.new()
	pause_modal.name = "PauseModal"
	pause_modal.visible = false
	pause_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.02, 0.05, 0.09, 0.90)
	pause_modal.add_theme_stylebox_override("panel", bg_style)
	hud_root.add_child(pause_modal)

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var box: Panel = Panel.new()
	box.size = Vector2(680.0, 440.0)
	box.position = Vector2(maxf((vp_size.x - 680.0) * 0.5, 20.0), maxf((vp_size.y - 440.0) * 0.5, 20.0))
	var box_style: StyleBoxFlat = StyleBoxFlat.new()
	box_style.bg_color = Color(0.06, 0.11, 0.18, 0.97)
	box_style.border_width_left = 2
	box_style.border_width_top = 2
	box_style.border_width_right = 2
	box_style.border_width_bottom = 2
	box_style.border_color = Color(0.96, 0.76, 0.22, 0.85)
	box_style.corner_radius_top_left = 14
	box_style.corner_radius_top_right = 14
	box_style.corner_radius_bottom_left = 14
	box_style.corner_radius_bottom_right = 14
	box.add_theme_stylebox_override("panel", box_style)
	pause_modal.add_child(box)

	var p_title: Label = Label.new()
	p_title.text = "⏸ ТАВАҚҚУФ — GTA: BOKHTAR"
	p_title.position = Vector2(26.0, 18.0)
	p_title.add_theme_font_size_override("font_size", 22)
	p_title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	box.add_child(p_title)

	var btns_col: VBoxContainer = VBoxContainer.new()
	btns_col.position = Vector2(26.0, 70.0)
	btns_col.size = Vector2(260.0, 340.0)
	btns_col.add_theme_constant_override("separation", 12)
	box.add_child(btns_col)

	var btn_resume: Button = _make_button("▶ ИДОМАИ БОЗӢ [ESC]", Color(0.12, 0.50, 0.36), Vector2(260.0, 48.0))
	btn_resume.pressed.connect(toggle_pause)
	btns_col.add_child(btn_resume)

	var btn_missions: Button = _make_button("📋 РӮЙХАТИ МИССИЯҲО", Color(0.14, 0.34, 0.54), Vector2(260.0, 48.0))
	btn_missions.pressed.connect(_show_pause_missions)
	btns_col.add_child(btn_missions)

	var btn_stats: Button = _make_button("📊 ОМОР ВА МАҲОРАТҲО", Color(0.14, 0.34, 0.54), Vector2(260.0, 48.0))
	btn_stats.pressed.connect(_refresh_pause_info)
	btns_col.add_child(btn_stats)

	var btn_save: Button = _make_button("💾 ЗАХИРАИ БОЗӢ [F5]", Color(0.20, 0.42, 0.28), Vector2(260.0, 48.0))
	btn_save.pressed.connect(_on_save_pressed)
	btns_col.add_child(btn_save)

	var btn_menu: Button = _make_button("🏠 МЕНЮИ АСОСӢ", Color(0.58, 0.20, 0.18), Vector2(260.0, 48.0))
	btn_menu.pressed.connect(_return_to_main_menu)
	btns_col.add_child(btn_menu)

	pause_info_label = Label.new()
	pause_info_label.position = Vector2(310.0, 70.0)
	pause_info_label.size = Vector2(344.0, 340.0)
	pause_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_info_label.add_theme_font_size_override("font_size", 14)
	pause_info_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	box.add_child(pause_info_label)

func toggle_pause() -> void:
	pause_is_open = not pause_is_open
	get_tree().paused = pause_is_open
	if pause_modal != null:
		pause_modal.visible = pause_is_open
	if pause_is_open:
		_refresh_pause_info()
		if OS.has_feature("pc"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		if OS.has_feature("pc"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _refresh_pause_info() -> void:
	if pause_info_label == null:
		return
	if not is_instance_valid(player):
		pause_info_label.text = "Омори бозигар дастрас нест."
		return
	var house_str: String = "✅ Доред" if player.owns_safehouse else "❌ Надоред ($1500)"
	var garage_str: String = "✅ Доред" if player.owns_garage else "❌ Надоред ($1000)"
	pause_info_label.text = (
		"📊 ОМОРИ ҚАҲРАМОН:\n\n" +
		"• Пул: $%d\n" +
		"• Саломатӣ: %d / %d\n" +
		"• Зиреҳ (Armor): %d%%\n" +
		"• Қувва (Stamina): %d%% (Сатҳи %.1f)\n" +
		"• Эҳтиром (Respect): %d\n" +
		"• Дақиқии тир (Aim Skill): %.2f\n" +
		"• Хонаи шахсӣ (Safe House): %s\n" +
		"• Гаражи шахсӣ: %s"
	) % [
		player.cash,
		int(player.health), int(player.max_health),
		int(player.armor),
		int(player.stamina), player.stamina_level,
		player.respect,
		player.aim_skill,
		house_str,
		garage_str
	]

func _show_pause_missions() -> void:
	if pause_info_label == null:
		return
	var mm = get_tree().get_first_node_in_group("mission_manager")
	var status_line: String = "Озод (Ба сутуни зарди 3D равед)"
	if mm != null and "mission_active" in mm and mm.mission_active:
		status_line = "🔥 Фаъол: %s" % mm.mission_title
	pause_info_label.text = (
		"📋 СУПОРИШҲОИ ШАҲРИ БОХТАР:\n\n" +
		"Ҳолати кунунӣ:\n%s\n\n" +
		"Рӯйхати супоришҳо:\n" +
		"1. 🚖 Таксии Бохтар — Донишгоҳи Давлатӣ (+$350, +50 Respect)\n" +
		"2. 📦 Боркашонии Махсус — Фурудгоҳи Бохтар (+$600, +50 Respect)\n" +
		"3. ⚔️ Ҷанги Гуруҳҳо дар Маҳалла (+$1200, +50 Respect)\n\n" +
		"Тугмаи [M] — Харита | [F5] — Захира"
	) % status_line

func _return_to_main_menu() -> void:
	pause_is_open = false
	get_tree().paused = false
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://UI/MainMenu/MainMenu.tscn")

func _build_shop_modal() -> void:
	shop_modal = Panel.new()
	shop_modal.name = "ShopModal"
	shop_modal.visible = false
	shop_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modal_style: StyleBoxFlat = StyleBoxFlat.new()
	modal_style.bg_color = Color(0.04, 0.08, 0.12, 0.94)
	shop_modal.add_theme_stylebox_override("panel", modal_style)
	hud_root.add_child(shop_modal)

	var panel_box: Panel = Panel.new()
	panel_box.size = Vector2(500.0, 420.0)
	panel_box.position = Vector2((get_viewport().get_visible_rect().size.x - 500.0) * 0.5, (get_viewport().get_visible_rect().size.y - 420.0) * 0.5)
	var box_style: StyleBoxFlat = StyleBoxFlat.new()
	box_style.bg_color = Color(0.08, 0.14, 0.22, 0.96)
	box_style.border_width_left = 2
	box_style.border_width_top = 2
	box_style.border_width_right = 2
	box_style.border_width_bottom = 2
	box_style.border_color = Color(0.38, 0.74, 0.96, 0.8)
	box_style.corner_radius_top_left = 12
	box_style.corner_radius_top_right = 12
	box_style.corner_radius_bottom_left = 12
	box_style.corner_radius_bottom_right = 12
	panel_box.add_theme_stylebox_override("panel", box_style)
	shop_modal.add_child(panel_box)

	shop_title_label = Label.new()
	shop_title_label.text = "ДӮКОН"
	shop_title_label.position = Vector2(24.0, 18.0)
	shop_title_label.add_theme_font_size_override("font_size", 18)
	shop_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	panel_box.add_child(shop_title_label)

	var close_btn: Button = _make_button("ПӮШИДАН [ESC]", Color(0.65, 0.2, 0.2), Vector2(130.0, 36.0))
	close_btn.position = Vector2(346.0, 16.0)
	close_btn.pressed.connect(close_shop)
	panel_box.add_child(close_btn)

	shop_items_container = VBoxContainer.new()
	shop_items_container.position = Vector2(24.0, 70.0)
	shop_items_container.size = Vector2(450.0, 320.0)
	shop_items_container.add_theme_constant_override("separation", 10)
	panel_box.add_child(shop_items_container)

func set_shop_prompt(active: bool, s_name: String, s_type: int) -> void:
	active_shop_type = s_type
	active_shop_name = s_name
	if shop_prompt_button != null:
		shop_prompt_button.visible = active
		if active:
			shop_prompt_button.text = "🛒 " + s_name + " [E]"

func open_shop() -> void:
	if shop_modal == null or active_shop_type < 0:
		return
	shop_title_label.text = active_shop_name
	for child in shop_items_container.get_children():
		child.queue_free()

	var sm = get_tree().get_first_node_in_group("shop_manager")
	if active_shop_type == 0: # GUN_SHOP
		_add_shop_item_btn("🔫 30 Тири Пистолет — $50", func(): if sm: sm.buy_gun_item(0))
		_add_shop_item_btn("🪖 Автомати AK-47 бо 90 тир — $750", func(): if sm: sm.buy_gun_item(1))
		_add_shop_item_btn("💥 Дробовик бо 25 тир — $450", func(): if sm: sm.buy_gun_item(2))
		_add_shop_item_btn("🛡️ Бронежилети нав (100% Armor) — $200", func(): if sm: sm.buy_gun_item(3))
	elif active_shop_type == 1: # PAY_N_SPRAY
		_add_shop_item_btn("🚗 Таъмир, рангкунӣ ва тоза кардани ситораҳо — $150", func(): if sm: sm.buy_garage_service())
	elif active_shop_type == 2: # FOOD_CHAIKHANA
		_add_shop_item_btn("🥟 Самбӯсаи варақӣ (+35 Ҷон) — $15", func(): if sm: sm.buy_food_item(0))
		_add_shop_item_btn("🍛 Оши палави Бохтар (100% Ҷон) — $45", func(): if sm: sm.buy_food_item(1))
		_add_shop_item_btn("☕ Чойи кабуди ташнагишикан (+20 Броня) — $8", func(): if sm: sm.buy_food_item(2))
	elif active_shop_type == 3: # SAFE_HOUSE
		if is_instance_valid(player) and not player.owns_safehouse:
			_add_shop_item_btn("🏠 Харидани Хонаи Шахсӣ (+250 Respect) — $1500", func():
				if sm and sm.buy_safehouse_action(0):
					open_shop()
			)
		else:
			_add_shop_item_btn("🛏️ Истироҳат, пур кардани ҷон ва Захира (+6 соат)", func(): if sm: sm.buy_safehouse_action(1))
			_add_shop_item_btn("👕 Иваз кардани либос (Change Outfit)", func(): if sm: sm.buy_safehouse_action(2))
	elif active_shop_type == 4: # GARAGE_PROPERTY
		if is_instance_valid(player) and not player.owns_garage:
			_add_shop_item_btn("🚘 Харидани Гаражи Шахсӣ (+150 Respect) — $1000", func():
				if sm and sm.buy_garage_action(0):
					open_shop()
			)
		else:
			_add_shop_item_btn("🏎️ Баровардани Суперкари Шахсӣ (Spawn Car)", func(): if sm: sm.buy_garage_action(1))
			_add_shop_item_btn("🔧 Таъмир ва ранги ройгони мошин", func(): if sm: sm.buy_garage_action(2))

	shop_modal.visible = true
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _add_shop_item_btn(text: String, callback: Callable) -> void:
	var btn: Button = _make_button(text, Color(0.12, 0.28, 0.44), Vector2(450.0, 48.0))
	btn.pressed.connect(callback)
	shop_items_container.add_child(btn)

func close_shop() -> void:
	if shop_modal != null:
		shop_modal.visible = false
	if OS.has_feature("pc") and not pause_is_open and not map_is_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_weapon_cycle() -> void:
	if is_instance_valid(player):
		if player.current_vehicle != null:
			player.current_vehicle.cycle_radio()
		else:
			player.cycle_weapon()

func show_mission_banner(m_title: String, m_desc: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = m_title
	notification_desc.text = m_desc
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func update_mission_status(m_title: String, time_str: String, reward: int) -> void:
	if notification_banner == null:
		return
	notification_title.text = m_title
	notification_desc.text = "⏱️ Вақт: %s | 💰 Мукофот: $%d" % [time_str, reward]
	notification_banner.visible = true
	_position_banner()

func show_mission_completed(m_title: String, reward: int) -> void:
	if notification_banner == null:
		return
	notification_title.text = "🏆 ВАЗИФА БО МУВАФФАҚИЯТ ИҶРО ШУД!"
	notification_desc.text = "%s | Гирифта шуд: +$%d" % [m_title, reward]
	notification_banner.visible = true
	banner_timer = 6.0
	_position_banner()

func show_mission_failed(reason: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = "❌ ВАЗИФА НОКОМ ШУД"
	notification_desc.text = reason
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func show_radio_banner(station_name: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = "🎵 РАДИОИ МОШИН"
	notification_desc.text = station_name
	notification_banner.visible = true
	banner_timer = 3.5
	_position_banner()

func show_weather_banner(msg: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = "🌤️ ОБУ ҲАВОИ БОХТАР"
	notification_desc.text = msg
	notification_banner.visible = true
	banner_timer = 3.0
	_position_banner()

func show_busted_banner() -> void:
	if notification_banner == null:
		return
	notification_title.text = "🚨 ДАСТГИР ШУДЕД! (BUSTED) 🚨"
	notification_desc.text = "Шумо аз тарафи полис дастгир шудед! Ҷарима: $250"
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func _position_banner() -> void:
	if notification_banner == null or hud_root == null:
		return
	var w: float = 390.0
	var h: float = 70.0
	notification_banner.size = Vector2(w, h)
	notification_banner.position = Vector2((hud_root.size.x - w) * 0.5, 18.0)

func _layout_controls() -> void:
	if hud_root == null:
		return
	var available: Vector2 = hud_root.size
	var shortest_side: float = minf(available.x, available.y)
	var button_size: float = clampf(shortest_side * 0.15, 60.0, 92.0)
	var joystick_size: float = button_size * 1.55

	for key in controls:
		var control: Control = controls[key]
		var base_size: Vector2 = Vector2(joystick_size, joystick_size) if key == "joystick" else Vector2(button_size, button_size)
		var scale_value: float = scales.get(key, 1.0)
		control.size = base_size * scale_value
		var ratio: Vector2 = positions.get(key, DEFAULT_POSITIONS.get(key, Vector2(0.5, 0.5)))
		var max_position: Vector2 = (available - control.size).max(Vector2.ZERO)
		control.position = Vector2(max_position.x * ratio.x, max_position.y * ratio.y)

	var stats_box: Control = hud_root.get_node_or_null("StatsBox") as Control
	if stats_box != null:
		stats_box.position = Vector2(maxf(available.x - 240.0, 10.0), 16.0)

	if radar != null:
		radar.position = Vector2(20.0, available.y - 150.0)

	var setup_y: float = clampf(available.y * 0.12, 75.0, 110.0)
	var setup_x: float = 18.0
	if edit_button != null:
		edit_button.position = Vector2(setup_x, setup_y)
	if size_down_button != null:
		size_down_button.position = Vector2(setup_x + 108.0, setup_y)
	if size_up_button != null:
		size_up_button.position = Vector2(setup_x + 188.0, setup_y)
	if done_button != null:
		done_button.position = Vector2(setup_x + 268.0, setup_y)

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
	normal.corner_radius_top_left = 22
	normal.corner_radius_top_right = 22
	normal.corner_radius_bottom_left = 22
	normal.corner_radius_bottom_right = 22
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.border_color = Color(0.68, 0.87, 1.0, 0.6)
	normal.shadow_color = Color(0.01, 0.03, 0.06, 0.6)
	normal.shadow_size = 5
	button.add_theme_stylebox_override("normal", normal)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = color.lightened(0.26)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", pressed)
	return button

func _find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as PlayerController

func _on_move_input(val: Vector2) -> void:
	if is_instance_valid(player):
		player.set_mobile_move_input(val)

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

func _set_layout_widgets_visible(vis: bool) -> void:
	size_down_button.visible = vis
	size_up_button.visible = vis
	done_button.visible = vis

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
		var saved_position: Variant = config.get_value("layout", key, DEFAULT_POSITIONS.get(key, Vector2(0.5, 0.5)))
		var saved_scale: Variant = config.get_value("scale", key, 1.0)
		if saved_position is Vector2:
			positions[key] = saved_position.clamp(Vector2.ZERO, Vector2.ONE)
		if saved_scale is float or saved_scale is int:
			scales[key] = clampf(float(saved_scale), 0.7, 1.6)
