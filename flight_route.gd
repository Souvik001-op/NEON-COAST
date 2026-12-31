extends SceneTree
# End-to-end drive using keyboard events, with normal physics and all AI on.
var held = {}
func _initialize(): call_deferred("run")

func key(code,down):
	if held.get(code,false)==down: return
	held[code] = down
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func run():
	var g = load("res://Coast.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	var slow = "--careful" in OS.get_cmdline_user_args()
	for i in (260 if slow else 15): await physics_frame
	assert(not g.ride and not g.flight.collected and g.flight.remaining==90.)
	tap(KEY_E)
	await physics_frame
	assert(g.ride==g.cars[0] and g.flight.collected)
	if "--delay" in OS.get_cmdline_user_args():
		for frame in 3180: await physics_frame
	var turn = 0
	var prev = []
	var spotted = false
	var searched = false
	for i in 5500:
		await physics_frame
		var p = g.ride.position
		var v = g.speed
		var state = [g.flight.cleared,g.stage,g.heat,g.dispatch.searching]
		spotted = spotted or (g.heat>0 and g.dispatch.seen)
		searched = searched or g.dispatch.searching
		if state!=prev or i%240==0:
			print("t=",snapped(90.-g.flight.remaining,.01)," ",state," ",p," km/h ",roundi(v*3.6))
			prev = state
		if g.flight.result!="": break
		if turn==0 and p.z<19.: turn=1
		if turn==1 and p.x>230.: turn=2
		if turn==2 and p.z<-152.: turn=3
		var target = [Vector3(-6,0,p.z-20),Vector3(p.x+13,0,5.8),Vector3(246,0,p.z-14),Vector3(p.x-14,0,-168)][turn]
		var delta = target-p
		var heading = atan2(-delta.x,-delta.z)
		var error = wrapf(g.ride.rotation.y-heading,-PI,PI)
		var left = [p.z-19.,230.-p.x,p.z+152.,p.x-120.][turn]
		var cap = 19. if slow else 32.
		if turn==2 and p.z<0: cap = 36. if slow else 39.
		if left<maxf(5.,(v*v-225.)/54.+3.) or absf(error)>.36: cap = 15.
		key(KEY_A,error<-.066)
		key(KEY_D,error>.066)
		key(KEY_W,v<cap)
		key(KEY_S,v>cap+1.3)
	for code in [KEY_W,KEY_S,KEY_A,KEY_D]: key(code,false)
	var ok = g.flight.result=="success" and g.flight.cleared==3 and g.flight.escaped and spotted and searched and g.flight.remaining>0
	print("Full route ",g.flight.result," | pursuit seen ",spotted," | search ",searched," | remaining ",snapped(g.flight.remaining,.01))
	if ok and slow:
		tap(KEY_ENTER)
		for i in 6: await physics_frame
		ok = g.flight.cruising and g.flight.result=="" and g.stage==4 and g.ride!=null and not g.beacon.visible
		print("Continued to free drive ",ok)
	if ok:
		tap(KEY_R)
		for i in 5: await physics_frame
		var fresh = current_scene
		ok = fresh!=null and fresh.flight.remaining==90. and fresh.flight.cleared==0 and fresh.stage==0 and not fresh.ride and not fresh.heat
		print("Fresh mission on restart ",ok)
	quit(0 if ok else 1)
