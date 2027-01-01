extends StaticBody3D
# Дари DISCO CLUB: USE/E пахш кунӣ, бозигар ба дохил/берун мегузарад.

var target_position: Vector3 = Vector3.ZERO
var hint_text: String = ""

func interact(player: Node3D) -> void:
	if player == null:
		return
	player.global_position = target_position
	if "velocity" in player:
		player.set("velocity", Vector3.ZERO)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_interaction_hint") and not hint_text.is_empty():
		hud.call("show_interaction_hint", hint_text)
