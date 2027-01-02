extends CanvasLayer
class_name MobileHUD

# GTA-BOKHTAR
# UI/MobileControls/MobileControls.gd
# Интерфейси мукаммали бозӣ: Прицел, Омор, Ситораҳои полис, Радар, Харитаи калон, Баннери миссияҳо ва Радио

signal fire_requested
signal interact_requested

const PauseCatalog: GDScript = preload("res://Gameplay/Missions/MissionCatalog.gd")
const GlassThemeScript: GDScript = preload("res://UI/GlassTheme.gd")
const PauseOnline: GDScript = preload("res://Gameplay/Online/OnlineManager.gd")
const LAYOUT_PATH: String = "user://hud_layout_v2.cfg" # ҷойҳои нави телефонӣ; кӯҳнаи бетартиб як бор тоза
const CONTROL_KEYS: Array[String] = ["joystick", "run", "jump", "crouch", "fire", "interact", "brake", "weapon", "map", "save", "steer_left", "steer_right", "gas", "pedal_brake", "cam", "lights"]
const DEFAULT_POSITIONS: Dictionary = {
	# Телефон: чап ангушти чап (ҷойстик/рул), рост ангушти рост (педал/амал)
	"joystick": Vector2(0.015, 0.97),
	"run": Vector2(0.845, 0.46),
	"jump": Vector2(0.955, 0.46),
	"brake": Vector2(0.845, 0.68),
	"interact": Vector2(0.955, 0.68),
	"crouch": Vector2(0.845, 0.94),
	"fire": Vector2(0.955, 0.94),
	"weapon": Vector2(0.735, 0.94),
	"map": Vector2(0.02, 0.29),
	"save": Vector2(0.02, 0.40),
	"steer_left": Vector2(0.01, 0.97),
	"steer_right": Vector2(0.12, 0.97),
	"gas": Vector2(0.99, 0.72),
	"pedal_brake": Vector2(0.99, 0.97),
	"cam": Vector2(0.735, 0.68),
	"lights": Vector2(0.80, 0.46),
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
		draw_circle(center, radius + 18.0, Color(0.0, 0.0, 0.0, 0.28))
		draw_arc(center, radius + 17.0, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.45), 2.0, true)
		draw_circle(center, radius, Color(0.0, 0.0, 0.0, 0.18))
		draw_arc(center, radius, 0.0, TAU, 64, Color(0.52, 0.84, 1.0, 0.36), 2.0, true)
		draw_circle(center + knob_offset, radius * 0.48, Color(1.0, 1.0, 1.0, 0.35))
		draw_arc(center + knob_offset, radius * 0.48, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.7), 2.0, true)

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
	var road_set: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(130.0, 130.0)

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.46
		draw_circle(center, radius, Color(0.09, 0.13, 0.09, 0.88))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.28, 0.65, 0.92, 0.8), 2.5, true)
		draw_arc(center, radius * 0.5, 0.0, TAU, 32, Color(0.28, 0.65, 0.92, 0.25), 1.0, true)
		draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), Color(0.28, 0.65, 0.92, 0.2), 1.0)
		draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(0.28, 0.65, 0.92, 0.2), 1.0)
		draw_string(ThemeDB.fallback_font, center - Vector2(4, radius - 14), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.95, 0.9, 0.25))

		if hud == null or not is_instance_valid(hud.player):
			return

		var p_pos: Vector3 = hud.player.global_position
		var radar_scale: float = radius / 75.0

		# Роҳҳои ҳақиқӣ мисли GTA: ячейкаҳои 8-метраи сканшудаи шаҳр
		var city: Node = get_tree().get_first_node_in_group("city_world")
		if city != null:
			var roads: Array = city.get("minimap_roads")
			if road_set.size() != roads.size():
				road_set.clear()
				for c in roads:
					road_set[c] = true
			var cell_px: float = 10.0 * radar_scale
			var road_col := Color(0.66, 0.72, 0.78, 0.95)
			for cell in roads:
				var off_r: Vector2 = ((cell as Vector2) - Vector2(p_pos.x, p_pos.z)) * radar_scale
				if off_r.length() >= radius - 4.0:
					continue
				draw_rect(Rect2(center + off_r - Vector2(cell_px, cell_px) * 0.5, Vector2(cell_px, cell_px)), road_col)
				# Ячейкаҳои ҳамсояро пайваст мекунем, то роҳ хати бефосила шавад
				for step in [Vector2(8.0, 0.0), Vector2(0.0, 8.0)]:
					if road_set.has((cell as Vector2) + step):
						var off_n: Vector2 = off_r + step * radar_scale
						if off_n.length() < radius - 4.0:
							draw_line(center + off_r, center + off_n, road_col, cell_px)

		# Нишонаи супориш (Миссия)
		var mm = get_tree().get_first_node_in_group("mission_manager")
		var mission_target: Variant = mm.call("get_target_position") if mm != null and mm.has_method("get_target_position") else null
		if mission_target is Vector3:
			var diff_m: Vector2 = Vector2((mission_target as Vector3).x - p_pos.x, (mission_target as Vector3).z - p_pos.z)
			var off_m: Vector2 = diff_m * radar_scale
			if off_m.length() > radius - 6.0:
				off_m = off_m.normalized() * (radius - 6.0)
			draw_circle(center + off_m, 4.5, Color(1.0, 0.85, 0.2, 0.95))

		# Кори иловагӣ ё нуқтаи GPS аз телефон
		var am = get_tree().get_first_node_in_group("activity_manager")
		var act_target: Variant = am.call("get_target_position") if am != null else null
		if act_target is Vector3:
			var off_a: Vector2 = Vector2((act_target as Vector3).x - p_pos.x, (act_target as Vector3).z - p_pos.z) * radar_scale
			if off_a.length() > radius - 6.0:
				off_a = off_a.normalized() * (radius - 6.0)
			draw_circle(center + off_a, 5.0, Color(0.1, 0.1, 0.1, 0.9))
			draw_circle(center + off_a, 3.8, Color(0.3, 1.0, 0.95))
		for marker in get_tree().get_nodes_in_group("activity_markers"):
			if not (marker is Node3D) or not (marker as Node3D).visible:
				continue
			var off_k: Vector2 = Vector2((marker as Node3D).global_position.x - p_pos.x, (marker as Node3D).global_position.z - p_pos.z) * radar_scale
			if off_k.length() < radius - 4.0:
				draw_circle(center + off_k, 3.0, marker.get_meta("map_color", Color.WHITE))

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

		# Милитсияи пиёда
		for officer in get_tree().get_nodes_in_group("police_officers"):
			var diff_o: Vector2 = Vector2(officer.global_position.x - p_pos.x, officer.global_position.z - p_pos.z)
			var off_o: Vector2 = diff_o * radar_scale
			if off_o.length() < radius - 4.0:
				draw_circle(center + off_o, 2.6, Color(0.3, 0.55, 1.0))

		# Душманон
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var diff_e: Vector2 = Vector2(enemy.global_position.x - p_pos.x, enemy.global_position.z - p_pos.z)
			var off_e: Vector2 = diff_e * radar_scale
			if off_e.length() < radius - 4.0:
				draw_circle(center + off_e, 3.0, Color(1.0, 0.2, 0.2))

		# Нишондиҳандаи бозигар
		# Самти воқеии камера дар ҷаҳон (ҳам пиёда, ҳам дар мошин)
		var view_forward: Vector3 = hud.player.get_view_forward()
		var arrow_dir: Vector2 = Vector2(view_forward.x, view_forward.z)
		arrow_dir = arrow_dir.normalized() if arrow_dir.length() > 0.001 else Vector2.UP
		var p1: Vector2 = center + arrow_dir * 8.0
		var p2: Vector2 = center + Vector2(-arrow_dir.y, arrow_dir.x) * 4.0 - arrow_dir * 5.0
		var p3: Vector2 = center - Vector2(-arrow_dir.y, arrow_dir.x) * 4.0 - arrow_dir * 5.0
		draw_colored_polygon(PackedVector2Array([p1, p2, center, p3]), Color(1.0, 1.0, 1.0, 0.95))

class SpeedometerView extends Control:
	var speed_kmh: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.47
		draw_circle(center, radius, Color(0.02, 0.04, 0.07, 0.55))
		draw_arc(center, radius, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.65), 2.0, true)
		# Шкала 0..200 км/соат, аз 135° то 405°
		for i in range(11):
			var t: float = float(i) / 10.0
			var ang: float = deg_to_rad(135.0 + t * 270.0)
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var col: Color = Color(0.35, 0.95, 0.45, 0.9) if t < 0.6 else (Color(1.0, 0.8, 0.25, 0.9) if t < 0.85 else Color(1.0, 0.3, 0.25, 0.95))
			draw_line(center + dir * radius * 0.82, center + dir * radius * 0.94, col, 3.0, true)
			var num_pos: Vector2 = center + dir * radius * 0.64 - Vector2(15.0, -5.0)
			draw_string(ThemeDB.fallback_font, num_pos, str(i * 20), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 11, Color(1.0, 1.0, 1.0, 0.85))
		var needle_t: float = clampf(speed_kmh / 200.0, 0.0, 1.0)
		var needle_ang: float = deg_to_rad(135.0 + needle_t * 270.0)
		var needle_dir: Vector2 = Vector2(cos(needle_ang), sin(needle_ang))
		draw_line(center - needle_dir * radius * 0.12, center + needle_dir * radius * 0.78, Color(1.0, 0.35, 0.3, 0.95), 3.0, true)
		draw_circle(center, 6.0, Color(0.05, 0.05, 0.08, 0.9))
		draw_arc(center, 6.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.8), 1.5, true)
		draw_string(ThemeDB.fallback_font, center + Vector2(-45.0, radius * 0.40), "%d км/соат" % int(round(speed_kmh)), HORIZONTAL_ALIGNMENT_CENTER, 90.0, 15, Color.WHITE)

class CarIconView extends Control:
	# Иконкаи кашидашудаи мошин (бе смайлик)
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var w: float = size.x * 0.72
		var body := PackedVector2Array([
			c + Vector2(-w * 0.5, 8), c + Vector2(-w * 0.42, -2), c + Vector2(-w * 0.22, -4),
			c + Vector2(-w * 0.14, -16), c + Vector2(w * 0.16, -16), c + Vector2(w * 0.28, -4),
			c + Vector2(w * 0.46, -1), c + Vector2(w * 0.5, 8)])
		draw_colored_polygon(body, Color(0.95, 0.97, 1.0, 0.95))
		draw_rect(Rect2(c + Vector2(-w * 0.11, -14), Vector2(w * 0.24, 9)), Color(0.15, 0.45, 0.65, 0.95))
		draw_circle(c + Vector2(-w * 0.30, 10), 8.0, Color(0.05, 0.05, 0.08))
		draw_circle(c + Vector2(w * 0.30, 10), 8.0, Color(0.05, 0.05, 0.08))
		draw_circle(c + Vector2(-w * 0.30, 10), 3.5, Color(0.85, 0.88, 0.92))
		draw_circle(c + Vector2(w * 0.30, 10), 3.5, Color(0.85, 0.88, 0.92))


class MapOverlay extends Control:
	# Нишонаҳо болои харитаи воқеии 3D (аз боло)
	var hud: MobileHUD
	var map_center: Vector3 = Vector3.ZERO
	var ortho_size: float = 600.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func world_to_map(pos: Vector3) -> Vector2:
		var px_per_m: float = size.y / ortho_size
		return size * 0.5 + Vector2(pos.x - map_center.x, pos.z - map_center.z) * px_per_m

	func _draw_marker(pos: Vector3, color: Color, label: String, radius: float) -> void:
		var p: Vector2 = world_to_map(pos)
		var clamped: Vector2 = p.clamp(Vector2(10.0, 10.0), size - Vector2(10.0, 10.0))
		draw_circle(clamped, radius + 2.0, Color(0.0, 0.0, 0.0, 0.7))
		draw_circle(clamped, radius, color)
		if not label.is_empty():
			draw_string(ThemeDB.fallback_font, clamped + Vector2(radius + 4.0, 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

	func _draw() -> void:
		for key in WorldUtil.LANDMARKS:
			var data: Dictionary = WorldUtil.LANDMARKS[key]
			var p: Vector2 = world_to_map(data["pos"])
			if Rect2(Vector2.ZERO, size).has_point(p):
				_draw_marker(data["pos"], Color(0.55, 0.8, 1.0), String(data["name"]), 4.0)
		var mm = get_tree().get_first_node_in_group("mission_manager")
		if mm != null and mm.has_method("get_target_position"):
			var target: Variant = mm.call("get_target_position")
			if target is Vector3:
				_draw_marker(target, Color(1.0, 0.85, 0.15), "⭐ Супориш", 8.0)
		for marker in get_tree().get_nodes_in_group("activity_markers"):
			if marker is Node3D and (marker as Node3D).visible:
				_draw_marker((marker as Node3D).global_position, marker.get_meta("map_color", Color.WHITE), String(marker.get_meta("map_label", "")), 4.5)
		var am = get_tree().get_first_node_in_group("activity_manager")
		var act_target: Variant = am.call("get_target_position") if am != null else null
		if act_target is Vector3:
			_draw_marker(act_target, Color(0.3, 1.0, 0.95), " GPS", 7.0)
		for shop in get_tree().get_nodes_in_group("shop_markers"):
			if shop is Node3D:
				_draw_marker((shop as Node3D).global_position, Color(0.3, 1.0, 0.5), "", 4.0)
		if hud != null and is_instance_valid(hud.player):
			var c: Vector2 = world_to_map(hud.player.global_position)
			var f: Vector3 = hud.player.get_view_forward()
			var d: Vector2 = Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.01 else Vector2.UP
			var side: Vector2 = Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([c + d * 14.0, c + side * 8.0 - d * 8.0, c - side * 8.0 - d * 8.0]), Color(0.2, 0.6, 1.0))
		draw_string(ThemeDB.fallback_font, Vector2(12.0, 22.0), "N ↑   Масштаб: %d м" % int(ortho_size), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.9, 0.3))

var player: PlayerController
var hud_root: Control
var map_viewport: SubViewport
var map_camera: Camera3D
var map_overlay: MapOverlay
var map_zoom: float = 600.0
var pause_modal: Panel
var is_paused: bool = false
var pause_panel: Panel
var pause_main_view: VBoxContainer
var pause_missions_view: VBoxContainer
var pause_settings_view: VBoxContainer
var pause_progress_label: Label
var pause_mission_scroll: ScrollContainer
var pause_mission_list: VBoxContainer
var pause_id_label: Label
var pause_mode_label: Label
var pause_master_slider: HSlider
var pause_sfx_slider: HSlider
var pause_sens_slider: HSlider
var pause_shadows_check: CheckBox
var pause_quality_option: OptionButton
var crosshair: CrosshairView
var radar: RadarView
var speedometer: SpeedometerView
var car_icon: CarIconView
var steer_left_held: bool = false
var steer_right_held: bool = false
var gas_held: bool = false
var pedal_brake_held: bool = false
var was_driving: bool = false
var cash_label: Label
var fps_label: Label
var fps_min: float = 999.0
var fps_timer: float = 0.0
var clock_label: Label
var day_night_node: Node
var ammo_label: Label
var wanted_stars_label: Label
var health_bar: ProgressBar
var armor_bar: ProgressBar

# Панели иттилоотӣ ва супоришҳо (Banners)
var notification_banner: Panel
var notification_title: Label
var notification_desc: Label
var banner_accent: Panel
var banner_style: StyleBoxFlat
var banner_timer: float = 0.0

# Харитаи калон (Big Map Modal)
var map_modal: Panel
var map_is_open: bool = false
var map_canvas: Control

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
var done_button: Button
var edit_button: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("mobile_hud")
	_load_layout()
	_build_hud()
	GlassThemeScript.apply.call_deferred(self)
	_build_fps_label()
	_find_player()

# Ҳисобкунаки FPS (дар Танзимот ё бо F3): FPS-и ҳозира ва камтарини 5 сонияи охир
func _build_fps_label() -> void:
	fps_label = Label.new()
	fps_label.name = "FPSLabel"
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_label.add_theme_constant_override("outline_size", 4)
	fps_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fps_label.position = Vector2(8.0, -24.0)
	var cfg := ConfigFile.new()
	fps_label.visible = cfg.load("user://settings.cfg") == OK and bool(cfg.get_value("settings", "show_fps", false))
	add_child(fps_label)

func _update_fps(delta: float) -> void:
	if fps_label == null or not fps_label.visible:
		return
	var fps: float = Engine.get_frames_per_second()
	fps_min = minf(fps_min, fps)
	fps_timer += delta
	if fps_timer > 5.0:
		fps_timer = 0.0
		fps_min = fps
	var size_px: Vector2 = get_viewport().get_visible_rect().size
	fps_label.position = Vector2(8.0, size_px.y - 24.0)
	fps_label.text = "FPS %d (min %d) | %dx%d" % [int(fps), int(fps_min), int(size_px.x), int(size_px.y)]
	fps_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4) if fps >= 45.0 else Color(1.0, 0.85, 0.3) if fps >= 28.0 else Color(1.0, 0.35, 0.3))

func notify_hit() -> void:
	if crosshair != null:
		crosshair.notify_hit()

func _update_clock() -> void:
	if clock_label == null:
		return
	if not is_instance_valid(day_night_node):
		day_night_node = get_tree().get_first_node_in_group("day_night")
		if day_night_node == null:
			return
	var h: float = float(day_night_node.get("current_hour"))
	var hh: int = int(h) % 24
	var mm: int = int((h - floorf(h)) * 60.0)
	var part: String = ""
	if hh >= 5 and hh < 11:
		part = ""
	elif hh >= 11 and hh < 17:
		part = ""
	elif hh >= 17 and hh < 20:
		part = ""
	clock_label.text = "%s %02d:%02d" % [part, hh, mm]

func _process(delta: float) -> void:
	_update_fps(delta)
	if not is_instance_valid(player):
		_find_player()
	else:
		if cash_label != null:
			cash_label.text = "%d смн" % player.cash
		_update_clock()
		if ammo_label != null:
			var w_name: String = "Мушт"
			match player.current_weapon:
				PlayerController.WeaponType.FISTS: w_name = "Мушт"
				PlayerController.WeaponType.PISTOL: w_name = "Пистолет"
				PlayerController.WeaponType.AK47: w_name = "AK-47"
				PlayerController.WeaponType.SHOTGUN: w_name = "Дробовик"
				PlayerController.WeaponType.SNIPER: w_name = "Снайпер"
				PlayerController.WeaponType.ENERGY_SHOTGUN: w_name = "Энерго-дробовик"
				PlayerController.WeaponType.FREEZE_GUN: w_name = "Яхкунанда"
				PlayerController.WeaponType.RAIL_GUN: w_name = "Рельсотрон"
				PlayerController.WeaponType.ROTARY_GUN: w_name = "Ротари"
			ammo_label.text = "%s: %d" % [w_name, player.ammo]
		if health_bar != null:
			health_bar.value = player.health
		if armor_bar != null:
			armor_bar.value = player.armor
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

	# Кнопкаҳо мисли GTA: дар мошин танҳо ронандагӣ, дар роҳ — пиёда
	if is_instance_valid(player):
		var driving: bool = player.current_vehicle != null
		for key in ["run", "jump", "crouch", "fire", "weapon", "joystick"]:
			if controls.has(key):
				(controls[key] as Control).visible = not driving
		for key in ["brake", "steer_left", "steer_right", "gas", "pedal_brake", "lights"]:
			if controls.has(key):
				(controls[key] as Control).visible = driving
		for key in ["cam", "map", "save"]:
			if controls.has(key):
				(controls[key] as Control).visible = false
		if edit_button != null:
			edit_button.visible = false
		if speedometer != null:
			speedometer.visible = driving
			if driving:
				speedometer.speed_kmh = player.current_vehicle.linear_velocity.length() * 3.6
				speedometer.queue_redraw()
				_apply_drive_input()
		if was_driving and not driving:
			steer_left_held = false
			steer_right_held = false
			gas_held = false
			pedal_brake_held = false
			player.set_mobile_move_input(Vector2.ZERO)
		was_driving = driving
		if controls.has("interact"):
			var use_btn := controls["interact"] as Button
			use_btn.visible = true
			if car_icon != null:
				var show_car: bool = not driving and player.has_method("nearest_vehicle") and player.call("nearest_vehicle") != null
				if car_icon.visible != show_car:
					car_icon.visible = show_car
					car_icon.queue_redraw()
			if driving:
				use_btn.text = "EXIT"
				use_btn.add_theme_font_size_override("font_size", 12)
			elif player.has_method("nearest_vehicle") and player.call("nearest_vehicle") != null:
				# Назди мошин: сурати мошин, зер кунӣ — даромада мешинад
				use_btn.text = ""
				use_btn.add_theme_font_size_override("font_size", 30)
			else:
				use_btn.text = "USE"
				use_btn.add_theme_font_size_override("font_size", 12)
	if radar != null:
		radar.queue_redraw()
	if map_is_open:
		_update_map_camera()

	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and notification_banner != null:
			notification_banner.visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var handled: bool = true
		if event.keycode == KEY_F3 and fps_label != null:
			fps_label.visible = not fps_label.visible
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and shop_modal != null and shop_modal.visible:
			close_shop()
		elif event.keycode == KEY_ESCAPE and map_is_open:
			toggle_map()
		elif event.keycode == KEY_ESCAPE and get_tree().get_first_node_in_group("phone_ui") != null and bool(get_tree().get_first_node_in_group("phone_ui").get("is_open")):
			get_tree().get_first_node_in_group("phone_ui").call("close_phone")
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			toggle_pause()
		elif is_paused:
			handled = true
		elif map_is_open and (event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD):
			_zoom_map(0.7)
		elif map_is_open and (event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT):
			_zoom_map(1.4)
		elif event.keycode == KEY_M:
			toggle_map()
		elif event.keycode == KEY_Q:
			# Танҳо ин ҷо иҷро мешавад — пештар PlayerController ҳам Q-ро мегирифт ва силоҳ ду маротиба иваз мешуд
			_on_weapon_cycle()
		elif event.keycode == KEY_F5:
			_on_save_pressed()
		elif event.keycode == KEY_E and shop_prompt_button != null and shop_prompt_button.visible and (shop_modal == null or not shop_modal.visible):
			open_shop()
		else:
			handled = false
		if handled:
			get_viewport().set_input_as_handled()
			return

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
	radar.position = Vector2(18.0, 64.0)
	radar.size = Vector2(130.0, 130.0)
	hud_root.add_child(radar)

	# Спидометр боло-рост (танҳо дар мошин), мисли акси намуна
	speedometer = SpeedometerView.new()
	speedometer.name = "Speedometer"
	speedometer.size = Vector2(164.0, 164.0)
	speedometer.visible = false
	hud_root.add_child(speedometer)

	# Панели омор (StatsBox) дар GTA Style
	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.name = "StatsBox"
	stats_box.position = Vector2(get_viewport().get_visible_rect().size.x - 240.0, 16.0)
	stats_box.size = Vector2(220.0, 130.0)
	hud_root.add_child(stats_box)

	# Соат дар боло (вақти бозӣ: субҳ, рӯз, шом, шаб)
	clock_label = Label.new()
	clock_label.name = "ClockLabel"
	clock_label.text = "12:00"
	clock_label.add_theme_font_size_override("font_size", 26)
	clock_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	clock_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	clock_label.add_theme_constant_override("outline_size", 6)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(clock_label)

	cash_label = Label.new()
	cash_label.text = "2500 смн"
	cash_label.add_theme_font_size_override("font_size", 22)
	cash_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.35))
	cash_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	cash_label.add_theme_constant_override("outline_size", 6)
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(cash_label)

	ammo_label = Label.new()
	ammo_label.text = "Пистолет: 60"
	ammo_label.add_theme_font_size_override("font_size", 14)
	ammo_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.25))
	stats_box.add_child(ammo_label)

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
	title_panel.visible = false
	title.visible = false

	# Панели иттилооти супоришҳо (Notification Banner)
	_build_notification_banner()

	# Харитаи калон (Big Map Modal)
	_build_map_modal()

	# Тугмаи таваққуф (барои телефон)
	var pause_btn: Button = _make_button("II", Color(0.08, 0.13, 0.21), Vector2(46.0, 42.0), false, 16)
	pause_btn.name = "PauseButton"
	pause_btn.position = Vector2(266.0, 12.0)
	pause_btn.pressed.connect(toggle_pause)
	hud_root.add_child(pause_btn)

	# Joystick
	var joystick: CustomVirtualJoystick = CustomVirtualJoystick.new()
	joystick.name = "MoveJoystick"
	joystick.custom_minimum_size = JOYSTICK_SIZE
	joystick.value_changed.connect(_on_move_input)
	_add_game_control("joystick", joystick)

	# Action Buttons
	_add_action_button("run", "RUN", Color(0.05, 0.07, 0.10), _on_run_down, _on_run_up)
	_add_action_button("cam", "CAM", Color(0.05, 0.07, 0.10), _on_cam_pressed)
	_add_action_button("brake", "РУЧНИК", Color(0.62, 0.22, 0.16), _on_brake_down, _on_brake_up)
	_add_action_button("jump", "JUMP", Color(0.05, 0.07, 0.10), _on_jump)
	_add_action_button("crouch", "CROUCH", Color(0.05, 0.07, 0.10), _on_crouch_down, _on_crouch_up)
	_add_action_button("fire", "FIRE", Color(0.73, 0.22, 0.18), _on_fire)
	_add_action_button("interact", "USE", Color(0.10, 0.48, 0.39), _on_interact)
	car_icon = CarIconView.new()
	car_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	car_icon.visible = false
	(controls["interact"] as Button).add_child(car_icon)
	_add_action_button("weapon", "Q", Color(0.05, 0.07, 0.10), _on_weapon_cycle)
	_add_action_button("map", "MAP", Color(0.05, 0.07, 0.10), toggle_map)
	_add_action_button("save", "SAVE", Color(0.05, 0.07, 0.10), _on_save_pressed)
	# Ронандагӣ мисли акси намуна: гардиш поён-чап, педалҳо поён-рост
	_add_drive_button("steer_left", "‹", false, func() -> void: steer_left_held = true, func() -> void: steer_left_held = false)
	_add_drive_button("steer_right", "›", false, func() -> void: steer_right_held = true, func() -> void: steer_right_held = false)
	_add_drive_button("gas", "▲\nГАЗ", true, func() -> void: gas_held = true, func() -> void: gas_held = false)
	_add_drive_button("pedal_brake", "▼\nТОРМОЗ", true, func() -> void: pedal_brake_held = true, func() -> void: pedal_brake_held = false)
	_add_drive_button("lights", " ФАРА", false, func() -> void:
		if is_instance_valid(player) and player.current_vehicle != null:
			player.current_vehicle.toggle_headlights(), func() -> void: pass)

	shop_prompt_button = _make_button(" ВОРИД ШУДАН БА ДӮКОН [E]", Color(0.12, 0.52, 0.38), Vector2(340.0, 44.0))
	shop_prompt_button.name = "ShopPromptButton"
	shop_prompt_button.position = Vector2((get_viewport().get_visible_rect().size.x - 340.0) * 0.5, get_viewport().get_visible_rect().size.y - 120.0)
	shop_prompt_button.visible = false
	shop_prompt_button.pressed.connect(open_shop)
	hud_root.add_child(shop_prompt_button)

	_build_shop_modal()

	edit_button = _make_button("LAYOUT", Color(0.08, 0.13, 0.21), Vector2(100.0, 36.0))
	edit_button.name = "LayoutButton"
	edit_button.pressed.connect(_toggle_layout_mode)
	hud_root.add_child(edit_button)


	done_button = _make_button("DONE", Color(0.10, 0.48, 0.39), Vector2(70.0, 36.0))
	done_button.pressed.connect(_save_and_close_layout)
	hud_root.add_child(done_button)
	_set_layout_widgets_visible(false)
	_layout_controls()

func _build_notification_banner() -> void:
	# Баннери майдаи премиум/ултра: градиенти торик, канори рангаи боб,
	# сояи дурахшон. Танҳо ба пеши ҷӯра ва дар миссияи фаъол дида мешавад.
	notification_banner = Panel.new()
	notification_banner.name = "NotificationBanner"
	notification_banner.visible = false
	notification_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_style = StyleBoxFlat.new()
	banner_style.bg_color = Color(0.03, 0.05, 0.10, 0.88)
	banner_style.border_width_left = 2
	banner_style.border_width_top = 2
	banner_style.border_width_right = 2
	banner_style.border_width_bottom = 2
	banner_style.border_color = Color(1.0, 0.80, 0.20, 0.95)
	banner_style.corner_radius_top_left = 14
	banner_style.corner_radius_top_right = 14
	banner_style.corner_radius_bottom_left = 14
	banner_style.corner_radius_bottom_right = 14
	banner_style.shadow_color = Color(1.0, 0.75, 0.15, 0.45)
	banner_style.shadow_size = 10
	banner_style.shadow_offset = Vector2(0, 2)
	notification_banner.add_theme_stylebox_override("panel", banner_style)
	hud_root.add_child(notification_banner)

	# Рахи рангаи чап — ранги боб/ҷӯра
	banner_accent = Panel.new()
	banner_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent_style := StyleBoxFlat.new()
	accent_style.bg_color = Color(1.0, 0.80, 0.20)
	accent_style.corner_radius_top_left = 14
	accent_style.corner_radius_bottom_left = 14
	banner_accent.add_theme_stylebox_override("panel", accent_style)
	notification_banner.add_child(banner_accent)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.position = Vector2(16.0, 3.0)
	vb.size = Vector2(276.0, 44.0)
	vb.add_theme_constant_override("separation", 1)
	notification_banner.add_child(vb)

	notification_title = Label.new()
	notification_title.text = "СУПОРИШИ НАВ"
	notification_title.add_theme_font_size_override("font_size", 14)
	notification_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	notification_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	notification_title.add_theme_constant_override("shadow_offset_x", 1)
	notification_title.add_theme_constant_override("shadow_offset_y", 1)
	notification_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(notification_title)

	notification_desc = Label.new()
	notification_desc.text = "Тафсилот..."
	notification_desc.add_theme_font_size_override("font_size", 11)
	notification_desc.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	notification_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notification_desc.max_lines_visible = 2
	vb.add_child(notification_desc)

func _set_banner_color(color: Color) -> void:
	if banner_style != null:
		banner_style.border_color = color.lightened(0.25)
		banner_style.shadow_color = Color(color.r, color.g, color.b, 0.50)
		banner_style.bg_color = Color(color.r * 0.16, color.g * 0.16, color.b * 0.22, 0.90)
	if banner_accent != null:
		var accent_style := banner_accent.get_theme_stylebox("panel") as StyleBoxFlat
		if accent_style != null:
			accent_style.bg_color = color.lightened(0.20)
	if notification_title != null:
		notification_title.add_theme_color_override("font_color", color.lightened(0.45))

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
	title.text = " ХАРИТАИ РАСМИИ ШАҲРИ БОХТАР (BOKHTAR CITY MAP)"
	title.position = Vector2(35.0, 25.0)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	map_modal.add_child(title)

	var close_btn: Button = _make_button("ПӮШИДАН [M]", Color(0.65, 0.2, 0.2), Vector2(140.0, 42.0))
	close_btn.position = Vector2(get_viewport().get_visible_rect().size.x - 170.0, 22.0)
	close_btn.pressed.connect(toggle_map)
	map_modal.add_child(close_btn)

	# Харитаи воқеӣ: камераи 3D аз боло ҳамон харитаи Бохтарро нишон медиҳад
	var container: SubViewportContainer = SubViewportContainer.new()
	container.name = "MapContainer"
	container.stretch = true
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.offset_top = 75.0
	container.offset_left = 20.0
	container.offset_right = -20.0
	container.offset_bottom = -20.0
	map_modal.add_child(container)

	map_viewport = SubViewport.new()
	map_viewport.name = "MapViewport"
	map_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	map_viewport.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(map_viewport)

	map_camera = Camera3D.new()
	map_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	map_camera.size = map_zoom
	map_camera.near = 1.0
	map_camera.far = 1200.0
	map_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0) # Шимол (-Z) ба боло
	map_viewport.add_child(map_camera)

	map_overlay = MapOverlay.new()
	map_overlay.hud = self
	map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.add_child(map_overlay)

	var zoom_in: Button = _make_button("+", Color(0.16, 0.42, 0.65), Vector2(52.0, 46.0))
	zoom_in.position = Vector2(get_viewport().get_visible_rect().size.x - 240.0, 22.0)
	zoom_in.pressed.connect(_zoom_map.bind(0.7))
	map_modal.add_child(zoom_in)
	var zoom_out: Button = _make_button("−", Color(0.16, 0.42, 0.65), Vector2(52.0, 46.0))
	zoom_out.position = Vector2(get_viewport().get_visible_rect().size.x - 296.0, 22.0)
	zoom_out.pressed.connect(_zoom_map.bind(1.4))
	map_modal.add_child(zoom_out)

func _zoom_map(factor: float) -> void:
	map_zoom = clampf(map_zoom * factor, 120.0, 6000.0)
	_update_map_camera()

func _update_map_camera() -> void:
	if map_camera == null or not is_instance_valid(player):
		return
	var center: Vector3 = player.global_position
	map_camera.size = map_zoom
	map_camera.far = 1200.0
	map_camera.global_position = Vector3(center.x, center.y + 500.0, center.z)
	if map_overlay != null:
		map_overlay.map_center = center
		map_overlay.ortho_size = map_zoom
		map_overlay.queue_redraw()

func toggle_map() -> void:
	map_is_open = not map_is_open
	if map_modal != null:
		map_modal.visible = map_is_open
	if map_viewport != null:
		map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if map_is_open else SubViewport.UPDATE_DISABLED
		_update_map_camera()
	_update_mouse_mode()

func _update_mouse_mode() -> void:
	if not OS.has_feature("pc"):
		return
	var phone: Node = get_tree().get_first_node_in_group("phone_ui")
	var phone_open: bool = phone != null and bool(phone.get("is_open"))
	var menu_open: bool = map_is_open or is_paused or phone_open or (shop_modal != null and shop_modal.visible)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED

func _on_save_pressed() -> void:
	if is_instance_valid(player):
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		SaveManager.save_game(player, mm)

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
	if not active and shop_modal != null and shop_modal.visible:
		close_shop()
	if shop_prompt_button != null:
		shop_prompt_button.visible = active
		if active:
			shop_prompt_button.text = " " + s_name + " [E]"

func open_shop() -> void:
	if shop_modal == null or active_shop_type < 0:
		return
	shop_title_label.text = active_shop_name
	for child in shop_items_container.get_children():
		child.queue_free()

	var sm: ShopManager = get_tree().get_first_node_in_group("shop_manager") as ShopManager
	if active_shop_type == 0: # GUN_SHOP
		_add_shop_item_btn(" 30 Тири Пистолет — 50 смн", func(): if sm: sm.buy_gun_item(0))
		_add_shop_item_btn(" Автомати AK-47 бо 90 тир — 750 смн", func(): if sm: sm.buy_gun_item(1))
		_add_shop_item_btn(" Дробовик бо 25 тир — 450 смн", func(): if sm: sm.buy_gun_item(2))
		_add_shop_item_btn(" Бронежилети нав (100% Armor) — 200 смн", func(): if sm: sm.buy_gun_item(3))
		_add_shop_item_btn(" Снайпер GLB — 1800 смн", func(): if sm: sm.buy_gun_item(4))
		_add_shop_item_btn(" Энерго-дробовик GLB — 1400 смн", func(): if sm: sm.buy_gun_item(5))
		_add_shop_item_btn(" Яхкунанда GLB — 1200 смн", func(): if sm: sm.buy_gun_item(6))
		_add_shop_item_btn(" Рельсотрон GLB — 3000 смн", func(): if sm: sm.buy_gun_item(7))
		_add_shop_item_btn(" Ротари-пулемёт GLB — 2500 смн", func(): if sm: sm.buy_gun_item(8))
	elif active_shop_type == 1: # PAY_N_SPRAY
		_add_shop_item_btn(" Таъмир, рангкунӣ ва тоза кардани ситораҳо — 150 смн", func(): if sm: sm.buy_garage_service())
	elif active_shop_type == 2: # FOOD_CHAIKHANA
		_add_shop_item_btn(" Самбӯсаи варақӣ (+35 Ҷон) — 15 смн", func(): if sm: sm.buy_food_item(0))
		_add_shop_item_btn(" Оши палави Бохтар (100% Ҷон) — 45 смн", func(): if sm: sm.buy_food_item(1))
		_add_shop_item_btn(" Чойи кабуди ташнагишикан (+20 Броня) — 8 смн", func(): if sm: sm.buy_food_item(2))
	elif active_shop_type == 3: # CAR_DEALERSHIP
		for entry in ShopManager.VEHICLE_CATALOG:
			var vehicle_id: String = String(entry["id"])
			var owned: bool = sm != null and sm.player != null and sm.player.owned_vehicle_ids.has(vehicle_id)
			var item_text: String = " %s — %d смн" % [entry["name"], int(entry["price"])]
			if owned:
				item_text += " (ХАРИДАНШУДА)"
			_add_shop_item_btn(item_text, _purchase_vehicle.bind(vehicle_id), not owned)

	shop_modal.visible = true
	_update_mouse_mode()

func _purchase_vehicle(vehicle_id: String) -> void:
	var shop_manager: ShopManager = get_tree().get_first_node_in_group("shop_manager") as ShopManager
	if shop_manager != null and shop_manager.buy_vehicle(vehicle_id):
		show_radio_banner(" МОШИН ХАРИДА ШУД", "Мошини шумо дар паҳлӯятон пайдо шуд.")
	else:
		show_radio_banner("ХАРИД МУВАФФАҚ НАШУД", "Пули кофӣ надоред ё ин мошин аллакай аз они шумост.")
	open_shop()

func _add_shop_item_btn(text: String, callback: Callable, enabled: bool = true) -> void:
	var btn: Button = _make_button(text, Color(0.12, 0.28, 0.44), Vector2(450.0, 48.0))
	btn.disabled = not enabled
	btn.pressed.connect(callback)
	shop_items_container.add_child(btn)

func close_shop() -> void:
	if shop_modal != null:
		shop_modal.visible = false
	_update_mouse_mode()

func _on_weapon_cycle() -> void:
	if is_instance_valid(player):
		if player.current_vehicle != null:
			player.current_vehicle.cycle_radio()
		else:
			player.cycle_weapon()

func show_mission_banner(m_title: String, m_desc: String, color: Color = Color(1.0, 0.80, 0.20)) -> void:
	if notification_banner == null:
		return
	_set_banner_color(color)
	notification_title.text = m_title
	notification_desc.text = m_desc
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func update_mission_status(m_title: String, time_str: String, reward: int) -> void:
	if notification_banner == null:
		return
	notification_title.text = m_title
	notification_desc.text = "%s  ·  %d смн" % [time_str, reward]
	notification_banner.visible = true
	_position_banner()

func show_mission_completed(m_title: String, reward: int) -> void:
	if notification_banner == null:
		return
	notification_title.text = " ВАЗИФА БО МУВАФФАҚИЯТ ИҶРО ШУД!"
	notification_desc.text = "%s | Гирифта шуд: +%d смн" % [m_title, reward]
	notification_banner.visible = true
	banner_timer = 6.0
	_position_banner()

func show_mission_failed(reason: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = " ВАЗИФА НОКОМ ШУД"
	notification_desc.text = reason
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func show_radio_banner(station_name: String, message: String = "") -> void:
	if notification_banner == null:
		return
	notification_title.text = station_name if not message.is_empty() else " РАДИОИ МОШИН"
	notification_desc.text = message if not message.is_empty() else station_name
	notification_banner.visible = true
	banner_timer = 3.5
	_position_banner()

func show_weather_banner(msg: String) -> void:
	if notification_banner == null:
		return
	notification_title.text = " ОБУ ҲАВОИ БОХТАР"
	notification_desc.text = msg
	notification_banner.visible = true
	banner_timer = 3.0
	_position_banner()

func show_wasted_banner() -> void:
	if notification_banner == null:
		return
	notification_title.text = " WASTED / МУРДЕД"
	notification_desc.text = "Шуморо ба беморхона бурданд. Хароҷот: 100 смн"
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func show_interaction_hint(text: String) -> void:
	if notification_banner == null or (notification_banner.visible and banner_timer > 1.0):
		return
	notification_title.text = " МАСЛИҲАТ"
	notification_desc.text = text
	notification_banner.visible = true
	banner_timer = 2.0
	_position_banner()

# ---------- Менюи таваққуф (Pause) ----------
func toggle_pause() -> void:
	if pause_modal == null:
		_build_pause_modal()
	# Esc дар зерпанел (миссия/настройка) — аввал ба менюи таваққуф бармегардад
	if is_paused and pause_main_view != null and not pause_main_view.visible:
		_show_pause_view("main")
		return
	is_paused = not is_paused
	pause_modal.visible = is_paused
	get_tree().paused = is_paused
	if is_paused:
		_show_pause_view("main")
		_layout_pause()
	_update_mouse_mode()

func _pause_style(bg: Color, border: Color, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 3)
	return style

func _pause_button(text: String, color: Color, callback: Callable) -> Button:
	var btn: Button = _make_button(text, color, Vector2(0.0, 52.0), true, 17, 0.92)
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(callback)
	return btn

func _pause_title(text: String, size: int = 30) -> Label:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", size)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	return title

func _build_pause_modal() -> void:
	pause_modal = Panel.new()
	pause_modal.name = "PauseMenu"
	pause_modal.visible = false
	pause_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_modal.add_theme_stylebox_override("panel", _pause_style(Color(0.0, 0.02, 0.05, 0.78), Color.TRANSPARENT, 0))
	hud_root.add_child(pause_modal)

	pause_panel = Panel.new()
	pause_panel.name = "PausePanel"
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.add_theme_stylebox_override("panel", _pause_style(Color(0.04, 0.08, 0.14, 0.97), Color(0.96, 0.76, 0.22, 0.85)))
	pause_modal.add_child(pause_panel)

	# --- Намуди асосӣ ---
	pause_main_view = VBoxContainer.new()
	pause_main_view.name = "PauseMain"
	pause_main_view.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pause_main_view)
	pause_main_view.add_child(_pause_title(" ТАВАҚҚУФ"))
	pause_progress_label = Label.new()
	pause_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_progress_label.add_theme_font_size_override("font_size", 15)
	pause_progress_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	pause_main_view.add_child(pause_progress_label)
	pause_main_view.add_child(_pause_button("  ДАВОМ", Color(0.08, 0.45, 0.34), toggle_pause))
	pause_main_view.add_child(_pause_button("РӮЙХАТИ МИССИЯҲО", Color(0.10, 0.34, 0.58), func() -> void: _show_pause_view("missions")))
	pause_main_view.add_child(_pause_button("  НАСТРОЙКА", Color(0.22, 0.26, 0.42), func() -> void: _show_pause_view("settings")))
	pause_main_view.add_child(_pause_button("САБТ КАРДАН", Color(0.10, 0.36, 0.55), _on_save_pressed))
	pause_main_view.add_child(_pause_button("  МЕНЮИ АСОСӢ", Color(0.45, 0.30, 0.10), _on_pause_main_menu))
	pause_main_view.add_child(_pause_button("  БАРОМАДАН АЗ БОЗӢ", Color(0.55, 0.16, 0.14), _on_pause_quit))

	# --- Рӯйхати 100 миссия ---
	pause_missions_view = VBoxContainer.new()
	pause_missions_view.name = "PauseMissions"
	pause_missions_view.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pause_missions_view)
	pause_missions_view.add_child(_pause_title("МИССИЯҲО", 24))
	pause_mission_scroll = ScrollContainer.new()
	pause_mission_scroll.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_mission_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pause_mission_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pause_missions_view.add_child(pause_mission_scroll)
	pause_mission_list = VBoxContainer.new()
	pause_mission_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_mission_list.add_theme_constant_override("separation", 3)
	pause_mission_scroll.add_child(pause_mission_list)
	pause_missions_view.add_child(_pause_button("  БОЗГАШТ", Color(0.22, 0.26, 0.42), func() -> void: _show_pause_view("main")))

	# --- Настройка (ID ва OFFLINE/ONLINE танҳо ҳамин ҷо, дар кунҷ) ---
	pause_settings_view = VBoxContainer.new()
	pause_settings_view.name = "PauseSettings"
	pause_settings_view.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pause_settings_view)
	pause_settings_view.add_child(_pause_title(" НАСТРОЙКА", 24))
	pause_master_slider = _pause_slider(pause_settings_view, "Садои умумӣ:", 0.0, 1.0, float(MainMenu.get_setting("master_volume", 0.8)))
	pause_sfx_slider = _pause_slider(pause_settings_view, "Садои эффектҳо:", 0.0, 1.0, float(MainMenu.get_setting("sfx_volume", 0.9)))
	pause_sens_slider = _pause_slider(pause_settings_view, "Ҳассосияти камера:", 0.5, 2.5, float(MainMenu.get_setting("sensitivity", 1.0)))
	pause_shadows_check = CheckBox.new()
	pause_shadows_check.text = "Сояҳои воқеии 3D"
	pause_shadows_check.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_shadows_check.button_pressed = bool(MainMenu.get_setting("shadows", true))
	pause_shadows_check.add_theme_font_size_override("font_size", 16)
	pause_settings_view.add_child(pause_shadows_check)
	var quality_label := Label.new()
	quality_label.text = "Сифати графика:"
	quality_label.add_theme_font_size_override("font_size", 15)
	pause_settings_view.add_child(quality_label)
	pause_quality_option = OptionButton.new()
	pause_quality_option.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_quality_option.add_item("Low — телефони заиф", 0)
	pause_quality_option.add_item("Medium — пешфарз", 1)
	pause_quality_option.add_item("High — телефони қавӣ", 2)
	pause_settings_view.add_child(pause_quality_option)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pause_settings_view.add_child(spacer)
	pause_settings_view.add_child(_pause_button("САБТ ВА БОЗГАШТ", Color(0.08, 0.45, 0.34), _save_pause_settings))
	pause_mode_label = Label.new()
	pause_mode_label.add_theme_font_size_override("font_size", 13)
	pause_mode_label.add_theme_color_override("font_color", Color(0.65, 0.85, 0.65))
	pause_panel.add_child(pause_mode_label)
	pause_id_label = Label.new()
	pause_id_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pause_id_label.add_theme_font_size_override("font_size", 13)
	pause_id_label.add_theme_color_override("font_color", Color(0.65, 0.75, 0.88))
	pause_panel.add_child(pause_id_label)
	_layout_pause()

func _pause_slider(parent: VBoxContainer, text: String, min_v: float, max_v: float, value: float) -> HSlider:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	parent.add_child(label)
	var slider := HSlider.new()
	slider.process_mode = Node.PROCESS_MODE_ALWAYS
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(0.0, 30.0)
	parent.add_child(slider)
	return slider

func _show_pause_view(view: String) -> void:
	if pause_panel == null:
		return
	pause_main_view.visible = view == "main"
	pause_missions_view.visible = view == "missions"
	pause_settings_view.visible = view == "settings"
	pause_mode_label.visible = view == "settings"
	pause_id_label.visible = view == "settings"
	if view == "main":
		_refresh_pause_progress()
	elif view == "missions":
		_refresh_pause_missions()
	elif view == "settings":
		pause_master_slider.value = float(MainMenu.get_setting("master_volume", 0.8))
		pause_sfx_slider.value = float(MainMenu.get_setting("sfx_volume", 0.9))
		pause_sens_slider.value = float(MainMenu.get_setting("sensitivity", 1.0))
		pause_shadows_check.button_pressed = bool(MainMenu.get_setting("shadows", true))
		var saved_quality: String = String(MainMenu.get_setting("graphics_quality", "medium"))
		pause_quality_option.selected = ["low", "medium", "high"].find(saved_quality)
		if pause_quality_option.selected < 0:
			pause_quality_option.selected = 1
		pause_id_label.text = "ID: %s" % PauseOnline.ensure_id(SaveManager.current_account)
		pause_mode_label.text = "ONLINE" if PauseOnline.online_mode else "OFFLINE — танҳо"
	_layout_pause()

func _mission_progress() -> int:
	var mm: Node = get_tree().get_first_node_in_group("mission_manager")
	if mm == null:
		return 1
	return clampi(int(mm.get("next_mission")), 1, PauseCatalog.TOTAL + 1)

func _refresh_pause_progress() -> void:
	if pause_progress_label == null:
		return
	var next_mission: int = _mission_progress()
	if next_mission > PauseCatalog.TOTAL:
		pause_progress_label.text = " 100 миссия тамом — миссияҳои беохир"
	else:
		var data: Dictionary = PauseCatalog.get_mission(next_mission)
		pause_progress_label.text = "Миссияи №%d/100 — %s" % [next_mission, String(data.get("title", ""))]

func _refresh_pause_missions() -> void:
	if pause_mission_list == null:
		return
	for child in pause_mission_list.get_children():
		child.queue_free()
	var next_mission: int = _mission_progress()
	for data in PauseCatalog.all_missions():
		var number: int = int(data["number"])
		if (number - 1) % 10 == 0:
			var chapter := Label.new()
			chapter.text = "— %s —" % String(data["chapter_name"])
			chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chapter.add_theme_font_size_override("font_size", 14)
			chapter.add_theme_color_override("font_color", Color(0.45, 0.80, 1.0))
			pause_mission_list.add_child(chapter)
		var row := Label.new()
		row.custom_minimum_size = Vector2(0.0, 24.0)
		row.add_theme_font_size_override("font_size", 14)
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if number < next_mission:
			row.text = "✓  №%d — %s" % [number, String(data["title"])]
			row.add_theme_color_override("font_color", Color(0.45, 0.90, 0.50))
		elif number == next_mission:
			row.text = "  №%d — %s  (ҷӯра: %s)" % [number, String(data["title"]), String(data["giver"])]
			row.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
		else:
			row.text = "•  №%d — %s" % [number, String(data["title"])]
			row.add_theme_color_override("font_color", Color(0.55, 0.60, 0.68))
		pause_mission_list.add_child(row)
	# Ба миссияи ҳозира ғелон
	await get_tree().process_frame
	if pause_mission_scroll != null and is_instance_valid(pause_mission_scroll):
		pause_mission_scroll.scroll_vertical = maxi(0, (next_mission - 3) * 27)

func _save_pause_settings() -> void:
	var config := ConfigFile.new()
	config.load(MainMenu.SETTINGS_PATH)
	config.set_value("settings", "master_volume", pause_master_slider.value)
	config.set_value("settings", "sfx_volume", pause_sfx_slider.value)
	config.set_value("settings", "sensitivity", pause_sens_slider.value)
	config.set_value("settings", "shadows", pause_shadows_check.button_pressed)
	var quality: String = ["low", "medium", "high"][pause_quality_option.selected]
	config.set_value("settings", "graphics_quality", quality)
	config.set_value("settings", "graphics_ultra", quality != "low")
	config.save(MainMenu.SETTINGS_PATH)
	MainMenu.apply_audio_settings()
	if is_instance_valid(player):
		player.mouse_sensitivity = 0.0028 * pause_sens_slider.value
		player.touch_sensitivity = 0.0045 * pause_sens_slider.value
	for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = pause_shadows_check.button_pressed
	var graphics_quality: GDScript = load("res://City/GraphicsQuality.gd")
	if graphics_quality != null:
		graphics_quality.apply_live(get_tree())
	_show_pause_view("main")

func _layout_pause() -> void:
	if pause_panel == null or hud_root == null:
		return
	var available: Vector2 = hud_root.size
	if available.x < 10.0:
		available = get_viewport().get_visible_rect().size
	var w: float = minf(560.0, available.x - 24.0)
	var h: float = minf(620.0, available.y - 24.0)
	pause_panel.size = Vector2(w, h)
	pause_panel.position = Vector2((available.x - w) * 0.5, (available.y - h) * 0.5)
	for view in [pause_main_view, pause_missions_view, pause_settings_view]:
		if view != null:
			view.position = Vector2(22.0, 18.0)
			# Настройка: поён барои ID/OFFLINE дар кунҷ ҷой мемонад
			view.size = Vector2(w - 44.0, h - 72.0 if view == pause_settings_view else h - 36.0)
	if pause_mode_label != null:
		pause_mode_label.position = Vector2(22.0, h - 30.0)
		pause_mode_label.size = Vector2(w * 0.45, 20.0)
	if pause_id_label != null:
		pause_id_label.position = Vector2(w * 0.52, h - 30.0)
		pause_id_label.size = Vector2(w * 0.48 - 22.0, 20.0)

func _on_pause_main_menu() -> void:
	if is_instance_valid(player):
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		SaveManager.save_game(player, mm, false)
	is_paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://UI/MainMenu/MainMenu.tscn")
	queue_free()

func _on_pause_quit() -> void:
	if is_instance_valid(player):
		var mm: Node = get_tree().get_first_node_in_group("mission_manager")
		SaveManager.save_game(player, mm, false)
	get_tree().quit()

func show_busted_banner() -> void:
	if notification_banner == null:
		return
	notification_title.text = " ДАСТГИР ШУДЕД! (BUSTED) "
	notification_desc.text = "Шумо аз тарафи полис дастгир шудед! Ҷарима: 250 смн"
	notification_banner.visible = true
	banner_timer = 5.0
	_position_banner()

func _position_banner() -> void:
	if notification_banner == null or hud_root == null:
		return
	var w: float = minf(302.0, hud_root.size.x - 16.0)
	var h: float = 54.0
	notification_banner.size = Vector2(w, h)
	notification_banner.position = Vector2((hud_root.size.x - w) * 0.5, 10.0)
	if banner_accent != null:
		banner_accent.position = Vector2.ZERO
		banner_accent.size = Vector2(7.0, h)

func _layout_controls() -> void:
	if hud_root == null:
		return
	var available: Vector2 = hud_root.size
	var shortest_side: float = minf(available.x, available.y)
	var button_size: float = clampf(shortest_side * 0.105, 48.0, 70.0)
	var joystick_size: float = button_size * 1.55

	for key in controls:
		var control: Control = controls[key]
		var base_size: Vector2 = Vector2(button_size, button_size)
		if key == "joystick":
			base_size = Vector2(joystick_size, joystick_size)
		elif key in ["steer_left", "steer_right"]:
			base_size = Vector2(button_size * 1.45, button_size * 1.45)
		elif key in ["gas", "pedal_brake"]:
			base_size = Vector2(button_size * 2.3, button_size * 1.15)
		elif key in ["map", "save"]:
			base_size = Vector2(button_size * 0.78, button_size * 0.78)
		var scale_value: float = scales.get(key, 1.0)
		control.size = base_size * scale_value
		var ratio: Vector2 = positions.get(key, DEFAULT_POSITIONS.get(key, Vector2(0.5, 0.5)))
		var margin: float = 10.0
		var max_position: Vector2 = (available - control.size - Vector2(margin, margin) * 2.0).max(Vector2.ZERO)
		control.position = Vector2(margin + max_position.x * ratio.x, margin + max_position.y * ratio.y)
		# Радиуси кунҷ = нисфи андоза, вагарна дар мобайни кнопка хати безеб мебарояд
		if control is Button and key not in ["gas", "pedal_brake"]:
			var corner: int = int(minf(control.size.x, control.size.y) * 0.5)
			for style_name in ["normal", "pressed", "hover"]:
				var style := (control as Button).get_theme_stylebox(style_name) as StyleBoxFlat
				if style != null:
					style.corner_radius_top_left = corner
					style.corner_radius_top_right = corner
					style.corner_radius_bottom_left = corner
					style.corner_radius_bottom_right = corner

	var stats_box: Control = hud_root.get_node_or_null("StatsBox") as Control
	var speed_size: float = clampf(shortest_side * 0.23, 104.0, 164.0)
	if speedometer != null:
		speedometer.size = Vector2(speed_size, speed_size)
		speedometer.position = Vector2(maxf(available.x - speed_size - 12.0, 10.0), 12.0)
	if stats_box != null:
		var stats_w: float = clampf(available.x * 0.20, 150.0, 220.0)
		stats_box.size = Vector2(stats_w, 130.0)
		stats_box.position = Vector2(maxf(available.x - speed_size - stats_w - 28.0, 10.0), 12.0)
	if radar != null:
		var radar_size: float = clampf(shortest_side * 0.19, 82.0, 130.0)
		radar.size = Vector2(radar_size, radar_size)
		radar.position = Vector2(14.0, 14.0)
	var pause_btn: Control = hud_root.get_node_or_null("PauseButton") as Control
	if pause_btn != null:
		pause_btn.size = Vector2(46.0, 42.0)
		pause_btn.position = Vector2(14.0 + clampf(shortest_side * 0.19, 82.0, 130.0) + 10.0, 14.0)

	_layout_pause()
	var setup_y: float = clampf(available.y * 0.12, 75.0, 110.0)
	var setup_x: float = 160.0
	if edit_button != null:
		edit_button.position = Vector2(setup_x, setup_y)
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
	button.custom_minimum_size = Vector2.ZERO
	button.name = key.capitalize() + "Button"
	button.button_down.connect(pressed)
	if released.is_valid():
		button.button_up.connect(released)
	# Ангушти дуюм/сеюм: Button танҳо ангушти аввалро (ҳамчун муш) мефаҳмад,
	# барои ҳамин дар вақти истифодаи джойстик FIRE/RUN кор намекард
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.index != 0:
			if event.pressed:
				pressed.call()
			elif released.is_valid():
				released.call()
	)
	_add_game_control(key, button)

func _add_drive_button(key: String, text: String, rectangular: bool, pressed: Callable, released: Callable) -> void:
	var button: Button = _make_button(text, Color(1.0, 1.0, 1.0), BUTTON_SIZE, rectangular, 18 if key == "lights" else (44 if not rectangular else 26), 0.08)
	button.custom_minimum_size = Vector2.ZERO
	button.name = key.capitalize() + "Button"
	button.visible = false
	button.button_down.connect(pressed)
	button.button_up.connect(released)
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.index != 0:
			if event.pressed:
				pressed.call()
			else:
				released.call()
	)
	_add_game_control(key, button)

func _apply_drive_input() -> void:
	if not is_instance_valid(player):
		return
	var x: float = (1.0 if steer_right_held else 0.0) - (1.0 if steer_left_held else 0.0)
	var y: float = (1.0 if pedal_brake_held else 0.0) - (1.0 if gas_held else 0.0)
	player.set_mobile_move_input(Vector2(x, y))

func _make_button(text: String, color: Color, button_size: Vector2, rectangular: bool = false, font_size: int = 12, bg_alpha: float = 0.30) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	# Услуби GTA mobile: доираи шаффоф, канори сафеди борик
	normal.bg_color = Color(color.r, color.g, color.b, bg_alpha)
	var corner: int = 18 if rectangular else 999
	normal.corner_radius_top_left = corner
	normal.corner_radius_top_right = corner
	normal.corner_radius_bottom_left = corner
	normal.corner_radius_bottom_right = corner
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(1.0, 1.0, 1.0, 0.55)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	normal.shadow_size = 3
	button.add_theme_stylebox_override("normal", normal)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(color.r, color.g, color.b, minf(bg_alpha + 0.25, 0.85))
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", pressed)
	return button

func _find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as PlayerController

func _on_move_input(val: Vector2) -> void:
	if is_instance_valid(player) and player.current_vehicle == null:
		player.set_mobile_move_input(val)

func _on_run_down() -> void:
	if is_instance_valid(player):
		player.set_mobile_run_pressed(true)

func _on_run_up() -> void:
	if is_instance_valid(player):
		player.set_mobile_run_pressed(false)

func _on_cam_pressed() -> void:
	if is_instance_valid(player) and is_instance_valid(player.current_vehicle):
		player.current_vehicle.toggle_interior_cam()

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
