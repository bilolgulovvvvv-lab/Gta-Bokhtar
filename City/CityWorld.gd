extends Node3D

const PlayerControllerScript: GDScript = preload("res://Gameplay/Player/PlayerController.gd")
const DEM_MAP_PATH: String = "res://City/Hybrid_DEM_Mesh.glb"
const DEM_MAP_SCALE: float = 0.1
const DEM_MAP_MIN_ELEVATION: float = 361.9153747558594
const PREFERRED_MAP_PATHS: Array[String] = [
	"res://City/Exports/bokhtar_full_osm_visual_complete_v6_godot48.glb",
	DEM_MAP_PATH,
	"res://City/Buildings/BokhtarMap.tscn",
	"res://City/BokhtarMap.tscn",
	"res://Models/BokhtarMap.glb",
	"res://Models/BokhtarMap.gltf",
]
const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const PoliceCarScript: GDScript = preload("res://Gameplay/Police/PoliceCar.gd")
const MissionManagerScript: GDScript = preload("res://Gameplay/Missions/MissionManager.gd")
const DayNightCycleScript: GDScript = preload("res://City/DayNightCycle.gd")
const ShopManagerScript: GDScript = preload("res://Gameplay/Economy/ShopManager.gd")
const PedestrianScript: GDScript = preload("res://Gameplay/Pedestrians/Pedestrian.gd")
const EnemyScript: GDScript = preload("res://Gameplay/Enemies/Enemy.gd")
const TrafficLightScript: GDScript = preload("res://Gameplay/Traffic/TrafficLight.gd")
const VEHICLE_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gullwing-door-supercar.glb",
	"res://Gameplay/Vehicles/gt-race-car.glb",
	"res://Gameplay/Vehicles/2025_kuhl_racing_a90_gr_supra_spec-d.glb",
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
	_create_plaza(map_loaded)
	_create_trees(map_loaded)
	_create_traffic_lights(map_loaded)
	_create_street_lamps_and_markings(map_loaded)
	_create_towers(map_loaded)
	_create_box_city(map_loaded)
	_create_vehicles(map_loaded)
	_create_pedestrians(map_loaded)
	_create_enemies(map_loaded)
	var mission_manager: Node = MissionManagerScript.new()
	mission_manager.name = "MissionManager"
	add_child(mission_manager)
	var traffic_manager: TrafficManager = TrafficManager.new()
	traffic_manager.name = "TrafficManager"
	add_child(traffic_manager)
	var shop_manager: Node = ShopManagerScript.new()
	shop_manager.name = "ShopManager"
	add_child(shop_manager)

	var player_node: PlayerController = get_node_or_null("Player") as PlayerController
	if player_node != null and SaveManager.has_save_file():
		SaveManager.load_game(player_node, mission_manager)
	if player_node != null:
		shop_manager.call("restore_owned_vehicles")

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
		# Коллизия барои ҳамаи харитаҳо, на танҳо DEM:
		# бе он бозигар ва мошин аз замин меафтанд.
		_add_terrain_collision(map_instance)
		_beautify_map(map_instance)
		add_child(map_instance)
		return true
	else:
		push_error("Unsupported Bokhtar map resource: " + map_path)
		return false

# Ранги роҳ/заминро ториктар мекунем, то сафед нашавад
func _beautify_map(map_root: Node) -> void:
	for node in map_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		# Дарахтҳои чоркунҷаи харитаро пинҳон мекунем, ба ҷояшон дарахти реалистӣ мегузорем
		if mi.name.contains("Tree_Conifer") or mi.name.contains("Tree_Chinar"):
			mi.visible = false
			continue
		var tint := Color.WHITE
		var glow: float = 0.0
		if mi.name.contains("Road_Asphalt"):
			tint = Color(0.32, 0.32, 0.35)
		elif mi.name.contains("Road_Gravel"):
			tint = Color(0.55, 0.48, 0.38)
		elif mi.name.contains("Sidewalk"):
			tint = Color(0.62, 0.62, 0.60)
		elif mi.name.contains("Plaza") or mi.name.contains("Square"):
			tint = Color(0.45, 0.42, 0.37)
		elif mi.name.contains("Ground") or mi.name.contains("Terrain") or mi.name.contains("Landuse") or mi.name.contains("Pedestrian"):
			tint = Color(0.48, 0.43, 0.34)
		elif mi.name.contains("Trees") or mi.name.contains("Park"):
			tint = Color(0.55, 0.85, 0.45)
		elif mi.name.contains("Building") and mi.name.contains("Glass"):
			tint = Color(0.35, 0.55, 0.75)
			glow = 0.45 # тирезаҳо равшан, мисли шаҳри зинда
		elif mi.name.contains("Building") and mi.name.contains("Roof"):
			tint = Color(0.45, 0.30, 0.25)
		elif mi.name.contains("Building"):
			var walls: Array[Color] = [Color(0.92, 0.85, 0.72), Color(0.88, 0.75, 0.62),
				Color(0.80, 0.82, 0.85), Color(0.90, 0.80, 0.78), Color(0.85, 0.88, 0.78)]
			tint = walls[abs(hash(mi.name)) % walls.size()]
		if tint == Color.WHITE:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				copy.albedo_color = tint
				if glow > 0.0:
					copy.emission_enabled = true
					copy.emission = tint
					copy.emission_energy_multiplier = glow
				mi.set_surface_override_material(s, copy)

func _add_terrain_collision(map_root: Node) -> void:
	var mesh_nodes: Array[Node] = map_root.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		if mesh_instance.get_parent() == null:
			continue
		# Об, шиша ва парчам коллизия надоранд
		var mesh_name: String = mesh_instance.name
		if mesh_name.contains("_Water") or mesh_name.contains("_Glass") or mesh_name.contains("Flag_"):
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
	world_environment.name = "WorldEnvironment"
	var environment: Environment = Environment.new()
	# Осмони градиентӣ мисли GTA: кабуд дар боло, гарм дар уфуқ
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.42, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.82, 0.90)
	sky_material.ground_bottom_color = Color(0.32, 0.28, 0.22)
	sky_material.ground_horizon_color = Color(0.72, 0.80, 0.86)
	sky_material.sun_angle_max = 15.0
	sky_material.sun_curve = 0.10
	sky_material.sky_curve = 0.12
	sky_material.ground_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.65, 0.75)
	environment.ambient_light_energy = 0.32
	# Акси осмон барои фасади шишагии оинагии манораҳо (мисли GTA V);
	# reflection probe нест — барои телефон сабук мемонад
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.70, 0.80, 0.88)
	environment.fog_depth_begin = 180.0
	environment.fog_depth_end = 650.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.80
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.18
	# Дар телефон эффектҳои вазнин хомӯшанд, то бозӣ лаг накунад
	var is_mobile: bool = OS.has_feature("mobile")
	environment.ssao_enabled = not is_mobile
	environment.ssao_radius = 1.2
	environment.ssao_intensity = 1.1
	environment.ssr_enabled = not is_mobile
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.15
	environment.ssr_fade_out = 2.0
	environment.glow_enabled = not is_mobile
	environment.glow_intensity = 0.25
	world_environment.environment = environment
	add_child(world_environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = bool(MainMenu.get_setting("shadows", true))
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

	var day_night: DayNightCycle = DayNightCycleScript.new()
	day_night.name = "DayNightCycle"
	add_child(day_night)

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
	player.set("respawn_position", spawn_position)

	# Қисмҳои бозигарро ПЕШ аз add_child месозем, то @onready (CameraPivot, Model) дуруст пайдо шаванд
	var body_collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body_collision.shape = capsule
	body_collision.position.y = 0.9
	player.add_child(body_collision)

	# Модели мукаммали 3D инсон бо дасту по, сар, либоси шаҳрӣ ва пистолет
	var model: Node3D = HumanoidModel.create_humanoid(
		true,
		Color(0.12, 0.28, 0.52), # Jacket-и кабуди зебо
		Color(0.14, 0.16, 0.20), # Ҷинси сиёҳтоб
		Color(0.85, 0.65, 0.50), # Ранги пӯсти табиӣ
		Color(0.08, 0.06, 0.05), # Мӯи сиёҳ
		true # Пистолет дар дасти рост
	)
	player.add_child(model)

	var camera_pivot: Node3D = Node3D.new()
	camera_pivot.name = "CameraPivot"
	player.add_child(camera_pivot)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 0.0, 5.2)
	camera.far = 700.0
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.position.y = 1.7

	add_child(player)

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
		Vector3(-4.5, 0.5, -2.0),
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

	# Мошини полиси шаҳри Бохтар (Милитсия бо сирена ва маяк)
	var police: PoliceCar = PoliceCarScript.new()
	police.name = "PoliceCruiser"
	police.model_resource_path = "res://Gameplay/Vehicles/black-car.glb"
	police.position = Vector3(-6.5, 0.5, 32.0)
	if map_loaded:
		police.position.y = _get_ground_height(police.position, police.position.y) + 0.6
	add_child(police)

func _create_trees(map_loaded: bool) -> void:
	var tree_path: String = "res://Models/Low_Poly_Tree_One.glb"
	if not ResourceLoader.exists(tree_path):
		return
	var resource: Resource = load(tree_path)
	if not (resource is PackedScene):
		return
	var tree_positions: Array[Vector3] = [
		Vector3(10.0, 0.0, -6.0),
		Vector3(-10.0, 0.0, 2.0),
		Vector3(14.0, 0.0, 16.0),
		Vector3(-14.0, 0.0, -12.0),
		Vector3(18.0, 0.0, -16.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(22.0, 0.0, 6.0),
		Vector3(-22.0, 0.0, -4.0),
	]
	for i in range(tree_positions.size()):
		var tree: Node = (resource as PackedScene).instantiate()
		tree.name = "Tree%d" % i
		if tree is Node3D:
			var tree_3d: Node3D = tree as Node3D
			tree_3d.position = tree_positions[i]
			if map_loaded:
				tree_3d.position.y = _get_ground_height(tree_3d.position, 0.0)
			tree_3d.scale = Vector3.ONE * (0.62 + 0.08 * float(i % 3))
			tree_3d.rotation.y = float(i) * 1.13
		# Барг сабз, тана қаҳваранг — дарахт сафед нашавад
		for node in tree.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
					if copy.resource_name.to_lower().contains("leav"):
						copy.albedo_color = Color(0.25, 0.62, 0.22)
					elif copy.resource_name.to_lower().contains("bark"):
						copy.albedo_color = Color(0.42, 0.28, 0.16)
					copy.roughness = 0.9
					mi.set_surface_override_material(s, copy)
		add_child(tree)

	# Дарахтҳо дар канори роҳҳо дар тамоми маркази шаҳр, на танҳо майдон
	if map_loaded:
		await get_tree().physics_frame
		var world: World3D = get_world_3d()
		var placed: int = 0
		for gx in range(-160, 161, 32):
			for gz in range(-160, 161, 32):
				if placed >= 36:
					break
				var probe := Vector3(float(gx), 2.0, float(gz))
				if not WorldUtil.is_road(world, probe):
					continue
				var spot := probe + Vector3(7.0, 0.0, 7.0)
				if WorldUtil.is_road(world, spot):
					continue
				var road_tree: Node = (resource as PackedScene).instantiate()
				road_tree.name = "RoadTree%d" % placed
				if road_tree is Node3D:
					var rt := road_tree as Node3D
					rt.position = Vector3(spot.x, _get_ground_height(spot, 0.0), spot.z)
					rt.scale = Vector3.ONE * (0.6 + 0.07 * float(placed % 3))
					rt.rotation.y = float(placed) * 0.77
				_tint_tree(road_tree)
				add_child(road_tree)
				placed += 1

func _tint_tree(tree: Node) -> void:
	for node in tree.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				if copy.resource_name.to_lower().contains("leav"):
					copy.albedo_color = Color(0.25, 0.62, 0.22)
				elif copy.resource_name.to_lower().contains("bark"):
					copy.albedo_color = Color(0.42, 0.28, 0.16)
				copy.roughness = 0.9
				mi.set_surface_override_material(s, copy)

func _create_plaza(map_loaded: bool) -> void:
	# Майдони марказӣ: сангфарши шаҳрӣ мисли GTA, на қуми якранг.
	# Танҳо намоишӣ (коллизия надорад), 4 см болои замини ҳамвор (y=0.01).
	if not map_loaded:
		return
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tile: int = 32
	for ty in range(16):
		for tx in range(16):
			var warm: float = rng.randf_range(-0.03, 0.03)
			var base := Color(0.54 + warm, 0.51 + warm, 0.45 + warm)
			if (tx + ty) % 2 == 0:
				base = base.darkened(0.07)
			img.fill_rect(Rect2i(tx * tile, ty * tile, tile, tile), base)
			# Дарзи торик байни сангҳо
			img.fill_rect(Rect2i(tx * tile, ty * tile, tile, 2), Color(0.34, 0.32, 0.29))
			img.fill_rect(Rect2i(tx * tile, ty * tile, 2, tile), Color(0.34, 0.32, 0.29))
	# Ҳалқаи марказӣ ва канори майдон
	for y in range(512):
		for x in range(512):
			var d: float = Vector2(x - 256, y - 256).length()
			if d > 96.0 and d < 102.0:
				img.set_pixel(x, y, Color(0.42, 0.32, 0.26))
	img.fill_rect(Rect2i(0, 0, 512, 10), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(0, 502, 512, 10), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(0, 0, 10, 512), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(502, 0, 10, 512), Color(0.40, 0.38, 0.34))
	var plaza := MeshInstance3D.new()
	plaza.name = "CentralPlaza"
	var plane := PlaneMesh.new()
	plane.size = Vector2(46.0, 46.0)
	plaza.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.95
	plaza.material_override = mat
	plaza.position = Vector3(0.0, 0.05, 2.0)
	add_child(plaza)

func _create_towers(map_loaded: bool) -> void:
	# «Towers turns into mirrors»: манораҳои шишагии оинагӣ мисли GTA V —
	# фасади шишаи кабуд бо металлики баланд ва roughness паст, осмонро
	# акс мекунад; баъзе панелҳо ҳуҷраи равшан (emission), бом, мағоза, лавҳа
	var glass_tints: Array[Color] = [Color(0.34, 0.52, 0.72), Color(0.30, 0.58, 0.66), Color(0.42, 0.54, 0.76)]
	var sign_texts: Array[String] = ["БОХТАР", "МАҒОЗА", "КАФЕ", "МЕҲМОНХОНА", "БОЗОР", "КИНО"]
	var sign_colors: Array[Color] = [Color(1.0, 0.35, 0.25), Color(0.25, 0.85, 0.45), Color(1.0, 0.75, 0.25), Color(0.35, 0.65, 1.0), Color(1.0, 0.5, 0.9), Color(0.4, 0.95, 0.95)]
	var spots: Array = [
		[Vector3(-70.0, 0.0, -60.0), 48.0], [Vector3(80.0, 0.0, -70.0), 60.0],
		[Vector3(-90.0, 0.0, 40.0), 42.0], [Vector3(95.0, 0.0, 55.0), 54.0],
		[Vector3(-40.0, 0.0, -110.0), 66.0], [Vector3(45.0, 0.0, 110.0), 45.0],
	]
	var roof_mat := _standard_material(Color(0.30, 0.27, 0.25), 0.95, 0.0)
	var shop_mat := StandardMaterial3D.new()
	shop_mat.albedo_color = Color(1.0, 0.82, 0.50)
	shop_mat.emission_enabled = true
	shop_mat.emission = Color(1.0, 0.72, 0.38)
	shop_mat.emission_energy_multiplier = 1.6
	shop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(spots.size()):
		var pos: Vector3 = spots[i][0]
		var height: float = spots[i][1]
		# Фасади шишагӣ: панелҳои шиша бо чорчӯбаи металлӣ; ҳар панел
		# каме дигарранг аст, то акс зинда шавад. Emission — ҳуҷраҳои равшан
		var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		var emit := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		var tint: Color = glass_tints[i % glass_tints.size()]
		img.fill(Color(0.55, 0.60, 0.65)) # чорчӯбаи металлӣ байни панелҳо
		emit.fill(Color.BLACK)
		var rng := RandomNumberGenerator.new()
		rng.seed = 42 + i * 17
		for floor_i in range(24):
			for col in range(8):
				var lit: bool = rng.randf() < 0.07
				var rect := Rect2i(1 + col * 16, 1 + floor_i * 10, 14, 8)
				var pane: Color = tint.lightened(rng.randf_range(-0.10, 0.14))
				# Панелҳои боло равшантар — акси осмони кабуд, поён ториктар
				pane = pane.lerp(Color(0.75, 0.85, 0.95), 0.35 * (1.0 - float(floor_i) / 24.0))
				img.fill_rect(rect, Color(0.85, 0.58, 0.28) if lit else pane)
				if lit:
					emit.fill_rect(rect, Color(1.0, 0.78, 0.42))
		var tower := MeshInstance3D.new()
		tower.name = "Tower%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(22.0, height, 22.0)
		tower.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_texture = ImageTexture.create_from_image(emit)
		mat.emission_energy_multiplier = 0.7
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY # ADD дар Compatibility фаса­дро сафед мекунад
		# Оина: металлики баланд + roughness паст = акси осмон ва офтоб
		mat.metallic = 0.90
		mat.metallic_specular = 1.0
		mat.roughness = 0.08
		# BoxMesh UV ҳар рӯйро 1/3x1/2-и текстура медиҳад — пурра такрор мекунем
		mat.texture_repeat = 1 # TEXTURE_REPEAT_ENABLED
		mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
		tower.material_override = mat
		var gy: float = _get_ground_height(pos, 0.0) if map_loaded else 0.0
		tower.position = Vector3(pos.x, gy + height * 0.5, pos.z)
		# Фасади пеш (-Z) ба маркази шаҳр нигоҳ кунад, то лавҳа дида шавад
		tower.rotation.y = atan2(pos.x, pos.z)
		add_child(tower)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = box.size
		shape.shape = col
		body.add_child(shape)
		tower.add_child(body)
		# Бом: плитаи торик + қуттии лифт (тиреза дар бом безеб буд)
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(23.0, 0.7, 23.0)
		roof.mesh = roof_mesh
		roof.material_override = roof_mat
		roof.position.y = height * 0.5 + 0.35
		tower.add_child(roof)
		var lift := MeshInstance3D.new()
		var lift_mesh := BoxMesh.new()
		lift_mesh.size = Vector3(5.0, 2.6, 5.0)
		lift.mesh = lift_mesh
		lift.material_override = roof_mat
		lift.position = Vector3(4.0, height * 0.5 + 1.3, 3.0)
		tower.add_child(lift)
		# Ҳалқаи равшан дар тоҷи манора, мисли манораҳои GTA V
		var crown := MeshInstance3D.new()
		var crown_mesh := BoxMesh.new()
		crown_mesh.size = Vector3(22.6, 0.45, 22.6)
		crown.mesh = crown_mesh
		var crown_mat := StandardMaterial3D.new()
		crown_mat.albedo_color = sign_colors[i % sign_colors.size()]
		crown_mat.emission_enabled = true
		crown_mat.emission = sign_colors[i % sign_colors.size()]
		crown_mat.emission_energy_multiplier = 2.2
		crown_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		crown.material_override = crown_mat
		crown.position.y = height * 0.5 - 0.4
		tower.add_child(crown)
		# Мағоза дар ошёнаи якум: шишаи равшан + соябон
		var shop := MeshInstance3D.new()
		var shop_mesh := BoxMesh.new()
		shop_mesh.size = Vector3(16.0, 3.2, 0.3)
		shop.mesh = shop_mesh
		shop.material_override = shop_mat
		shop.position = Vector3(0.0, -height * 0.5 + 1.7, -11.1)
		tower.add_child(shop)
		var awning := MeshInstance3D.new()
		var awning_mesh := BoxMesh.new()
		awning_mesh.size = Vector3(17.0, 0.25, 2.2)
		awning.mesh = awning_mesh
		awning.material_override = _standard_material(sign_colors[i % sign_colors.size()].darkened(0.25), 0.8, 0.0)
		awning.position = Vector3(0.0, -height * 0.5 + 3.6, -11.9)
		tower.add_child(awning)
		# Лавҳаи равшан дар фасад
		var sign := Label3D.new()
		sign.name = "Sign%d" % i
		sign.text = sign_texts[i % sign_texts.size()]
		sign.font_size = 160
		sign.pixel_size = 0.02
		sign.modulate = sign_colors[i % sign_colors.size()]
		sign.outline_size = 24
		sign.outline_modulate = Color(0.05, 0.05, 0.08)
		sign.shaded = false
		sign.no_depth_test = false
		sign.position = Vector3(0.0, height * 0.28, -11.3)
		sign.rotation.y = PI
		tower.add_child(sign)

func _create_traffic_lights(map_loaded: bool) -> void:
	# Светофорҳо дар роҳи ҳақиқӣ: нуқтаи роҳи наздиктарин ба марказро меёбем
	var centre := Vector3.ZERO
	if map_loaded:
		await get_tree().physics_frame
		var world: World3D = get_world_3d()
		var best_dist: float = 1e9
		for gx in range(-200, 201, 8):
			for gz in range(-200, 201, 8):
				var probe := Vector3(float(gx), 2.0, float(gz))
				if WorldUtil.is_road(world, probe):
					var d: float = probe.length()
					if d < best_dist:
						best_dist = d
						centre = Vector3(probe.x, 0.0, probe.z)
	var spots: Array = [
		[centre + Vector3(7.0, 0.0, 7.0), 0.0, 0.0],
		[centre + Vector3(-7.0, 0.0, -7.0), PI, 0.0],
		[centre + Vector3(7.0, 0.0, -7.0), -PI * 0.5, 8.0],
		[centre + Vector3(-7.0, 0.0, 7.0), PI * 0.5, 8.0],
	]
	for i in range(spots.size()):
		var light: Node3D = TrafficLightScript.new()
		light.name = "TrafficLight%d" % i
		light.position = spots[i][0]
		if map_loaded:
			light.position.y = _get_ground_height(light.position, 0.0)
		light.rotation.y = spots[i][1]
		light.set("phase_offset", spots[i][2])
		add_child(light)

func _create_pedestrians(map_loaded: bool) -> void:
	var ped_spawns: Array[Vector3] = []
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var radius: float = 12.0 + 9.0 * float(i % 5)
		ped_spawns.append(Vector3(cos(angle) * radius, 0.5, sin(angle) * radius))
	for i in range(ped_spawns.size()):
		var ped: CharacterBody3D = PedestrianScript.new()
		ped.name = "Pedestrian%d" % i
		ped.position = ped_spawns[i]
		if map_loaded:
			ped.position.y = _get_ground_height(ped.position, ped.position.y) + 0.9
		add_child(ped)

func _create_enemies(map_loaded: bool) -> void:
	var enemy_spawns: Array[Vector3] = [
		Vector3(16.0, 0.5, 30.0),
		Vector3(-18.0, 0.5, 35.0),
		Vector3(20.0, 0.5, -28.0),
		Vector3(-22.0, 0.5, -35.0),
	]
	for i in range(enemy_spawns.size()):
		var enemy: CharacterBody3D = EnemyScript.new()
		enemy.name = "Enemy%d" % i
		enemy.position = enemy_spawns[i]
		if map_loaded:
			enemy.position.y = _get_ground_height(enemy.position, enemy.position.y) + 0.9
		add_child(enemy)

func _create_street_lamps_and_markings(map_loaded: bool) -> void:
	# Чароғҳои кӯча дар канори роҳи ҳақиқӣ + хатҳои сафеди роҳ (мисли GTA)
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var pole_mat := _standard_material(Color(0.22, 0.24, 0.27), 0.6, 0.4)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.85, 0.55)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.78, 0.42)
	head_mat.emission_energy_multiplier = 3.5
	head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dash_mat := _standard_material(Color(0.92, 0.90, 0.82), 0.85, 0.0)
	var lamps: int = 0
	var dashes: int = 0
	for gx in range(-240, 241, 16):
		for gz in range(-240, 241, 16):
			var probe := Vector3(float(gx), 2.0, float(gz))
			if not WorldUtil.is_road(world, probe):
				continue
			var dir: Vector3 = WorldUtil.road_direction(world, probe)
			var side := Vector3(-dir.z, 0.0, dir.x)
			# Хати роҳ дар мобайни асфалти торик
			if dashes < 220 and WorldUtil.is_road(world, probe + side * 2.5) and WorldUtil.is_road(world, probe - side * 2.5):
				var dash := MeshInstance3D.new()
				dash.name = "RoadDash%d" % dashes
				var db := BoxMesh.new()
				db.size = Vector3(0.18, 0.02, 3.0)
				dash.mesh = db
				dash.material_override = dash_mat
				dash.position = Vector3(probe.x, _get_ground_height(probe, 0.0) + 0.04, probe.z)
				dash.rotation.y = atan2(dir.x, dir.z)
				add_child(dash)
				dashes += 1
			# Чароғ: дар канор, на дар роҳ; танҳо ҳар дуюм нуқта
			if lamps >= 48 or (gx / 16 + gz / 16) % 2 != 0:
				continue
			var spot: Vector3 = probe + side * 6.5
			if WorldUtil.is_road(world, spot):
				spot = probe - side * 6.5
				if WorldUtil.is_road(world, spot):
					continue
			var lamp := Node3D.new()
			lamp.name = "StreetLamp%d" % lamps
			lamp.position = Vector3(spot.x, _get_ground_height(spot, 0.0), spot.z)
			lamp.look_at_from_position(lamp.position, Vector3(probe.x, lamp.position.y, probe.z), Vector3.UP)
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.11
			pole_mesh.height = 6.0
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position.y = 3.0
			lamp.add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(0.07, 0.07, 1.4)
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(0.0, 5.95, -0.65)
			lamp.add_child(arm)
			var head := MeshInstance3D.new()
			var head_mesh := BoxMesh.new()
			head_mesh.size = Vector3(0.26, 0.10, 0.65)
			head.mesh = head_mesh
			head.material_override = head_mat
			head.position = Vector3(0.0, 5.90, -1.30)
			lamp.add_child(head)
			add_child(lamp)
			lamps += 1
	print("LAMPS ", lamps, " DASHES ", dashes)

func _create_box_city(map_loaded: bool) -> void:
	# «Boxes become a whole city»: маҳаллаи зичи биноҳои гуногунбаландӣ дар
	# ҷойҳои холии атрофи марказ. Ҷой танҳо вақте гирифта мешавад, ки марказ ва
	# чор кунҷ на роҳ бошанд ва замин ҳамвор бошад (бинои харита боло набошад) —
	# роҳҳои ҳақиқӣ банд намешаванд, байни биноҳо кӯча мемонад.
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var wall_colors: Array[Color] = [Color(0.94, 0.88, 0.76), Color(0.88, 0.74, 0.60),
		Color(0.80, 0.86, 0.92), Color(0.90, 0.80, 0.74), Color(0.84, 0.88, 0.78), Color(0.92, 0.84, 0.66)]
	# 6 маводи фасад муштарак — барои телефон сабук
	var facade_mats: Array[StandardMaterial3D] = []
	for m in range(wall_colors.size()):
		var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		var emit := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		img.fill(wall_colors[m])
		emit.fill(Color.BLACK)
		var frng := RandomNumberGenerator.new()
		frng.seed = 900 + m * 31
		for floor_i in range(16):
			for col in range(6):
				var lit: bool = frng.randf() < 0.16
				var rect := Rect2i(8 + col * 20, 8 + floor_i * 15, 12, 9)
				img.fill_rect(Rect2i(rect.position.x - 1, rect.position.y - 1, 14, 11), Color(0.35, 0.33, 0.30))
				img.fill_rect(rect, Color(0.98, 0.82, 0.48) if lit else Color(0.38, 0.52, 0.66))
				if lit:
					emit.fill_rect(rect, Color(1.0, 0.78, 0.42))
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_texture = ImageTexture.create_from_image(emit)
		mat.emission_energy_multiplier = 1.3
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.roughness = 0.85
		mat.texture_repeat = 1
		mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
		facade_mats.append(mat)
	var roof_mat := _standard_material(Color(0.32, 0.29, 0.27), 0.95, 0.0)
	var pad_mat := _standard_material(Color(0.52, 0.50, 0.46), 0.95, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var tower_spots: Array[Vector3] = [Vector3(-70, 0, -60), Vector3(80, 0, -70), Vector3(-90, 0, 40),
		Vector3(95, 0, 55), Vector3(-40, 0, -110), Vector3(45, 0, 110)]
	var placed: int = 0
	var cells: Array = []
	for gx in range(-340, 341, 34):
		for gz in range(-340, 341, 34):
			cells.append(Vector2i(gx, gz))
	for si in range(cells.size() - 1, 0, -1):
		var sj: int = rng.randi_range(0, si)
		var tmp: Vector2i = cells[si]
		cells[si] = cells[sj]
		cells[sj] = tmp
	for cell in cells:
		if true:
			var gx: int = cell.x
			var gz: int = cell.y
			if placed >= 80:
				break
			var centre := Vector3(float(gx) + rng.randf_range(-3.0, 3.0), 0.0, float(gz) + rng.randf_range(-3.0, 3.0))
			var dist: float = Vector2(centre.x, centre.z).length()
			if dist < 130.0 or dist > 350.0:
				continue
			var near_tower: bool = false
			for t in tower_spots:
				if Vector2(centre.x - t.x, centre.z - t.z).length() < 34.0:
					near_tower = true
			if near_tower:
				continue
			var w: float = rng.randf_range(15.0, 23.0)
			var d: float = rng.randf_range(15.0, 23.0)
			# Санҷиш: марказ + кунҷҳо на роҳ, замин ҳамвор (бинои мавҷуда нест)
			var clear: bool = true
			var probes: Array[Vector3] = [centre,
				centre + Vector3(w * 0.5, 0, d * 0.5), centre + Vector3(-w * 0.5, 0, d * 0.5),
				centre + Vector3(w * 0.5, 0, -d * 0.5), centre + Vector3(-w * 0.5, 0, -d * 0.5)]
			for p in probes:
				if WorldUtil.is_road(world, Vector3(p.x, 2.0, p.z)):
					clear = false
					break
				var gy: float = _get_ground_height(p, 99.0)
				if gy > 1.6 or gy < -1.0:
					clear = false
					break
			if not clear:
				continue
			# Баландӣ: назди марказ баландтар, мисли GTA
			var height: float = clampf(rng.randf_range(14.0, 30.0) + (350.0 - dist) * 0.07, 12.0, 52.0)
			var gy0: float = _get_ground_height(centre, 0.0)
			var building := MeshInstance3D.new()
			building.name = "BoxCity%d" % placed
			var box := BoxMesh.new()
			box.size = Vector3(w, height, d)
			building.mesh = box
			building.material_override = facade_mats[placed % facade_mats.size()]
			building.position = Vector3(centre.x, gy0 + height * 0.5, centre.z)
			building.rotation.y = float(rng.randi_range(0, 3)) * PI * 0.5
			add_child(building)
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var col := BoxShape3D.new()
			col.size = box.size
			shape.shape = col
			body.add_child(shape)
			building.add_child(body)
			var roof := MeshInstance3D.new()
			var roof_mesh := BoxMesh.new()
			roof_mesh.size = Vector3(w + 0.8, 0.6, d + 0.8)
			roof.mesh = roof_mesh
			roof.material_override = roof_mat
			roof.position.y = height * 0.5 + 0.3
			building.add_child(roof)
			# Пайраҳаи атрофи бино (тротуар)
			var pad := MeshInstance3D.new()
			var pad_mesh := BoxMesh.new()
			pad_mesh.size = Vector3(w + 5.0, 0.08, d + 5.0)
			pad.mesh = pad_mesh
			pad.material_override = pad_mat
			pad.position.y = -height * 0.5 + 0.04
			building.add_child(pad)
			placed += 1
	print("BOXCITY ", placed)
