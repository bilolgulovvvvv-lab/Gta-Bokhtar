extends Node3D
# Мағозаи либоси GLB-и Geniye 2027-01-02: дарунӣ айнан копӣ
# (boutique clothes rails), материал/ранг бетағйир.
# Дар дар фасади хиёбон, то одам бо USE накушояд пӯшида аст.

const DoorScript: GDScript = preload("res://City/ApartmentDoor.gd")
const DoorVisual: GDScript = preload("res://City/DoorVisual.gd")
const SHOP_GLB := "res://City/Interiors/boutique_shop.glb"

# Дарунӣ зери замин (мисли квартира/DISCO), то бо шаҳр бархӯрд накунад
const SHOP_POS := Vector3(0.0, -60.0, 220.0)
const DOOR_POS := Vector3(31.8, 0.0, 8.0)

func _ready() -> void:
	_build_shop()
	# Даромад аз фасади хиёбон (дар роҳ/тротуар не), баромад дарун
	_door(DOOR_POS, -PI * 0.5, SHOP_POS + Vector3(0.0, 0.2, 0.0),
		"МАҒОЗАИ ЛИБОС", " Мағозаи либос")
	_door(SHOP_POS + Vector3(-3.3, 0.0, 0.0), PI * 0.5,
		Vector3(30.0, 0.2, 8.0), "БАРОМАД", "Бохтар")
	print("SHOP_INTERIOR boutique=1 doors=2")

func _build_shop() -> void:
	if ResourceLoader.exists(SHOP_GLB):
		var inst: Node3D = (load(SHOP_GLB) as PackedScene).instantiate()
		inst.position = SHOP_POS
		add_child(inst)
		# Миқёси аслии GLB (7.15x3.8x4.9 м), поён аниқ ба фарш
		var aabb := _aabb(inst)
		if aabb.size.length() > 0.01:
			var center := aabb.get_center()
			inst.global_position += Vector3(
				SHOP_POS.x - center.x,
				SHOP_POS.y - aabb.position.y,
				SHOP_POS.z - center.z)
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			mi.visibility_range_end = 60.0
			# Деворҳои GLB яктарафаанд: аз дарун ҳам дида шаванд
			if mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var mat := mi.get_surface_override_material(s)
					if mat == null:
						mat = mi.mesh.surface_get_material(s)
					if mat is BaseMaterial3D:
						var dup := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
						dup.cull_mode = BaseMaterial3D.CULL_DISABLED
						mi.set_surface_override_material(s, dup)
	# GLB танҳо як девор дорад: се девор+шифт бо ранги худи GLB
	# (Paint_Pink/Render_White), то дарун холии кабуд набошад
	_wall(SHOP_POS + Vector3(3.65, 1.75, 0.0), Vector3(0.15, 3.5, 5.0), Color(0.85, 0.58, 0.54))
	_wall(SHOP_POS + Vector3(0.05, 1.75, -2.52), Vector3(7.3, 3.5, 0.15), Color(0.89, 0.87, 0.82))
	_wall(SHOP_POS + Vector3(0.05, 1.75, 2.52), Vector3(7.3, 3.5, 0.15), Color(0.89, 0.87, 0.82))
	_wall(SHOP_POS + Vector3(0.05, 3.57, 0.0), Vector3(7.3, 0.15, 5.2), Color(0.93, 0.92, 0.89))
	# Фарш + деворҳои ноаён (одам намеафтад, аз мағоза намебарояд)
	_solid(SHOP_POS + Vector3(0.0, -0.15, 0.0), Vector3(8.0, 0.3, 5.6))
	_solid(SHOP_POS + Vector3(0.0, 2.0, -2.7), Vector3(8.0, 4.0, 0.3))
	_solid(SHOP_POS + Vector3(0.0, 2.0, 2.7), Vector3(8.0, 4.0, 0.3))
	_solid(SHOP_POS + Vector3(-3.9, 2.0, 0.0), Vector3(0.3, 4.0, 5.6))
	_solid(SHOP_POS + Vector3(3.9, 2.0, 0.0), Vector3(0.3, 4.0, 5.6))
	for dx in [-2.0, 2.0]:
		var light := OmniLight3D.new()
		light.position = SHOP_POS + Vector3(dx, 3.2, 0.0)
		light.light_energy = 1.6
		light.omni_range = 10.0
		light.shadow_enabled = false
		add_child(light)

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

func _door(pos: Vector3, rot_y: float, target: Vector3, title: String, hint: String) -> void:
	var body: StaticBody3D = DoorScript.new()
	body.name = "ShopDoor"
	body.position = pos
	body.rotation.y = rot_y
	body.set("target_position", target)
	body.set("hint_text", hint)
	body.set("apt_name", title)
	body.set("price", 0)
	body.set("owned", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.6, 0.4)
	col.shape = shape
	col.position = Vector3(0.0, 1.3, 0.0)
	body.add_child(col)
	var pivot: Node3D = DoorVisual.build(body, 1.2, 2.4, false)
	body.set("panel_pivot", pivot)
	add_child(body)
	var lab := Label3D.new()
	lab.text = title
	lab.font_size = 48
	lab.pixel_size = 0.0035
	lab.modulate = Color(0.95, 0.85, 0.35)
	lab.outline_size = 10
	lab.position = pos + Vector3(0.0, 3.0, 0.0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 7.0 # танҳо назди дар
	add_child(lab)

func _wall(pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.visibility_range_end = 60.0
	add_child(mi)

func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
