extends AudioStreamPlayer3D
class_name EngineAudio
## Садои муҳаррики синтезшуда: ҳар модел профили худро дорад
## (4, 6, 8 ё 12 силиндр) ва ҳар мошин тембри каме дигар мегирад.

const MIX_RATE: float = 22050.0
const NEAR_DISTANCE: float = 24.0
const MAX_NPC_VOICES: int = 3
static var npc_voices: int = 0

# Профилҳо: силиндрҳо, rpm-и холостой/максимум, ҳармоникаҳо, ноҳамворӣ, садои ҳаво, баландӣ
const PROFILES: Dictionary = {
	"inline4": {"cyl": 4, "idle": 800.0, "max": 6500.0, "harm": [1.0, 0.55, 0.3, 0.18], "rough": 0.05, "noise": 0.06, "vol": -6.0, "label": "4 силиндр (седан)"},
	"v6": {"cyl": 6, "idle": 750.0, "max": 6800.0, "harm": [1.0, 0.45, 0.35, 0.12], "rough": 0.10, "noise": 0.05, "vol": -5.0, "label": "V6"},
	"inline6_turbo": {"cyl": 6, "idle": 900.0, "max": 7600.0, "harm": [1.0, 0.7, 0.4, 0.25], "rough": 0.04, "noise": 0.08, "vol": -4.0, "turbo": true, "label": "R6 турбо"},
	"v8": {"cyl": 8, "idle": 700.0, "max": 7000.0, "harm": [1.0, 0.35, 0.5, 0.15], "rough": 0.32, "noise": 0.05, "vol": -3.0, "label": "V8"},
	"v8_race": {"cyl": 8, "idle": 1100.0, "max": 9000.0, "harm": [1.0, 0.6, 0.55, 0.35], "rough": 0.2, "noise": 0.09, "vol": -2.0, "label": "V8 пойга"},
	"v12": {"cyl": 12, "idle": 950.0, "max": 8600.0, "harm": [1.0, 0.8, 0.5, 0.4], "rough": 0.03, "noise": 0.05, "vol": -3.0, "label": "V12"},
}
const GEAR_TOPS: Array[float] = [0.0, 22.0, 42.0, 66.0, 95.0, 135.0, 210.0]

var vehicle: VehicleController
var profile: Dictionary
var playback: AudioStreamGeneratorPlayback
var pitch_var: float = 1.0
var phase: float = 0.0
var sub_phase: float = 0.0
var turbo_phase: float = 0.0
var rpm: float = 800.0
var throttle: float = 0.0
var lp: float = 0.0
var active: bool = false
var counted: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

static func profile_for(model_path: String) -> String:
	var p: String = model_path.to_lower()
	if p.contains("supra"):
		return "inline6_turbo"
	if p.contains("gt-race") or p.contains("race"):
		return "v8_race"
	if p.contains("gullwing") or p.contains("supercar"):
		return "v12"
	if p.contains("sports"):
		return "v8"
	if p.contains("black-car"):
		return "v6"
	return "inline4"

func setup(owner_vehicle: VehicleController) -> void:
	vehicle = owner_vehicle
	name = "EngineAudio"
	profile = PROFILES[profile_for(vehicle.model_resource_path)]
	# Ҳар нусхаи мошин тембри худро мегирад
	rng.seed = hash(str(vehicle.get_instance_id()) + vehicle.model_resource_path)
	pitch_var = rng.randf_range(0.93, 1.08)
	rpm = float(profile["idle"])
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.12
	stream = gen
	unit_size = 7.0
	max_distance = 70.0
	volume_db = float(profile["vol"])
	bus = "Master"

func _exit_tree() -> void:
	_set_active(false)

func _set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	if on:
		if not vehicle.is_controlled:
			npc_voices += 1
			counted = true
		play()
		playback = get_stream_playback() as AudioStreamGeneratorPlayback
	else:
		if counted:
			npc_voices = maxi(npc_voices - 1, 0)
			counted = false
		stop()
		playback = null

func _should_play() -> bool:
	if vehicle == null or vehicle.is_destroyed:
		return false
	if vehicle.is_controlled:
		return true
	if not (vehicle.has_npc_driver or not vehicle.race_targets.is_empty()):
		return false
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return false
	var near: bool = cam.global_position.distance_to(vehicle.global_position) < NEAR_DISTANCE
	if near and not active:
		return npc_voices < MAX_NPC_VOICES
	return near

func _process(delta: float) -> void:
	var want: bool = _should_play()
	# Агар мошинро бозигар гирифт, дигар ҳамчун NPC ҳисоб намешавад
	if active and counted and vehicle.is_controlled:
		npc_voices = maxi(npc_voices - 1, 0)
		counted = false
	_set_active(want)
	if not active or playback == null:
		return
	_update_rpm(delta)
	_fill()

func _update_rpm(delta: float) -> void:
	var kmh: float = vehicle.linear_velocity.length() * 3.6
	var target_throttle: float = clampf(absf(vehicle.engine_force) / maxf(vehicle.engine_power, 1.0), 0.0, 1.0)
	throttle = move_toward(throttle, target_throttle, delta * 4.0)
	var idle: float = float(profile["idle"])
	var top: float = float(profile["max"])
	var gear: int = 1
	while gear < GEAR_TOPS.size() - 1 and kmh > GEAR_TOPS[gear]:
		gear += 1
	var lo: float = GEAR_TOPS[gear - 1]
	var hi: float = GEAR_TOPS[gear]
	var frac: float = clampf((kmh - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
	var floor_rpm: float = idle if gear == 1 else lerpf(idle, top, 0.42)
	var target: float = lerpf(floor_rpm, top * 0.95, frac)
	if kmh < 3.0:
		# Дар ҷой газ додан — муҳаррик баланд мешавад
		target = lerpf(idle, top * 0.55, throttle)
	target += throttle * 250.0
	rpm = lerpf(rpm, target, clampf(delta * 6.0, 0.0, 1.0))
	pitch_scale = 1.0
	volume_db = float(profile["vol"]) + lerpf(-4.0, 1.5, throttle)

func _fill() -> void:
	var frames: int = playback.get_frames_available()
	if frames <= 0:
		return
	var buf: PackedVector2Array = PackedVector2Array()
	buf.resize(frames)
	var cyl: float = float(profile["cyl"])
	var fire: float = (rpm / 60.0) * cyl * 0.5 * pitch_var
	var harm: Array = profile["harm"]
	var rough: float = float(profile["rough"])
	var noise_amt: float = float(profile["noise"]) * (0.5 + throttle)
	var turbo: bool = profile.get("turbo", false)
	var inc: float = fire / MIX_RATE
	var sub_inc: float = inc * 0.5
	var turbo_inc: float = (2200.0 + rpm * 0.9) / MIX_RATE
	var gain: float = 0.32 + throttle * 0.28
	var cutoff: float = clampf(0.08 + throttle * 0.25 + rpm / 40000.0, 0.05, 0.6)
	for i in range(frames):
		phase = fposmod(phase + inc, 1.0)
		sub_phase = fposmod(sub_phase + sub_inc, 1.0)
		var t: float = phase * TAU
		var s: float = 0.0
		for k in range(harm.size()):
			s += float(harm[k]) * sin(t * float(k + 1))
		# Ноҳамвории V8 (cross-plane «бу-бу»)
		s += rough * sin(sub_phase * TAU) * 1.6
		s += (rng.randf() * 2.0 - 1.0) * noise_amt
		if turbo:
			turbo_phase = fposmod(turbo_phase + turbo_inc, 1.0)
			s += sin(turbo_phase * TAU) * 0.035 * throttle
		lp += (s - lp) * cutoff
		var v: float = clampf(lp * gain, -1.0, 1.0)
		buf[i] = Vector2(v, v)
	playback.push_buffer(buf)
