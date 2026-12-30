extends CanvasLayer
class_name PhoneUI

# GTA-BOKHTAR
# UI/Phone/PhoneUI.gd
# Телефони мобилӣ мисли GTA IV/V: паёмҳо, тамосҳо ва корҳо.
# Инчунин тугмаи амал [F] барои хона, гараж ва ғайра.

var manager: Node
var is_open: bool = false
var tab: String = "messages"
var phone_button: Button
var prompt_button: Button
var panel: Panel
var header_label: Label
var content: VBoxContainer
var scroll: ScrollContainer
var tab_buttons: Dictionary = {}

func _ready() -> void:
	layer = 11
	add_to_group("phone_ui")
	var root: Control = Control.new()
	root.name = "PhoneRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	phone_button = _button("📱", Color(0.08, 0.13, 0.21), Vector2(46.0, 42.0), 18)
	phone_button.name = "PhoneButton"
	phone_button.position = Vector2(318.0, 12.0)
	phone_button.pressed.connect(toggle_phone)
	root.add_child(phone_button)

	prompt_button = _button("", Color(0.12, 0.42, 0.62), Vector2(380.0, 46.0), 15)
	prompt_button.name = "ActionPrompt"
	prompt_button.visible = false
	prompt_button.pressed.connect(_on_prompt_pressed)
	root.add_child(prompt_button)

	panel = Panel.new()
	panel.name = "Phone"
	panel.visible = false
	panel.size = Vector2(350.0, 600.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.07, 0.97)
	style.border_color = Color(0.55, 0.6, 0.7)
	for side in ["left", "top", "right", "bottom"]:
		style.set("border_width_" + side, 4)
	for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		style.set("corner_radius_" + corner, 26)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	header_label = Label.new()
	header_label.position = Vector2(22.0, 16.0)
	header_label.size = Vector2(306.0, 24.0)
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.add_theme_font_size_override("font_size", 15)
	header_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	panel.add_child(header_label)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.position = Vector2(14.0, 48.0)
	tabs.size = Vector2(322.0, 44.0)
	tabs.add_theme_constant_override("separation", 6)
	panel.add_child(tabs)
	for entry in [["messages", "✉️ Паём"], ["contacts", "📞 Тамос"], ["jobs", "📋 Корҳо"]]:
		var b: Button = _button(String(entry[1]), Color(0.1, 0.2, 0.32), Vector2(103.0, 42.0), 14)
		b.pressed.connect(_set_tab.bind(String(entry[0])))
		tabs.add_child(b)
		tab_buttons[entry[0]] = b

	scroll = ScrollContainer.new()
	scroll.position = Vector2(14.0, 100.0)
	scroll.size = Vector2(322.0, 430.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(310.0, 0.0)
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)

	var close: Button = _button("✖ Пӯшидан [Tab]", Color(0.55, 0.16, 0.16), Vector2(322.0, 44.0), 14)
	close.position = Vector2(14.0, 540.0)
	close.pressed.connect(toggle_phone)
	panel.add_child(close)
	_layout()
	get_viewport().size_changed.connect(_layout)

func _layout() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	if panel != null:
		panel.position = Vector2((view.x - panel.size.x) * 0.5, maxf((view.y - panel.size.y) * 0.5, 6.0))
	if prompt_button != null:
		prompt_button.position = Vector2((view.x - prompt_button.size.x) * 0.5, view.y - 178.0)

func _button(text: String, color: Color, button_size: Vector2, font_size: int) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = button_size
	b.size = button_size
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = color.lightened(0.15) if state == "hover" else (color.darkened(0.2) if state == "pressed" else color)
		if state == "disabled":
			sb.bg_color = Color(0.2, 0.2, 0.22, 0.8)
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		b.add_theme_stylebox_override(state, sb)
	return b

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if get_tree().paused:
			return
		if event.keycode == KEY_TAB:
			toggle_phone()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F and prompt_button.visible and not prompt_button.disabled:
			_on_prompt_pressed()
			get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if is_open:
		_update_header()

func toggle_phone() -> void:
	is_open = not is_open
	panel.visible = is_open
	if is_open:
		if manager != null and tab == "messages":
			manager.set("unread", 0)
		_refresh()
	_update_phone_button()
	_update_mouse()

func close_phone() -> void:
	if is_open:
		toggle_phone()

func _update_mouse() -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("_update_mouse_mode"):
		hud.call("_update_mouse_mode")

func _update_phone_button() -> void:
	var count: int = int(manager.get("unread")) if manager != null else 0
	phone_button.text = "📱" if count <= 0 else "📱%d" % count
	phone_button.size = Vector2(46.0 if count <= 0 else 60.0, 42.0)

func on_new_message(_from: String) -> void:
	if is_open and tab == "messages":
		manager.set("unread", 0)
		_refresh()
	_update_phone_button()

func set_prompt(text: String, enabled: bool) -> void:
	prompt_button.visible = not text.is_empty()
	prompt_button.disabled = not enabled
	prompt_button.text = (text + "  [F]") if enabled else text

func _on_prompt_pressed() -> void:
	if manager != null and manager.has_method("run_prompt_action"):
		manager.call("run_prompt_action")

func _set_tab(name: String) -> void:
	tab = name
	if tab == "messages" and manager != null:
		manager.set("unread", 0)
		_update_phone_button()
	_refresh()

func _update_header() -> void:
	if manager == null:
		return
	var clock: String = String(manager.call("_clock_text"))
	var player: PlayerController = manager.get("player") as PlayerController
	var cash: int = player.cash if player != null else 0
	header_label.text = "📶 Tcell   %s   💰 %d смн" % [clock, cash]

func _refresh() -> void:
	for child in content.get_children():
		child.queue_free()
	for key in tab_buttons:
		(tab_buttons[key] as Button).modulate = Color(1, 1, 1) if key == tab else Color(0.65, 0.65, 0.7)
	_update_header()
	if manager == null:
		return
	match tab:
		"messages":
			var list: Array = manager.get("messages")
			if list.is_empty():
				_add_text("Паём нест", Color(0.6, 0.6, 0.65))
			for i in range(list.size()):
				var msg: Dictionary = list[i]
				_add_text("%s  •  %s" % [msg.get("from", ""), msg.get("time", "")], Color(1.0, 0.85, 0.3), 13)
				_add_text(String(msg.get("text", "")), Color(0.92, 0.94, 0.98), 14)
				var offer: Dictionary = msg.get("offer", {})
				if not offer.is_empty():
					var is_wp: bool = String(offer.get("type", "")) == "waypoint"
					var b: Button = _button("📍 Нишон додан дар GPS" if is_wp else "✅ Қабул кардан — %d смн" % int(offer.get("reward", 0)), Color(0.1, 0.45, 0.3), Vector2(310.0, 40.0), 14)
					b.pressed.connect(func() -> void:
						manager.call("accept_offer", i)
						_refresh()
					)
					content.add_child(b)
				var sep: HSeparator = HSeparator.new()
				content.add_child(sep)
		"contacts":
			for c in ActivityManager.CONTACTS:
				var b2: Button = _button("%s\n%s" % [c["name"], c["desc"]], Color(0.1, 0.2, 0.32), Vector2(310.0, 58.0), 14)
				b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b2.pressed.connect(func() -> void:
					manager.call("call_contact", String(c["id"]))
					_set_tab("messages")
				)
				content.add_child(b2)
		"jobs":
			for line in manager.call("get_status_lines"):
				_add_text(String(line), Color(0.9, 0.95, 1.0), 14)
			_add_text("\nЧӣ кор кардан мумкин:", Color(1.0, 0.85, 0.3), 14)
			_add_text("🚖 Ба мошини TAXI савор шавед — кори таксӣ худ оғоз мешавад.", Color(0.8, 0.85, 0.9), 13)
			_add_text("🚑 Ба мошини ✚103 савор шавед — беморонро ба беморхона баред.", Color(0.8, 0.85, 0.9), 13)
			_add_text("🏁 Бо мошин дар доираи гулобӣ истед — пойга оғоз мешавад.", Color(0.8, 0.85, 0.9), 13)
			_add_text("🏠 Ба доираи сабз равед ва [F]-ро пахш кунед — хона харед.", Color(0.8, 0.85, 0.9), 13)
			_add_text("🅿 Дар доираи кабуди гараж мошинро нигоҳ доред.", Color(0.8, 0.85, 0.9), 13)
			var clear_wp: Button = _button("❌ Нуқтаи GPS-ро тоза кардан", Color(0.35, 0.18, 0.18), Vector2(310.0, 40.0), 14)
			clear_wp.pressed.connect(func() -> void: manager.call("set_waypoint", null))
			content.add_child(clear_wp)

func _add_text(text: String, color: Color, font_size: int = 14) -> void:
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(305.0, 0.0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	content.add_child(l)
