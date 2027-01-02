extends StaticBody3D
# Дари квартира (фармони Geniye 2027-01-02): то одам бо USE
# накушояд пӯшида мемонад. Квартира аввал харида мешавад,
# баъд даромадан/баромадан бо USE, дар худ пӯшида мешавад.

var target_position: Vector3 = Vector3.ZERO
var hint_text: String = ""
var apt_name: String = "Квартира"
var price: int = 0
var owned: bool = false
var panel_pivot: Node3D
var open_angle: float = -1.7
var is_open: bool = false
var _busy: bool = false

func interact(player: Node3D) -> void:
	if player == null or _busy:
		return
	if not owned:
		var cash: int = int(player.get("cash")) if "cash" in player else 0
		if cash < price:
			_hint("🏠 %s — %d смн. Пули кофӣ нест!" % [apt_name, price])
			return
		player.set("cash", cash - price)
		owned = true
		_hint("🏠 %s харида шуд! Калид аз они шумост." % apt_name)
	_busy = true
	is_open = true
	if panel_pivot != null and is_instance_valid(panel_pivot):
		var tw := create_tween()
		tw.tween_property(panel_pivot, "rotation:y", open_angle, 0.45)
		await tw.finished
	player.global_position = target_position
	if "velocity" in player:
		player.set("velocity", Vector3.ZERO)
	if not hint_text.is_empty():
		_hint(hint_text)
	if panel_pivot != null and is_instance_valid(panel_pivot):
		var tw2 := create_tween()
		tw2.tween_property(panel_pivot, "rotation:y", 0.0, 0.45)
		await tw2.finished
	is_open = false
	_busy = false

func _hint(text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)
