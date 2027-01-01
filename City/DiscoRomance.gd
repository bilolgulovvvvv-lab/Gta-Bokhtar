extends StaticBody3D
# DISCO романтика (фармони Geniye 2027-01-01, 18+ ғайриошкор):
# зани рақсанда Мадина — шиносшавӣ/гап -> рақс якҷоя -> нӯшокӣ ->
# date (экран торик мешавад, respect+), бе саҳнаи ошкор/бараҳна.
# Ҳар қадам бо USE; пул кам бошад, нӯшокиро рад мекунад.

const DRINK_PRICE: int = 50
const DANCE_SECONDS: float = 8.0
const RESPECT_GAIN: int = 25

var girl: Node3D # модели зан (HumanoidModel force_woman)
var stage: int = 0 # 0 шинос, 1 рақс, 2 нӯшокӣ, 3 date, 4 дӯстдухтар
var _dance_left: float = 0.0
var _bubble_left: float = 0.0
var _time: float = 0.0
var _base_y: float = 0.0
var _bubble: Label3D
var _heart: Label3D
var _fade: ColorRect

func _ready() -> void:
	name = "DiscoRomance"
	if girl != null:
		_base_y = girl.position.y
	# Ҳубоби гап: танҳо ҳангоми гапзадан дида мешавад
	_bubble = Label3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 64
	_bubble.pixel_size = 0.004
	_bubble.modulate = Color(1.0, 0.85, 0.95)
	_bubble.outline_size = 16
	_bubble.outline_modulate = Color(0.10, 0.02, 0.10)
	_bubble.position = Vector3(0, 2.15, 0)
	_bubble.visible = false
	add_child(_bubble)
	_heart = Label3D.new()
	_heart.text = "♥"
	_heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_heart.font_size = 128
	_heart.pixel_size = 0.004
	_heart.modulate = Color(1.0, 0.25, 0.55)
	_heart.outline_size = 16
	_heart.outline_modulate = Color(0.15, 0.0, 0.08)
	_heart.position = Vector3(0, 2.05, 0)
	_heart.visible = false
	add_child(_heart)
	print("DISCO_ROMANCE ready stage=", stage)

func _say(text: String) -> void:
	if _bubble != null:
		_bubble.text = text
		_bubble.visible = true
		_bubble_left = 4.5
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)

func _face_player(player: Node3D) -> void:
	if girl == null:
		return
	var to: Vector3 = player.global_position - girl.global_position
	if Vector2(to.x, to.z).length() > 0.05:
		girl.rotation.y = atan2(-to.x, -to.z)

func interact(player: Node3D) -> void:
	if player == null:
		return
	_face_player(player)
	match stage:
		0:
			stage = 1
			_say("Мадина: Салом! Ман Мадина. USE — якҷоя рақсем?")
		1:
			if _dance_left > 0.0:
				_say("Мадина: Рақс давом дорад… 💃")
				return
			_dance_left = DANCE_SECONDS
			# Ба паҳлӯи бозигар меояд, рӯ ба рӯ рақс мекунад
			if girl != null:
				var side: Vector3 = (girl.global_position - player.global_position)
				side.y = 0.0
				if side.length() < 0.1:
					side = Vector3(1, 0, 0)
				girl.global_position = player.global_position + side.normalized() * 1.15
				girl.position.y = _base_y # пой ба фарши толор
				global_position = girl.global_position + Vector3(0, 0.9, 0)
				_face_player(player)
			_say("Мадина: Хайр, рақсем! 💃🕺")
		2:
			var cash: int = int(player.get("cash")) if "cash" in player else 0
			if cash < DRINK_PRICE:
				_say("Мадина: Аввал пул кор кун, баъд нӯшокӣ 😉 (%d сомонӣ)" % DRINK_PRICE)
				return
			player.set("cash", cash - DRINK_PRICE)
			stage = 3
			_say("Мадина: Раҳмат! Нӯшокӣ хуб буд. USE — сайругашт кунем?")
		3:
			stage = 4
			if player.has_method("add_respect"):
				player.call("add_respect", RESPECT_GAIN)
			if _heart != null:
				_heart.visible = true
			_start_fade()
			_say("Мадина: Шаби хуб буд ♥ Respect +%d" % RESPECT_GAIN)
		_:
			stage = 1
			_say("Мадина: Боз омадӣ! USE — боз рақсем? ♥")

func _start_fade() -> void:
	# Экран оҳиста торик ва боз равшан мешавад (бе саҳнаи ошкор)
	if _fade != null and is_instance_valid(_fade):
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	var tw: Tween = create_tween()
	tw.tween_property(_fade, "color:a", 0.92, 1.1)
	tw.tween_interval(0.7)
	tw.tween_property(_fade, "color:a", 0.0, 1.1)
	tw.tween_callback(layer.queue_free)

func _process(delta: float) -> void:
	_time += delta
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0 and _bubble != null:
			_bubble.visible = false
	if _heart != null and _heart.visible:
		_heart.position.y = 2.05 + sin(_time * 3.0) * 0.08
	if _dance_left > 0.0:
		_dance_left -= delta
		if _dance_left <= 0.0 and stage == 1:
			stage = 2
			_say("Мадина: Зӯр рақсидӣ! USE — нӯшокӣ харида те (%d сомонӣ)" % DRINK_PRICE)
	# Рақси сабук дар ҷояш (пой ба фарш наздик)
	if girl != null:
		var amp: float = 0.16 if _dance_left > 0.0 else 0.10
		girl.position.y = _base_y + absf(sin(_time * 5.2)) * amp
