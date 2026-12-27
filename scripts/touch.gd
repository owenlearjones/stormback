extends Control
## On-screen controls for phones and tablets: floating stick, look area and context buttons.
const CREAM := Color(.98, .95, .87)
var stick := -1          # finger ids
var look := -1
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var down := {}           # finger -> action
var font: Font

func buttons() -> Array:   # [action, label, centre, radius]
	var s := size
	var P = G.player
	var out := [["menu", "II", Vector2(s.x * .5, 36), 24.0]]
	out.append(["act", "Throw" if P.held else "Shove", s - Vector2(80, 78), 46.0])
	out.append(["jump", "Jump", s - Vector2(186, 58), 39.0])
	if P.held or P.target: out.append(["grab", "Drop" if P.held else "Grab", s - Vector2(68, 190), 39.0])
	if P.held:
		out.append(["lash", "Lash", s - Vector2(162, 160), 33.0])
		out.append(["spin", "Turn", s - Vector2(268, 52), 29.0])
		out.append(["tip", "Stand", s - Vector2(246, 128), 29.0])
	var o = P.held if P.held else P.target
	if o and o.lashes.size() > 0: out.append(["cut", "Cut", s - Vector2(152, 236), 29.0])
	return out

func active() -> bool:
	return G.touch and G.running and not get_tree().paused and G.main.cine <= 0

func _process(_d: float) -> void:
	visible = active()
	if not visible and (stick >= 0 or look >= 0 or not down.is_empty()): release_all()
	queue_redraw()

func fire(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)

func release_all() -> void:
	for f in down: if down[f] != "menu": fire(down[f], false)
	down.clear()
	look = -1
	_stick_off()

func _stick_off() -> void:
	stick = -1
	knob = Vector2.ZERO
	for a in ["fwd", "back", "left", "right", "run"]: Input.action_release(a)

func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	if not G.touch: G.hud.set_touch(true)
	if not active(): return
	get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch:
		if e.pressed:
			for b in buttons():
				if e.position.distance_to(b[2]) < b[3] + 8:
					down[e.index] = b[0]
					fire(b[0], true)
					return
			if e.position.x < size.x * .45 and stick < 0:
				stick = e.index
				origin = e.position
				knob = Vector2.ZERO
			elif look < 0: look = e.index
		else:
			if down.has(e.index):
				fire(down[e.index], false)
				down.erase(e.index)
			if e.index == stick: _stick_off()
			if e.index == look: look = -1
	elif e.index == stick:
		knob = (e.position - origin).limit_length(70)
		var v := knob / 70.0
		if v.length() < .16: v = Vector2.ZERO
		_axis("left", -v.x)
		_axis("right", v.x)
		_axis("fwd", -v.y)
		_axis("back", v.y)
		if v.length() > .93: Input.action_press("run")
		else: Input.action_release("run")
	elif e.index == look or down.get(e.index) == "act":   # you can aim while charging a throw
		G.player.turn(e.relative * 2.1)

func _axis(a: String, v: float) -> void:
	if v > 0: Input.action_press(a, v)
	else: Input.action_release(a)

func _draw() -> void:
	if G.player == null: return
	var c := origin if stick >= 0 else Vector2(120, size.y - 110)
	draw_circle(c, 70, Color(0, 0, 0, .2))
	draw_arc(c, 70, 0, TAU, 40, Color(CREAM, .4), 2, true)
	draw_circle(c + knob, 28, Color(CREAM, .5))
	for b in buttons():
		var held: bool = b[0] in down.values()
		draw_circle(b[2], b[3], Color(1, .8, .36, .65) if held else Color(.04, .1, .14, .5))
		draw_arc(b[2], b[3], 0, TAU, 36, Color(CREAM, .55), 2, true)
		var fs := 17 if b[3] > 35 else 14
		draw_string(font, b[2] + Vector2(-b[3], fs * .36), b[1], HORIZONTAL_ALIGNMENT_CENTER, b[3] * 2, fs, CREAM)
	if G.player.charge >= 0: draw_arc(size - Vector2(80, 78), 52, -PI / 2, -PI / 2 + TAU * G.player.charge, 36, Color(1, .8, .36), 5, true)
