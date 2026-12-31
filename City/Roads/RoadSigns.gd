extends RefCounted
class_name RoadSigns

# GTA-BOKHTAR
# City/Roads/RoadSigns.gd
# Аломатҳои роҳ (мисли ҚҲР-и Тоҷикистон / Венаи 1968):
# STOP (8-кунҷаи сурх), "Роҳ диҳед" (секунҷаи баръакс), маҳдудияти суръат (доираи сурх),
# "Гузаргоҳи пиёдагард" (мураббаи кабуд) ва "Самти ҳаракат" (доираи кабуд).
# Рӯи аломат ба -Z нигоҳ мекунад.

enum Kind { STOP, YIELD, SPEED, CROSSWALK, DIRECTION }

static func _pole(root: Node3D, height: float) -> void:
	var pole_mat := StreetFurniture.mat("sign_pole", Color(0.62, 0.64, 0.66), 0.4, 0.8)
	StreetFurniture.cylinder(root, 0.04, height, Vector3(0.0, height * 0.5, 0.0), pole_mat, 10)
	StreetFurniture.add_collision(root, Vector3(0.12, height, 0.12), Vector3(0.0, height * 0.5, 0.0))

static func _disc(root: Node3D, radius: float, y: float, z: float, color: Color, segments: int, key: String, spin: float = 0.0) -> MeshInstance3D:
	var mi := StreetFurniture.cylinder(root, radius, 0.02, Vector3(0.0, y, z), StreetFurniture.mat(key, color, 0.35, 0.0, 0.15), segments)
	# Цилиндрро ба рӯи аломат мегардонем (меҳвараш ба Z)
	# Аввал гирди меҳвари худаш (spin), баъд ба рӯ (X 90°). spin=0: кунҷ ба поён
	mi.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, spin)
	return mi

static func _label(root: Node3D, text: String, y: float, z: float, size: int, color: Color, outline: bool = false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 6 if outline else 0
	l.position = Vector3(0.0, y, z)
	l.rotation.y = PI
	root.add_child(l)

static func make_sign(kind: Kind, speed_limit: int = 50) -> Node3D:
	var root := Node3D.new()
	var y: float = 2.3
	_pole(root, 2.7)
	match kind:
		Kind.STOP:
			root.name = "SignStop"
			_disc(root, 0.40, y, -0.05, Color(0.95, 0.95, 0.95), 8, "s_white", PI / 8.0)
			_disc(root, 0.37, y, -0.07, Color(0.78, 0.06, 0.06), 8, "s_red", PI / 8.0)
			_label(root, "STOP", y, -0.09, 80, Color.WHITE)
		Kind.YIELD:
			root.name = "SignYield"
			# Секунҷаи баръакс: кунҷ ба поён
			_disc(root, 0.50, y, -0.05, Color(0.78, 0.06, 0.06), 3, "s_red", 0.0)
			_disc(root, 0.36, y, -0.07, Color(0.95, 0.95, 0.95), 3, "s_white", 0.0)
		Kind.SPEED:
			root.name = "SignSpeed%d" % speed_limit
			_disc(root, 0.32, y, -0.05, Color(0.78, 0.06, 0.06), 32, "s_red")
			_disc(root, 0.26, y, -0.07, Color(0.95, 0.95, 0.95), 32, "s_white")
			_label(root, str(speed_limit), y, -0.09, 90, Color(0.05, 0.05, 0.05))
		Kind.CROSSWALK:
			root.name = "SignCrosswalk"
			StreetFurniture.box(root, Vector3(0.6, 0.6, 0.02), Vector3(0.0, y, -0.05), StreetFurniture.mat("s_blue", Color(0.05, 0.32, 0.72), 0.35, 0.0, 0.15))
			_disc(root, 0.27, y + 0.03, -0.07, Color(0.95, 0.95, 0.95), 3, "s_white", PI)
			# Одамча (пиёдагард) ва зебра
			var black := StreetFurniture.mat("s_black", Color(0.05, 0.05, 0.05))
			StreetFurniture.cylinder(root, 0.025, 0.02, Vector3(0.0, y + 0.10, -0.085), black, 10).basis = Basis(Vector3.RIGHT, PI * 0.5)
			StreetFurniture.box(root, Vector3(0.03, 0.10, 0.01), Vector3(0.0, y + 0.02, -0.085), black)
			StreetFurniture.box(root, Vector3(0.025, 0.07, 0.01), Vector3(-0.025, y - 0.06, -0.085), black, Vector3(0, 0, 0.4))
			StreetFurniture.box(root, Vector3(0.025, 0.07, 0.01), Vector3(0.025, y - 0.06, -0.085), black, Vector3(0, 0, -0.4))
			for i in range(3):
				StreetFurniture.box(root, Vector3(0.05, 0.015, 0.01), Vector3(-0.07 + i * 0.07, y - 0.11, -0.085), black)
		Kind.DIRECTION:
			root.name = "SignDirection"
			_disc(root, 0.30, y, -0.05, Color(0.05, 0.32, 0.72), 32, "s_blue")
			# Тири сафед ба боло
			var white := StreetFurniture.mat("s_white", Color(0.95, 0.95, 0.95), 0.35, 0.0, 0.15)
			StreetFurniture.box(root, Vector3(0.07, 0.26, 0.01), Vector3(0.0, y - 0.05, -0.075), white)
			_disc(root, 0.13, y + 0.10, -0.075, Color(0.95, 0.95, 0.95), 3, "s_white", PI)
	return root
