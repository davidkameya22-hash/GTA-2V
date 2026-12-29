extends Node3D
## Sun, sky and streetlights following the in-game clock. One hour is one minute.

var district
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var _sky_wait: float = 0.0
var _drift: float = 0.0
var running: bool = true
var bounce: DirectionalLight3D
const Kit = preload("res://scripts/world/mesh_kit.gd")
## Rainy season: showers come and go once the game turns weather on.
var weather: bool = false
var wet: float = 0.0
var _rain: CPUParticles3D
var _weather_wait: float = 240.0
var _raining: bool = false


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = Settings.preset()["shadows"]
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	# A soft fill from the opposite side stands in for bounced sunlight.
	bounce = DirectionalLight3D.new()
	bounce.shadow_enabled = false
	bounce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(bounce)
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/sky.gdshader")
	var sky_res = Sky.new()
	sky_res.sky_material = sky
	sky_res.radiance_size = Sky.RADIANCE_SIZE_64
	sky_res.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky_res
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.tonemap_white = 1.4
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.15
	# A touch more colour and punch, as in an afternoon film grade.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var holder = WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	Settings.changed.connect(func(): sun.shadow_enabled = Settings.preset()["shadows"])
	_build_rain()
	update()


func _process(delta: float) -> void:
	_sky_wait -= delta
	_drift += delta * 0.006
	if running:
		GameState.time_of_day = fposmod(GameState.time_of_day + delta / 60.0, 24.0)
	_tick_weather(delta)
	update()


func rain(on: bool) -> void:
	_raining = on
	_weather_wait = randf_range(50.0, 90.0) if on else randf_range(240.0, 480.0)


func _tick_weather(delta: float) -> void:
	if not weather:
		return
	_weather_wait -= delta
	if _weather_wait <= 0.0:
		rain(not _raining)
	wet = move_toward(wet, 1.0 if _raining else 0.0, delta / 6.0)
	_rain.emitting = wet > 0.3 and Settings.layer("effects")
	var camera = get_viewport().get_camera_3d()
	if camera:
		_rain.global_position = camera.global_position + Vector3(0, 9, 0) - camera.global_transform.basis.z * 8.0


func _build_rain() -> void:
	_rain = CPUParticles3D.new()
	_rain.emitting = false
	_rain.amount = 350 if OS.has_feature("mobile") else 1200
	_rain.lifetime = 0.7
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(16, 1, 16)
	_rain.direction = Vector3(0.08, -1, 0)
	_rain.spread = 2.0
	_rain.gravity = Vector3(0, -12, 0)
	_rain.initial_velocity_min = 16.0
	_rain.initial_velocity_max = 20.0
	var streak = BoxMesh.new()
	streak.size = Vector3(0.012, 0.55, 0.012)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.84, 0.95, 0.42)
	streak.material = m
	_rain.mesh = streak
	add_child(_rain)


func update() -> void:
	var t = GameState.time_of_day
	var height = sin((t - 6.0) / 12.0 * PI)
	var day = clampf(height * 3.0 + 0.25, 0.0, 1.0)
	var golden = clampf(1.0 - absf(height) * 2.0, 0.0, 1.0)
	sun.rotation = Vector3(-deg_to_rad(maxf(12.0, absf(height) * 68.0)), deg_to_rad(-60.0 + (t - 12.0) * 9.0), 0)
	sun.light_energy = lerpf(0.18, 1.15, day)
	sun.light_color = Color("9fb4ff").lerp(Color("fff1da").lerp(Color("ffad5c"), golden), day)
	var top = Color("101636").lerp(Color("3f86d9").lerp(Color("7a5bb8"), golden), day)
	var horizon = Color("39406e").lerp(Color("bcd9f2").lerp(Color("ff9d6e"), golden), day)
	# The sky is redrawn twice a second; more often costs frames for nothing.
	if _sky_wait <= 0.0:
		_sky_wait = 0.5
		sky.set_shader_parameter("top", top)
		sky.set_shader_parameter("horizon", horizon)
		sky.set_shader_parameter("night", 1.0 - day)
		sky.set_shader_parameter("drift", _drift)
		sky.set_shader_parameter("clouds", 1.0 if Settings.layer("depth") else 0.0)
	env.ambient_light_color = Color("7b80a8").lerp(Color("d5cabb"), day)
	env.ambient_light_energy = lerpf(0.95, 0.7, day)
	env.fog_light_color = horizon.lerp(Color("c9a27e"), 0.35 * day)
	var lit = Settings.layer("light")
	env.glow_enabled = lit
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = Settings.layer("depth")
	bounce.visible = lit
	bounce.rotation = Vector3(-0.35, sun.rotation.y + PI, 0)
	bounce.light_color = Color("ffc08a").lerp(Color("9db8e8"), 1.0 - golden)
	bounce.light_energy = 0.25 * day
	# Cloud takes the sun away and thickens the air.
	sun.light_energy *= 1.0 - wet * 0.65
	env.ambient_light_color = env.ambient_light_color.lerp(Color("8b93a6"), wet * 0.6)
	env.fog_light_color = env.fog_light_color.lerp(Color("8e96a4"), wet * 0.8)
	env.fog_density = 0.0022 + wet * 0.006
	Kit.set_windows(day < 0.45 or wet > 0.7)
	if district:
		district.set_night(day < 0.6)
		district.lamp_material.emission_enabled = day < 0.6
