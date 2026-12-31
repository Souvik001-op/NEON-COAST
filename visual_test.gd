extends SceneTree

func _initialize(): call_deferred("run")

var failed = 0
func verify(ok,s):
	if not ok:
		failed += 1
		printerr("FAIL ",s)

func run():
	var g = load("res://Coast.tscn").instantiate()
	g.last_flight = false  # Original Midnight Relay scenario
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	g.interact()
	g.ride.position = g.pickup
	g.mission(.016)
	g.mission(.016)
	var start = [g.stage,g.heat,g.ride.position,g.dispatch.last_seen,g.time,g.clear_time,g.hot_time]
	var stages = []
	for i in 525:
		g.day(float(i))
		if stages.is_empty() or stages.back()!=g.period: stages.append(g.period)
		verify(g.sun.basis.is_finite(),"sun transform")
	print("Full cycle ",stages)
	verify(stages==["Sunset","Night","Dawn","Day","Sunset"],"cycle")
	g.day(0)
	for target in ["Night","Dawn","Day","Sunset"]:
		g.change_setting(KEY_T)
		verify(g.period==target,"skip to "+target)
		if target=="Night": verify(g.night>.98 and g.glow_nodes[0].visible,"night lights")
		if target=="Day": verify(g.night<.01 and not g.glow_nodes[0].visible,"day lamps off")
	for name_id in ["low","medium","high","low"]:
		g.set_preset(name_id)
		verify(g.quality==name_id,"preset "+name_id)
		verify(g.sun.shadow_enabled==(name_id!="low"),"shadow tier")
		g.change_setting(KEY_B)
		for i in 125: g.weather_step(1./60.)
		g.day(g.time)
		verify(g.shower.visible and g.rain==1. and g.rain_mat.get_shader_parameter("rain")==1.,"rain on")
		g.change_setting(KEY_B)
		for i in 125: g.weather_step(1./60.)
		g.day(g.time)
		verify(not g.shower.visible and g.rain==0.,"rain off")
		print(name_id," scale ",root.scaling_3d_scale," draw range ",g.cam.far," lights ",g.light_limit)
	verify(start==[g.stage,g.heat,g.ride.position,g.dispatch.last_seen,g.time,g.clear_time,g.hot_time],"gameplay unchanged during settings edits")
	print("Visual state failures ",failed)
	quit(1 if failed else 0)
