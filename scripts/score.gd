extends Node
# Short reusable PCM instruments. The conductor follows encounters without network access.
var notes = {}
var voices = []
var cursor = 0
var step = 0
var remaining = 0.0
var chapter = 0
var intensity = 0
var enabled = true
var speech_duck = false
const MOTIFS = [
	[0,7,3,10,7,5,3,2], [12,7,14,15,7,10,5,7], [0,1,7,8,3,1,7,5],
	[7,12,10,15,7,5,3,10], [12,10,7,5,3,7,2,5], [14,15,12,7,10,8,5,3],
	[0,3,1,7,0,8,7,3], [7,14,15,19,17,14,12,10], [0,6,7,3,1,6,3,1],
	[0,7,12,15,14,10,7,12]]
func _ready():
	for i in range(12):
		var voice = AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for kind in range(9):
		notes[kind] = instrument(kind)

func instrument(kind):
	var rate = 22050
	var length = [1.65,0.65,0.31,0.17,0.32,0.7,1.9,1.4,.2][kind]
	var data = PackedByteArray()
	var samples = int(rate*length)
	data.resize(samples*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 751
	var last = 0.0
	var low = 0.0
	var high = 0.0
	for i in range(samples):
		var t = float(i)/rate
		var p = TAU*220*t
		var noise = rng.randf_range(-1,1)
		var v = 0.0
		match kind:
			0: v = (0.46*sin(p)+0.3*sin(p*1.006)+0.18*sin(p*1.5))*minf(1,t*12)*exp(-1.9*t)
			1: v = (0.64*sin(p*0.5)+0.25*sin(p))*exp(-5*t)
			2: v = sin(TAU*(46*t+2.6*(1-exp(-46*t))))*exp(-15*t)
			3: v = (noise-last)*0.45*exp(-36*t)
			4: v = (noise*0.38+0.58*sin(p*(0.6-t)))*exp(-16*t)
			5: v = (0.5*sin(p*2)+0.25*sin(p*3)+0.2*sin(p*4.01))*exp(-6*t)
			6,7:
				low += .035*(noise-low)
				high += .28*(noise-high)
				var swell = pow(sin(PI*t/length),2.0)
				v = (low*1.6 if kind==6 else (high-low)*.48)*swell*(.8+.2*sin(12*t))
			8: v = (.5*sin(p*.39)+.32*noise)*exp(-25*t)+.18*noise*exp(-49*absf(t-.068))
		last = noise
		data.encode_s16(i*2,int(30000*v*minf(1,(length-t)*24)*minf(1,t*1200)))
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = data
	return sound

func play(kind, pitch = 0, db = -12):
	if not enabled or DisplayServer.get_name() == "headless": return
	var voice = voices[cursor]
	cursor = (cursor+1)%voices.size()
	voice.stream = notes[kind]
	voice.pitch_scale = pow(2.0,pitch/12.0)
	voice.volume_db = db-(10.0 if speech_duck else 0.0)
	voice.play()

func _process(delta):
	if not enabled: return
	remaining -= delta
	if remaining > 0: return
	remaining += 30.0/([91,83,94,116,76,82,111,97,108,99][chapter]+intensity*12)
	var root = [0,5,-2,3,-4,2,-3,7,-5,0][chapter]+[0,-4,3,-2][int(step/8)%4]
	if step%4 == 0:
		play(0,root,-18)
		play(0,root+7,-23)
	if step%2 == 0 or intensity == 2:
		play(5,root+MOTIFS[chapter][(step+int(step/8))%8],-23)
	if step%4 == 0 or (intensity > 0 and step%4 == 2):
		play(1,root-5,-14)
		play(2,0,-13)
	if intensity > 0 and step%2 == 1: play(3,0,-20)
	if intensity == 2 and step%4 == 2: play(4,3,-17)
	step = (step+1)%32
