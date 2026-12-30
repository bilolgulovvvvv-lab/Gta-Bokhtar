extends SceneTree

func _init() -> void:
	var scene: PackedScene = load("res://City/Main.tscn")
	var world: Node = scene.instantiate()
	root.add_child(world)
	for i in range(300):
		await physics_frame
	var tower: Node3D = world.get_node_or_null("Tower0")
	print("TOWER: ", tower, " pos=", tower.global_position if tower else Vector3.ZERO)
	var signs: int = 0
	for n in world.find_children("Sign*", "Label3D", true, false):
		signs += 1
	print("SIGNS ", signs)
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		we.environment.fog_enabled = false
	var cam := Camera3D.new()
	root.add_child(cam)
	if tower:
		var p: Vector3 = tower.global_position
		var to_centre: Vector3 = Vector3(-p.x, 0.0, -p.z).normalized()
		cam.global_position = p + to_centre * 46.0 + Vector3(8.0, -17.0, 0.0)
		cam.look_at(Vector3(p.x, p.y - 7.0, p.z), Vector3.UP)
	for n in world.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam.current = true
	for i in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("/home/hatch/workspace/goals/gta-bokhtar/hidden_files/shot-2026-12-30-windows.png")
	print("SAVED ", img.get_size())
	quit()
