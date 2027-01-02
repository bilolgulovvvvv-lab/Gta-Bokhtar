extends Node3D
# Квартираҳои GLB-и Geniye 2027-01-02: дарунӣ айнан копӣ
# (loft living+bedroom, villa living+japanese bedroom).
# Ба бино бо USE даромадан мешавад, дар то одам накушояд
# пӯшида аст, квартира харида мешавад (safe house).

const DoorScript: GDScript = preload("res://City/ApartmentDoor.gd")
const LOFT_LIVING := "res://City/Interiors/loft_living.glb"
const LOFT_BEDROOM := "res://City/Interiors/loft_bedroom.glb"
const VILLA_LIVING := "res://City/Interiors/villa_living.glb"
const JAPANESE_BEDROOM := "res://City/Interiors/japanese_bedroom.glb"

# Дарунӣ зери замин (мисли DISCO), то бо шаҳр бархӯрд накунад
const LOFT_POS := Vector3(-60.0, -60.0, 220.0)
const VILLA_POS := Vector3(60.0, -60.0, 220.0)

func _ready() -> void:
	_build_apartment(LOFT_POS, LOFT_LIVING, LOFT_BEDROOM)
	_build_apartment(VILLA_POS, VILLA_LIVING, JAPANESE_BEDROOM)
	# Дарҳои даромад дар фасади хиёбон (дар тротуар/роҳ не)
	_door(Vector3(15.0, 0.0, -20.0), PI * 0.5, LOFT_POS + Vector3(-4.0, 0.2, 3.0),
		"КВАРТИРА • LOFT", 8000, "🏠 Квартираи LOFT — хонаи бехатар")
	_door(Vector3(37.0, 0.0, 44.0), -PI * 0.5, VILLA_POS + Vector3(-4.0, 0.2, 3.0),
		"КВАРТИРА • VILLA", 15000, "🏠 Квартираи VILLA — хонаи бехатар")
	# Дарҳои баромад дарун
	_door(LOFT_POS + Vector3(-8.6, 0.0, 3.0), PI * 0.5, Vector3(16.6, 0.2, -20.0),
		"БАРОМАД", 0, "Бохтар")
	_door(VILLA_POS + Vector3(-8.6, 0.0, 3.0), PI * 0.5, Vector3(35.4, 0.2, 44.0),
		"БАРОМАД", 0, "Бохтар")
	print("APARTMENT_INTERIORS loft=1 villa=1 doors=4")

func _build_apartment(base: Vector3, living_path: String, bedroom_path: String) -> void:
	_room(living_path, base + Vector3(-4.5, 0.0, 0.0))
	_room(bedroom_path, base + Vector3(4.5, 0.0, 0.0))
	# Фарш + деворҳои ноаён дар атроф (одам намеафтад)
	_solid(base + Vector3(0.0, -0.15, 0.0), Vector3(19.0, 0.3, 11.0))
	_solid(base + Vector3(0.0, 2.0, -5.4), Vector3(19.0, 4.0, 0.3))
	_solid(base + Vector3(0.0, 2.0, 5.4), Vector3(19.0, 4.0, 0.3))
	_solid(base + Vector3(-9.4, 2.0, 0.0), Vector3(0.3, 4.0, 11.0))
	_solid(base + Vector3(9.4, 2.0, 0.0), Vector3(0.3, 4.0, 11.0))
	for dx in [-4.5, 4.5]:
		var light := OmniLight3D.new()
		light.position = base + Vector3(dx, 3.2, 0.0)
		light.light_energy = 1.6
		light.omni_range = 12.0
		light.shadow_enabled = false
		add_child(light)

# Ҳуҷраи GLB айнан: миқёс то паҳнои ~8.6 м, поён аниқ ба фарш
func _room(path: String, pos: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	add_child(inst)
	var aabb := _aabb(inst)
	if aabb.size.length() <= 0.01:
		return
	var sc: float = 8.6 / maxf(aabb.size.x, aabb.size.z)
	inst.scale = Vector3.ONE * sc
	aabb = _aabb(inst)
	var center := aabb.get_center()
	inst.global_position += Vector3(pos.x - center.x, pos.y - aabb.position.y, pos.z - center.z)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visibility_range_end = 60.0
	print("INTERIOR room=", path, " scale=", snappedf(sc, 0.001))

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var local: AABB = mi.global_transform * mi.get_aabb()
		out = local if first else out.merge(local)
		first = false
	return out

func _door(pos: Vector3, rot_y: float, target: Vector3, title: String, price: int, hint: String) -> void:
	var body: StaticBody3D = DoorScript.new()
	body.name = "ApartmentDoor"
	body.position = pos
	body.rotation.y = rot_y
	body.set("target_position", target)
	body.set("hint_text", hint)
	body.set("apt_name", title)
	body.set("price", price)
	body.set("owned", price <= 0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.6, 0.4)
	col.shape = shape
	col.position = Vector3(0.0, 1.3, 0.0)
	body.add_child(col)
	# Панели дар дар петля: пӯшида мемонад, USE мекушояд
	var pivot := Node3D.new()
	pivot.position = Vector3(-0.6, 0.0, 0.0)
	body.add_child(pivot)
	var panel := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2, 2.4, 0.1)
	panel.mesh = mesh
	panel.position = Vector3(0.6, 1.2, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.20, 0.12)
	mat.roughness = 0.6
	panel.material_override = mat
	panel.visibility_range_end = 200.0
	pivot.add_child(panel)
	body.set("panel_pivot", pivot)
	add_child(body)
	var lab := Label3D.new()
	lab.text = title + ((" — %d смн" % price) if price > 0 else "")
	lab.font_size = 96 if price > 0 else 48
	lab.pixel_size = 0.008 if price > 0 else 0.004
	lab.modulate = Color(0.95, 0.85, 0.35)
	lab.outline_size = 10
	lab.position = pos + Vector3(0.0, 3.0, 0.0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 160.0 if price > 0 else 30.0
	add_child(lab)

func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
