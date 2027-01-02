extends StaticBody3D
# Кабинаи лифт: дар то одам бо USE накушояд пӯшида аст.
var elevator_index: int = 0
var system: Node

func interact(player: Node3D) -> void:
	if system != null and system.has_method("open_elevator"):
		system.call("open_elevator", elevator_index, player)
