extends AudioStreamPlayer

var clips := {}

func _ready():
	max_polyphony = 6
	clips.scan = _tone(1370,0.115)
	clips.pay = _tone(850,0.32,1280)
	clips.open = _tone(518,0.3,777)
	clips.order = _tone(525,0.18,775)
	clips.checkout = clips.order
	clips.slot = _tone(362,0.082,470)
	clips.drop = _tone(152,0.11,100)
	clips.tap = _tone(480,0.073)
	if DisplayServer.get_name()!="headless": _ambience()

func _tone(hz:float,duration:float,second:=0.0) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var frames := roundi(wav.mix_rate*duration)
	var bytes := PackedByteArray()
	bytes.resize(frames*2)
	for i in frames:
		var t := float(i)/wav.mix_rate
		var h := second if second>0 and t>duration*0.52 else hz
		var gain := minf(1.0,t*300)*pow(1.0-t/duration,0.65)
		bytes.encode_s16(i*2,roundi(sin(TAU*t*h)*gain*10800))
	wav.data = bytes
	return wav

func cue(key:String):
	if DisplayServer.get_name()=="headless": return
	if key=="mop":
		_play_fx("mop",-8)
		return
	stream = clips.get(key,clips.tap)
	play()

var background := {}
var effects := {}
var previous_step := 0
var door_open := false

# Generate filtered noise offline once. Crossfade tails at loop boundaries.
func _texture(kind:String,duration:float,loop:bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	var count := roundi(wav.mix_rate*duration)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5410
	var low := 0.0
	var mid := 0.0
	var tail := 640 if loop else 0
	for i in count+tail:
		var t := float(i)/wav.mix_rate
		var noise := rng.randf_range(-1,1)
		low += 0.036*(noise-low)
		mid += 0.35*(noise-mid)
		var sample := 0.0
		match kind:
			"cooler": sample = 0.11*sin(TAU*98*t)+0.04*sin(TAU*147*t)+0.43*low
			"street": sample = (0.8-0.6*cos(TAU*t/duration))*(low+0.11*mid)
			"rain": sample = 0.37*mid+0.14*noise
			"step": sample = (low*2.9+mid*0.23)*exp(-25*t)+0.07*mid*sin(PI*t/duration)
			"door": sample = (0.77*mid+low+0.05*sin(TAU*(176-39*t)*t))*sin(PI*t/duration)
			"paper": sample = (mid+0.18*noise)*sin(PI*t/duration)*pow(sin(29*t),4)
			"mop": sample = (0.52*mid+low)*absf(sin(2*PI*t/duration))
		if not loop: sample *= minf(1,450*t)*minf(1,150*(duration-t))
		var index := (i%count)*2
		if i>=count:
			sample = lerpf(sample,bytes.decode_s16(index)/30000.0,float(i-count)/tail)
		bytes.encode_s16(index,clampi(roundi(sample*30000),-32767,32767))
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	wav.data = bytes
	return wav

func _ambience():
	for key in ["cooler","street","rain","step","door","mop","paper"]:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		var loop:bool = key in ["cooler","street","rain"]
		channel.stream = _texture(key,4.0 if loop else (0.2 if key=="step" else 0.48),loop)
		channel.volume_db = -80
		if loop:
			background[key] = channel
			channel.play()
		else: effects[key] = channel

func _play_fx(key:String,gain:float):
	var channel:AudioStreamPlayer = effects[key]
	channel.volume_db = volume_db+gain
	channel.play()

func room(at:Vector3,stride:float,near:bool,rain:bool,active:bool,extra_cooler:bool):
	if not background: return
	var street := clampf((at.z+1.0)/10.0,0,1)
	var distance := at.distance_to(Vector3(1,0,-7))
	if extra_cooler: distance = minf(distance,at.distance_to(Vector3(-7.3,0,5.55)))
	background.cooler.volume_db = volume_db-16-minf(26,distance*2.1) if active else -80
	background.street.volume_db = volume_db-41+street*17+(5 if near else 0) if active else -80
	background.rain.volume_db = volume_db-34+street*14 if active and rain else -80
	if near!=door_open and active: _play_fx("door",-12)
	door_open = near
	var step := floori(stride/PI)
	if step!=previous_step and active:
		effects.step.pitch_scale = 1.0 if step%2==0 else 0.94
		_play_fx("step",-8)
	previous_step = step

func customer_step(node:Node3D):
	if not effects: return
	var feet:AudioStreamPlayer3D = node.get_node_or_null("Footsteps")
	if not feet:
		feet = AudioStreamPlayer3D.new()
		feet.name = "Footsteps"
		feet.stream = effects.step.stream
		feet.max_distance = 7.5
		feet.unit_size = 1.6
		node.add_child(feet)
		feet.position.y = 0.1
	feet.volume_db = volume_db-10
	feet.pitch_scale = 0.92+0.12*sin(node.position.x)
	feet.play()


func package_sound(shape:String):
	if not effects: return
	if shape in ["glass","jar","cup","bowl"]:
		if not clips.has("glass"): clips.glass = _tone(1540,0.16,2160)
		cue("glass")
	elif shape in ["tin","can"]:
		cue("slot")
	else:
		effects.paper.pitch_scale = 1.65 if shape!="crate" else 0.92
		_play_fx("paper",-13)
