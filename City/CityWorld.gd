extends Node3D

const PlayerControllerScript: GDScript = preload("res://Gameplay/Player/PlayerController.gd")

var city_seed: int = 2026

func _ready() -> void:
	_create_world()
	_create_lighting()
	_create_player()

func _create_world() -> void:
	_create_ground()
	_create_road_grid()
	_create_city_blocks()
	_create_city_markers()

func _create_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "BokhtarGround"
	add_child(ground)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(220.0, 0.5, 220.0)
	mesh_instance.mesh = mesh
	mesh_instance.position.y = -0.25
	mesh_instance.material_override = _standard_material(Color(0.22, 0.31, 0.22), 0.0, 0.25)
	ground.add_child(mesh_instance)

	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(220.0, 0.5, 220.0)
	shape.shape = box
	shape.position.y = -0.25
	ground.add_child(shape)

func _create_road_grid() -> void:
	for x in range(-80, 81, 40):
		_create_road(Vector3(x, 0.02, 0.0), Vector3(10.0, 0.05, 220.0))
		_create_lane_markers(Vector3(x, 0.08, 0.0), true)
	for z in range(-80, 81, 40):
		_create_road(Vector3(0.0, 0.02, z), Vector3(220.0, 0.05, 10.0))
		_create_lane_markers(Vector3(0.0, 0.08, z), false)

func _create_road(position: Vector3, size: Vector3) -> void:
	var road: StaticBody3D = StaticBody3D.new()
	road.name = "Road"
	road.position = position
	add_child(road)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _standard_material(Color(0.055, 0.065, 0.075), 0.1, 0.05)
	road.add_child(mesh_instance)

	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	road.add_child(collision)

func _create_lane_markers(position: Vector3, vertical: bool) -> void:
	for offset in range(-100, 101, 8):
		var marker: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.18, 0.012, 3.2) if vertical else Vector3(3.2, 0.012, 0.18)
		marker.mesh = mesh
		marker.material_override = _standard_material(Color(0.92, 0.83, 0.38), 0.0, 0.0)
		marker.position = Vector3(position.x, position.y, position.z + offset) if vertical else Vector3(position.x + offset, position.y, position.z)
		add_child(marker)

func _create_city_blocks() -> void:
	for bx in range(-3, 4):
		for bz in range(-3, 4):
			if abs(bx) <= 1 and abs(bz) <= 1:
				continue
			var center: Vector3 = Vector3(bx * 40.0, 0.0, bz * 40.0)
			_create_block_buildings(center)

func _create_block_buildings(center: Vector3) -> void:
	var offsets: Array[Vector2] = [
		Vector2(-12.0, -12.0),
		Vector2(12.0, -12.0),
		Vector2(-12.0, 12.0),
		Vector2(12.0, 12.0),
	]
	for index in range(offsets.size()):
		var offset: Vector2 = offsets[index]
		var hash_value: int = int(abs(center.x * 7.0 + center.z * 13.0 + index * 29.0))
		var height: float = 8.0 + float(hash_value % 16)
		var width: float = 10.0 + float(hash_value % 4)
		var building_position: Vector3 = Vector3(center.x + offset.x, height * 0.5, center.z + offset.y)
		_create_building(building_position, Vector3(width, height, width), index)

func _create_building(position: Vector3, size: Vector3, index: int) -> void:
	var building: StaticBody3D = StaticBody3D.new()
	building.name = "BokhtarBuilding_%02d" % index
	building.position = position
	add_child(building)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var palette: Array[Color] = [
		Color(0.62, 0.64, 0.61),
		Color(0.72, 0.54, 0.38),
		Color(0.48, 0.59, 0.67),
		Color(0.68, 0.62, 0.52),
	]
	mesh_instance.material_override = _standard_material(palette[index % palette.size()], 0.05, 0.15)
	building.add_child(mesh_instance)

	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	building.add_child(collision)

	var floor_count: int = maxi(1, int(size.y / 3.0))
	for floor_index in range(floor_count):
		var y: float = -size.y * 0.5 + 2.0 + floor_index * 3.0
		for side in range(2):
			for window_index in range(-1, 2):
				var window: MeshInstance3D = MeshInstance3D.new()
				var window_mesh: BoxMesh = BoxMesh.new()
				window_mesh.size = Vector3(1.5, 1.25, 0.05) if side == 0 else Vector3(0.05, 1.25, 1.5)
				window.mesh = window_mesh
				window.material_override = _standard_material(Color(0.18, 0.38, 0.52), 0.25, 0.7)
				window.position = Vector3(window_index * 2.8, y, size.z * 0.51) if side == 0 else Vector3(size.x * 0.51, y, window_index * 2.8)
				building.add_child(window)

func _create_city_markers() -> void:
	_create_marker("БОХТАР", Vector3(0.0, 5.0, -80.0), Color(0.11, 0.48, 0.72))
	_create_marker("ШАҲРИ БОХТАР", Vector3(-40.0, 4.0, 40.0), Color(0.65, 0.28, 0.16))

func _create_marker(text: String, position: Vector3, color: Color) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = text
	body.position = position
	add_child(body)

	var pole: MeshInstance3D = MeshInstance3D.new()
	var pole_mesh: CylinderMesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.12
	pole_mesh.bottom_radius = 0.16
	pole_mesh.height = 4.0
	pole.mesh = pole_mesh
	pole.material_override = _standard_material(Color(0.12, 0.14, 0.16), 0.1, 0.2)
	pole.position.y = -2.0
	body.add_child(pole)

	var board: MeshInstance3D = MeshInstance3D.new()
	var board_mesh: BoxMesh = BoxMesh.new()
	board_mesh.size = Vector3(8.0, 1.8, 0.25)
	board.mesh = board_mesh
	board.material_override = _standard_material(color, 0.05, 0.2)
	board.position.y = 1.8
	body.add_child(board)

	var label: Label3D = Label3D.new()
	label.text = text
	label.position = Vector3(0.0, 1.82, 0.14)
	label.font_size = 44
	label.modulate = Color.WHITE
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(label)

func _create_lighting() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.42, 0.68, 0.88)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.74, 0.82, 0.88)
	environment.ambient_light_energy = 0.55
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.76, 0.82)
	environment.fog_density = 0.004
	world_environment.environment = environment
	add_child(world_environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _create_player() -> void:
	var player: CharacterBody3D = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerControllerScript)
	player.position = Vector3(0.0, 1.0, 12.0)
	add_child(player)

	var body_collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body_collision.shape = capsule
	body_collision.position.y = 0.9
	player.add_child(body_collision)

	var model: Node3D = Node3D.new()
	model.name = "Model"
	player.add_child(model)

	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	var body_mesh: CapsuleMesh = CapsuleMesh.new()
	body_mesh.radius = 0.38
	body_mesh.mid_height = 1.05
	body.mesh = body_mesh
	body.position.y = 0.95
	body.material_override = _standard_material(Color(0.10, 0.32, 0.48), 0.15, 0.25)
	model.add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.name = "Head"
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.32
	head_mesh.height = 0.64
	head.mesh = head_mesh
	head.position.y = 2.05
	head.material_override = _standard_material(Color(0.72, 0.52, 0.36), 0.05, 0.1)
	model.add_child(head)

	var camera_pivot: Node3D = Node3D.new()
	camera_pivot.name = "CameraPivot"
	player.add_child(camera_pivot)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 0.0, 5.5)
	camera_pivot.add_child(camera)
	camera_pivot.position.y = 1.7

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
