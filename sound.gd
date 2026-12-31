extends Node

var motor = AudioStreamPlayer.new()
var skid = AudioStreamPlayer.new()
var thump = AudioStreamPlayer.new()
var current
var muted = false

func _ready():
	build_cues()
	var rng = RandomNumberGenerator.new()
	rng.seed = 823
	for player in [motor,skid,thump]:
		var wave = AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var data = PackedByteArray()
		data.resize(22050)
		for i in 11025:
			var t = i/22050.
			var noise = rng.randf_range(-1,1)
			var a = TAU*60*t
			var v = .45*sin(a)+.23*sin(2*a)+.12*sin(3*a)+.08*sin(5*a)+.04*noise
			if player==skid: v = .33*noise+.29*sin(a*13+sin(a*.4)*2)
			if player==thump: v = exp(-14*t)*(.49*noise+.48*sin(a*(1.3-t)))
			data.encode_s16(i*2,int(v*32000))
		wave.data = data
		if player!=thump:
			wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wave.loop_end = 11025
		player.stream = wave
		add_child(player)

func select(car):
	if muted: chime.stop()
	if current:
		current.engine_changed.disconnect(rev)
		current.impact.disconnect(crash)
	current = car
	motor.stop()
	skid.stop()
	if current and not muted:
		current.engine_changed.connect(rev)
		current.impact.connect(crash)
		rev(current.rpm,1,0.,0.)
		if DisplayServer.get_name()=="headless": return
		motor.play()
		skid.play()
	else:
		current = null

func rev(rpm,gear,load_factor,slip):
	motor.pitch_scale = [.94,1.14,.71][current.kind]*(.59+rpm/2500.)
	motor.volume_db = -28+load_factor*6+rpm*.001
	skid.volume_db = lerpf(-65,-19,smoothstep(.16,.5,slip))

func crash(strength):
	if strength<.12 or DisplayServer.get_name()=="headless": return
	thump.volume_db = lerpf(-16,-5,strength)
	thump.play()

# Small, original note sequences generated once. Independent playback keeps
# mission feedback audible over the motor, without audio-file dependencies.
var jingles = {}
var chime = AudioStreamPlayer.new()

func build_cues():
	add_child(chime)
	chime.volume_db = -9.
	for item in [
		["start",[330,495,660],.105],["gate",[660,988],.105],
		["alarm",[554,831,554,831],.135],["escape",[659,784,988],.125],
		["tick",[880],.075],["success",[392,494,587,784,988,1175],.16],
		["fail",[392,330,294,196],.22]]:
		var data = PackedByteArray()
		var samples = roundi(22050*item[2])
		data.resize(2*samples*item[1].size())
		for k in item[1].size():
			var freq = item[1][k]
			for i in samples:
				var t = i/22050.
				var envelope = minf(1.,t*140.)*pow(1.-float(i)/samples,1.4)
				var v = sin(TAU*freq*t)+.19*sin(TAU*2.*freq*t)
				data.encode_s16((k*samples+i)*2,int(v*envelope*23000))
		var wav = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		wav.data = data
		jingles[item[0]] = wav

func cue(event):
	if muted or DisplayServer.get_name()=="headless": return
	chime.stream = jingles[event]
	chime.play()
