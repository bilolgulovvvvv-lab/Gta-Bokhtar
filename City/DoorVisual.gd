extends RefCounted
# Дари реали: чӯб бо текстураи дона, панелҳои барҷаста,
# чорчӯбаи сангӣ, даста, петля, остона. Дар фасад меистад.

static var _wood_tex: ImageTexture
static var _stone_tex: ImageTexture

static func _wood() -> ImageTexture:
	if _wood_tex:
		return _wood_tex
	var img := Image.create(256, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 256:
			var grain := sin(float(x) * 0.55 + sin(float(y) * 0.012) * 6.0) * 0.5 + 0.5
			var streak := sin(float(x) * 0.08 + float(y) * 0.004) * 0.5 + 0.5
			var n := fposmod(sin(float(x * 73 + y * 149)) * 43758.5, 1.0) * 0.08
			var v := 0.72 + grain * 0.20 + streak * 0.10 + n
			img.set_pixel(x, y, Color(0.55 * v, 0.36 * v, 0.21 * v))
	_wood_tex = ImageTexture.create_from_image(img)
	return _wood_tex

static func _stone() -> ImageTexture:
	if _stone_tex:
		return _stone_tex
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var n := fposmod(sin(float(x * 41 + y * 97)) * 24634.6, 1.0)
			var joint := 0.72 if (y % 64 < 3 or (x + (y / 64) * 64) % 128 < 3) else 1.0
			var v := (0.78 + n * 0.22) * joint
			img.set_pixel(x, y, Color(0.78 * v, 0.72 * v, 0.62 * v))
	_stone_tex = ImageTexture.create_from_image(img)
	return _stone_tex

static func _mat(tex: Texture2D, rough: float, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	mi.visibility_range_end = 220.0
	parent.add_child(mi)
	return mi

const DOOR_GLB := "res://City/Objects/door.glb"
# Андозаи аслии GLB-и Geniye: 0.897 x 1.887 x 0.155 м, марказ дар 0
const GLB_W := 0.897
const GLB_H := 1.887

# body: StaticBody3D дар ҷойи дар, рӯ ба +Z. Бармегардонад pivot-и панел.
static func build(body: Node3D, w: float, h: float, exterior: bool) -> Node3D:
	var wood := _mat(_wood(), 0.55)
	var wood_dark := _mat(_wood(), 0.6, Color(0.72, 0.68, 0.66))
	var stone := _mat(_stone(), 0.9)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.78, 0.79, 0.82)
	steel.metallic = 0.9
	steel.roughness = 0.28
	if exterior:
		# Портали сангӣ дар фасад: дар танҳо дар ҳаво намеистад
		_box(body, Vector3(w + 0.55, h + 0.5, 0.18), Vector3(0, (h + 0.5) * 0.5, -0.14), stone)
		for px in [-w * 0.5 - 0.28, w * 0.5 + 0.28]:
			_box(body, Vector3(0.34, h + 0.7, 0.3), Vector3(px, (h + 0.7) * 0.5, -0.05), stone)
		_box(body, Vector3(w + 1.5, 0.18, 0.75), Vector3(0, h + 0.92, 0.12), stone) # соябон
		_box(body, Vector3(w + 0.9, 0.14, 0.85), Vector3(0, 0.07, 0.28), stone) # зина
		for sx in [-1.0, 1.0]: # чароғи деворӣ
			var lamp := _box(body, Vector3(0.09, 0.22, 0.09),
				Vector3(sx * (w * 0.5 + 0.38), h - 0.25, 0.02), steel)
			lamp.name = "DoorLamp"
	if exterior:
		var dl := OmniLight3D.new()
		dl.name = "DoorLight"
		dl.position = Vector3(0, h - 0.2, 0.55)
		dl.light_color = Color(1.0, 0.85, 0.62)
		dl.light_energy = 0.85
		dl.omni_range = 3.2
		dl.shadow_enabled = false
		body.add_child(dl)
	# Чорчӯба
	for fx in [-w * 0.5 - 0.05, w * 0.5 + 0.05]:
		_box(body, Vector3(0.14, h + 0.12, 0.2), Vector3(fx, (h + 0.12) * 0.5, 0.0), wood_dark)
	_box(body, Vector3(w + 0.24, 0.16, 0.2), Vector3(0, h + 0.08, 0.0), wood_dark)
	_box(body, Vector3(w + 0.2, 0.06, 0.34), Vector3(0, 0.03, 0.05), steel) # остона
	# Панел дар петля
	var pivot := Node3D.new()
	pivot.position = Vector3(-w * 0.5, 0.0, 0.02)
	body.add_child(pivot)
	# Дари реалии GLB-и Geniye айнан: материал/ранг бетағйир,
	# пӯшида мемонад, танҳо бо USE дар петля кушода мешавад.
	if ResourceLoader.exists(DOOR_GLB):
		var packed: PackedScene = load(DOOR_GLB)
		if packed != null:
			var door: Node3D = packed.instantiate()
			door.name = "RealDoorGLB"
			door.position = Vector3(w * 0.5, h * 0.5, 0.0)
			door.scale = Vector3(w / GLB_W, h / GLB_H, 1.0)
			pivot.add_child(door)
			for n in door.find_children("*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).visibility_range_end = 220.0
			return pivot
	_box(pivot, Vector3(w, h, 0.09), Vector3(w * 0.5, h * 0.5, 0.0), wood)
	# 4 панели барҷаста бо ҳошия
	var rows := [0.78, 0.52, 0.30, 0.13]
	var heights := [0.34, 0.16, 0.16, 0.16]
	for i in 4:
		var cy: float = h * rows[i]
		var ph: float = h * heights[i]
		_box(pivot, Vector3(w * 0.68, ph, 0.035), Vector3(w * 0.5, cy, 0.055), wood_dark)
		_box(pivot, Vector3(w * 0.56, ph * 0.78, 0.03), Vector3(w * 0.5, cy, 0.075), wood)
	# Петляҳо
	for hy in [0.35, h * 0.52, h - 0.35]:
		_box(pivot, Vector3(0.07, 0.16, 0.03), Vector3(0.035, hy, 0.06), steel)
	# Даста: розетка + рычаг + сӯрохи калид
	var hx := w - 0.16
	var ros := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.045
	rm.bottom_radius = 0.045
	rm.height = 0.03
	ros.mesh = rm
	ros.rotation.x = PI * 0.5
	ros.position = Vector3(hx, 1.05, 0.07)
	ros.material_override = steel
	pivot.add_child(ros)
	_box(pivot, Vector3(0.30, 0.035, 0.035), Vector3(hx - 0.13, 1.05, 0.13), steel)
	_box(pivot, Vector3(0.035, 0.035, 0.09), Vector3(hx, 1.05, 0.09), steel)
	_box(pivot, Vector3(0.05, 0.14, 0.02), Vector3(hx, 0.88, 0.06), steel)
	# Пластинаи поён
	_box(pivot, Vector3(w * 0.88, 0.2, 0.02), Vector3(w * 0.5, 0.13, 0.055), steel)
	return pivot
