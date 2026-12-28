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
	env.tonemap_exposure = 1.15
	env.tonemap_white = 1.4
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.15
	var holder = WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	Settings.changed.connect(func(): sun.shadow_enabled = Settings.preset()["shadows"])
	update()


func _process(delta: float) -> void:
	_sky_wait -= delta
	_drift += delta * 0.006
	if running:
		GameState.time_of_day = fposmod(GameState.time_of_day + delta / 60.0, 24.0)
	update()


func update() -> void:
	var t = GameState.time_of_day
	var height = sin((t - 6.0) / 12.0 * PI)
	var day = clampf(height * 3.0 + 0.25, 0.0, 1.0)
	var golden = clampf(1.0 - absf(height) * 2.0, 0.0, 1.0)
	sun.rotation = Vector3(-deg_to_rad(maxf(12.0, absf(height) * 68.0)), deg_to_rad(-60.0 + (t - 12.0) * 9.0), 0)
	sun.light_energy = lerpf(0.18, 1.15, day)
	sun.light_color = Color("9fb4ff").lerp(Color("fff1da").lerp(Color("ffad5c"), golden), day)
	var top = Color("1c0f3d").lerp(Color("3f86d9").lerp(Color("7a5bb8"), golden), day)
	var horizon = Color("5b2f7a").lerp(Color("bcd9f2").lerp(Color("ff9d6e"), golden), day)
	# The sky is redrawn twice a second; more often costs frames for nothing.
	if _sky_wait <= 0.0:
		_sky_wait = 0.5
		sky.set_shader_parameter("top", top)
		sky.set_shader_parameter("horizon", horizon)
		sky.set_shader_parameter("night", 1.0 - day)
		sky.set_shader_parameter("drift", _drift)
		sky.set_shader_parameter("clouds", 1.0 if Settings.layer("depth") else 0.0)
	env.ambient_light_color = Color("6e5a9c").lerp(Color("d5cabb"), day)
	env.ambient_light_energy = 0.7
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
	if district:
		district.set_night(day < 0.6)
		district.lamp_material.emission_enabled = day < 0.6
