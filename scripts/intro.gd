extends Node
## Short opening told over five camera shots. Click, tap or press a key to move on.
const SHOTS := [
	{"hour": 21.5, "storm": .95, "from": Vector3(34, 6, 152), "to": Vector3(24, 8, 136), "look": Vector3(22, 10, 0), "text": "Last night, the storm took your ship."},
	{"hour": 8.6, "storm": 0.0, "from": Vector3(11, 5.6, 73), "to": Vector3(7, 4.6, 70.5), "look": Vector3(-2, 2.4, 59), "text": "You washed up on a quiet island, with some wreckage, a little rope, and nobody else in sight."},
	{"hour": 18.9, "storm": 0.0, "from": Vector3(29, 9, 31), "to": Vector3(34, 8, 27), "look": Vector3(56, 11, 8), "text": "One lighthouse still burns. After dark the storm returns, and things crawl from the sea to smother it."},
	{"hour": 10.8, "storm": 0.0, "from": Vector3(29, 4.6, 77), "to": Vector3(33, 3.6, 74), "look": Vector3(38, 1.4, 60), "text": "Three old shrines rise when the tide is low. Nobody remembers what they were built to wake."},
	{"hour": 6.7, "storm": 0.0, "from": Vector3(27, 6, -146), "to": Vector3(20, 7, -149), "look": Vector3(0, 3, -112), "text": "And sometimes, very slowly, the island breathes."},
]
const SECS := 6.5
var i := -1
var t := 0.0

func _ready() -> void:
	G.hud.show_intro(true)
	G.main.title_cam.make_current()
	next()

func next() -> void:
	i += 1
	t = 0.0
	if i >= SHOTS.size():
		finish()
		return
	var s: Dictionary = SHOTS[i]
	_weather(s.hour, s.storm)
	G.hud.caption(s.text)
	if i == 0: G.sky.strike()
	if i == 4: G.play("rumble", null, -4)
	_move()

func _weather(hour: float, storm: float) -> void:
	G.hour = hour
	G.storm = storm
	G.sky.storm_on = storm > 0   # keeps the real storm events from firing
	G.ocean._physics_process(0.0)

func _move() -> void:
	var s: Dictionary = SHOTS[i]
	var cam: Camera3D = G.main.title_cam
	cam.position = s.from.lerp(s.to, smoothstep(0.0, 1.0, t / SECS))
	cam.look_at(s.look)

func _process(d: float) -> void:
	t += d
	if i == 4 and t > 2.6: G.giant.peek = .5
	G.hud.intro_fade(maxf(1.0 - t * 1.8, (t - SECS + .5) * 2.0))
	if t > SECS: next()
	else: _move()

func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventKey) and e.pressed and not e.is_echo() and t > .3:
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.physical_keycode == KEY_ESCAPE: finish()
		else: next()

func finish() -> void:
	if is_queued_for_deletion(): return
	set_process(false)
	set_process_unhandled_input(false)
	G.giant.peek = 0.0
	_weather(8.0, 0.0)
	G.hud.show_intro(false)
	queue_free()
	G.main.begin()
