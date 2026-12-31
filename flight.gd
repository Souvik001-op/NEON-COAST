extends RefCounted

# LAST FLIGHT. The scene owns movement, the patrol state machine and the
# common stages (0 pickup, 1 course, 2 pursuit, 3 terminal, 4 free drive).
const LIMIT = 90.
const RADIUS = 8.4
const GATES = [Vector3(-1,0,49),Vector3(119,0,1),Vector3(241,0,-52)]
const NAMES = ["Pier 6","Solaris","Coast 07"]
const BENDS = [Vector3(0,0,0),Vector3(240,0,0),Vector3(240,0,-160)]
var remaining = LIMIT
var cleared = 0
var collected = false
var escaped = false
var result = ""
var cruising = false
var flash = ""
var flash_age = 0.
var seconds_warned = 11
var g

func start(game):
	g = game
	target_marker()

func on_route():
	return g.ride==g.cars[0]

func target():
	if not on_route(): return g.cars[0].position
	if cleared<3: return GATES[cleared]
	return g.terminal

func target_marker():
	var p = target()
	g.beacon.position = p
	g.beacon.rotation.y = g.yaw
	g.beacon.visible = not cruising and result==""
	var radius = 2.65 if not on_route() else (RADIUS if cleared<3 else 10.)
	g.beacon.scale = Vector3(radius/6.,1.,radius/6.)
	for i in [1,2]:
		g.beacon.get_child(-i).position.y = (3.4 if not on_route() else 4.8)+.22*sin(g.time*4)

func cue(event,message):
	g.sound.cue(event)
	flash = message
	flash_age = 1.6

func take_car():
	if collected or not on_route(): return
	g.stage = 1
	collected = true
	cue("start","VELA GT    /    90 SECONDS")

func finish(why):
	if result!="": return
	result = why
	g.stage = 4 if why=="success" else -1
	g.beacon.hide()
	g.sound.select(null)
	g.sound.cue("success" if why=="success" else "fail")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	g.hud.queue_redraw()

func continue_drive():
	if result!="success": return
	result = ""
	cruising = true
	g.speeding = 0.
	g.sound.select(g.ride)
	if not g.touch_mode and g.pad==null: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func step(dt):
	if result!="": return
	flash_age = maxf(0.,flash_age-dt)
	if cruising:
		g.free_roam(dt)
		if g.stage<0: finish("capture")
		return
	take_car()
	if collected:
		remaining = maxf(0.,remaining-dt)
		if remaining<=.000001:
			remaining = 0.
			finish("timeout")
			return
		var second = ceili(remaining)
		if second<=10 and second<seconds_warned:
			seconds_warned = second
			g.sound.cue("tick")
	if collected and on_route() and g.stage==1 and cleared<3:
		if g.ride.position.distance_to(GATES[cleared])<=RADIUS:
			cleared += 1
			if cleared==3:
				g.stage = 2
				g.pursue()
				cue("alarm","3 / 3    PATROL ALERT")
			else:
				cue("gate","CHECKPOINT   %d / 3"%cleared)
	var chasing = g.stage==2
	g.dispatch.update(dt)
	if g.stage<0:
		finish("capture")
		return
	if chasing and g.stage==3:
		escaped = true
		cue("escape","ALL CLEAR    /    SKYPORT")
	if collected and cleared==3 and escaped and g.stage==3 and not g.heat and on_route() and g.ride.position.distance_to(g.terminal)<=10.:
		finish("success")
		return
	target_marker()

# Guide along the road before pointing at the next gate. Bends are driving
# suggestions, never additional hidden requirements.
func bend():
	if not on_route() or cleared==0: return null
	var p = g.ride.position
	match cleared:
		1:
			if p.x<11. and absf(p.z)>11: return BENDS[0]
		2:
			if p.x<228. and p.z>-13: return BENDS[1]
		3:
			if p.z>-148. and p.x>226.: return BENDS[2]
	return null

func instruction():
	var turn = bend()
	var p = g.focus().position
	if not on_route(): return "Return to the turquoise Vela GT"
	if turn!=null:
		var action = "Right" if cleared==1 else "Left"
		if cleared==1 and p.z<0.: action = "Turn"
		return "%s in %d m"%[action,roundi(p.distance_to(turn))]
	if cleared==0: return "Straight, then right"
	if cleared==1 and absf(p.x)<12.: return "Turn right"
	if cleared==1 and p.x>12.: return "Straight, then left"
	if cleared==2 and absf(p.z)<12.: return "Turn left"
	if cleared==3 and p.x>225.: return "Turn left"
	return "Follow the gold marker"

func clock_text():
	var sec = ceili(remaining)
	return "%02d:%02d"%[sec/60,sec%60]
