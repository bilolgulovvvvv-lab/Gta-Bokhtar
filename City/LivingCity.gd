extends Node3D
# Шаҳри зинда: паррандаҳо дар осмон, кабӯтарҳо дар тротуар,
# парчамҳои Тоҷикистон дар канори хиёбон (мисли чароғ, роҳро намебандад).

var _birds: Array[Dictionary] = []
var _flags: Array[Dictionary] = []
var _pigeons: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	name = "LivingCity"
	_build_flags()
	_build_birds()
	_build_pigeons()
	print("LIVING_CITY flags=", _flags.size(), " birds=", _birds.size(), " pigeons=", _pigeons.size())

func _mat(color: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_flags() -> void:
	# Сутунҳо дар канори берунии тротуар, фасад ба хиёбон; дар асфалт не.
	var spots: Array[Vector3] = []
	for z in [-2.0, -30.0, -66.0, 30.0]:
		spots.append(Vector3(19.6, 0.0, z))
		spots.append(Vector3(32.4, 0.0, z - 14.0))
	var pole_mat := _mat(Color(0.75, 0.77, 0.80), 0.35)
	pole_mat.metallic = 0.7
	for i in range(spots.size()):
		var root := Node3D.new()
		root.name = "TajikFlag%d" % i
		root.position = spots[i]
		# Парчам ба тарафи хиёбон кушода мешавад.
		var dir: float = 1.0 if spots[i].x < 26.0 else -1.0
		add_child(root)
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.07
		cyl.height = 7.0
		cyl.material = pole_mat
		pole.mesh = cyl
		pole.position = Vector3(0.0, 3.5, 0.0)
		root.add_child(pole)
		_box(root, Vector3(0.0, 0.18, 0.0), Vector3(0.55, 0.36, 0.55), Color(0.55, 0.53, 0.50))
		# Парчам: сурх / сафед / сабз, дар меҳвари сутун меҷунбад.
		var cloth := Node3D.new()
		cloth.name = "FlagCloth"
		cloth.position = Vector3(0.0, 6.55, 0.0)
		root.add_child(cloth)
		_box(cloth, Vector3(dir * 0.85, 0.28, 0.0), Vector3(1.7, 0.30, 0.03), Color(0.80, 0.10, 0.12))
		_box(cloth, Vector3(dir * 0.85, -0.02, 0.0), Vector3(1.7, 0.30, 0.03), Color(0.96, 0.96, 0.94))
		_box(cloth, Vector3(dir * 0.85, -0.32, 0.0), Vector3(1.7, 0.30, 0.03), Color(0.05, 0.45, 0.22))
		_box(cloth, Vector3(dir * 0.85, -0.02, 0.025), Vector3(0.22, 0.22, 0.01), Color(0.95, 0.78, 0.10))
		_flags.append({"cloth": cloth, "phase": float(i) * 0.9, "dir": dir})

func _build_birds() -> void:
	# Се тӯда: болои хиёбон ва манораҳо давр мезананд.
	var flocks: Array[Dictionary] = [
		{"centre": Vector3(26.0, 30.0, -48.0), "radius": 20.0, "count": 9, "speed": 0.22},
		{"centre": Vector3(-30.0, 38.0, -70.0), "radius": 26.0, "count": 7, "speed": -0.17},
		{"centre": Vector3(70.0, 34.0, 20.0), "radius": 22.0, "count": 7, "speed": 0.19},
	]
	var body_mat := _mat(Color(0.16, 0.17, 0.20))
	var wing_mat := _mat(Color(0.25, 0.27, 0.32))
	for f in flocks:
		for i in range(int(f["count"])):
			var bird := Node3D.new()
			bird.name = "Bird"
			add_child(bird)
			var body := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.16
			sphere.height = 0.32
			sphere.material = body_mat
			body.mesh = sphere
			body.scale = Vector3(0.8, 0.7, 1.9)
			bird.add_child(body)
			var wings: Array[MeshInstance3D] = []
			for side in [-1.0, 1.0]:
				var wing := MeshInstance3D.new()
				var wm := BoxMesh.new()
				wm.size = Vector3(0.95, 0.03, 0.34)
				wm.material = wing_mat
				wing.mesh = wm
				wing.position = Vector3(side * 0.52, 0.05, 0.0)
				bird.add_child(wing)
				wings.append(wing)
			_birds.append({
				"node": bird, "wings": wings, "centre": f["centre"],
				"radius": float(f["radius"]) + float(i % 3) * 2.5,
				"speed": float(f["speed"]), "phase": float(i) * TAU / float(f["count"]),
				"bob": 1.2 + float(i % 4) * 0.5,
			})

func _build_pigeons() -> void:
	# Кабӯтарҳо дар тротуари хиёбон мегарданд ва дон меҷӯянд.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	for i in range(10):
		var pigeon := Node3D.new()
		pigeon.name = "Pigeon"
		var home := Vector3(20.6 + rng.randf_range(-0.7, 0.7), 0.10, 4.0 - float(i) * 3.1)
		if i >= 5:
			home = Vector3(31.4 + rng.randf_range(-0.7, 0.7), 0.10, -8.0 - float(i - 5) * 3.4)
		pigeon.position = home
		add_child(pigeon)
		var grey := Color(0.55, 0.57, 0.62) if i % 3 != 0 else Color(0.88, 0.88, 0.86)
		var body := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.11
		sphere.height = 0.22
		sphere.material = _mat(grey)
		body.mesh = sphere
		body.position = Vector3(0.0, 0.16, 0.0)
		body.scale = Vector3(0.85, 0.85, 1.35)
		pigeon.add_child(body)
		var head := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.065
		hs.height = 0.13
		hs.material = _mat(Color(0.20, 0.35, 0.38))
		head.mesh = hs
		head.position = Vector3(0.0, 0.27, -0.14)
		pigeon.add_child(head)
		_box(pigeon, Vector3(0.0, 0.18, 0.19), Vector3(0.10, 0.02, 0.16), grey.darkened(0.25))
		_pigeons.append({"node": pigeon, "head": head, "home": home, "phase": rng.randf() * TAU})

func _process(delta: float) -> void:
	_time += delta
	for f in _flags:
		var cloth := f["cloth"] as Node3D
		var ph: float = float(f["phase"])
		cloth.rotation.y = sin(_time * 1.6 + ph) * 0.28
		cloth.rotation.z = sin(_time * 2.3 + ph) * 0.06 * float(f["dir"])
	for b in _birds:
		var bird := b["node"] as Node3D
		var ang: float = float(b["phase"]) + _time * float(b["speed"])
		var centre := b["centre"] as Vector3
		var r: float = float(b["radius"])
		bird.position = centre + Vector3(cos(ang) * r, sin(_time * 0.9 + float(b["phase"])) * float(b["bob"]), sin(ang) * r)
		var ahead := centre + Vector3(cos(ang + 0.05 * signf(float(b["speed"]))) * r, bird.position.y - centre.y, sin(ang + 0.05 * signf(float(b["speed"]))) * r)
		if bird.position.distance_squared_to(ahead) > 0.0001:
			bird.look_at(ahead, Vector3.UP)
		var flap: float = sin(_time * 9.0 + float(b["phase"]) * 3.0) * 0.65
		var wings: Array = b["wings"]
		(wings[0] as MeshInstance3D).rotation.z = flap
		(wings[1] as MeshInstance3D).rotation.z = -flap
	for p in _pigeons:
		var pigeon := p["node"] as Node3D
		var ph2: float = float(p["phase"])
		var home := p["home"] as Vector3
		pigeon.position = home + Vector3(sin(_time * 0.35 + ph2) * 0.9, 0.0, cos(_time * 0.27 + ph2) * 1.1)
		pigeon.rotation.y = sin(_time * 0.35 + ph2) * 1.4
		# Сарашро поён карда дон меҷӯяд.
		var peck: float = maxf(sin(_time * 2.2 + ph2 * 2.0), 0.0)
		(p["head"] as MeshInstance3D).position = Vector3(0.0, 0.27 - peck * 0.10, -0.14 - peck * 0.05)
