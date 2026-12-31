extends Node3D
## Модели мустақили бинои 3D мисли биноҳои Душанбе (фармони Geniye 2026-12-31).
## Параметрӣ: ошёна, андоза, ранги девор, лавҳаи мағоза. Як бор сохта
## мешавад ва дар шаҳр чанд нусха гузошта мешавад. Деталҳо MultiMesh
## ҳастанд, маводҳо муштарак — барои Android сабук.
## Координата: y=0 замин, пеши бино = -Z.

@export var floors: int = 5
@export var width: float = 18.0
@export var depth: float = 12.0
@export var wall_color: Color = Color(0.88, 0.78, 0.62)
@export var accent_color: Color = Color(0.16, 0.55, 0.34)
@export var shop_text: String = "МАҒОЗА"
@export var seed_value: int = 1
## 0=боми нишеб, 1=L-шакл (қаноти паҳлӯ), 2=зинапоя (setback), 3=кунҷи мудаввар+эркер
@export var variant: int = 0

const FLOOR_H: float = 3.0

static var _detail_mat: StandardMaterial3D
static var _glass_mat: StandardMaterial3D
static var _roof_mat: StandardMaterial3D

var _built: bool = false
var _boxes: Array = []
var _box_colors: Array = []
var _glass: Array = []
var _glass_colors: Array = []
var _rng := RandomNumberGenerator.new()
var _facade_mat: StandardMaterial3D
var _static_body: StaticBody3D

func _ready() -> void:
	build()

func height() -> float:
	return float(maxi(floors, 2)) * FLOOR_H

static func _shared_materials() -> void:
	if _detail_mat != null:
		return
	_detail_mat = StandardMaterial3D.new()
	_detail_mat.vertex_color_use_as_albedo = true
	_detail_mat.roughness = 0.85
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.vertex_color_use_as_albedo = true
	_glass_mat.metallic = 0.35
	_glass_mat.metallic_specular = 1.0
	_glass_mat.roughness = 0.25
	_roof_mat = StandardMaterial3D.new()
	_roof_mat.albedo_color = Color(0.32, 0.29, 0.27)
	_roof_mat.roughness = 0.95

func build() -> void:
	if _built:
		return
	_built = true
	_shared_materials()
	_rng.seed = 7000 + seed_value * 131
	var h: float = height()
	var w: float = width
	var d: float = depth

	# --- Бадани асосӣ бо фасади процедуралӣ (тирезаи кабуд, чорчӯба, парда) ---
	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	body.mesh = box
	var facade := StandardMaterial3D.new()
	facade.albedo_texture = ImageTexture.create_from_image(_facade_image())
	facade.texture_repeat = 1 # TEXTURE_REPEAT_ENABLED
	# BoxMesh ҳар рӯйро 1/3×1/2-и текстура медиҳад; плитка 12×12 м
	facade.uv1_scale = Vector3(w / 4.0, h / 6.0, 1.0)
	facade.roughness = 0.62
	facade.metallic = 0.05
	_facade_mat = facade
	body.material_override = facade
	body.position.y = h * 0.5
	add_child(body)

	# Коллизияи пурра
	var static_body := StaticBody3D.new()
	_static_body = static_body
	static_body.name = "Collision"
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(w, h, d)
	shape.shape = col
	shape.position.y = h * 0.5
	static_body.add_child(shape)
	add_child(static_body)

	var concrete := Color(0.87, 0.85, 0.80)
	var dark_stone := Color(0.38, 0.35, 0.32)

	# Тротуари атрофи бино (дар ҳошияи ҷойгиршавӣ мемонад, ба роҳ намерасад)
	_box(Vector3(0, 0.04, 0), Vector3(w + 4.0, 0.08, d + 4.0), Color(0.55, 0.53, 0.49))
	# Цоколи сангӣ ва тасмаи болои ошёнаи якум
	_box(Vector3(0, 0.45, 0), Vector3(w + 0.35, 0.9, d + 0.35), dark_stone)
	_box(Vector3(0, FLOOR_H + 0.15, 0), Vector3(w + 0.3, 0.35, d + 0.3), wall_color.lightened(0.14))
	# Тасмаҳои байни ошёнаҳо — фасад ҳамвор наменамояд
	for f in range(2, floors):
		_box(Vector3(0, float(f) * FLOOR_H, 0), Vector3(w + 0.16, 0.18, d + 0.16), wall_color.lightened(0.08))
	# Пилястрҳои кунҷӣ
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5),
				Vector3(0.65, h, 0.65), wall_color.lightened(0.15))
	# Карниз ва парапет
	_box(Vector3(0, h - 0.28, 0), Vector3(w + 0.8, 0.55, d + 0.8), wall_color.lightened(0.17))
	_box(Vector3(0, h + 0.42, -d * 0.5 + 0.13), Vector3(w, 0.85, 0.26), wall_color.darkened(0.08))
	_box(Vector3(0, h + 0.42, d * 0.5 - 0.13), Vector3(w, 0.85, 0.26), wall_color.darkened(0.08))
	_box(Vector3(-w * 0.5 + 0.13, h + 0.42, 0), Vector3(0.26, 0.85, d), wall_color.darkened(0.08))
	_box(Vector3(w * 0.5 - 0.13, h + 0.42, 0), Vector3(0.26, 0.85, d), wall_color.darkened(0.08))
	# Бом: плита, хонаи лифт, кондиционерҳо
	_box(Vector3(0, h + 0.1, 0), Vector3(w - 0.2, 0.22, d - 0.2), Color(0.34, 0.31, 0.29))
	_box(Vector3(w * 0.22, h + 1.35, d * 0.12), Vector3(4.2, 2.5, 4.2), wall_color.darkened(0.05))
	_box(Vector3(w * 0.22, h + 2.75, d * 0.12), Vector3(4.8, 0.32, 4.8), Color(0.34, 0.31, 0.29))
	for i in range(4):
		_box(Vector3(-w * 0.32 + float(i % 2) * 2.2, h + 0.55, -d * 0.25 + float(i / 2) * 2.2),
			Vector3(1.1, 0.9, 1.1), Color(0.75, 0.76, 0.74))

	_windows_and_balconies(concrete)
	_shopfront()
	_entrance(concrete)
	# Қубурҳои обрав дар кунҷҳои пеш
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * (w * 0.5 - 0.55), h * 0.5, -d * 0.5 - 0.14),
			Vector3(0.16, h, 0.16), Color(0.45, 0.47, 0.48))

	_variant_geometry(concrete, dark_stone)
	_arches()
	add_child(_multimesh("Details", _boxes, _box_colors, _detail_mat))
	add_child(_multimesh("Glass", _glass, _glass_colors, _glass_mat))

	# Лавҳаи мағоза: тахтаи сафед + ҳарфҳои ранга
	_box_label()


# --- Геометрияи мураккаб: бино танҳо чоркунҷа нест ---
func _section(center: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _facade_mat
	mi.position = center
	add_child(mi)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = size
	shape.shape = col
	shape.position = center
	_static_body.add_child(shape)
	# Карниз ва парапети қисм
	_box(Vector3(center.x, center.y + size.y * 0.5 - 0.28, center.z),
		Vector3(size.x + 0.7, 0.5, size.z + 0.7), wall_color.lightened(0.17))
	_box(Vector3(center.x, center.y + size.y * 0.5 + 0.1, center.z),
		Vector3(size.x - 0.2, 0.22, size.z - 0.2), Color(0.34, 0.31, 0.29))

func _pyramid_roof(center: Vector3, w: float, d: float, rh: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-w * 0.5, 0, -d * 0.5)
	var b := Vector3(w * 0.5, 0, -d * 0.5)
	var c := Vector3(w * 0.5, 0, d * 0.5)
	var e := Vector3(-w * 0.5, 0, d * 0.5)
	var top := Vector3(0, rh, 0)
	for tri in [[a, b, top], [b, c, top], [c, e, top], [e, a, top]]:
		for v in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = center
	add_child(mi)

func _variant_geometry(concrete: Color, dark_stone: Color) -> void:
	var h: float = height()
	var w: float = width
	var d: float = depth
	var roof_c := Color(0.45, 0.26, 0.20)
	match variant % 4:
		0: # Боми нишеби чортарафа (hip) болои бино
			_pyramid_roof(Vector3(0, h + 0.55, 0), w + 0.6, d + 0.6, 2.6, roof_c)
		1: # L-шакл: қаноти паҳлӯи пасттар, пешаш қафотар — пойгоҳи L
			var wf: int = maxi(floors - 1, 3)
			var wh: float = float(wf) * FLOOR_H
			var wc := Vector3(w * 0.5 + 3.6, wh * 0.5, d * 0.5 - 5.0)
			_section(wc, Vector3(8.2, wh, 10.0))
			_pyramid_roof(Vector3(wc.x, wh + 0.55, wc.z), 8.8, 10.6, 2.0, roof_c)
			_box(Vector3(wc.x, 0.45, wc.z), Vector3(8.55, 0.9, 10.35), dark_stone)
			# Тирезаҳои қанот: пеш ва паҳлӯи рост
			for f in range(1, wf):
				var y: float = float(f) * FLOOR_H + 1.55
				for dx in [-2.2, 0.6]:
					_glass_box(Vector3(wc.x + dx, y, wc.z - 5.08), Vector3(1.4, 1.7, 0.1), Color(0.34, 0.54, 0.76))
					_box(Vector3(wc.x + dx, y + 0.9, wc.z - 5.1), Vector3(1.6, 0.14, 0.14), concrete)
				_glass_box(Vector3(wc.x + 4.18, y, wc.z), Vector3(0.1, 1.7, 1.4), Color(0.34, 0.54, 0.76))
			# Даромадгоҳи қанот бо арка
			_box(Vector3(wc.x - 0.8, 1.35, wc.z - 5.08), Vector3(1.5, 2.7, 0.16), Color(0.24, 0.20, 0.16))
		2: # Зинапоя: қисми боло тангтар + терраса бо панҷара + боми нишеб
			var tw: float = w * 0.60
			var td: float = d * 0.68
			var th: float = 2.0 * FLOOR_H
			var tc := Vector3(-w * 0.10, h + th * 0.5, d * 0.10)
			_section(tc, Vector3(tw, th, td))
			_pyramid_roof(Vector3(tc.x, h + th + 0.55, tc.z), tw + 0.6, td + 0.6, 2.2, roof_c)
			for f in range(2):
				var y: float = h + float(f) * FLOOR_H + 1.55
				for i in range(3):
					_glass_box(Vector3(tc.x - tw * 0.5 + 2.0 + float(i) * 3.2, y, tc.z - td * 0.5 - 0.08),
						Vector3(1.4, 1.7, 0.1), Color(0.34, 0.54, 0.76))
			# Панҷараи терраса дар канори пеши бом
			_box(Vector3(0, h + 1.15, -d * 0.5 + 0.35), Vector3(w - 0.6, 0.09, 0.09), Color(0.30, 0.34, 0.36))
			for i in range(13):
				_box(Vector3(-w * 0.5 + 0.8 + float(i) * (w - 1.6) / 12.0, h + 0.75, -d * 0.5 + 0.35),
					Vector3(0.06, 0.85, 0.06), Color(0.30, 0.34, 0.36))
		3: # Кунҷи мудаввари шишагӣ + боми конусӣ + эркерҳо (bay windows)
			var corner := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 2.3
			cyl.bottom_radius = 2.3
			cyl.height = h
			cyl.radial_segments = 18
			corner.mesh = cyl
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.32, 0.52, 0.74)
			cmat.metallic = 0.55
			cmat.roughness = 0.22
			corner.material_override = cmat
			corner.position = Vector3(w * 0.5 - 0.6, h * 0.5, -d * 0.5 + 0.6)
			add_child(corner)
			var cshape := CollisionShape3D.new()
			var ccol := CylinderShape3D.new()
			ccol.radius = 2.3
			ccol.height = h
			cshape.shape = ccol
			cshape.position = corner.position
			_static_body.add_child(cshape)
			for f in range(1, floors + 1):
				var ring := MeshInstance3D.new()
				var tor := TorusMesh.new()
				tor.inner_radius = 2.28
				tor.outer_radius = 2.42
				tor.rings = 18
				tor.ring_segments = 6
				ring.mesh = tor
				ring.material_override = _detail_mat
				ring.position = Vector3(corner.position.x, float(f) * FLOOR_H, corner.position.z)
				add_child(ring)
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.25
			cm.bottom_radius = 2.9
			cm.height = 2.4
			cm.radial_segments = 18
			cone.mesh = cm
			var cone_mat := StandardMaterial3D.new()
			cone_mat.albedo_color = roof_c
			cone_mat.roughness = 0.9
			cone.material_override = cone_mat
			cone.position = Vector3(corner.position.x, h + 1.7, corner.position.z)
			add_child(cone)
			# Эркер: қуттии барҷастаи шишагӣ дар пеш, ҳар ошёна
			for bx in [-w * 0.28, w * 0.08]:
				for f in range(1, floors):
					var y: float = float(f) * FLOOR_H + 1.55
					_box(Vector3(bx, y, -d * 0.5 - 0.55), Vector3(2.5, 2.5, 1.1), wall_color.lightened(0.10))
					_glass_box(Vector3(bx, y, -d * 0.5 - 1.12), Vector3(2.1, 1.9, 0.08), Color(0.36, 0.56, 0.78))
					_glass_box(Vector3(bx - 1.28, y, -d * 0.5 - 0.55), Vector3(0.08, 1.9, 0.9), Color(0.36, 0.56, 0.78))
					_glass_box(Vector3(bx + 1.28, y, -d * 0.5 - 0.55), Vector3(0.08, 1.9, 0.9), Color(0.36, 0.56, 0.78))
				_box(Vector3(bx, h + 0.25, -d * 0.5 - 0.55), Vector3(2.8, 0.3, 1.4), roof_c)

func _arches() -> void:
	# Аркаҳои ороишӣ болои витринаи мағоза ва дар — қабати якум тоқдор
	var shop_w: float = width * 0.62
	var cx: float = -width * 0.5 + shop_w * 0.5 + 0.6
	var z: float = -depth * 0.5 - 0.30
	for i in range(5):
		var px: float = cx - shop_w * 0.5 + shop_w * (float(i) + 0.5) / 5.0
		_arch(px, 2.72, z, shop_w / 10.0)
	_arch(width * 0.5 - 2.2, 2.72, z, 0.85)

func _arch(cx: float, cy: float, z: float, radius: float) -> void:
	var trim := wall_color.lightened(0.20)
	for i in range(9):
		var a: float = PI * float(i) / 8.0
		var pos := Vector3(cx + cos(a) * radius, cy + sin(a) * radius * 0.62, z)
		_boxes.append(Transform3D(Basis(Vector3.BACK, a + PI * 0.5).scaled(Vector3(0.55, 0.20, 0.16)), pos))
		_box_colors.append(trim)

func _window_xs() -> Array:
	var xs: Array = []
	var count: int = maxi(2, int(width / 3.0))
	for i in range(count):
		xs.append(-width * 0.5 + 1.5 + float(i) * 3.0)
	return xs

func _windows_and_balconies(concrete: Color) -> void:
	var d: float = depth
	var frame := Color(0.93, 0.93, 0.90)
	for f in range(1, floors):
		var y: float = float(f) * FLOOR_H + 1.55
		var col_i: int = 0
		for x in _window_xs():
			# Чорчӯбаи барҷастаи тиреза + токча (пеш ва қафо)
			for side in [-1.0, 1.0]:
				var z: float = side * (d * 0.5 + 0.07)
				_box(Vector3(x, y + 0.85, z), Vector3(1.7, 0.14, 0.14), frame)
				_box(Vector3(x, y - 0.85, z), Vector3(1.85, 0.14, 0.3), concrete)
				_box(Vector3(x - 0.82, y, z), Vector3(0.13, 1.8, 0.13), frame)
				_box(Vector3(x + 0.82, y, z), Vector3(0.13, 1.8, 0.13), frame)
				_box(Vector3(x, y, z), Vector3(0.08, 1.7, 0.08), frame)
			# Кондиционер зери баъзе тирезаҳо
			if _rng.randf() < 0.45:
				_box(Vector3(x + 0.55, y - 1.25, -d * 0.5 - 0.28),
					Vector3(0.85, 0.6, 0.45), Color(0.82, 0.83, 0.80))
			# Балкон дар пеш: ҳар дуюм тиреза, бо панҷара
			if col_i % 2 == 0 and f >= 2:
				_balcony(x, float(f) * FLOOR_H + 0.12, -1.0, concrete)
			col_i += 1

func _balcony(x: float, y: float, side: float, concrete: Color) -> void:
	var z_face: float = side * depth * 0.5
	var z_out: float = z_face + side * 1.35
	# Тахтаи балкон
	_box(Vector3(x, y, z_face + side * 0.68), Vector3(2.7, 0.22, 1.45), concrete)
	# Панҷара: боло, поён ва сутунчаҳо
	var rail := Color(0.30, 0.34, 0.36)
	_box(Vector3(x, y + 1.05, z_out), Vector3(2.7, 0.09, 0.09), rail)
	_box(Vector3(x, y + 0.35, z_out), Vector3(2.7, 0.07, 0.07), rail)
	for i in range(7):
		_box(Vector3(x - 1.26 + float(i) * 0.42, y + 0.62, z_out),
			Vector3(0.06, 0.95, 0.06), rail)
	for sx in [-1.0, 1.0]:
		_box(Vector3(x + sx * 1.32, y + 1.05, z_face + side * 0.68),
			Vector3(0.09, 0.09, 1.4), rail)
		_box(Vector3(x + sx * 1.32, y + 0.62, z_out), Vector3(0.06, 0.95, 0.06), rail)

func _shopfront() -> void:
	var w: float = width
	var d: float = depth
	var shop_w: float = w * 0.62
	var cx: float = -w * 0.5 + shop_w * 0.5 + 0.6
	var z: float = -d * 0.5
	# Дохили торики мағоза + витринаи шишагӣ бо чорчӯбаҳо
	_box(Vector3(cx, 1.45, z - 0.06), Vector3(shop_w, 2.9, 0.18), Color(0.16, 0.14, 0.12))
	var panes: int = 5
	for i in range(panes):
		var px: float = cx - shop_w * 0.5 + shop_w * (float(i) + 0.5) / float(panes)
		_glass_box(Vector3(px, 1.45, z - 0.18),
			Vector3(shop_w / float(panes) - 0.18, 2.55, 0.08), Color(0.52, 0.70, 0.84))
	for i in range(panes + 1):
		var mx: float = cx - shop_w * 0.5 + shop_w * float(i) / float(panes)
		_box(Vector3(mx, 1.45, z - 0.2), Vector3(0.14, 2.9, 0.14), Color(0.25, 0.27, 0.29))
	# Рафҳои мол аз паси шиша (рангҳои паст)
	for i in range(4):
		_box(Vector3(cx - shop_w * 0.36 + float(i) * shop_w * 0.24, 0.85, z - 0.12),
			Vector3(shop_w * 0.18, 1.1, 0.1),
			[Color(0.55, 0.35, 0.25), Color(0.30, 0.45, 0.35),
			Color(0.35, 0.40, 0.55), Color(0.55, 0.48, 0.28)][i])
	# Соябони рах-рах, каҷ
	var stripes: int = 8
	for i in range(stripes):
		var sx: float = cx - shop_w * 0.5 + shop_w * (float(i) + 0.5) / float(stripes)
		var c: Color = accent_color if i % 2 == 0 else Color(0.93, 0.91, 0.86)
		_box_rot(Vector3(sx, 3.05, z - 0.85), Vector3(shop_w / float(stripes), 0.09, 1.8), c, 0.42)
	# Лавҳа: тахтаи сафед болои витрина
	_box(Vector3(cx, 3.78, z - 0.22), Vector3(shop_w, 0.95, 0.22), Color(0.95, 0.94, 0.90))
	# Зинапояи сангӣ
	_box(Vector3(cx, 0.09, z - 0.75), Vector3(shop_w * 0.7, 0.18, 1.1), Color(0.50, 0.48, 0.44))
	_box(Vector3(cx, 0.05, z - 1.25), Vector3(shop_w * 0.7, 0.1, 0.7), Color(0.45, 0.43, 0.40))

func _box_label() -> void:
	var w: float = width
	var shop_w: float = w * 0.62
	var cx: float = -w * 0.5 + shop_w * 0.5 + 0.6
	var sign := Label3D.new()
	sign.name = "ShopSign"
	sign.text = shop_text
	sign.font_size = 128
	sign.pixel_size = 0.009
	sign.modulate = accent_color.darkened(0.1)
	sign.outline_size = 10
	sign.outline_modulate = Color(0.95, 0.94, 0.90)
	sign.shaded = false
	sign.position = Vector3(cx, 3.78, -depth * 0.5 - 0.36)
	sign.rotation.y = PI
	add_child(sign)

func _entrance(concrete: Color) -> void:
	var w: float = width
	var d: float = depth
	var ex: float = w * 0.5 - 2.2
	var z: float = -d * 0.5
	# Дар бо шиша ва даста
	_box(Vector3(ex, 1.35, z - 0.08), Vector3(1.5, 2.7, 0.16), Color(0.24, 0.20, 0.16))
	_glass_box(Vector3(ex, 1.65, z - 0.18), Vector3(1.05, 1.7, 0.07), Color(0.40, 0.58, 0.72))
	_box(Vector3(ex + 0.55, 1.15, z - 0.24), Vector3(0.07, 0.55, 0.07), Color(0.80, 0.80, 0.78))
	# Козирёк бо сутунҳо ва зина
	_box(Vector3(ex, 2.95, z - 0.85), Vector3(2.6, 0.18, 1.9), concrete)
	for sx in [-1.0, 1.0]:
		_box(Vector3(ex + sx * 1.15, 1.45, z - 1.6), Vector3(0.22, 2.9, 0.22), concrete)
	_box(Vector3(ex, 0.12, z - 0.8), Vector3(2.2, 0.24, 1.5), Color(0.50, 0.48, 0.44))
	_box(Vector3(ex, 0.05, z - 1.45), Vector3(2.2, 0.1, 0.8), Color(0.45, 0.43, 0.40))
	# Чароғи болои дар
	_box(Vector3(ex, 2.78, z - 0.2), Vector3(0.5, 0.12, 0.12), Color(1.0, 0.85, 0.55))

func _facade_image() -> Image:
	# Плитка 12×12 м: 4 тиреза × 4 ошёна, девори равшан, шишаи кабуд
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(wall_color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + seed_value * 37
	for f in range(4):
		var top: int = f * 64
		img.fill_rect(Rect2i(0, top + 60, 256, 4), wall_color.darkened(0.10))
		for c in range(4):
			var x: int = c * 64 + 14
			var y: int = top + 12
			img.fill_rect(Rect2i(x - 3, y - 3, 42, 44), Color(0.93, 0.93, 0.90))
			var glass := Color(0.30, 0.50, 0.72).lightened(rng.randf_range(-0.06, 0.12))
			img.fill_rect(Rect2i(x, y, 36, 38), glass)
			img.fill_rect(Rect2i(x, y, 36, 12), glass.lerp(Color(0.80, 0.88, 0.96), 0.45))
			if rng.randf() < 0.45:
				img.fill_rect(Rect2i(x, y, 13, 38), Color(0.86, 0.84, 0.78))
			img.fill_rect(Rect2i(x + 17, y, 3, 38), Color(0.93, 0.93, 0.90))
			img.fill_rect(Rect2i(x - 4, y + 41, 44, 4), Color(0.87, 0.85, 0.80))
	return img

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	_boxes.append(Transform3D(Basis.IDENTITY.scaled(size), pos))
	_box_colors.append(color)

func _box_rot(pos: Vector3, size: Vector3, color: Color, rot_x: float) -> void:
	_boxes.append(Transform3D(Basis(Vector3.RIGHT, rot_x).scaled(size), pos))
	_box_colors.append(color)

func _glass_box(pos: Vector3, size: Vector3, color: Color) -> void:
	_glass.append(Transform3D(Basis.IDENTITY.scaled(size), pos))
	_glass_colors.append(color)

func _multimesh(mesh_name: String, transforms: Array, colors: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	mm.mesh = unit
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mesh_name
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi
