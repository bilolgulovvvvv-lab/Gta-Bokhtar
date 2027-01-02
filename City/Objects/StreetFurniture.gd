extends RefCounted
class_name StreetFurniture

# GTA-BOKHTAR
# City/Objects/StreetFurniture.gd
# Ашёи кӯча, ки бо код сохта мешаванд: нишастгоҳ (скамейка), қуттии партов,
# истгоҳи автобус ва лавҳаи маълумот. Ҳамаашон бархӯрд (collision) доранд.
# Самти "пеш"-и ҳар объект -Z аст: онро ба тарафи роҳ мегардонем.

static var _mats: Dictionary = {}

static func mat(key: String, color: Color, rough: float = 0.7, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m

static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segments: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	mi.mesh = cm
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func add_collision(root: Node3D, size: Vector3, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	shape.position = center
	body.add_child(shape)
	root.add_child(body)

# Нишастгоҳи чӯбӣ бо пояҳои оҳанӣ (мисли акси намуна)
static func make_bench() -> Node3D:
	var root := Node3D.new()
	root.name = "Bench"
	# Нишастгоҳи реалии GLB-и Geniye (park-bench): айнан худи модел,
	# рангу текстурааш бетағйир. Андозаи GLB 1.90x1.19x0.93, марказ дар
	# мобайн, пушт дар -Z; масштаб 0.8 ва гардиш PI то пеш -Z шавад ва
	# поён аниқ ба замин (y=0) бирасад.
	var bench_path := "res://City/Objects/park_bench.glb"
	if ResourceLoader.exists(bench_path):
		var packed := load(bench_path) as PackedScene
		if packed != null:
			var model := packed.instantiate() as Node3D
			if model != null:
				model.name = "ParkBenchGLB"
				model.scale = Vector3.ONE * 0.8
				model.rotation.y = PI
				model.position.y = 0.597 * 0.8
				root.add_child(model)
				add_collision(root, Vector3(1.52, 0.95, 0.74), Vector3(0.0, 0.48, 0.0))
				return root
	var wood := mat("wood", Color(0.40, 0.29, 0.19), 0.65)
	var iron := mat("iron", Color(0.08, 0.08, 0.09), 0.45, 0.6)
	for i in range(3):
		box(root, Vector3(1.8, 0.04, 0.12), Vector3(0.0, 0.45, -0.16 + i * 0.16), wood)
	for i in range(3):
		box(root, Vector3(1.8, 0.10, 0.03), Vector3(0.0, 0.62 + i * 0.13, 0.25), wood, Vector3(-0.18, 0.0, 0.0))
	for x in [-0.78, 0.78]:
		box(root, Vector3(0.05, 0.45, 0.05), Vector3(x, 0.22, -0.18), iron)
		box(root, Vector3(0.05, 0.9, 0.05), Vector3(x, 0.45, 0.24), iron)
		box(root, Vector3(0.05, 0.05, 0.5), Vector3(x, 0.42, 0.03), iron)
		box(root, Vector3(0.05, 0.04, 0.42), Vector3(x, 0.66, -0.02), iron)
	add_collision(root, Vector3(1.8, 0.9, 0.55), Vector3(0.0, 0.45, 0.04))
	return root

# Қуттии партови чӯбин (мудаввар) бо халтаи сиёҳ
static func make_trash_bin() -> Node3D:
	var root := Node3D.new()
	root.name = "TrashBin"
	var wood := mat("wood", Color(0.40, 0.29, 0.19), 0.65)
	var iron := mat("iron", Color(0.08, 0.08, 0.09), 0.45, 0.6)
	var bag := mat("bag", Color(0.03, 0.03, 0.03), 0.3)
	var slats: int = 12
	for i in range(slats):
		var a: float = TAU * float(i) / float(slats)
		var s := box(root, Vector3(0.09, 0.8, 0.03), Vector3(sin(a) * 0.27, 0.45, cos(a) * 0.27), wood)
		s.rotation.y = a
	for y in [0.15, 0.78]:
		cylinder(root, 0.29, 0.03, Vector3(0.0, y, 0.0), iron, 20)
	cylinder(root, 0.25, 0.04, Vector3(0.0, 0.84, 0.0), bag, 16)
	add_collision(root, Vector3(0.6, 0.9, 0.6), Vector3(0.0, 0.45, 0.0))
	return root

# Истгоҳи автобус: GLB-и реалии Geniye айнан (bus_stop.glb), лавҳаи тоҷикӣ
static func make_bus_stop(stop_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = "BusStop"
	if ResourceLoader.exists("res://City/Objects/bus_stop.glb"):
		var packed: PackedScene = load("res://City/Objects/bus_stop.glb")
		if packed != null:
			var model: Node3D = packed.instantiate()
			model.name = "BusStopGlb"
			# GLB bounds 1.92x1.77x1.16, марказ дар 0: баландӣ 2.6 м, поён аниқ ба замин
			var s: float = 2.6 / 1.771
			model.scale = Vector3.ONE * s
			model.position = Vector3(0.0, 0.878 * s, 0.0)
			root.add_child(model)
			var sign_mi := box(root, Vector3(2.3, 0.32, 0.05), Vector3(0.0, 2.28, -0.92), mat("stop_sign", Color(0.95, 0.95, 0.92), 0.5))
			sign_mi.name = "NameBoard"
			var lbl := Label3D.new()
			lbl.text = "АВТОБУС  •  " + stop_name
			lbl.font_size = 48
			lbl.pixel_size = 0.0030
			lbl.modulate = Color(0.05, 0.2, 0.45)
			lbl.position = Vector3(0.0, 2.28, -0.96)
			lbl.rotation.y = PI
			root.add_child(lbl)
			add_collision(root, Vector3(2.8, 2.6, 0.1), Vector3(0.0, 1.3, 0.8))
			return root
	var frame := mat("stop_frame", Color(0.75, 0.77, 0.80), 0.35, 0.7)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.65, 0.85, 0.95, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var roof := mat("stop_roof", Color(0.23, 0.26, 0.29), 0.4, 0.3)
	for x in [-1.9, 1.9]:
		for z in [-0.6, 0.6]:
			box(root, Vector3(0.08, 2.5, 0.08), Vector3(x, 1.25, z), frame)
	box(root, Vector3(4.1, 0.12, 1.6), Vector3(0.0, 2.55, 0.0), roof)
	box(root, Vector3(3.8, 2.1, 0.03), Vector3(0.0, 1.2, 0.62), glass)
	for x in [-1.9, 1.9]:
		box(root, Vector3(0.03, 2.1, 1.1), Vector3(x, 1.2, 0.05), glass)
	var bench := make_bench()
	bench.position = Vector3(0.0, 0.0, 0.25)
	root.add_child(bench)
	var sign_mi := box(root, Vector3(1.6, 0.35, 0.05), Vector3(0.0, 2.25, -0.78), mat("stop_sign", Color(0.95, 0.95, 0.92), 0.5))
	sign_mi.name = "NameBoard"
	var lbl := Label3D.new()
	lbl.text = "АВТОБУС  •  " + stop_name
	lbl.font_size = 48
	lbl.pixel_size = 0.004
	lbl.modulate = Color(0.05, 0.2, 0.45)
	lbl.position = Vector3(0.0, 2.25, -0.81)
	lbl.rotation.y = PI
	root.add_child(lbl)
	add_collision(root, Vector3(4.0, 2.5, 0.1), Vector3(0.0, 1.25, 0.62))
	return root

# Лавҳаи маълумот / реклама бо рӯшноӣ (шабона медурахшад)
static func make_info_board(title: String, text: String, color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "InfoBoard"
	var iron := mat("iron", Color(0.08, 0.08, 0.09), 0.45, 0.6)
	for x in [-0.55, 0.55]:
		box(root, Vector3(0.08, 2.4, 0.08), Vector3(x, 1.2, 0.0), iron)
	box(root, Vector3(1.4, 1.0, 0.12), Vector3(0.0, 1.9, 0.0), iron)
	box(root, Vector3(1.28, 0.88, 0.02), Vector3(0.0, 1.9, -0.07), mat("board_" + str(color.to_html()), color, 0.5, 0.0, 0.6))
	var t := Label3D.new()
	t.text = title
	t.font_size = 44
	t.pixel_size = 0.004
	t.outline_size = 8
	t.position = Vector3(0.0, 2.12, -0.09)
	t.rotation.y = PI
	root.add_child(t)
	var b := Label3D.new()
	b.text = text
	b.font_size = 30
	b.pixel_size = 0.004
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	b.width = 280.0
	b.position = Vector3(0.0, 1.8, -0.09)
	b.rotation.y = PI
	root.add_child(b)
	add_collision(root, Vector3(1.4, 2.4, 0.2), Vector3(0.0, 1.2, 0.0))
	return root
