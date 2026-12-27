extends Node3D
## Builds the world and runs the overall flow.
const Kit = preload("res://scripts/meshkit.gd")
var fire_pos := Vector3.ZERO
var fire: MeshInstance3D
var fire_light := OmniLight3D.new()
var title_cam := Camera3D.new()
var spin := 0.4
var wave_t := 0.0
var cine := 0.0
var save: Node
var tips: Node
var intro: Node

func _ready() -> void:
	G.main = self
	G.reset()
	var args := OS.get_cmdline_user_args()
	G.testing = not args.is_empty() and args != PackedStringArray(["--draw-loading"])
	title_cam.far = 1000
	title_cam.fov = 60
	add_child(title_cam)
	title_cam.make_current()
	_inputs()
	G.hud = preload("res://scripts/hud.gd").new()
	add_child(G.hud)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = true   # nothing moves until the whole world exists
	get_viewport().disable_3d = not "--draw-loading" in OS.get_cmdline_user_args()   # drawing a half-built world compiles shaders for nothing
	G.island = _add("island")
	await step(.05)
	G.island.build_heights()
	await step(.15)
	G.island.build_terrain()
	await step(.35)
	G.island.build_foliage()
	await step(.5)
	G.ocean = _add("ocean")
	G.ocean.build()
	await step(.55)
	G.sky = _add("sky")
	G.sky.build()
	await step(.6)
	G.props = _add("props")
	G.giant = _add("giant")
	G.giant.build()
	G.lighthouse = _add("lighthouse")
	G.lighthouse.build()
	await step(.7)
	for i in 3:
		var s = _add("shrine")
		s.build(i)
		G.shrines.append(s)
	G.courier = _add("courier")
	G.courier.build()
	_places()
	_bridge()
	await step(.75)
	G.player = preload("res://scripts/player.gd").new()
	G.player.position = G.island.site("camp") + Vector3(1, .3, 5)
	add_child(G.player)
	title_cam.make_current()
	_scatter()
	await step(.8)
	G.sfx = _add("sfx")
	G.sfx.build()
	await step(.9)
	get_viewport().disable_3d = false
	await step(.93)
	await _warm_up()
	save = _add("save")
	tips = _add("tips")
	tips.on = G.hud.hints_on
	get_tree().paused = false
	randomize()
	G.hud.apply_settings()
	title_cam.make_current()
	_orbit(0)
	if G.testing:
		var script: GDScript = load("res://scripts/check.gd")
		if script and script.can_instantiate(): add_child(script.new())
		else: get_tree().quit(2)   # fail fast instead of idling
	else: G.hud.show_title()

var step_t := Time.get_ticks_msec()
var steps := PackedStringArray()

## Draw every night, storm and particle effect once behind the loading screen, so the
## browser prepares their shaders now rather than freezing in the middle of a storm.
func _warm_up() -> void:
	var lights: Array = [G.player.lantern, G.lighthouse.spot, G.lighthouse.glow]
	for s in G.shrines: lights.append(s.light)
	for l in lights:
		l.visible = true
		l.light_energy = 1.0
	G.hour = 22.0
	G.storm = .8
	G.sky.refresh()
	G.sky.strike(true)
	G.sky.bolt.visible = true
	G.lighthouse.bm.set_shader_parameter("power", 1.0)
	var some: Node = get_tree().get_first_node_in_group("prop")
	some.view.material_overlay = G.player.glow
	var c := add_creature(G.island.site("camp") + Vector3(0, 2, 0))
	G.puff(G.island.site("camp") + Vector3.UP * 2, Color.WHITE)
	title_cam.position = G.island.site("camp") + Vector3(-14, 9, 16)
	title_cam.look_at(G.island.site("light"))
	await step(.97)
	c.free()
	some.view.material_overlay = null
	for s in G.shrines: s.light.visible = false
	G.player.lantern.light_energy = 0.0
	G.sky.bolt.visible = false
	G.sky.flash = 0.0
	G.hour = 8.0
	G.storm = 0.0
	G.sky.refresh()
	_orbit(0)
	await step(1.0)

func step(done: float) -> void:
	steps.append("%d%% %dms" % [done * 100, Time.get_ticks_msec() - step_t])
	step_t = Time.get_ticks_msec()
	G.hud.progress(done)
	await get_tree().process_frame
	await get_tree().process_frame
	steps.append("draw %dms" % (Time.get_ticks_msec() - step_t))
	step_t = Time.get_ticks_msec()
	if done >= 1.0: print("Loading: ", ", ".join(steps))

func _add(n: String) -> Node:
	var s = load("res://scripts/%s.gd" % n).new()
	add_child(s)
	return s

func _inputs() -> void:
	var m := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "run": KEY_SHIFT, "grab": KEY_E, "lash": KEY_F, "cut": KEY_X, "spin": KEY_R, "tip": KEY_T, "menu": KEY_ESCAPE}
	if InputMap.has_action("act"): return
	for a in m:
		InputMap.add_action(a)
		var e := InputEventKey.new()
		e.physical_keycode = m[a]
		InputMap.action_add_event(a, e)
	InputMap.add_action("act")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("act", mb)

func begin() -> void:
	G.player.cam.make_current()
	G.hud.start()
	G.running = true
	if not G.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.say("Day %d" % G.day, 3)

func new_game() -> void:
	G.hud.title.hide()
	intro = _add("intro")

func to_menu() -> void:
	if G.running: save.write()
	G.running = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

func resume() -> void:
	var s: Dictionary = save.peek()
	if s.is_empty(): return
	save.restore(s)
	begin()
	G.say("Welcome back.", 3)

func quit() -> void:
	if G.running: save.write()
	get_tree().quit()

func _notification(what: int) -> void:
	# phones and browsers may never send a close event, so save whenever we lose focus too
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and G.running and save: save.write()

func on_storm_begin() -> void:
	wave_t = 9.0
	G.say("The storm is here. Get under a roof, and guard the lighthouse!", 6)

func on_storm_end() -> void:
	if G.won: return
	G.props.wash_ashore(12)
	stock_stones()
	save.timer = 0.0
	G.say("Dawn. The storm has left fresh salvage along the shore.", 6)

func stock_stones() -> void:
	for s in G.shrines:
		if s.lit: continue
		var have := 0
		for b in get_tree().get_nodes_in_group("prop"):
			if b.kind == "stone" and b.global_position.distance_to(s.global_position) < 14: have += 1
		var inland := Vector3(-s.position.x, 0, -s.position.z).normalized()
		for j in range(have, 3):
			var o: Vector3 = s.position + inland * (5.0 + j * .3) + inland.cross(Vector3.UP) * (j - 1) * 1.5
			G.props.spawn("stone", G.island.ground(o.x, o.z, .5))

func win() -> void:
	cine = 12.0
	G.hud.marks.hide()
	title_cam.make_current()
	G.giant.wake()
	G.say("The giant opens its eyes. Slowly, gently, it begins to swim. It is taking you home.", 14)

func spawn_creature() -> void:
	if get_tree().get_nodes_in_group("creature").size() >= mini(2 + G.day, 7): return
	var l: Vector3 = G.island.site("light")
	var an := randf_range(-1.1, 1.1)
	var r := 14.0
	while r < 60 and G.island.height_at(l.x + cos(an) * r, l.z + sin(an) * r) > G.ocean.level - .5: r += 1
	add_creature(G.island.ground(l.x + cos(an) * r, l.z + sin(an) * r, .9))

func add_creature(at: Vector3) -> RigidBody3D:
	var c = preload("res://scripts/creature.gd").new()
	c.position = at
	add_child(c)
	return c

func _orbit(d: float) -> void:
	spin += d * .045
	title_cam.position = Vector3(sin(spin) * 118, 34, cos(spin) * 118)
	title_cam.look_at(Vector3(0, 5, -8))

func _process(d: float) -> void:
	if fire:
		var f := 1 + sin(Time.get_ticks_msec() * .011) * .12 + sin(Time.get_ticks_msec() * .027) * .07
		fire.scale = Vector3(f, 1.5 - f * .5, f)
		fire_light.light_energy = 1.7 * f
	if G.player == null: return
	if not G.running:
		if not is_instance_valid(intro): _orbit(d)
	elif cine > 0:
		cine -= d
		var k := 1.0 - cine / 12.0
		title_cam.position = Vector3(lerpf(26, 15, k), lerpf(6, 11, k), lerpf(-146, -152, k))
		title_cam.look_at(Vector3(0, lerpf(1, 5, k), -112))
		if cine <= 0:
			G.player.cam.make_current()
			G.hud.marks.show()
	elif G.sky.storm_on:
		wave_t -= d
		if wave_t < 0:
			wave_t = maxf(17.0 - G.day * 2.0, 8.0)
			spawn_creature()

func _static_box(body: StaticBody3D, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)

func _places() -> void:
	seed(21)
	# camp fire, broken hull
	var c: Vector3 = G.island.site("camp")
	fire_pos = c
	var k := Kit.new()
	for i in 8:
		var a := TAU * i / 8
		k.rock(Kit.at(cos(a) * .8, .08, sin(a) * .8), Vector3(.24, .2, .24), Color(.5, .48, .47), .2, 0)
	for i in 3: k.cyl(Kit.at(0, .18, 0, Vector3(PI / 2, i * 1.05, 0)), .1, .1, 1.3, 5, Color(.36, .24, .17))
	for i in 6: # ribs of the wreck
		k.box(Kit.at(-9 + i * 1.3, .9, 7.5, Vector3(-.35, 0, 0)), Vector3(.2, 2.6 - absf(i - 2.5) * .3, .24), Color(.42, .3, .22))
		k.box(Kit.at(-9 + i * 1.3, .7, 10.2, Vector3(.4, 0, 0)), Vector3(.2, 2.0 - absf(i - 2.5) * .3, .24), Color(.42, .3, .22))
	k.box(Kit.at(-5.8, .05, 8.9), Vector3(8.4, .35, .4), Color(.36, .26, .2))
	var n := k.node()
	n.position = c
	add_child(n)
	var fk := Kit.new()
	fk.cyl(Kit.at(0, .55, 0), .34, .02, .95, 5, Color(1, .55, .15))
	fk.cyl(Kit.at(.16, .4, .1), .2, .02, .6, 5, Color(1, .8, .3))
	fire = fk.node(false)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.material_override = fm
	fire.position = c
	add_child(fire)
	fire_light.light_color = Color(1, .62, .3)
	fire_light.omni_range = 11
	fire_light.position = c + Vector3.UP * 1.2
	add_child(fire_light)
	# post hut: an open-fronted stall
	var p: Vector3 = G.island.site("post")
	var h := Kit.new()
	var wood := Color(.62, .45, .3)
	h.box(Kit.at(0, .1, 0), Vector3(5, .3, 4), wood.darkened(.2))
	h.box(Kit.at(-2.3, 1.5, 0), Vector3(.2, 2.6, 3.6), wood)
	h.box(Kit.at(0, 1.5, -1.8), Vector3(4.6, 2.6, .2), wood)
	h.box(Kit.at(0, 1.5, 1.8), Vector3(4.6, 2.6, .2), wood)
	h.box(Kit.at(0, 3.3, -1.15, Vector3(-.5, 0, 0)), Vector3(5.6, .18, 2.8), Color(.75, .3, .27))
	h.box(Kit.at(0, 3.3, 1.15, Vector3(.5, 0, 0)), Vector3(5.6, .18, 2.8), Color(.68, .26, .24))
	h.box(Kit.at(-1.2, .75, 0), Vector3(.8, 1.0, 2.6), wood.darkened(.1))
	h.box(Kit.at(2.9, 1.3, 2.4), Vector3(.16, 2.4, .16), wood.darkened(.25))
	h.box(Kit.at(2.9, 2.1, 2.5), Vector3(1.3, .7, .1), Color(.93, .87, .7))
	h.box(Kit.at(2.9, 2.1, 2.57), Vector3(.6, .36, .04), Color(.8, .27, .24))
	n = h.node()
	n.position = p
	add_child(n)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.position = p
	_static_box(body, Vector3(0, .1, 0), Vector3(5, .3, 4))
	_static_box(body, Vector3(-2.3, 1.5, 0), Vector3(.2, 2.6, 3.6))
	_static_box(body, Vector3(0, 1.5, -1.8), Vector3(4.6, 2.6, .2))
	_static_box(body, Vector3(0, 1.5, 1.8), Vector3(4.6, 2.6, .2))
	_static_box(body, Vector3(0, 3.3, -1.15), Vector3(5.6, .18, 2.8), Vector3(-.5, 0, 0))
	_static_box(body, Vector3(0, 3.3, 1.15), Vector3(5.6, .18, 2.8), Vector3(.5, 0, 0))
	add_child(body)
	# summit cairn and flag
	var s := Kit.new()
	for i in 4: s.rock(Kit.at(0, .3 + i * .5, 0, Vector3(0, i, 0)), Vector3(.9 - i * .18, .34, .8 - i * .16), Color(.56, .54, .5), .12)
	s.cyl(Kit.at(0, 3.2, 0), .06, .05, 3.6, 5, Color(.4, .3, .22))
	s.box(Kit.at(.75, 4.6, 0), Vector3(1.4, .8, .05), Color(.95, .72, .25))
	n = s.node()
	n.position = G.island.site("summit") + Vector3(-3.5, 0, -2)
	add_child(n)

func _bridge() -> void:
	var y := 4.96
	var x0 := -75.5
	var x1 := -94.5
	var z := -18.0
	var cnt := 18
	var pts: Array = []
	for i in cnt + 1:
		var t := float(i) / cnt
		pts.append(Vector3(lerpf(x0, x1, t), y - 1.3 * 4 * t * (1 - t), z))
	var k := Kit.new()
	for x in [x0 + .3, x1 - .3]:
		for s in [-1, 1]: k.cyl(Kit.at(x, y + .3, z + s * 1.15), .16, .12, 2.6, 6, Color(.42, .3, .2))
	add_child(k.node())
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	for x in [x0 + .3, x1 - .3]:
		for s in [-1, 1]: _static_box(body, Vector3(x, y + .3, z + s * 1.15), Vector3(.28, 2.6, .28))
	add_child(body)
	var pk := Kit.new()
	pk.box(Transform3D.IDENTITY, Vector3(.86, .1, 1.9), Color(.64, .47, .3))
	for s in [-1, 1]:
		pk.box(Kit.at(0, .5, s * .92), Vector3(.07, 1.0, .07), Color(.45, .32, .22))
		pk.box(Kit.at(0, 1.0, s * .92), Vector3(1.12, .06, .06), Color(.85, .7, .45))
	var mesh := pk.mesh()
	var prev: RigidBody3D = null
	for i in cnt:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var r := RigidBody3D.new()
		r.mass = 12
		r.linear_damp = .5
		r.angular_damp = 2.0
		r.collision_layer = G.L_PROP
		r.collision_mask = G.L_PROP | G.L_PLAYER
		r.can_sleep = true
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(a.distance_to(b) - .04, .1, 1.9)
		cs.shape = sh
		r.add_child(cs)
		for s in [-1, 1]:   # hand-rope rail
			var rc := CollisionShape3D.new()
			var rb := BoxShape3D.new()
			rb.size = Vector3(.9, 1.0, .08)
			rc.shape = rb
			rc.position = Vector3(0, .55, s * .95)
			r.add_child(rc)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Kit.mat()
		r.add_child(mi)
		r.position = (a + b) / 2
		r.rotation.z = atan2(a.y - b.y, a.x - b.x)
		r.add_to_group("bridge")
		add_child(r)
		_pin(r, prev, a)
		if i == cnt - 1: _pin(r, null, b)
		if prev:
			r.add_collision_exception_with(prev)
		prev = r

func _pin(a: RigidBody3D, b: RigidBody3D, at: Vector3) -> void:
	for s in [-.9, .9]:
		var j := PinJoint3D.new()
		j.position = at + Vector3(0, 0, s)
		add_child(j)
		j.node_a = j.get_path_to(a)
		if b: j.node_b = j.get_path_to(b)

func _scatter() -> void:
	seed(8)
	var P = G.props
	var I = G.island
	var c: Vector3 = I.site("camp")
	for q in [["crate", 4, 3], ["crate", 5.1, 3.2], ["barrel", 6.5, 1], ["plank", -4, 2], ["plank", -4.7, 2.3], ["plank", -3.4, 1.4], ["sheet", -5, -3], ["plank", 3, 8], ["plank", 8, 6], ["sheet", 9, 8], ["log", -8, 3], ["barrel", 12, 7], ["plank", -12, 4], ["crate", 14, 4]]:
		P.spawn(q[0], I.ground(c.x + q[1], c.z + q[2], .6), Vector3(0, randf() * TAU, 0))
	P.spawn("crate", I.ground(c.x + 4.5, c.z + 3.1, 1.7), Vector3(0, .3, 0))
	# weights beside each shrine, a little inland so the tide leaves them be
	stock_stones()
	for q in [[13, -14], [-4, -29], [15, -27], [-3, -8]]: P.spawn("boulder", I.ground(q[0], q[1], 1.5))
	var l: Vector3 = I.site("light")
	for i in 3: P.spawn("log", l + Vector3(-5.5, .4 + i * .5, -1.5 + (i % 2) * .4), Vector3(0, PI / 2, 0))
	for i in 3: P.spawn("barrel", l + Vector3(3 + i, .7, -4.2))
	var p: Vector3 = I.site("post")
	P.spawn("sledge", p + Vector3(5.5, .6, -1.5))
	P.spawn("plank", p + Vector3(4, .5, 5))
	P.wash_ashore(6, true)
