extends Node
class_name CameraRig

# GTA-BOKHTAR
# Gameplay/Camera/CameraRig.gd
# Камераи сеюм шахс мисли GTA San Andreas:
# - пиёда наздиктар, дар мошин дуртар ва баландтар; бо суръат дуртар мешавад
# - FOV ҳангоми суръати баланд каме васеъ мешавад (ҳисси суръат)
# - агар байни қаҳрамон ва камера девор бошад, камера наздик меояд (аз девор намегузарад)
# - ҳамаи тағйирот ҳамвор (smooth) мешаванд
# Танзимот аз user://settings.cfg: camera_distance (0.7–1.5), camera_fov (60–90)

const SETTINGS_PATH: String = "user://settings.cfg"

@export var foot_distance: float = 4.6
@export var foot_height: float = 1.7
@export var vehicle_distance: float = 7.2
@export var vehicle_height: float = 2.3
@export var speed_distance_bonus: float = 2.4   # то ин қадар дуртар дар суръати баланд
@export var speed_fov_bonus: float = 10.0
@export var min_distance: float = 1.2
@export var smoothing: float = 6.0

var distance_scale: float = 1.0
var base_fov: float = 72.0
var player: PlayerController
var camera: Camera3D
var pivot: Node3D
var current_distance: float = 4.6
var current_height: float = 1.7

func _ready() -> void:
	name = "CameraRig"
	reload_settings()
	player = get_parent() as PlayerController
	if player != null:
		pivot = player.get_node_or_null("CameraPivot") as Node3D
		if pivot != null:
			camera = pivot.get_node_or_null("Camera3D") as Camera3D
	if camera != null:
		camera.fov = base_fov
		current_distance = foot_distance * distance_scale
		camera.position = Vector3(0.0, 0.0, current_distance)

func reload_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		distance_scale = clampf(float(cfg.get_value("settings", "camera_distance", 1.0)), 0.7, 1.5)
		base_fov = clampf(float(cfg.get_value("settings", "camera_fov", 72.0)), 60.0, 90.0)

func _process(delta: float) -> void:
	if camera == null or pivot == null or not is_instance_valid(player):
		return
	var in_vehicle: bool = is_instance_valid(player.current_vehicle)
	var speed: float = 0.0
	if in_vehicle:
		speed = player.current_vehicle.linear_velocity.length()
	var speed_t: float = clampf(speed / 40.0, 0.0, 1.0)
	var want_dist: float = (vehicle_distance + speed_distance_bonus * speed_t if in_vehicle else foot_distance) * distance_scale
	var want_height: float = vehicle_height if in_vehicle else foot_height
	var want_fov: float = base_fov + speed_fov_bonus * speed_t
	var k: float = 1.0 - exp(-smoothing * delta)
	current_height = lerpf(current_height, want_height, k)
	pivot.position.y = current_height

	# Бархӯрди камера бо девор/бино
	var blocked: float = _blocked_distance(want_dist)
	if blocked < current_distance:
		current_distance = blocked   # фавран наздик, то девор намоён нашавад
	else:
		current_distance = lerpf(current_distance, minf(want_dist, blocked), k)
	camera.position = Vector3(0.0, 0.0, current_distance)
	camera.fov = lerpf(camera.fov, want_fov, k)

func _blocked_distance(want: float) -> float:
	var from: Vector3 = pivot.global_position
	var back: Vector3 = pivot.global_transform.basis.z.normalized()
	var to: Vector3 = from + back * (want + 0.3)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var exclude: Array[RID] = [player.get_rid()]
	if is_instance_valid(player.current_vehicle):
		exclude.append(player.current_vehicle.get_rid())
	q.exclude = exclude
	var space := player.get_world_3d().direct_space_state
	for i in range(4):
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			return want
		if hit.get("collider") is StaticBody3D:
			return maxf(from.distance_to(hit.get("position")) - 0.3, min_distance)
		exclude.append(hit.get("rid"))
		q.exclude = exclude
	return want
