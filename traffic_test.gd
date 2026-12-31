extends SceneTree
# Let the physics server publish each movement before the next tick. Measuring
# many consecutive test_move calls within one frame would see stale transforms.
const DT = 1./60
var errors = 0

func _initialize(): call_deferred("run")
func check(ok,what):
	if not ok:
		if errors<10: printerr("FAIL ",what)
		errors += 1

func run():
	var g = load("res://Coast.tscn").instantiate()
	g.last_flight = false  # Original Midnight Relay scenario
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	check(g.walkers.size()==26 and g.traffic.size()>=12 and g.dispatch.fleet.size()==3,"population")
	var stats = {}
	for u in g.traffic+g.dispatch.fleet:
		var p = u.body.position
		check(not g.cam.is_position_in_frustum(p+Vector3.UP),"initial spawn "+str(p))
		check(not u.body.test_move(u.body.transform,Vector3.ZERO,null,.001,true),"overlap at spawn "+str(p))
		stats[u] = {"where":p,"travel":0.,"stationary":0.,"pause":0.,"stops":0}
	g.interact()
	var crosses = 0
	var total_us = 0
	var worst = 0
	for i in 7200:
		await physics_frame
		g.time += DT
		var start = Time.get_ticks_usec()
		g.ambient(DT)
		g.dispatch.update(DT)
		total_us += Time.get_ticks_usec()-start
		for u in stats:
			var s = stats[u]
			var p = u.body.position
			var ds = p.distance_to(s.where)
			check(ds<.59,"unexpected teleport")
			s.travel += ds
			s.where = p
			if u not in g.traffic: continue
			var center = g.street.junction(p)
			check(minf(absf(p.x-center.x),absf(p.z-center.z))<8.1,"left street")
			if ds<.0001: s.stationary += DT
			else: s.stationary = 0.
			if u.stops!=s.stops:
				check(s.stationary>.88,"rolled through junction")
				check(p.distance_to(center)>12.5,"stopped in crossing")
				s.stops = u.stops
			s.pause = maxf(s.pause,s.stationary)
		for w in g.walkers:
			if w.crossing: crosses += 1
	var stops = 0
	var shortest = INF
	for u in stats:
		var s = stats[u]
		check(s.travel>450.,"blocked "+str(s.where))
		if u in g.traffic:
			stops += u.stops
			shortest = minf(shortest,s.travel)
			worst = maxf(worst,s.pause)
			check(u.stops>=6 and s.pause<24.,"queue stalled")
	for w in g.walkers: check(w.moves>=1,"pedestrian did not reach a waypoint")
	check(crosses>0,"no zebra crossing used")
	print("120 s | civilians ",g.traffic.size()," | complete stops ",stops," | min travel ",snapped(shortest,.1)," m | longest wait ",snapped(worst,.1)," s")
	print("Patrols ",g.dispatch.fleet.size()," | walkers ",g.walkers.size()," | crossings occupied (walker ticks) ",crosses)
	print("Mean headless AI cost ",snapped(total_us/7200000.,.001)," ms/tick | failures ",errors)
	quit(1 if errors else 0)
