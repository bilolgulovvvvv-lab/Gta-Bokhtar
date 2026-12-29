extends RefCounted
class_name MercedesCLS63

# Mercedes-Benz CLS63 AMG — модел аз қисмҳо сохта мешавад (бе файли GLB)
# Пеш = +Z, дарозӣ 4.2 м, паҳноӣ 1.9 м

static func _mat(color: Color, metallic: float, roughness: float, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.6
	return m

static func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)

static func _cyl_x(parent: Node3D, pos: Vector3, radius: float, length: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 28
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees.z = 90.0
	mi.material_override = mat
	parent.add_child(mi)

static func build(parent: Node3D) -> void:
	var paint := _mat(Color(0.02, 0.02, 0.025), 0.85, 0.28)
	var glass := _mat(Color(0.05, 0.10, 0.16), 0.9, 0.08)
	var chrome := _mat(Color(0.85, 0.87, 0.90), 1.0, 0.15)
	var black := _mat(Color(0.01, 0.01, 0.01), 0.2, 0.7)
	var tire := _mat(Color(0.015, 0.015, 0.015), 0.0, 0.95)
	var rim := _mat(Color(0.55, 0.57, 0.60), 1.0, 0.3)
	var head := _mat(Color(0.9, 0.95, 1.0), 0.4, 0.1, Color(0.7, 0.85, 1.0))
	var tail := _mat(Color(0.6, 0.0, 0.02), 0.3, 0.2, Color(0.8, 0.02, 0.03))
	var plate := _mat(Color(0.95, 0.95, 0.95), 0.0, 0.5)

	# Баданаи асосӣ
	_box(parent, Vector3(0, 0.55, 0), Vector3(1.84, 0.62, 4.15), paint)
	_box(parent, Vector3(0, 0.86, 1.45), Vector3(1.70, 0.10, 1.25), paint, Vector3(0.10, 0, 0)) # капот
	_box(parent, Vector3(0, 0.93, -1.70), Vector3(1.72, 0.09, 0.85), paint, Vector3(-0.05, 0, 0)) # багажник
	_box(parent, Vector3(0, 0.38, 2.08), Vector3(1.86, 0.34, 0.18), paint) # бампери пеш
	_box(parent, Vector3(0, 0.34, -2.10), Vector3(1.80, 0.30, 0.14), black) # диффузор
	_box(parent, Vector3(0, 0.99, -2.05), Vector3(1.55, 0.05, 0.22), paint, Vector3(-0.12, 0, 0)) # спойлер

	# Кабинаи купе (шиша) + бом
	_box(parent, Vector3(0, 1.12, -0.25), Vector3(1.58, 0.48, 2.30), glass)
	_box(parent, Vector3(0, 1.18, 0.78), Vector3(1.50, 0.42, 0.55), glass, Vector3(0.55, 0, 0)) # шишаи пеш
	_box(parent, Vector3(0, 1.16, -1.28), Vector3(1.48, 0.40, 0.55), glass, Vector3(-0.55, 0, 0)) # шишаи қафо
	_box(parent, Vector3(0, 1.385, -0.25), Vector3(1.30, 0.05, 1.15), paint)

	for sx in [-1.0, 1.0]:
		_box(parent, Vector3(sx * 0.80, 0.90, -0.20), Vector3(0.03, 0.05, 2.30), chrome)
		_box(parent, Vector3(sx * 0.93, 0.42, 0), Vector3(0.06, 0.16, 2.55), black)
		_box(parent, Vector3(sx * 0.93, 0.78, 0.55), Vector3(0.04, 0.05, 0.28), chrome)
		_box(parent, Vector3(sx * 0.93, 0.80, -0.55), Vector3(0.04, 0.05, 0.28), chrome)
		_box(parent, Vector3(sx * 0.98, 1.02, 0.82), Vector3(0.22, 0.11, 0.13), paint) # оина
		_box(parent, Vector3(sx * 0.62, 0.36, 2.17), Vector3(0.55, 0.22, 0.04), black) # ҳавоқабул
		_box(parent, Vector3(sx * 0.68, 0.72, 2.10), Vector3(0.48, 0.11, 0.10), head, Vector3(0, -sx * 0.18, 0)) # фара
	for sx in [-0.68, -0.50, 0.50, 0.68]:
		_box(parent, Vector3(sx, 0.30, -2.19), Vector3(0.13, 0.09, 0.06), chrome) # глушител

	# Решёткаи Panamericana + ситора
	_box(parent, Vector3(0, 0.66, 2.13), Vector3(1.05, 0.30, 0.06), black)
	for i in range(-6, 7):
		_box(parent, Vector3(i * 0.075, 0.66, 2.17), Vector3(0.028, 0.27, 0.02), chrome)
	_cyl_x(parent, Vector3(0, 0.66, 2.20), 0.085, 0.03, chrome)

	_box(parent, Vector3(0, 0.82, -2.13), Vector3(1.70, 0.10, 0.05), tail) # чароғи қафо
	_box(parent, Vector3(0, 0.48, 2.18), Vector3(0.52, 0.13, 0.02), plate)
	_box(parent, Vector3(0, 0.62, -2.17), Vector3(0.52, 0.13, 0.02), plate)

	# Чархҳо: шина + диски AMG
	for wx in [-0.93, 0.93]:
		for wz in [1.35, -1.35]:
			_cyl_x(parent, Vector3(wx, 0.39, wz), 0.39, 0.26, tire)
			_cyl_x(parent, Vector3(wx, 0.39, wz), 0.255, 0.27, rim)
			_cyl_x(parent, Vector3(wx, 0.39, wz), 0.07, 0.29, black)
			for k in range(5):
				var a := TAU * float(k) / 5.0
				_box(parent, Vector3(wx, 0.39 + 0.15 * cos(a), wz + 0.15 * sin(a)),
					Vector3(0.28, 0.30, 0.07), black, Vector3(-a, 0, 0))
