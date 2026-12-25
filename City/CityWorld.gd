extends Node3D

const PlayerControllerScript: GDScript = preload("res://Gameplay/Player/PlayerController.gd")
const DEM_MAP_PATH: String = "res://City/Hybrid_DEM_Mesh.glb"
const DEM_MAP_SCALE: float = 0.1
const DEM_MAP_MIN_ELEVATION: float = 361.9153747558594
const PREFERRED_MAP_PATHS: Array[String] = [
	DEM_MAP_PATH,
	"res://City/Buildings/BokhtarMap.tscn",
	"res://City/BokhtarMap.tscn",
	"res://Models/BokhtarMap.glb",
	"res://Models/BokhtarMap.gltf",
]
const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const VEHICLE_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gullwing-door-supercar.glb",
	"res://Gameplay/Vehicles/gt-race-car.glb",
]

@export var player_spawn: Vector3 = Vector3(0.0, 1.0, 8.0)
@export var map_scene_path: String = ""
@export var test_floor_enabled: bool = true
@export var test_floor_size: float = 40.0

func _ready() -> void:
	_create_lighting()
	var map_loaded: bool = _load_bokhtar_map()
	if map_loaded:
		await get_tree().physics_frame

	var spawn_position: Vector3 = player_spawn
	if map_loaded:
		spawn_position.y = _get_ground_height(spawn_position, spawn_position.y) + 1.0
	_create_player(spawn_position)
	_create_vehicles(map_loaded)
	if test_floor_enabled and not map_loaded:
		_create_test_floor()

func _load_bokhtar_map() -> bool:
	var map_path: String = map_scene_path
	if map_path.is_empty():
		for candidate in PREFERRED_MAP_PATHS:
			if ResourceLoader.exists(candidate):
				map_path = candidate
				break

	if map_path.is_empty():
		return false

	var resource: Resource = load(map_path)
	if resource is PackedScene:
		var map_instance: Node = (resource as PackedScene).instantiate()
		map_instance.name = "BokhtarMap"
		if map_path == DEM_MAP_PATH:
			var terrain_root: Node3D = map_instance as Node3D
			if terrain_root == null:
				push_error("Bokhtar terrain scene root must be Node3D")
				map_instance.queue_free()
				return false
			terrain_root.rotation_degrees.x = -90.0
			terrain_root.scale = Vector3.ONE * DEM_MAP_SCALE
			terrain_root.position.y = -DEM_MAP_MIN_ELEVATION * DEM_MAP_SCALE
			_add_terrain_collision(map_instance)
		add_child(map_instance)
		return true
	else:
		push_error("Unsupported Bokhtar map resource: " + map_path)
		return false

func _add_terrain_collision(map_root: Node) -> void:
	var mesh_nodes: Array[Node] = map_root.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue

		var collision_body: StaticBody3D = StaticBody3D.new()
		collision_body.name = mesh_instance.name + "Collision"
		collision_body.transform = mesh_instance.transform
		mesh_instance.get_parent().add_child(collision_body)

		var collision: CollisionShape3D = CollisionShape3D.new()
		collision.shape = mesh_instance.mesh.create_trimesh_shape()
		if collision.shape == null:
			push_error("Could not create terrain collision for " + mesh_instance.name)
			collision_body.queue_free()
			continue
		collision_body.add_child(collision)

func _get_ground_height(position: Vector3, fallback_height: float) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(position.x, 300.0, position.z),
		Vector3(position.x, -10.0, position.z)
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return fallback_height
	var hit_position: Vector3 = hit.get("position", Vector3.ZERO)
	return hit_position.y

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

func _create_test_floor() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "CharacterTestFloor"
	add_child(floor_body)

	var floor_collision: CollisionShape3D = CollisionShape3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(test_floor_size, 0.2, test_floor_size)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var floor_box: BoxMesh = BoxMesh.new()
	floor_box.size = Vector3(test_floor_size, 0.2, test_floor_size)
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = -0.1
	floor_mesh.material_override = _standard_material(Color(0.22, 0.27, 0.25), 0.9, 0.0)
	floor_body.add_child(floor_mesh)

func _create_player(spawn_position: Vector3) -> void:
	var player: CharacterBody3D = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerControllerScript)
	player.position = spawn_position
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
	body_mesh.height = 1.43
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
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.position.y = 1.7

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _create_vehicles(map_loaded: bool) -> void:
	var spawn_positions: Array[Vector3] = [
		Vector3(4.5, 0.5, 4.0),
		Vector3(-4.5, 0.5, 14.0),
		Vector3(4.5, 0.5, 24.0),
		Vector3(-4.5, 0.5, -10.0),
		Vector3(4.5, 0.5, -24.0),
	]

	for i in range(spawn_positions.size()):
		var vehicle: VehicleController = VehicleControllerScript.new()
		vehicle.name = "DrivableCar%d" % i
		vehicle.model_resource_path = VEHICLE_MODELS[i % VEHICLE_MODELS.size()]
		vehicle.model_scale = 1.0
		if i < 2:
			vehicle.start_sound_path = "res://Audio/Vehicles/car-starting-and-accelerating.mp3"
			vehicle.acceleration_sound_path = "res://Audio/Vehicles/car-acceleration.mp3"
		vehicle.position = spawn_positions[i]
		if map_loaded:
			vehicle.position.y = _get_ground_height(vehicle.position, vehicle.position.y) + 0.6
		vehicle.rotation.y = PI if i % 2 == 0 else 0.0
		add_child(vehicle)
