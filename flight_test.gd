extends SceneTree

# Isolated boundary fixtures. The separate flight_route.gd test drives
# the whole route with physical keyboard events and no position changes.
const DT = 1./60.
var g

func _initialize(): call_deferred("run")

func fresh():
	if g==null:
		g = load("res://Coast.tscn").instantiate()
		root.add_child(g)
		current_scene = g
	else:
		g.restart()
		for i in 5: await physics_frame
		g = current_scene
	g.set_physics_process(false)
	await physics_frame
	assert(g.stage==0 and not g.ride and g.flight.remaining==90. and not g.flight.collected)
	assert(not g.heat and not g.flight.cleared and not g.flight.escaped and g.flight.result=="")

func run():
	await fresh()
	for sound in ["start","gate","alarm","escape","tick","success","fail"]:
		var stream = g.sound.jingles[sound]
		assert(stream.get_length()>0. and stream.data.count(0)<stream.data.size())
	for i in 120: g.mission(DT)
	assert(g.flight.remaining==90. and g.flight.clock_text()=="01:30")
	g.hero.position = g.cars[1].position+Vector3.UP*.05
	g.interact()
	g.mission(DT)
	assert(g.ride==g.cars[1] and not g.flight.collected and g.flight.remaining==90.)
	print("Seven mission sounds, untimed briefing and alternate car check passed")
	await fresh()
	g.interact()
	g.mission(DT)
	g.interact()
	assert(not g.ride)
	for i in 60: g.mission(DT)
	assert(g.flight.clock_text()=="01:29")
	g.interact()
	assert(g.ride==g.cars[0])
	for i in (5399-61): g.mission(DT)
	assert(g.flight.clock_text()=="00:01" and g.flight.result=="" and g.flight.seconds_warned==1)
	g.mission(DT)
	assert(g.flight.result=="timeout" and g.flight.clock_text()=="00:00" and g.stage<0)
	print("Clock continued on exit and expired on physics tick 5400")
	await fresh()
	g.interact()
	for p in [g.terminal,g.flight.GATES[2],g.flight.GATES[1]]:
		g.ride.position = p
		g.mission(DT)
		assert(g.flight.cleared==0 and g.stage==1 and not g.heat)
	for i in 3:
		g.ride.position = g.flight.GATES[i]
		await physics_frame
		g.mission(DT)
		g.mission(DT)
		assert(g.flight.cleared==i+1)
	assert(g.heat==1 and g.stage==2 and g.dispatch.seen)
	g.ride.position = g.terminal
	g.mission(DT)
	assert(g.stage==2 and g.flight.result=="" and not g.flight.escaped)
	print("Early terminal, out-of-order, repeat gates and arrival under alert rejected")
	g.ride.position = g.flight.GATES[2]
	for i in 900:
		await physics_frame
		g.mission(DT)
		if g.flight.result!="": break
	assert(g.flight.result=="capture" and g.stage==-1)
	await fresh()
	g.interact()
	g.mission(DT)
	assert(g.stage==1 and g.flight.remaining<90.)
	print("Patrol interception, restart after both failures and fresh pickup passed")
	quit()
