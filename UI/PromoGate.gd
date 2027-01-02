extends CanvasLayer
class_name PromoGate

# Экрани аввалини промокод: бе коди дуруст бозӣ оғоз намешавад.
# Танҳо hash-ҳо нигоҳ дошта мешаванд.
const HASHES: Array[String] = [
	"3a6d8e655ef5286296dd4361bd86e7d51e43afd581d1d3df4ee4e2e918b3c0f9",
	"e2f18bbad4b6dc7ed1110737af9418dd7d7f16e86d8ea4b3a8bbc0014f2a13a2",
	"d57e2d55015a01271f574dd321962cac55308bea3765cc6c48f770fe8d9eceb9",
]

var edit: LineEdit
var enter_btn: Button
var error_label: Label

func _ready() -> void:
	layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420.0, 0.0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	edit = LineEdit.new()
	edit.placeholder_text = "Промокод"
	edit.custom_minimum_size = Vector2(420.0, 64.0)
	edit.add_theme_font_size_override("font_size", 28)
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(edit)
	error_label = Label.new()
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.add_theme_font_size_override("font_size", 22)
	error_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	box.add_child(error_label)
	enter_btn = Button.new()
	enter_btn.text = "Ворид шудан"
	enter_btn.custom_minimum_size = Vector2(420.0, 64.0)
	enter_btn.add_theme_font_size_override("font_size", 28)
	enter_btn.pressed.connect(_on_enter_pressed)
	box.add_child(enter_btn)
	var wa := Button.new()
	wa.text = "WhatsApp: +992710219669"
	wa.custom_minimum_size = Vector2(420.0, 56.0)
	wa.add_theme_font_size_override("font_size", 24)
	wa.pressed.connect(func() -> void: OS.shell_open("https://wa.me/992710219669"))
	box.add_child(wa)
	edit.grab_focus()

func _on_enter_pressed() -> void:
	var code: String = edit.text.strip_edges().to_upper()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(code.to_utf8_buffer())
	var digest: String = ctx.finish().hex_encode()
	if HASHES.has(digest):
		queue_free()
	else:
		error_label.text = "Промокод нодуруст аст"
		edit.text = ""
		enter_btn.disabled = true
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if is_instance_valid(enter_btn):
				enter_btn.disabled = false
		)
