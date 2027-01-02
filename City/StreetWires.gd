extends Node3D
class_name StreetWires

# GTA-BOKHTAR
# City/StreetWires.gd
# Муҳити шаҳр (рӯйхати ҳатмии Geniye, банди 4): сутунҳои бетонӣ ва
# симҳои овезон болои кӯчаҳо — мисли Бохтари ҳақиқӣ. Сутунҳо паси
# тротуар (дар роҳ/тротуар не), симҳо 7 м боло, бо овези табиӣ.
# Ҳама MultiMesh — барои телефон сабук (3 draw call).

const POLE_HEIGHT: float = 7.6
const WIRE_HEIGHT: float = 7.25
const SAG: float = 0.65
const SPAN: float = 28.0
const SEGMENTS: int = 8

var _poles: Array[Vector3] = [] # ҷойи сутун (x, 0, z)
var _pole_along_x: Array[bool] = [] # кӯча ба самти X меравад?
var _wire_segments: Array = [] # [Vector3 a, Vector3 b]

func _ready() -> void:
	name = "StreetWires"
	# Хиёбони марказӣ x=26, ҳар ду тараф паси тротуар
	for side in [-1.0, 1.0]:
		_add_line(Vector3(26.0 + side * 7.9, 0.0, -118.0), Vector3(26.0 + side * 7.9, 0.0, 104.0), false)
	# Кӯчаи ғарбӣ x=-30 ва шарқӣ x=82 (як тараф)
	_add_line(Vector3(-37.9, 0.0, -104.0), Vector3(-37.9, 0.0, 96.0), false)
	_add_line(Vector3(89.9, 0.0, -104.0), Vector3(89.9, 0.0, 96.0), false)
	# Кӯчаи кундаланг z=-16, ҳар ду тараф
	for side in [-1.0, 1.0]:
		_add_line(Vector3(-78.0, 0.0, -16.0 + side * 7.9), Vector3(74.0, 0.0, -16.0 + side * 7.9), true)
	# Дубай: хиёбони асосӣ x=620
	for side in [-1.0, 1.0]:
		_add_line(Vector3(620.0 + side * 7.9, 0.0, -70.0), Vector3(620.0 + side * 7.9, 0.0, 70.0), false)
	_build_multimeshes()
	print("STREET_WIRES poles ", _poles.size(), " segments ", _wire_segments.size())

# Хатти сутунҳо аз a то b; байни ҳар ҷуфт 3 сим бо овез
func _add_line(a: Vector3, b: Vector3, along_x: bool) -> void:
	var length: float = a.distance_to(b)
	var count: int = int(length / SPAN) + 1
	var prev: Array[Vector3] = []
	for i in range(count + 1):
		var t: float = float(i) / float(count)
		var pos: Vector3 = a.lerp(b, t)
		if _on_cross_road(pos, along_x): # сутун дар роҳ набошад
			prev = []
			continue
		_poles.append(pos)
		_pole_along_x.append(along_x)
		# 3 нуқтаи пайвасти сим дар чорчӯба (кӯндаланг ба кӯча)
		var cross: Vector3 = Vector3(0.0, 0.0, 0.65) if along_x else Vector3(0.65, 0.0, 0.0)
		var tops: Array[Vector3] = [
			pos - cross + Vector3(0.0, WIRE_HEIGHT, 0.0),
			pos + Vector3(0.0, WIRE_HEIGHT + 0.28, 0.0),
			pos + cross + Vector3(0.0, WIRE_HEIGHT, 0.0),
		]
		if not prev.is_empty():
			for w in range(3):
				_add_sagging_wire(prev[w], tops[w])
		prev = tops

func _add_sagging_wire(a: Vector3, b: Vector3) -> void:
	var prev: Vector3 = a
	for i in range(1, SEGMENTS + 1):
		var t: float = float(i) / float(SEGMENTS)
		var p: Vector3 = a.lerp(b, t)
		p.y -= SAG * 4.0 * t * (1.0 - t) # параболаи овез
		_wire_segments.append([prev, p])
		prev = p

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _build_multimeshes() -> void:
	# Сутунҳои бетонӣ
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.14
	pole_mesh.bottom_radius = 0.20
	pole_mesh.height = POLE_HEIGHT
	pole_mesh.radial_segments = 8
	var pole_mm := MultiMesh.new()
	pole_mm.transform_format = MultiMesh.TRANSFORM_3D
	pole_mm.mesh = pole_mesh
	pole_mm.instance_count = _poles.size()
	for i in range(_poles.size()):
		var p: Vector3 = _poles[i]
		pole_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, POLE_HEIGHT * 0.5, p.z)))
	var pole_inst := MultiMeshInstance3D.new()
	pole_inst.name = "WirePoles"
	pole_inst.multimesh = pole_mm
	pole_inst.material_override = _material(Color(0.62, 0.60, 0.56), 0.9)
	pole_inst.visibility_range_end = 320.0
	add_child(pole_inst)
	# Чорчӯба (crossarm) болои ҳар сутун
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.7, 0.09, 0.09)
	var arm_mm := MultiMesh.new()
	arm_mm.transform_format = MultiMesh.TRANSFORM_3D
	arm_mm.mesh = arm_mesh
	arm_mm.instance_count = _poles.size()
	for i in range(_poles.size()):
		var p2: Vector3 = _poles[i]
		var basis := Basis(Vector3.UP, PI * 0.5) if _pole_along_x[i] else Basis.IDENTITY
		arm_mm.set_instance_transform(i, Transform3D(basis, Vector3(p2.x, WIRE_HEIGHT - 0.06, p2.z)))
	var arm_inst := MultiMeshInstance3D.new()
	arm_inst.name = "WireCrossarms"
	arm_inst.multimesh = arm_mm
	arm_inst.material_override = _material(Color(0.35, 0.30, 0.26), 0.85)
	arm_inst.visibility_range_end = 320.0
	add_child(arm_inst)
	# Симҳо: ҳар сегмент як силиндри борик
	var wire_mesh := CylinderMesh.new()
	wire_mesh.top_radius = 0.008
	wire_mesh.bottom_radius = 0.008
	wire_mesh.height = 1.0
	wire_mesh.radial_segments = 5
	var wire_mm := MultiMesh.new()
	wire_mm.transform_format = MultiMesh.TRANSFORM_3D
	wire_mm.mesh = wire_mesh
	wire_mm.instance_count = _wire_segments.size()
	for i in range(_wire_segments.size()):
		var a: Vector3 = _wire_segments[i][0]
		var b: Vector3 = _wire_segments[i][1]
		var dir: Vector3 = b - a
		var len: float = dir.length()
		var y_axis: Vector3 = dir / len
		var helper: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var x_axis: Vector3 = helper.cross(y_axis).normalized()
		var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
		var basis := Basis(x_axis, y_axis * len, z_axis)
		wire_mm.set_instance_transform(i, Transform3D(basis, (a + b) * 0.5))
	var wire_inst := MultiMeshInstance3D.new()
	wire_inst.name = "Wires"
	wire_inst.multimesh = wire_mm
	wire_inst.material_override = _material(Color(0.38, 0.38, 0.40), 0.6)
	wire_inst.visibility_range_end = 320.0
	wire_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire_inst)


func _on_cross_road(pos: Vector3, along_x: bool) -> bool:
	if along_x:
		for vx in [-86.0, -30.0, 26.0, 82.0]:
			if absf(pos.x - vx) < 4.6:
				return true
	else:
		for hz in [-124.0, -88.0, -52.0, -16.0, 12.0, 48.0, 84.0, 108.0]:
			if absf(pos.z - hz) < 4.6 and pos.x < 200.0:
				return true
		for gz in [-56.0, 0.0, 56.0]:
			if absf(pos.z - gz) < 8.0 and pos.x > 200.0:
				return true
	return false
