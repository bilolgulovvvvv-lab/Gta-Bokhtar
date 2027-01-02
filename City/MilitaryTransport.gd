extends Node3D
# GLB-ҳои Geniye 2027-01-02: автобус, поезд, танкҳо, ракета, самолёт.
# Айнан копӣ — ранг/материал дигар намешавад. Автобус дар бисёр роҳҳо
# (трафик + савор шудан бо USE, рондан), поезд дар релсҳо, танк/
# ракета/самолёт дар БАЗАИ ҲАРБӢ (ғарб, x≈-112), ҳама ронда мешаванд,
# самолёт парвоз мекунад. Дарҳо то одам бо USE накушояд пӯшидаанд
# (VehicleController.open_doors_by_person).

const VehicleScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const BUS := "res://Gameplay/Vehicles/Military10/bus.glb"
const TRAIN := "res://Gameplay/Vehicles/Military10/train.glb"
const TANK_HEAVY := "res://Gameplay/Vehicles/Military10/tank_heavy.glb"
const TANK_LIGHT := "res://Gameplay/Vehicles/Military10/tank_light.glb"
const ROCKET := "res://Gameplay/Vehicles/Military10/rocket_truck.glb"
const FIGHTER := "res://Gameplay/Vehicles/Military10/fighter.glb"

var fighter: VehicleController
var train: Node3D
var train_t: float = 0.0

func _ready() -> void:
	_build_buses()
	_build_train()
	_build_military_base()
	print("MILITARY_TRANSPORT buses=8 train=1 base=1 fighter=1")

func _spawn_vehicle(path: String, pos: Vector3, rot_y: float, vname: String, npc: bool, speed: float) -> VehicleController:
	var v: VehicleController = VehicleScript.new()
	v.name = vname
	v.model_resource_path = path
	v.position = pos
	v.rotation.y = rot_y
	v.traffic_speed_target = speed
	v.set_meta("military10", true)
	add_child(v)
	if npc:
		v.set_npc_driver(true)
	return v

# Автобусҳо: хиёбон x=26, кӯчаҳои x=-30/82 ва кундаланг z=-52/12/48,
# ҳар кадом дар хати рости худ, паҳн (тӯда не). USE = савор/рондан.
func _build_buses() -> void:
	var specs: Array = [
		[Vector3(24.25, 0.6, -70.0), 0.0], [Vector3(27.75, 0.6, 55.0), PI],
		[Vector3(-31.75, 0.6, 20.0), 0.0], [Vector3(-28.25, 0.6, -95.0), PI],
		[Vector3(80.25, 0.6, -30.0), 0.0], [Vector3(83.75, 0.6, 80.0), PI],
		[Vector3(-55.0, 0.6, 13.75), -PI * 0.5], [Vector3(45.0, 0.6, -53.75), PI * 0.5],
	]
	for i in range(specs.size()):
		_spawn_vehicle(BUS, specs[i][0], specs[i][1], "CityBus%d" % i, true, 9.0)
	# Истгоҳҳо: лавҳа дар тротуар (на дар роҳ, маркери ранга не)
	for p in [Vector3(20.5, 0.0, -34.0), Vector3(31.5, 0.0, 30.0), Vector3(-35.5, 0.0, 0.0), Vector3(76.5, 0.0, 30.0)]:
		_label("АВТОБУС", p + Vector3(0.0, 2.6, 0.0), 96, Color(0.95, 0.85, 0.3))
		_box(p + Vector3(0.0, 1.3, 0.0), Vector3(0.12, 2.6, 0.12), Color(0.25, 0.27, 0.3))

# Поезд: релсҳо дар канори шарқӣ x=98 (берун аз роҳ), поезд меравад,
# дар истгоҳ меистад. USE назди поезд = савор шудан (рондан).
func _build_train() -> void:
	for dx in [-0.75, 0.75]:
		_box(Vector3(98.0 + dx, 0.18, -8.0), Vector3(0.14, 0.12, 232.0), Color(0.45, 0.47, 0.5))
	var sleepers: Array[Transform3D] = []
	var z := -120.0
	while z <= 104.0:
		sleepers.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 0.1, 0.5)), Vector3(98.0, 0.1, z)))
		z += 2.0
	_multimesh(sleepers, Color(0.32, 0.24, 0.16), "TrainSleepers")
	_label("ВОКЗАЛ", Vector3(92.0, 3.2, 12.0), 128, Color(0.9, 0.9, 0.92))
	train = _spawn_vehicle(TRAIN, Vector3(98.0, 0.6, -60.0), 0.0, "CityTrain", true, 14.0)
	# Поезд танҳо дар релс: трафики кӯча не, ҳаракат дар _physics_process
	(train as VehicleController).ai_traffic_enabled = false
	(train as VehicleController).freeze = true

func _physics_process(delta: float) -> void:
	# Поезд: рафтуомад дар релс, истгоҳ z=12 (истодан 4 сония)
	if is_instance_valid(train) and not (train as VehicleController).is_controlled:
		train_t += delta
		var cycle := fmod(train_t, 64.0)
		var zz: float
		if cycle < 24.0:
			zz = lerpf(-110.0, 12.0, cycle / 24.0)
		elif cycle < 28.0:
			zz = 12.0
		elif cycle < 52.0:
			zz = lerpf(12.0, 100.0, (cycle - 28.0) / 24.0)
		elif cycle < 56.0:
			zz = 100.0
		else:
			zz = lerpf(100.0, -110.0, (cycle - 56.0) / 8.0)
		train.position = Vector3(98.0, 0.6, zz)
		train.rotation.y = 0.0 if cycle < 28.0 else PI
	# Самолёт: газ + суръат > 18 = парвоз, рул = гардиш, тормоз = фуромадан
	if is_instance_valid(fighter) and fighter.is_controlled:
		var fwd: Vector3 = fighter.global_transform.basis.z
		var speed: float = fighter.linear_velocity.dot(fwd)
		if speed > 16.0:
			var climb: float = clampf((speed - 16.0) * 0.35, 0.0, 9.0)
			if fighter.mobile_brake_pressed:
				climb = -4.0
			var vel := fighter.linear_velocity
			vel.y = move_toward(vel.y, climb, delta * 14.0)
			fighter.linear_velocity = vel
			fighter.apply_central_force(fwd * fighter.mass * 9.0)
			fighter.angular_velocity.y = -fighter.steering * 1.6
			fighter.angular_velocity.x = move_toward(fighter.angular_velocity.x, 0.0, delta * 2.0)
			fighter.angular_velocity.z = move_toward(fighter.angular_velocity.z, fighter.steering * 0.9, delta * 2.0)

# БАЗАИ ҲАРБӢ ғарби шаҳр: майдон, взлётка, танк/ракета/самолёт.
func _build_military_base() -> void:
	# Майдони бетонӣ + взлётка (коллизия ҳаст, дар роҳи шаҳр нест)
	_ground(Vector3(-150.0, 0.04, 0.0), Vector3(44.0, 0.08, 190.0), Color(0.42, 0.43, 0.42), "MilitaryBaseGround")
	_ground(Vector3(-150.0, 0.1, 0.0), Vector3(10.0, 0.08, 180.0), Color(0.16, 0.16, 0.17), "Runway")
	for i in range(-8, 9):
		_box(Vector3(-150.0, 0.16, float(i) * 10.0), Vector3(0.5, 0.03, 4.0), Color(0.9, 0.9, 0.88))
	_label("БАЗАИ ҲАРБӢ", Vector3(-130.0, 4.2, -16.0), 160, Color(0.85, 0.9, 0.6))
	_label("ВОЕННАЯ БАЗА", Vector3(-130.0, 3.0, -16.0), 96, Color(0.8, 0.82, 0.75))
	# Панҷара паси майдон (даруни роҳ не)
	for zz in range(-90, 91, 10):
		_box(Vector3(-129.0, 1.0, float(zz)), Vector3(0.15, 2.0, 0.15), Color(0.3, 0.34, 0.28))
	_spawn_vehicle(TANK_HEAVY, Vector3(-140.0, 0.6, -28.0), PI * 0.5, "TankHeavy", false, 8.0)
	_spawn_vehicle(TANK_HEAVY, Vector3(-140.0, 0.6, -12.0), PI * 0.5, "TankHeavy2", false, 8.0)
	_spawn_vehicle(TANK_LIGHT, Vector3(-140.0, 0.6, 4.0), PI * 0.5, "TankLight", false, 11.0)
	_spawn_vehicle(ROCKET, Vector3(-140.0, 0.6, 20.0), PI * 0.5, "RocketTruck", false, 9.0)
	fighter = _spawn_vehicle(FIGHTER, Vector3(-150.0, 0.8, -70.0), 0.0, "WarFighter", false, 30.0)
	fighter.engine_power = 9000.0
	fighter.mass = 2600.0

func _ground(pos: Vector3, size: Vector3, color: Color, gname: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = gname
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 600.0
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = gname + "Body"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 420.0
	add_child(mi)

func _label(text: String, pos: Vector3, font: int, color: Color) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = font
	lab.pixel_size = 0.012
	lab.modulate = color
	lab.outline_size = 12
	lab.position = pos
	lab.visibility_range_end = 10.0 # танҳо наздик
	add_child(lab)

func _multimesh(xforms: Array[Transform3D], color: Color, mname: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	(mm.mesh as BoxMesh).size = Vector3.ONE
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mname
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mmi.material_override = mat
	mmi.visibility_range_end = 520.0
	add_child(mmi)
