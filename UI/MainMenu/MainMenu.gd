extends Control
class_name MainMenu

const OnlineManagerScript: GDScript = preload("res://Gameplay/Online/OnlineManager.gd")
const GlassThemeScript: GDScript = preload("res://UI/GlassTheme.gd")

# GTA-BOKHTAR
# UI/MainMenu/MainMenu.gd
# Менюи асосӣ ва танзимот бо сабки GTA San Andreas (Шаҳри Бохтар)

@onready var main_buttons_container: VBoxContainer
@onready var settings_panel: Panel
@onready var controls_panel: Panel
@onready var about_panel: Panel
@onready var click_audio: AudioStreamPlayer

var master_slider: HSlider
var sfx_slider: HSlider
var sens_slider: HSlider
var shadows_check: CheckBox
var quality_option: OptionButton
var cam_dist_slider: HSlider
var cam_fov_slider: HSlider
var fps_check: CheckBox
var fog_check: CheckBox
var plate_edit: LineEdit
var plate_preview: Label
var offline_btn: Button
var online_btn: Button
var login_panel: Panel
var lobby_panel: Panel
var lobby_id_label: Label
var lobby_status: Label
var join_edit: LineEdit
var server_edit: LineEdit
var settings_id_label: Label
var settings_mode_label: Label
var mode_online: bool = false
var menu_column: VBoxContainer

const SETTINGS_PATH: String = "user://settings.cfg"

static func get_setting(key: String, default_value: Variant) -> Variant:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_value
	return config.get_value("settings", key, default_value)

static func apply_audio_settings() -> void:
	var master: float = float(get_setting("master_volume", 0.8))
	var sfx: float = float(get_setting("sfx_volume", 0.9))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master * sfx, 0.0001)))

func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("settings", "master_volume", master_slider.value)
	config.set_value("settings", "sfx_volume", sfx_slider.value)
	config.set_value("settings", "sensitivity", sens_slider.value)
	config.set_value("settings", "shadows", shadows_check.button_pressed)
	var quality: String = ["low", "medium", "high"][quality_option.selected]
	config.set_value("settings", "graphics_quality", quality)
	config.set_value("settings", "graphics_ultra", quality != "low")
	config.set_value("settings", "camera_distance", cam_dist_slider.value)
	config.set_value("settings", "camera_fov", cam_fov_slider.value)
	config.set_value("settings", "show_fps", fps_check.button_pressed)
	config.set_value("settings", "plate", WorldUtil.format_tajik_plate(plate_edit.text))
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Танзимот сабт нашуд: %s" % error_string(error))
	apply_audio_settings()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	apply_audio_settings()
	_setup_audio()
	_build_ui()
	get_viewport().size_changed.connect(_apply_responsive)
	_apply_responsive.call_deferred()
	GlassThemeScript.apply.call_deferred(self)
	add_child(preload("res://UI/PromoGate.gd").new())
	_check_pwa_update()

func _setup_audio() -> void:
	click_audio = AudioStreamPlayer.new()
	click_audio.name = "ClickAudio"
	if ResourceLoader.exists("res://Audio/UI/click.wav"):
		click_audio.stream = load("res://Audio/UI/click.wav")
	click_audio.volume_db = -2.0
	add_child(click_audio)

func _play_click() -> void:
	if click_audio != null:
		click_audio.play()

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Заминаи сиёҳтоби GTA бо винетка
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.07, 0.11, 0.96)
	add_child(bg)

	# Ҳама чиз дар мобайни экран, калон (фармони Geniye 2026-12-31)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	menu_column = column
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)

	# Сарлавҳаи боҳашамати GTA: BOKHTAR
	var title: Label = Label.new()
	title.text = "GTA: BOKHTAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22)) # Ранги тиллоии GTA
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	column.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "ШАҲРИ БОХТАР — SAN ANDREAS EDITION"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 23)
	subtitle.add_theme_color_override("font_color", Color(0.38, 0.74, 0.96))
	subtitle.add_theme_constant_override("shadow_offset_x", 2)
	subtitle.add_theme_constant_override("shadow_offset_y", 2)
	column.add_child(subtitle)

	# Интихоби Offline / Online
	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 16)
	column.add_child(mode_row)
	offline_btn = _make_mode_button("OFFLINE", true)
	offline_btn.pressed.connect(_on_offline_pressed)
	mode_row.add_child(offline_btn)
	online_btn = _make_mode_button("ONLINE", false)
	online_btn.pressed.connect(_on_online_pressed)
	mode_row.add_child(online_btn)

	# Менюи тугмаҳои асосӣ
	main_buttons_container = VBoxContainer.new()
	main_buttons_container.add_theme_constant_override("separation", 12)
	column.add_child(main_buttons_container)

	_add_menu_button("  ОҒОЗИ БОЗӢ (START GAME)", _on_start_pressed)

	_add_menu_button("  ТАНЗИМОТ (SETTINGS)", _on_settings_pressed)
	_add_menu_button("  ИДОРАКУНӢ (CONTROLS)", _on_controls_pressed)
	_add_menu_button("  ДАР БОРАИ БОЗӢ (ABOUT)", _on_about_pressed)
	_add_menu_button("  БАРОМАД (EXIT)", _on_exit_pressed)

	_build_settings_panel()
	_build_controls_panel()
	_build_about_panel()
	_build_login_panel()
	_build_lobby_panel()

# Экранҳои хурд/танг (телефон): меню ва панелҳо худкор хурд мешаванд,
# то берун набароянд; дар экрани калон ҳамон андозаи калон мемонад.
func _apply_responsive() -> void:
	var view: Vector2 = get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var s: float = clampf(minf(view.x / 740.0, view.y / 720.0), 0.4, 1.0)
	if menu_column != null and menu_column.size.x > 0.0:
		menu_column.pivot_offset = menu_column.size * 0.5
		menu_column.scale = Vector2(s, s)
	for panel in [login_panel, lobby_panel, settings_panel, controls_panel, about_panel]:
		if panel != null:
			panel.pivot_offset = panel.size * 0.5
			panel.scale = Vector2(s, s)

func _make_mode_button(text: String, selected: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(272.0, 64.0)
	btn.add_theme_font_size_override("font_size", 27)
	btn.focus_mode = Control.FOCUS_NONE
	_style_mode_button(btn, selected)
	btn.pressed.connect(_play_click)
	return btn

func _style_mode_button(btn: Button, selected: bool) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.30, 0.22, 0.05, 0.95) if selected else Color(0.08, 0.14, 0.22, 0.75)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.96, 0.76, 0.22) if selected else Color(0.38, 0.74, 0.96, 0.5)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if selected else Color(0.92, 0.95, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.35))

func _center_panel(panel: Panel, w: float, h: float) -> void:
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -w * 0.5
	panel.offset_top = -h * 0.5
	panel.offset_right = w * 0.5
	panel.offset_bottom = h * 0.5

# Вуруд баъди START GAME (фармони Geniye 2026-12-31): аввал бозӣ карданро
# пахш кун, баъд «бо яктоаш бидаро ва бозӣ кун». Дар менюи асосӣ аккаунт нест.
func _build_login_panel() -> void:
	login_panel = Panel.new()
	_center_panel(login_panel, 640.0, 600.0)
	login_panel.visible = false
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.16, 1.0)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.96, 0.76, 0.22, 0.6)
	login_panel.add_theme_stylebox_override("panel", style)
	add_child(login_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.position = Vector2(40.0, 28.0)
	vbox.size = Vector2(560.0, 544.0)
	vbox.add_theme_constant_override("separation", 12)
	login_panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Бо яктоаш бидаро ва бозӣ кун"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	vbox.add_child(title)

	for account_id in ["guest", "google", "facebook", "vk", "twitter"]:
		var label: String = String(SaveManager.ACCOUNTS[account_id])
		if account_id == "guest":
			label += " — ҳеҷ чиз сохранит намешавад"
		elif FileAccess.file_exists("user://gta_bokhtar_save_%s.json" % account_id):
			label += " — идома, чизҳоят ҳастанд"
		else:
			label += " — чизҳоят сохранит мешаванд"
		var btn: Button = Button.new()
		btn.text = label
		btn.custom_minimum_size = Vector2(560.0, 62.0)
		btn.add_theme_font_size_override("font_size", 24)
		btn.focus_mode = Control.FOCUS_NONE
		_style_mode_button(btn, account_id == "guest")
		btn.pressed.connect(_on_login_chosen.bind(account_id))
		btn.pressed.connect(_play_click)
		vbox.add_child(btn)

	var cloud_note: Label = Label.new()
	cloud_note.text = "Ҳоло сохранит дар телефон аст; дар худи аккаунт баъд, бо калид ва сервер"
	cloud_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cloud_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cloud_note.add_theme_font_size_override("font_size", 16)
	cloud_note.add_theme_color_override("font_color", Color(0.55, 0.65, 0.78))
	vbox.add_child(cloud_note)

	var btn_back: Button = Button.new()
	btn_back.text = "  БОЗГАШТ"
	btn_back.custom_minimum_size = Vector2(560.0, 56.0)
	btn_back.add_theme_font_size_override("font_size", 23)
	btn_back.focus_mode = Control.FOCUS_NONE
	_style_mode_button(btn_back, false)
	btn_back.pressed.connect(func():
		_play_click()
		login_panel.visible = false
	)
	vbox.add_child(btn_back)

func _on_login_chosen(account_id: String) -> void:
	SaveManager.set_account(account_id)
	OnlineManagerScript.ensure_id(account_id)
	login_panel.visible = false
	if mode_online:
		_show_lobby()
	else:
		OnlineManagerScript.set_offline(self)
		get_tree().change_scene_to_file("res://City/Main.tscn")

# Лоббии ONLINE: ID-и ман, HOST, JOIN бо ID/IP-и дӯст (дар мобайн, калон)
func _build_lobby_panel() -> void:
	lobby_panel = Panel.new()
	_center_panel(lobby_panel, 700.0, 690.0)
	lobby_panel.visible = false
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.16, 1.0)
	for c in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		style.set("corner_radius_" + c, 16)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.96, 0.76, 0.22, 0.6)
	lobby_panel.add_theme_stylebox_override("panel", style)
	add_child(lobby_panel)
	var vbox := VBoxContainer.new()
	vbox.position = Vector2(40.0, 18.0)
	vbox.size = Vector2(620.0, 654.0)
	vbox.add_theme_constant_override("separation", 9)
	lobby_panel.add_child(vbox)
	var title := Label.new()
	title.text = "ONLINE — дар як шаҳри Бохтар бо ҳам"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	vbox.add_child(title)
	lobby_id_label = Label.new()
	lobby_id_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_id_label.add_theme_font_size_override("font_size", 30)
	lobby_id_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	vbox.add_child(lobby_id_label)
	server_edit = LineEdit.new()
	server_edit.placeholder_text = "Сервер: адресро навис (IP-и хостинг)"
	server_edit.custom_minimum_size = Vector2(620.0, 54.0)
	server_edit.add_theme_font_size_override("font_size", 22)
	server_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(server_edit)
	var server_btn := Button.new()
	server_btn.text = "Ба сервер даро — ҳуҷраи ман (ID)"
	server_btn.custom_minimum_size = Vector2(620.0, 58.0)
	server_btn.add_theme_font_size_override("font_size", 24)
	server_btn.focus_mode = Control.FOCUS_NONE
	_style_mode_button(server_btn, true)
	server_btn.pressed.connect(_on_server_pressed)
	server_btn.pressed.connect(_play_click)
	vbox.add_child(server_btn)
	var host_btn := Button.new()
	host_btn.text = "Соҳиб шаҳр шав (HOST, ҳамон Wi-Fi)"
	host_btn.custom_minimum_size = Vector2(620.0, 58.0)
	host_btn.add_theme_font_size_override("font_size", 24)
	host_btn.focus_mode = Control.FOCUS_NONE
	_style_mode_button(host_btn, true)
	host_btn.pressed.connect(_on_host_pressed)
	host_btn.pressed.connect(_play_click)
	vbox.add_child(host_btn)
	join_edit = LineEdit.new()
	join_edit.placeholder_text = "ID-и дӯстро навис (ё IP-и ӯ дар ҳамон Wi-Fi)"
	join_edit.custom_minimum_size = Vector2(620.0, 54.0)
	join_edit.add_theme_font_size_override("font_size", 22)
	join_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(join_edit)
	var join_btn := Button.new()
	join_btn.text = "Ҳамроҳ шав (JOIN)"
	join_btn.custom_minimum_size = Vector2(620.0, 58.0)
	join_btn.add_theme_font_size_override("font_size", 24)
	join_btn.focus_mode = Control.FOCUS_NONE
	_style_mode_button(join_btn, false)
	join_btn.pressed.connect(_on_join_pressed)
	join_btn.pressed.connect(_play_click)
	vbox.add_child(join_btn)
	lobby_status = Label.new()
	lobby_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_status.add_theme_font_size_override("font_size", 17)
	lobby_status.add_theme_color_override("font_color", Color(0.65, 0.75, 0.88))
	lobby_status.text = "Сервер: адресро навис, хостинг шавад кор мекунад. Дӯст ID-и туро нависад, дар як шаҳр мешавед. Бе сервер: HOST/JOIN дар ҳамон Wi-Fi."
	vbox.add_child(lobby_status)
	var back_btn := Button.new()
	back_btn.text = "  БОЗГАШТ"
	back_btn.custom_minimum_size = Vector2(620.0, 52.0)
	back_btn.add_theme_font_size_override("font_size", 23)
	back_btn.focus_mode = Control.FOCUS_NONE
	_style_mode_button(back_btn, false)
	back_btn.pressed.connect(func() -> void:
		_play_click()
		lobby_panel.visible = false
	)
	vbox.add_child(back_btn)

func _show_lobby() -> void:
	lobby_id_label.text = "IP-и ман (Wi-Fi): %s" % OnlineManagerScript.local_ip() # ID-и ман танҳо дар настройка
	server_edit.text = OnlineManagerScript.load_server_address()
	lobby_panel.visible = true

# Ба сервери алоҳида: ҳуҷра = ID-и ман, дӯст бо ҳамон ID меёбад
func _on_server_pressed() -> void:
	var address: String = server_edit.text.strip_edges()
	if address.is_empty():
		lobby_status.text = "Сервер: адресро навис, хостинг шавад кор мекунад. Ҳоло хостинг нест — HOST/JOIN дар ҳамон Wi-Fi."
		return
	OnlineManagerScript.save_server_address(address)
	lobby_status.text = "Ба сервер пайваст шуда истодааст: %s ..." % address
	var err: Error = OnlineManagerScript.join_server(self, address, OnlineManagerScript.my_id)
	if err != OK:
		lobby_status.text = "Пайваст нашуд (хато %d) — адреси серверро санҷ" % err
		return
	var ok: bool = await _wait_connected(5.0)
	if ok:
		get_tree().change_scene_to_file("res://City/Main.tscn")
	else:
		OnlineManagerScript.set_offline(self)
		lobby_status.text = "Сервер ҷавоб надод — хостинг кор мекунад? Адресро санҷ"

func _on_host_pressed() -> void:
	var err: Error = OnlineManagerScript.host_game(self)
	if err != OK:
		lobby_status.text = "HOST нашуд (хато %d) — боз кӯшиш кун" % err
		return
	get_tree().change_scene_to_file("res://City/Main.tscn")

func _on_join_pressed() -> void:
	var code: String = join_edit.text.strip_edges()
	if code.is_empty():
		lobby_status.text = "Аввал ID ё IP-и дӯстро навис"
		return
	if code.begins_with("BX-") or code.begins_with("bx-"):
		var address: String = server_edit.text.strip_edges()
		if address.is_empty():
			lobby_status.text = "Сервер: адресро навис, хостинг шавад кор мекунад. Бе сервер IP-и соҳибро (ҳамон Wi-Fi) навис."
			return
		OnlineManagerScript.save_server_address(address)
		lobby_status.text = "Ба сервер пайваст шуда истодааст ..."
		var serr: Error = OnlineManagerScript.join_server(self, address, code)
		if serr != OK:
			lobby_status.text = "Пайваст нашуд (хато %d) — адреси серверро санҷ" % serr
			return
		var sok: bool = await _wait_connected(5.0)
		if sok:
			get_tree().change_scene_to_file("res://City/Main.tscn")
		else:
			OnlineManagerScript.set_offline(self)
			lobby_status.text = "Сервер ҷавоб надод — хостинг кор мекунад? Адресро санҷ"
		return
	lobby_status.text = "Пайваст шуда истодааст ба %s ..." % code
	var err: Error = OnlineManagerScript.join_game(self, code)
	if err != OK:
		lobby_status.text = "Пайваст нашуд (хато %d) — IP-ро санҷ" % err
		return
	var ok: bool = await _wait_connected(5.0)
	if ok:
		get_tree().change_scene_to_file("res://City/Main.tscn")
	else:
		OnlineManagerScript.set_offline(self)
		lobby_status.text = "Пайваст нашуд — соҳиб HOST карда бошад ва ҳамон Wi-Fi бошед"

func _wait_connected(seconds: float) -> bool:
	var waited: float = 0.0
	while waited < seconds:
		if multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			return true
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	return false

func _on_offline_pressed() -> void:
	mode_online = false
	_style_mode_button(offline_btn, true)
	_style_mode_button(online_btn, false)

func _on_online_pressed() -> void:
	# ONLINE: баъди START GAME ва вуруд — лобби бо ID (HOST/JOIN)
	mode_online = true
	_style_mode_button(offline_btn, false)
	_style_mode_button(online_btn, true)

func _add_menu_button(text: String, callback: Callable, parent: Container = null) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(560.0, 58.0)
	btn.add_theme_font_size_override("font_size", 25)
	btn.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.24)) # Зард ҳангоми нишон додан
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.focus_mode = Control.FOCUS_NONE

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.14, 0.22, 0.75)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.border_width_left = 4
	normal.border_color = Color(0.38, 0.74, 0.96, 0.5)
	normal.content_margin_left = 18
	btn.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.14, 0.26, 0.40, 0.95)
	hover.border_color = Color(0.96, 0.76, 0.22)
	hover.border_width_left = 8
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)

	btn.pressed.connect(func():
		_play_click()
		callback.call()
	)
	btn.mouse_entered.connect(_play_click)
	(parent if parent != null else main_buttons_container).add_child(btn)
	return btn

func _build_settings_panel() -> void:
	settings_panel = Panel.new()
	_center_panel(settings_panel, 540.0, 560.0)
	settings_panel.visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.16, 1.0) # шаффоф не
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.96, 0.76, 0.22, 0.6)
	settings_panel.add_theme_stylebox_override("panel", style)
	add_child(settings_panel)

	var title: Label = Label.new()
	title.text = "ТАНЗИМОТИ БОЗӢ (SETTINGS)"
	title.position = Vector2(24.0, 20.0)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	settings_panel.add_child(title)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.position = Vector2(24.0, 70.0)
	vbox.size = Vector2(492.0, 390.0)
	vbox.add_theme_constant_override("separation", 16)
	settings_panel.add_child(vbox)

	# Master Volume
	var lbl_vol: Label = Label.new()
	lbl_vol.text = "Садои умумӣ (Master Volume):"
	vbox.add_child(lbl_vol)
	master_slider = HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 1.0
	master_slider.step = 0.05
	master_slider.value = float(get_setting("master_volume", 0.8))
	vbox.add_child(master_slider)

	# SFX Volume
	var lbl_sfx: Label = Label.new()
	lbl_sfx.text = "Эффектҳои тиру муҳаррик (SFX Volume):"
	vbox.add_child(lbl_sfx)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.value = float(get_setting("sfx_volume", 0.9))
	vbox.add_child(sfx_slider)

	# Camera Sensitivity
	var lbl_sens: Label = Label.new()
	lbl_sens.text = "Ҳассосияти муш ва сенсор (Sensitivity):"
	vbox.add_child(lbl_sens)
	sens_slider = HSlider.new()
	sens_slider.min_value = 0.5
	sens_slider.max_value = 2.5
	sens_slider.step = 0.05
	sens_slider.value = float(get_setting("sensitivity", 1.0))
	vbox.add_child(sens_slider)

	# Shadows Checkbox
	shadows_check = CheckBox.new()
	shadows_check.text = "Сояҳои воқеии 3D (Shadows On/Off)"
	shadows_check.button_pressed = bool(get_setting("shadows", true))
	vbox.add_child(shadows_check)
	var lbl_quality: Label = Label.new()
	lbl_quality.text = "Сифати графика (Graphics Quality):"
	vbox.add_child(lbl_quality)
	quality_option = OptionButton.new()
	quality_option.add_item("Low — телефони заиф (соя 1024, бе bloom)", 0)
	quality_option.add_item("Medium — пешфарз (соя 2048, инъикос)", 1)
	quality_option.add_item("High — телефони қавӣ (соя 4096, bloom)", 2)
	var saved_quality: String = String(get_setting("graphics_quality", "medium"))
	quality_option.selected = maxi(["low", "medium", "high"].find(saved_quality), 0)
	if saved_quality not in ["low", "medium", "high"]:
		quality_option.selected = 1
	vbox.add_child(quality_option)

	# Камера (Gameplay/Camera/CameraRig.gd)
	var lbl_cd: Label = Label.new()
	lbl_cd.text = "Дурии камера (Camera Distance):"
	vbox.add_child(lbl_cd)
	cam_dist_slider = HSlider.new()
	cam_dist_slider.min_value = 0.7
	cam_dist_slider.max_value = 1.5
	cam_dist_slider.step = 0.05
	cam_dist_slider.value = float(get_setting("camera_distance", 1.0))
	vbox.add_child(cam_dist_slider)
	var lbl_fov: Label = Label.new()
	lbl_fov.text = "Майдони дид (FOV 60–90):"
	vbox.add_child(lbl_fov)
	cam_fov_slider = HSlider.new()
	cam_fov_slider.min_value = 60.0
	cam_fov_slider.max_value = 90.0
	cam_fov_slider.step = 1.0
	cam_fov_slider.value = float(get_setting("camera_fov", 72.0))
	vbox.add_child(cam_fov_slider)
	fps_check = CheckBox.new()
	fps_check.text = "Нишон додани FPS дар бозӣ"
	fps_check.button_pressed = bool(get_setting("show_fps", false))
	vbox.add_child(fps_check)

	# Рақами мошини шахсӣ (Тоҷикистон: 1234 AB 03)
	var lbl_plate: Label = Label.new()
	lbl_plate.text = "Рақами мошини шумо (масалан 0777 BX 03):"
	vbox.add_child(lbl_plate)
	var plate_row: HBoxContainer = HBoxContainer.new()
	plate_row.add_theme_constant_override("separation", 12)
	vbox.add_child(plate_row)
	plate_edit = LineEdit.new()
	plate_edit.custom_minimum_size = Vector2(180.0, 36.0)
	plate_edit.max_length = 14
	plate_edit.placeholder_text = WorldUtil.DEFAULT_PLATE
	plate_edit.text = String(get_setting("plate", WorldUtil.DEFAULT_PLATE))
	plate_row.add_child(plate_edit)
	plate_preview = Label.new()
	plate_preview.add_theme_font_size_override("font_size", 20)
	plate_preview.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
	var plate_style: StyleBoxFlat = StyleBoxFlat.new()
	plate_style.bg_color = Color(0.97, 0.97, 0.97)
	plate_style.border_width_left = 2
	plate_style.border_width_top = 2
	plate_style.border_width_right = 2
	plate_style.border_width_bottom = 2
	plate_style.border_color = Color(0.1, 0.1, 0.1)
	plate_style.corner_radius_top_left = 4
	plate_style.corner_radius_top_right = 4
	plate_style.corner_radius_bottom_left = 4
	plate_style.corner_radius_bottom_right = 4
	plate_style.content_margin_left = 8
	plate_style.content_margin_right = 8
	plate_preview.add_theme_stylebox_override("normal", plate_style)
	plate_preview.text = " " + WorldUtil.format_tajik_plate(plate_edit.text)
	plate_row.add_child(plate_preview)
	# Ҳангоми навиштан худкор ба формати дуруст мегардад
	plate_edit.text_changed.connect(func(new_text: String) -> void:
		plate_preview.text = " " + WorldUtil.format_tajik_plate(new_text)
	)
	plate_edit.text_submitted.connect(func(new_text: String) -> void:
		plate_edit.text = WorldUtil.format_tajik_plate(new_text)
	)

	# Close button
	var btn_back: Button = Button.new()
	btn_back.text = "САБТ КАРДАН ВА БОЗГАШТ"
	btn_back.position = Vector2(24.0, 490.0)
	btn_back.size = Vector2(492.0, 50.0)
	btn_back.pressed.connect(func():
		_play_click()
		_save_settings()
		settings_panel.visible = false
	)
	settings_panel.add_child(btn_back)

	# ID танҳо дар настройка, дар кунҷ (мисли SFC 2) — фармони Geniye
	settings_id_label = Label.new()
	settings_id_label.position = Vector2(284.0, 536.0)
	settings_id_label.size = Vector2(232.0, 20.0)
	settings_id_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_id_label.add_theme_font_size_override("font_size", 14)
	settings_id_label.add_theme_color_override("font_color", Color(0.65, 0.75, 0.88))
	settings_panel.add_child(settings_id_label)
	# OFFLINE/ONLINE танҳо дар настройка, дар кунҷ (фармони Geniye)
	settings_mode_label = Label.new()
	settings_mode_label.position = Vector2(24.0, 536.0)
	settings_mode_label.size = Vector2(240.0, 20.0)
	settings_mode_label.add_theme_font_size_override("font_size", 14)
	settings_mode_label.add_theme_color_override("font_color", Color(0.65, 0.85, 0.65))
	settings_panel.add_child(settings_mode_label)
	_refresh_settings_id()

func _refresh_settings_id() -> void:
	if settings_id_label != null:
		settings_id_label.text = "ID: %s" % OnlineManagerScript.ensure_id(SaveManager.current_account)
	if settings_mode_label != null:
		settings_mode_label.text = "ONLINE" if mode_online else "OFFLINE — танҳо"

func _build_controls_panel() -> void:
	controls_panel = Panel.new()
	_center_panel(controls_panel, 540.0, 460.0)
	controls_panel.visible = false
	controls_panel.add_theme_stylebox_override("panel", settings_panel.get_theme_stylebox("panel"))
	add_child(controls_panel)

	var title: Label = Label.new()
	title.text = "ИДОРАКУНИИ GTA: BOKHTAR"
	title.position = Vector2(24.0, 20.0)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	controls_panel.add_child(title)

	var info: Label = Label.new()
	info.position = Vector2(24.0, 65.0)
	info.size = Vector2(492.0, 300.0)
	info.text = "• W / A / S / D — Ҳаракат / Ронандагӣ\n• Shift — Давидан / Суръати бештар (Nitro)\n• Space — Ҷаҳиш / Тормози дастӣ (Handbrake)\n• E ё тугмаи USE — Савор шудан ба ҳамаи мошинҳо\n• Муш (Left Click) ё FIRE — Тирпарронӣ бо пистолет\n• Ctrl ё CROUCH — Нишастан\n• Муш ё кашидани экран — Гардиши камера\n• Ҳамаи мошинҳо дар кӯчаҳо худкор ҳаракат мекунанд!"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_panel.add_child(info)

	var btn_back: Button = Button.new()
	btn_back.text = "ФАҲМИДАМ (БОЗГАШТ)"
	btn_back.position = Vector2(24.0, 388.0)
	btn_back.size = Vector2(492.0, 50.0)
	btn_back.pressed.connect(func():
		_play_click()
		controls_panel.visible = false
	)
	controls_panel.add_child(btn_back)

func _build_about_panel() -> void:
	about_panel = Panel.new()
	_center_panel(about_panel, 540.0, 460.0)
	about_panel.visible = false
	about_panel.add_theme_stylebox_override("panel", settings_panel.get_theme_stylebox("panel"))
	add_child(about_panel)

	var title: Label = Label.new()
	title.text = "ДАР БОРАИ БОЗӢ (ABOUT)"
	title.position = Vector2(24.0, 20.0)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.96, 0.76, 0.22))
	about_panel.add_child(title)

	var info: Label = Label.new()
	info.position = Vector2(24.0, 65.0)
	info.size = Vector2(492.0, 300.0)
	info.text = "Бозии 'GTA: BOKHTAR' дар асоси харитаи воқеии 3D-и шаҳри Бохтар (масоҳати 20.6 км x 20.2 км) аз OpenStreetMap сохта шудааст.\n\nХусусиятҳо:\n• 7 модели мошинҳои пешрафтаи варзишӣ\n• Трафики худкори мошинҳо ва пиёдагардони шаҳр\n• Душманони мусаллаҳи шаҳрӣ ва мукофоти пулӣ\n• Физикаи воқеии овезаҳо ва ронандагӣ"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_panel.add_child(info)

	var btn_back: Button = Button.new()
	btn_back.text = "БОЗГАШТ"
	btn_back.position = Vector2(24.0, 388.0)
	btn_back.size = Vector2(492.0, 50.0)
	btn_back.pressed.connect(func():
		_play_click()
		about_panel.visible = false
	)
	about_panel.add_child(btn_back)

func _on_start_pressed() -> void:
	# Аввал START GAME, баъд вуруд бо як аккаунт
	settings_panel.visible = false
	controls_panel.visible = false
	about_panel.visible = false
	login_panel.visible = true

func _on_settings_pressed() -> void:
	login_panel.visible = false
	controls_panel.visible = false
	about_panel.visible = false
	_refresh_settings_id()
	settings_panel.visible = true

func _on_controls_pressed() -> void:
	login_panel.visible = false
	settings_panel.visible = false
	about_panel.visible = false
	controls_panel.visible = true

func _on_about_pressed() -> void:
	login_panel.visible = false
	settings_panel.visible = false
	controls_panel.visible = false
	about_panel.visible = true

func _on_exit_pressed() -> void:
	get_tree().quit()


# Web PWA: як бор скачат — баъд offline; версияи нав бошад, нав мешавад
func _check_pwa_update() -> void:
	if OS.has_feature("web") and JavaScriptBridge.pwa_needs_update():
		JavaScriptBridge.pwa_update()
