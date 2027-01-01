extends StaticBody3D
# Дари DISCO CLUB (фармони Geniye 2027-01-02): то одам бо USE
# накушояд, дар пӯшида мемонад. USE -> дар кушода мешавад ->
# одам мегузарад -> дар худ пӯшида мешавад.

var target_position: Vector3 = Vector3.ZERO
var hint_text: String = ""
var panel_pivot: Node3D
var open_angle: float = -1.7
var is_open: bool = false
var _busy: bool = false

func interact(player: Node3D) -> void:
	if player == null or _busy:
		return
	_busy = true
	is_open = true
	if panel_pivot != null and is_instance_valid(panel_pivot):
		var tw := create_tween()
		tw.tween_property(panel_pivot, "rotation:y", open_angle, 0.45)
		await tw.finished
	player.global_position = target_position
	if "velocity" in player:
		player.set("velocity", Vector3.ZERO)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint") and not hint_text.is_empty():
		hud.call("show_interaction_hint", hint_text)
	if panel_pivot != null and is_instance_valid(panel_pivot):
		var tw2 := create_tween()
		tw2.tween_property(panel_pivot, "rotation:y", 0.0, 0.45)
		await tw2.finished
	is_open = false
	_busy = false
