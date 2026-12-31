extends "res://waterfront.gd"

var sun = DirectionalLight3D.new()
var env = Environment.new()
var sky_mat = ShaderMaterial.new()
var night = 0.
var rain = 0.
var raining = false
var shower = MultiMeshInstance3D.new()
var rain_mat = ShaderMaterial.new()
var shift_time = 0.
var last_clock = 0.
var period = "Sunset"

func build():
	prepare()
	seed(813)
	var world = WorldEnvironment.new()
	world.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky_mat.shader = preload("res://sunset.gdshader")
	sky_mat.set_shader_parameter("field",field)
	env.sky.sky_material = sky_mat
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0
	add_child(world)
	add_child(sun)
	sun.shadow_bias = .045
	sun.shadow_normal_bias = 1.5
	sun.shadow_blur = 1.55
	roads()
	spans()
	waterfront()
	districts()
	coastal_detail()
	bake()
	add_rain()
	day(0)

func add_rain():
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var drop = QuadMesh.new()
	drop.size = Vector2(.018,.39)
	mm.mesh = drop
	mm.instance_count = 1450
	var rng = RandomNumberGenerator.new()
	rng.seed = 211
	for i in mm.instance_count:
		var p = Vector3(rng.randf()*23,rng.randf()*13,rng.randf()*23)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	rain_mat.shader = preload("res://shower.gdshader")
	shower.material_override = rain_mat
	shower.multimesh = mm
	shower.custom_aabb = AABB(Vector3(-700,-100,-700),Vector3(1400,300,1400))
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower.visible = false
	add_child(shower)

func set_weather(wet,immediate=false):
	raining = wet
	if immediate: rain = float(wet)
	day(last_clock)

func weather_step(dt):
	rain = move_toward(rain,float(raining),dt*.5)

func skip_time(t):
	# Offset just the sky clock. Chases, traffic and mission timers keep running.
	var next = {"Sunset":125.,"Night":274.,"Dawn":399.,"Day":0.}
	shift_time = next[period]-t
	day(t)

func day(t):
	last_clock = t
	var phi = .41-(t+shift_time)*.012
	# Slow the sun near the horizon, without introducing a jump at midnight.
	var a = phi-.405*sin(2.*phi)
	var height = sin(a)
	var light = smoothstep(-.22,.47,height)
	var dusk = (1.-smoothstep(.117,.47,absf(height)))*smoothstep(-.22,.045,height)
	night = 1.-smoothstep(-.12,.15,height)
	period = ("Sunset" if cos(a)>0. else "Dawn") if absf(height)<.18 else ("Day" if height>0 else "Night")
	var lamps_on = 1.-smoothstep(-.012,.205,height-rain*.085)
	for node in glow_nodes: node.visible = lamps_on>.02
	for glow in halos:
		glow.set_shader_parameter("night",lamps_on)
		glow.set_shader_parameter("rain",rain)
	# Match the light's azimuth to the sky. Lift the shadow caster slightly
	# near sunset so road shadows don't stretch through an entire block.
	var orbit = Basis.from_euler(Vector3(-a,PI+.323,0)).z
	var direction = orbit if height>=0 else -orbit
	direction.y = maxf(.22,direction.y)
	sun.look_at_from_position(direction*200,Vector3.ZERO,Vector3.UP if absf(direction.y)<.9999 else Vector3.FORWARD)
	var power = (.14+.23*light+.16*dusk)*(1.-rain*.76)
	sun.light_energy = power
	sun.light_color = Color("99b9ff").lerp(Color("fff6dd"),light).lerp(Color("ffb470"),dusk)
	env.ambient_light_color = Color("758aca").lerp(Color("fff8ee"),light).lerp(Color("eed6db"),dusk*.54).lerp(Color("a9bbe2"),.3*rain)
	env.ambient_light_energy = .47+.19*light-.046*rain
	var top = Color("0a112e").lerp(Color("2876b2"),light).lerp(Color("424479"),dusk)
	var mid = Color("242e59").lerp(Color("84c5e6"),light).lerp(Color("bc728d"),dusk)
	var horizon = Color("514773").lerp(Color("e7eee8"),light).lerp(Color("ff9f66"),dusk)
	top = top.lerp(Color("152139").lerp(Color("4b5b70"),light),rain*.79)
	mid = mid.lerp(Color("384363").lerp(Color("8b9dac"),light),rain*.85)
	horizon = horizon.lerp(Color("495677").lerp(Color("c6d0d4"),light),rain*.88)
	sky_mat.set_shader_parameter("zenith",top)
	sky_mat.set_shader_parameter("mid_sky",mid)
	sky_mat.set_shader_parameter("drift",fmod(t*.00027,1.))
	for mat in [sky_mat,glass_mat]: mat.set_shader_parameter("horizon",horizon)
	for mat in [sky_mat,ocean_mat,pavement_mat]:
		mat.set_shader_parameter("disc",orbit)
		mat.set_shader_parameter("rain",rain)
		mat.set_shader_parameter("night",night)
	for mat in [sky_mat,pavement_mat]: mat.set_shader_parameter("sunset",dusk)
	pavement_mat.set_shader_parameter("sky_tint",horizon)
	glass_mat.set_shader_parameter("night",maxf(lamps_on,.09))
	# Compatibility computes illumination in display space.
	fast_mat.set_shader_parameter("ambient",Vector3(env.ambient_light_color.r,env.ambient_light_color.g,env.ambient_light_color.b)*(env.ambient_light_energy+.105))
	fast_mat.set_shader_parameter("key",Vector3(sun.light_color.r,sun.light_color.g,sun.light_color.b)*power)
	fast_mat.set_shader_parameter("light_dir",sun.basis.z)
	env.fog_light_color = horizon.lerp(mid,.34)
	env.fog_density = [.0036,.00255,.0018][level]+.0037*rain
	ocean_mat.set_shader_parameter("sky_color",horizon)
	ocean_mat.set_shader_parameter("upper",mid)
	ocean_mat.set_shader_parameter("daylight",.14+.86*light+.17*dusk)
	shower.visible = rain>.01
	rain_mat.set_shader_parameter("rain",rain)
	rain_mat.set_shader_parameter("night",night)
