extends SceneTree
# Off-screen or windowed only. Do not use --headless for a graphics test.
# Each shot is a short camera move at a fixed simulation rate. The timer
# measures actual elapsed wall time between completed render callbacks.
# After six warm-up frames we sample 18 frames per shot. No disk I/O is timed.
var g
func _initialize(): call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var label=args[0] if not args.is_empty() else "low"
	if not label in ["low","medium","high"]:
		printerr("Expected low, medium or high")
		quit(2)
		return
	g=load("res://Coast.tscn").instantiate()
	g.last_flight = false  # Original Midnight Relay scenario
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	g.interact()
	g.set_preset(label)
	if "wet" in args: g.set_weather(true,true)
	print("Config ",label," ",root.size," ",root.scaling_3d_scale," ",root.msaa_3d)
	var shots=[
		["lido",Vector3(-6,0,110),0.,0.],
		["city",Vector3(157,0,88),0.,72.],
		["bridge",Vector3(2,0,194),PI,400.],
		["bay",Vector3(-29,0,93),1.05,0.]]
	var all=[]
	var count=18
	for shot in shots:
		g.yaw=shot[2]
		g.ride.rotation.y=shot[2]
		g.ride.position=shot[1]
		g.camera_step(1.)
		g.time=shot[3]
		g.day(g.time)
		g.street_lighting(g.focus().position,g.night)
		var sample=[]
		var calls=0
		var tris=0
		for i in count+6:
			var before=Time.get_ticks_usec()
			g.time+=1./60
			g.ride.position-=g.ride.basis.z*.48
			g.ambient(1./60)
			g.mission(1./60)
			g.camera_step(1./60)
			if i%4==0: g.day(g.time)
			if i%6==0: g.street_lighting(g.focus().position,g.night)
			await RenderingServer.frame_post_draw
			if i<6:continue
			calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			tris+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			sample.append((Time.get_ticks_usec()-before)/1000.)
		all.append_array(sample)
		print(shot[0]," ",snapped(1000.*count/sample.reduce(func(a,b):return a+b),.1)," fps | ",int(calls/count)," draws | ",int(tris/count)," tris")
		if "shots" in args: root.get_texture().get_image().save_png("user://"+label+"-"+shot[0]+".png")
	all.sort()
	print("Overall ",label," ",snapped(1000.*all.size()/all.reduce(func(a,b):return a+b),.1)," fps | p50 ",snapped(all[all.size()/2],.1)," p95 ",snapped(all[int(all.size()*.95)],.1)," ms")
	g.sound.select(null)
	await create_timer(.15).timeout
	g.queue_free()
	await process_frame
	await process_frame
	quit()
