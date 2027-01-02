extends Node3D
# GLB-ҳои Geniye 2027-01-02: canard fighter (базаи ҳарбӣ),
# business jet (аэропорт), rescue helicopter (аэропорт).
# Айнан копӣ, ҳама парвоз мекунанд, дарҳо то USE пӯшидаанд.

const VehicleScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const CANARD := "res://Gameplay/Vehicles/New7/canard_fighter.glb"
const JET := "res://Gameplay/Vehicles/New7/business_jet.glb"
const HELI := "res://Gameplay/Vehicles/New7/rescue_helicopter.glb"

var planes: Array[VehicleController] = []
var heli: VehicleController
var rotors: Array[Node3D] = []

func _ready() -> void:
	# Canard fighter дар базаи ҳарбӣ (паҳлӯи танкҳо)
	var canard := _spawn(CANARD, Vector3(-140.0, 0.8, 52.0), PI * 0.5, "CanardFighter")
	canard.engine_power = 9500.0
	planes.append(canard)
	_label("САМОЛЁТИ ҶАНГӢ", Vector3(-136.0, 4.5, 52.0))
	# Business jet дар взлёткаи аэропорт Бохтар (26,134)
	var jet := _spawn(JET, Vector3(2.0, 0.8, 134.0), PI * 0.5, "BusinessJet")
	jet.engine_power = 8500.0
	planes.append(jet)
	_label("BUSINESS JET", Vector3(2.0, 5.0, 128.0))
	# Rescue helicopter дар майдони аэропорт
	heli = _spawn(HELI, Vector3(14.0, 0.8, 145.0), 0.0, "RescueHelicopter")
	heli.engine_power = 5000.0
	_label("ВЕРТОЛЁТ • НАҶОТ", Vector3(14.0, 5.5, 145.0))
	# Винтҳо: чарх задан ҳангоми парвоз
	for n in heli.find_children("*", "Node3D", true, false):
		var nm := (n as Node3D).name.to_lower()
		if nm.contains("rotor") or nm.contains("propeller") or nm.contains("blade"):
			rotors.append(n as Node3D)
	print("AIR_VEHICLES canard=1 jet=1 heli=1 rotors=", rotors.size())

func _spawn(path: String, pos: Vector3, rot_y: float, vname: String) -> VehicleController:
	var v: VehicleController = VehicleScript.new()
	v.name = vname
	v.model_resource_path = path
	v.position = pos
	v.rotation.y = rot_y
	v.ai_traffic_enabled = false
	v.set_meta("new7", true)
	v.set_meta("spawn_pos", pos)
	add_child(v)
	return v

func _physics_process(delta: float) -> void:
	# Парковка: самолёт/вертолёт ба замин фурӯ наравад/наафтад
	for v in planes + ([heli] if heli != null else []):
		if is_instance_valid(v) and not v.is_controlled:
			if v.global_position.y < -5.0:
				v.global_position = v.get_meta("spawn_pos")
				v.linear_velocity = Vector3.ZERO
			elif v.global_position.y < 0.55:
				v.global_position.y = 0.55
				if v.linear_velocity.y < 0.0:
					v.linear_velocity.y = 0.0
	# Самолётҳо: суръат > 16 = парвоз, тормоз = фуромадан
	for p in planes:
		if not is_instance_valid(p) or not p.is_controlled:
			continue
		var fwd: Vector3 = p.global_transform.basis.z
		var speed: float = p.linear_velocity.dot(fwd)
		if speed > 16.0:
			var climb: float = clampf((speed - 16.0) * 0.35, 0.0, 9.0)
			if p.mobile_brake_pressed:
				climb = -4.0
			var vel := p.linear_velocity
			vel.y = move_toward(vel.y, climb, delta * 14.0)
			p.linear_velocity = vel
			p.apply_central_force(fwd * p.mass * 9.0)
			p.angular_velocity.y = -p.steering * 1.6
			p.angular_velocity.x = move_toward(p.angular_velocity.x, 0.0, delta * 2.0)
			p.angular_velocity.z = move_toward(p.angular_velocity.z, p.steering * 0.9, delta * 2.0)
	# Вертолёт: RUN/газ = боло, тормоз = поён, газ = пеш
	if is_instance_valid(heli) and heli.is_controlled:
		var target_y := 0.0
		if heli.mobile_run_pressed or heli.engine_force > 100.0:
			target_y = 6.0
		if heli.mobile_brake_pressed:
			target_y = -4.5
		var vel := heli.linear_velocity
		vel.y = move_toward(vel.y, target_y, delta * 10.0)
		heli.linear_velocity = vel
		if heli.global_position.y > 2.0:
			var fwd: Vector3 = heli.global_transform.basis.z
			heli.apply_central_force(fwd * heli.mass * clampf(heli.engine_force / 5000.0, -0.4, 1.0) * 7.0)
			heli.angular_velocity.y = -heli.steering * 1.4
			heli.angular_velocity.x = move_toward(heli.angular_velocity.x, 0.0, delta * 2.0)
			heli.angular_velocity.z = move_toward(heli.angular_velocity.z, 0.0, delta * 2.0)
		for r in rotors:
			if is_instance_valid(r):
				r.rotate_y(delta * 28.0)

func _label(text: String, pos: Vector3) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = 110
	lab.pixel_size = 0.012
	lab.modulate = Color(0.9, 0.92, 0.95)
	lab.outline_size = 12
	lab.position = pos
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.visibility_range_end = 10.0 # танҳо наздик
	add_child(lab)
