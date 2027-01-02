extends RefCounted
class_name GlassTheme

# Glassmorphism + bold sans + flat icons (Geniye 2027-01-02):
# панелҳои шишагӣ (шаффоф, канори сафед, сояи нарм), тугмаҳои
# баланд-контраст бо feedback-и нарм, ҳарфи ғафс бо соя.

static var _bold: FontVariation

static func bold_font() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	return _bold

static func glass(bg: Color, radius: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(1, 1, 1, 0.38)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

const ICONS := {
	"RUN": "» RUN", "JUMP": "▲ JUMP", "USE": "● USE", "FIRE": "✕ FIRE",
	"CROUCH": "▼ CROUCH", "MAP": "◆ MAP", "SAVE": "■ SAVE",
	"START GAME": "▶ START GAME", "OFFLINE": "● OFFLINE", "ONLINE": "◎ ONLINE",
}

static func apply(root: Node) -> void:
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c is Button:
			var b := c as Button
			if ICONS.has(b.text):
				b.text = ICONS[b.text]
			b.add_theme_font_override("font", bold_font())
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color(0.05, 0.08, 0.12))
			b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
			b.add_theme_constant_override("shadow_offset_x", 1)
			b.add_theme_constant_override("shadow_offset_y", 1)
			var radius := 999 if b.size.x > 0.0 and absf(b.size.x - b.size.y) < 14.0 else 18
			# Ронандагӣ: frosted glass + металл, сафеди дурахшон (Geniye)
			var drive := b.name in ["GasButton", "Pedal BrakeButton", "LightsButton", "Steer LeftButton", "Steer RightButton"]
			if drive:
				var frost := glass(Color(0.86, 0.91, 0.96, 0.34), 24)
				frost.border_color = Color(1, 1, 1, 0.92)
				frost.set_border_width_all(3)
				frost.shadow_color = Color(0.85, 0.92, 1.0, 0.55)
				frost.shadow_size = 14
				b.add_theme_stylebox_override("normal", frost)
				var frost_h := glass(Color(0.92, 0.96, 1.0, 0.50), 24)
				frost_h.border_color = Color.WHITE
				frost_h.set_border_width_all(3)
				b.add_theme_stylebox_override("hover", frost_h)
				var frost_p := glass(Color(1, 1, 1, 0.92), 24)
				frost_p.border_color = Color.WHITE
				frost_p.set_border_width_all(3)
				frost_p.shadow_color = Color(1, 0.95, 0.75, 0.8)
				frost_p.shadow_size = 18
				b.add_theme_stylebox_override("pressed", frost_p)
				b.add_theme_font_size_override("font_size", 17)
			else:
				b.add_theme_stylebox_override("normal", glass(Color(0.05, 0.10, 0.18, 0.62), radius))
				b.add_theme_stylebox_override("hover", glass(Color(0.10, 0.20, 0.34, 0.78), radius))
				b.add_theme_stylebox_override("pressed", glass(Color(0.98, 0.78, 0.20, 0.95), radius))
			b.add_theme_stylebox_override("focus", glass(Color(0, 0, 0, 0), radius))
			if not b.has_meta("glass_feedback"):
				b.set_meta("glass_feedback", true)
				b.button_down.connect(func() -> void:
					b.pivot_offset = b.size * 0.5
					var tw := b.create_tween()
					tw.tween_property(b, "scale", Vector2.ONE * 0.93, 0.08))
				b.button_up.connect(func() -> void:
					var tw := b.create_tween()
					tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		elif c is Panel or c is PanelContainer:
			# Панели шишагӣ; modal-и пурра торик мемонад (alpha баланд)
			var old := c.get_theme_stylebox("panel") as StyleBoxFlat
			var alpha := 0.58
			if old != null and old.bg_color.a > 0.9:
				alpha = 0.82
			c.add_theme_stylebox_override("panel", glass(Color(0.05, 0.10, 0.18, alpha), 22))
		elif c is Label:
			var l := c as Label
			l.add_theme_font_override("font", bold_font())
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
			l.add_theme_constant_override("shadow_offset_x", 1)
			l.add_theme_constant_override("shadow_offset_y", 1)
	print("GLASS_THEME applied")
