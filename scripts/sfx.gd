extends Node
## All audio is synthesised at start-up, so the project ships with no sound files.
const R := 22050
var bank := {}
var pool: Array = []
var loops := {}
var next := 0

func build() -> void:
	seed(1)
	bank["thud"] = _make(.22, func(t, _i): return sin(TAU * (95 - t * 210) * t) * exp(-t * 22) * .9 + randf_range(-1, 1) * exp(-t * 70) * .35)
	bank["step"] = _make(.09, func(t, _i): return randf_range(-1, 1) * exp(-t * 55) * .5 + sin(TAU * 140 * t) * exp(-t * 60) * .4)
	bank["pick"] = _make(.12, func(t, _i): return sin(TAU * (300 + t * 1800) * t) * exp(-t * 28) * .5)
	bank["creak"] = _make(.35, func(t, _i): return signf(sin(TAU * (70 + 40 * sin(t * 18)) * t)) * exp(-t * 9) * .22 + randf_range(-1, 1) * exp(-t * 30) * .2)
	bank["snap"] = _make(.2, func(t, _i): return randf_range(-1, 1) * exp(-t * 32) * .8 + sin(TAU * 620 * t) * exp(-t * 45) * .4)
	bank["squeak"] = _make(.2, func(t, _i): return sin(TAU * (900 - 2100 * t) * t + 3 * sin(TAU * 45 * t)) * exp(-t * 13) * .4)
	bank["chime"] = _make(1.8, func(t, _i): return (sin(TAU * 523.25 * t) * exp(-t * 2.2) + sin(TAU * 784 * t) * exp(-maxf(t - .12, 0) * 2.6) * float(t > .12) * .8 + sin(TAU * 1046.5 * t) * exp(-maxf(t - .26, 0) * 3) * float(t > .26) * .6) * .3)
	bank["whoosh"] = _noise(.25, .25, func(t): return sin(PI * t / .25) * 1.6)
	bank["splash"] = _noise(.5, .5, func(t): return exp(-t * 7) * 1.0)
	bank["thunder"] = _noise(2.6, .035, func(t): return minf(t * 30, 1) * exp(-t * 1.6) * (5.0 + 3.0 * sin(t * 23)))
	bank["rumble"] = _noise(5.0, .012, func(t): return sin(PI * t / 5.0) * 14.0)
	loops["sea"] = _loop(_noise(6.0, .09, func(t): return .9 + .6 * sin(TAU * t / 3.0)), -16)
	loops["wind"] = _loop(_noise(5.0, .04, func(t): return 3.0 + 1.2 * sin(TAU * t / 2.5)), -60)
	loops["rain"] = _loop(_noise(3.0, .7, func(_t): return .5), -60)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size(): b.encode_s16(i * 2, int(clampf(s[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = R
	w.data = b
	return w

func _make(secs: float, f: Callable) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	s.resize(int(secs * R))
	for i in s.size(): s[i] = f.call(float(i) / R, i)
	return _wav(s)

func _noise(secs: float, cut: float, f: Callable) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	s.resize(int(secs * R))
	var a := 0.0
	var b := 0.0
	var env := 0.0
	for i in s.size():
		if i % 32 == 0: env = f.call(float(i) / R)
		a += (randf_range(-1, 1) - a) * cut
		b += (a - b) * minf(cut * 2.0, 1.0)
		s[i] = b * env
	var fade := mini(2000, s.size() / 8)   # blend ends so loops have no click
	for i in fade:
		var k := float(i) / fade
		s[s.size() - fade + i] = s[s.size() - fade + i] * (1 - k) + s[0] * k * float(secs > 2.9)
	return _wav(s)

func _loop(w: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.volume_db = db
	add_child(p)
	p.play()
	return p

func play(n: String, pos, vol: float, pitch: float) -> void:
	if not bank.has(n) or pool.is_empty(): return
	if pos != null and G.player:
		var ds: float = G.player.global_position.distance_to(pos)
		if ds > 45: return
		vol -= ds * .55
	var p: AudioStreamPlayer = pool[next]
	next = (next + 1) % pool.size()
	p.stream = bank[n]
	p.volume_db = vol - 5
	p.pitch_scale = pitch
	p.play()

func _process(_d: float) -> void:
	if loops.is_empty(): return
	loops.wind.volume_db = linear_to_db(.05 + G.storm * .75 + G.wind.length() * .15)
	loops.rain.volume_db = linear_to_db(maxf(G.storm * .5, .0001))
	loops.sea.volume_db = linear_to_db(.28 + G.storm * .3)
