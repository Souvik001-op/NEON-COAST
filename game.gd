extends "res://district.gd"

var hero = CharacterBody3D.new()
var cam = Camera3D.new()
var avatar
var cars = []
var ride
var speed: float:
	get: return ride.speed if ride else 0.
	set(value):
		if ride: ride.speed = value
var sound = preload("res://sound.gd").new()
var yaw = 0.0
var pitch = .158
var look = 0.0
var time = 0.0

var pad
var touch_mode = false
var quality = ""
var browser_paused = false
var flight = preload("res://flight.gd").new()
var last_flight = true
var restarting = false

func _ready():
	add_child(sound)
	add_child(city)
	build()
	add_child(hero)
	solid(hero,Vector3(0,.98,0),Vector3(.63,1.96,.63))
	avatar = person(hero,"ed3559")
	hero.position = Vector3(-9.6,.05,119)
	var car = player_car(self,"13d9cf",0)
	car.position = Vector3(-6,0,117)
	cars.append(car)
	add_child(cam)
	cam.near = .07
	if OS.has_feature("web"):
		pad = JavaScriptBridge.get_interface("window").ncPad
		if pad!=null: get_viewport().disable_3d = pad.paused
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if "--relay" in OS.get_cmdline_user_args(): last_flight = false
	if pad!=null: last_flight = pad.mission=="flight"
	camera_step(1)
	populate()
	if last_flight: flight.start(self)
	var renderer = RenderingServer.get_video_adapter_name().to_lower()
	var initial = "low" if pad!=null or "llvmpipe" in renderer or "swiftshader" in renderer else "medium"
	if pad!=null: initial = pad.quality
	for n in PRESETS:
		if "--"+n in OS.get_cmdline_user_args(): initial = n
	if "--lite" in OS.get_cmdline_user_args():
		initial = "low"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_preset(initial)
	get_viewport().size_changed.connect(size_for_display)
	if "--rain" in OS.get_cmdline_user_args() or (pad!=null and pad.rain): set_weather(true,true)
	for c in cars: contact(c,3.8,6.4)
	for u in traffic+dispatch.fleet: contact(u.body,3.6,6.3)
	foot_shadow = contact(hero,1.26,1.12)
	foot_shadow.position.y = .055
	for rear in [false,true]:
		var beam = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(4.2,3.8) if rear else Vector2(11.,16.)
		beam.mesh = plane
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://beams.gdshader")
		mat.set_shader_parameter("rear",rear)
		beam.material_override = mat
		beam.visible = false
		add_child(beam)
		footprints.append(beam)

var footprints = []
func car_lights():
	for i in footprints.size():
		var beam = footprints[i]
		beam.visible = ride!=null and (night>.03 or rain>.1)
		if not beam.visible: continue
		beam.transform = ride.transform.translated_local(Vector3(0,.069,3.75 if i else -9.3))
		beam.material_override.set_shader_parameter("power",maxf(night,rain*.61))
		beam.material_override.set_shader_parameter("wet",rain)

const PRESETS = ["low","medium","high"]
var foot_shadow
var settings_toast = 0.
func size_for_display():
	var vp = get_viewport()
	var width = maxf(1.,vp.get_visible_rect().size.x)
	# Bound the low-end fill cost on wide screens. Canvas UI remains native.
	var actual = maxf(width,get_window().size.x)
	vp.scaling_3d_scale = [clampf(640./actual,.31,.5),.78,1.][level]

func set_preset(name_id):
	if name_id=="lite": name_id = "low"
	var tier = PRESETS.find(name_id)
	if tier<0: return
	quality = name_id
	var vp = get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cam.far = [194.,317.,510.][tier]
	sun.shadow_enabled = tier>0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if tier<2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [0.,52.,86.][tier]
	RenderingServer.directional_shadow_atlas_set_size([512,1024,2048][tier],false)
	set_detail(tier)
	size_for_display()
	sky_mat.set_shader_parameter("simple",tier==0)
	shower.multimesh.visible_instance_count = [470,920,1450][tier]
	day(time)
	street_lighting(focus().position,night)
	if pad!=null: pad.quality = quality

func change_setting(k):
	match k:
		KEY_G: set_preset(PRESETS[(level+1)%3])
		KEY_T: skip_time(time)
		KEY_B:
			set_weather(not raining)
			if pad!=null: pad.rain = raining
	settings_toast = 2.5
	hud.queue_redraw()

# The web shell handles touch pointers and menus. Physics, camera, audio and
# mission progress run in the same scene as the desktop edition.
func web_step():
	if pad.period!=period: pad.period = period
	if quality!=pad.quality: set_preset(pad.quality)
	if pad.rain!=raining: set_weather(pad.rain)
	if pad.skipTime:
		pad.skipTime = false
		change_setting(KEY_T)
		pad.period = period
	if touch_mode!=pad.touch:
		touch_mode = pad.touch
		hud.queue_redraw()
	if browser_paused!=pad.paused:
		browser_paused = pad.paused
		get_viewport().disable_3d = browser_paused
		if browser_paused: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		AudioServer.set_bus_mute(0,browser_paused)
	if sound.muted!=pad.muted:
		sound.muted = pad.muted
		sound.select(ride)
	pad.inCar = ride!=null
	pad.velocity = int(absf(speed)*3.6)
	pad.stage = stage
	if last_flight:
		pad.gates = flight.cleared
		pad.seconds = flight.remaining
		pad.result = flight.result
	pad.alert = heat
	pad.searching = dispatch.searching
	pad.ready = true
	if browser_paused: return
	if pad.restart:
		pad.restart = false
		restart()
		return
	if stage<0 or flight.result!="": return
	if pad.enter:
		pad.enter = false
		interact()
	if pad.recover:
		pad.recover = false
		recover()
	if pad.jump:
		pad.jump = false
		if not ride and hero.is_on_floor(): hero.velocity.y = 8
	if pad.dx!=0 or pad.dy!=0:
		yaw -= pad.dx*.007
		pitch = clamp(pitch+pad.dy*.005,.04,1.16)
		look = 1.25
		pad.dx = 0
		pad.dy = 0

func restart():
	if restarting: return
	restarting = true
	if pad!=null:
		pad.enter = false
		pad.recover = false
		pad.jump = false
		pad.result = ""
	get_tree().call_deferred("reload_current_scene")

func _input(e):
	if restarting or (pad!=null and pad.paused): return
	if flight.result!="":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_R: restart()
			if e.keycode==KEY_ENTER: flight.continue_drive()
		if (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			if hud.retry_box.has_point(e.position): restart()
			elif hud.free_box.has_point(e.position): flight.continue_drive()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x*.003
		pitch = clamp(pitch+e.relative.y*.003,.04,1.16)
		look = 1.25
	if e is InputEventMouseButton and e.pressed and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E: interact()
			KEY_G,KEY_B,KEY_T: change_setting(e.keycode)
			KEY_F: recover()
			KEY_M:
				sound.muted = not sound.muted
				if pad!=null: pad.muted = sound.muted
				sound.select(ride)
			KEY_R: restart()
			KEY_SPACE:
				if not ride and hero.is_on_floor(): hero.velocity.y = 8

func closest():
	for c in cars:
		if hero.position.distance_to(c.position)<4.6: return c
	return null

func interact():
	if ride:
		if abs(speed)>2: return
		for offset in [Vector3.LEFT*2,Vector3.RIGHT*2,Vector3.BACK*3,Vector3.FORWARD*3]:
			var p = ride.position+ride.basis*offset+Vector3.UP*.08
			# Guardrails can be narrower than an exit offset. Reject unsupported
			# destinations and those reached through a wall.
			var space = get_world_3d().direct_space_state
			var side_ray = PhysicsRayQueryParameters3D.create(ride.position+Vector3.UP*.55,p+Vector3.UP*.55,1,[ride.get_rid()])
			if space.intersect_ray(side_ray): continue
			var floor_ray = PhysicsRayQueryParameters3D.create(p+Vector3.UP*.25,p-Vector3.UP*.23)
			if space.intersect_ray(floor_ray).is_empty(): continue
			var q = PhysicsShapeQueryParameters3D.new()
			q.shape = hero.get_child(0).shape
			q.transform.origin = p+Vector3.UP*.98
			if get_world_3d().direct_space_state.intersect_shape(q).is_empty():
				hero.position = p
				hero.visible = true
				hero.get_child(0).disabled = false
				sound.select(null)
				ride.park()
				ride = null
				return
	else:
		ride = closest()
		if ride:
			sound.select(ride)
			hero.visible = false
			hero.get_child(0).disabled = true
			hero.velocity = Vector3.ZERO
			look = 0
			if last_flight: flight.take_car()

# Sample nearby lane centres and choose the closest unobstructed one.
# Keep the mission and alert state, including the pursuit timer.
func recover():
	if not ride or stage<0: return false
	var candidates = []
	for x in [0,80,160,240]:
		var outer = x in [0,240]
		for z in range(-242 if outer else -156,309 if outer else 157,6):
			candidates.append(Vector3(x,0,z))
	for z in [-294,-160,-80,0,80,160,360]:
		var end_turn = z in [-294,360]
		for x in range(52 if end_turn else 0,189 if end_turn else 241,6):
			candidates.append(Vector3(x,PI/2,z))
	for side in [-1,1]:
		for s in [-1,1]:
			for i in 12:
				var t = i*PI/24
				var p = curve_point(side,s,t)
				candidates.append(Vector3(p.x,-s*side*t,p.z))
	var origin = ride.position
	origin.y = 0
	candidates.sort_custom(func(a,b): return a.distance_squared_to(origin)<b.distance_squared_to(origin))
	var q = PhysicsShapeQueryParameters3D.new()
	q.shape = BoxShape3D.new()
	q.shape.size = Vector3(3.,2.15,6.)
	q.exclude = [ride.get_rid()]
	for candidate in candidates:
		var b = Basis(Vector3.UP,candidate.y)
		if b.z.dot(ride.basis.z)<0: b = b.rotated(Vector3.UP,PI)
		var p = Vector3(candidate.x,0,candidate.z)
		q.transform = Transform3D(b,p+Vector3.UP*1.15)
		if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): continue
		ride.transform = Transform3D(b,p)
		ride.park()
		dispatch.sensor = 0.
		yaw = ride.rotation.y
		pitch = .216
		look = 0
		camera_step(1.)
		return true
	return false

func key(k):
	if touch_mode:
		match k:
			KEY_W: return maxf(0.,pad.y)
			KEY_S: return maxf(0.,-pad.y)
			KEY_D: return maxf(0.,pad.x)
			KEY_A: return maxf(0.,-pad.x)
			KEY_SPACE: return float(pad.brake)
			KEY_SHIFT: return float(pad.run)
	return float(Input.is_physical_key_pressed(k))

func _physics_process(dt):
	if pad!=null:
		web_step()
		if browser_paused: return
	if stage<0 or restarting or flight.result!="": return
	time += dt
	weather_step(dt)
	settings_toast = maxf(0.,settings_toast-dt)
	foot_shadow.visible = hero.position.y<.2
	if Engine.get_physics_frames()%4==0: day(time)
	if Engine.get_physics_frames()%6==0: street_lighting(focus().position,night)
	var x = key(KEY_D)-key(KEY_A)
	var gas = key(KEY_W)-key(KEY_S)
	if ride:
		drive(dt,x,gas,key(KEY_SPACE)>0)
	else:
		var v = Vector3(x,0,-gas).limit_length().rotated(Vector3.UP,yaw)*(4.7+4*key(KEY_SHIFT))
		hero.velocity.x = v.x
		hero.velocity.z = v.z
		hero.velocity.y -= 22*dt
		if v.length()>0: avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-v.x,-v.z),.22)
		hero.move_and_slide()
		stride(avatar,sin(time*12)*v.length()*.087 if hero.is_on_floor() else .4)
	ambient(dt)
	mission(dt)
	camera_step(dt)

func drive(dt,x,gas,brake):
	ride.drive(dt,x,gas,brake)

func focus():
	return ride if ride else hero

func camera_step(dt):
	car_lights()
	look -= dt
	if ride and look<=0:
		yaw = lerp_angle(yaw,ride.rotation.y+ride.slip*.46,1-exp(-7.2*dt))
		pitch = lerp(pitch,.211,1-exp(-3*dt))
	var ratio = absf(speed)/39.
	cam.fov = lerpf(cam.fov,72.+ratio*9.,1.-exp(-4.*dt))
	var target = focus().position+Vector3.UP*(1.34 if ride else 1.36)
	if ride:
		target.y += .11*ride.kind+ride.shell.position.y*.38+sin(time*49)*ride.last_impact*.1
		if look<=0: target -= ride.basis.z*ratio*.86
	cam.rotation = Vector3(-pitch,yaw,0)
	var end = target+cam.basis.z*(7.6+ratio*1.35+ride.kind*.25 if ride else 5.1)
	var ray = PhysicsRayQueryParameters3D.create(target,end,1,[focus().get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit: end = hit.position-cam.basis.z*.18
	cam.position = end if hit else cam.position.lerp(end,1-exp(-19*dt))

var walkers = []
var traffic = []
var stage = 0
var pickup = Vector3(-4,0,0)
var terminal = Vector3(120,0,-170)
var dispatch = preload("res://pursuit.gd").new()
var street = preload("res://streets.gd").new()
var heat = 0
var hot_time = 0.
var clear_time = 0.
var caught = 0.
var beacon = Node3D.new()
var hud
var speeding = 0.

func populate():
	for p in bays:
		var car = player_car(self,["ffc433","fe5963","4586ee","bb6cea","45d9ac"][bays.find(p)%5],(bays.find(p)+1)%3)
		car.position = p
		car.rotation.y = PI/2 if bays.find(p)%3!=1 else -PI/2
		cars.append(car)
	street.populate(self)
	traffic = street.drivers
	walkers = street.people
	dispatch.populate(self)
	add_child(beacon)
	for i in 32:
		var a = i*TAU/32
		part(beacon,Vector3(sin(a)*6,.105,cos(a)*6),Vector3(1.05,.14,.26),"#ffe46d").rotation.y = a
	for i in [-1,1]:
		part(beacon,Vector3(i*.56,4,0),Vector3(1.52,.3,.3),"#ffe46d").rotation.z = i*.7
	hud = preload("res://hud.gd").new()
	hud.game = self
	add_child(hud)

func ambient(dt):
	street.update(dt)

func pursue():
	dispatch.begin()

func free_roam(dt):
	if not heat:
		speeding = speeding+dt if speed>34 else 0.
		if speeding>3:
			pursue()
			speeding = 0
	dispatch.update(dt)

func mission(dt):
	if last_flight:
		flight.step(dt)
		hud.queue_redraw()
		return
	var p = focus().position
	if stage==0 and ride: stage = 1
	if stage==1 and ride and p.distance_to(pickup)<6.5:
		stage = 2
		pursue()
	if stage>=3: free_roam(dt)
	else: dispatch.update(dt)
	if stage==3 and not heat and ride and p.distance_to(terminal)<7 and abs(speed)<2:
		stage = 4
	beacon.visible = stage in [1,3] and not heat
	beacon.position = pickup if stage==1 else terminal
	beacon.rotation.y = yaw
	for i in [1,2]: beacon.get_child(-i).position.y = 4+.32*sin(time*4)
	hud.queue_redraw()
