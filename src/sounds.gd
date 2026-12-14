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
	stream = clips.get(key,clips.tap)
	play()
