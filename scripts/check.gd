extends Node
## Developer checks. Run with:  godot --path . -- --check   or   -- --shots
var fails := 0
static var stage := 0
var P
var I

func ok(name_: String, cond: bool, info = "") -> void:
	if not cond: fails += 1
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", name_, info])

func secs(t: float) -> void:
	for i in int(t * 60): await get_tree().physics_frame

func key(action: String, down := true) -> void:
	var e = InputMap.action_get_events(action)[0].duplicate()
	e.pressed = down
	Input.parse_input_event(e)

func tap(action: String) -> void:
	key(action)
	await secs(.05)
	key(action, false)
	await secs(.05)

func put(p: Vector3, yaw := 0.0) -> void:
	P.drop()
	P.global_position = p
	P.velocity = Vector3.ZERO
	P.yaw = yaw
	P.warmth = 100

func _ready() -> void:
	P = G.player
	I = G.island
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	G.main.save.path = "user://test_%s.save" % ("session" if "--save-a" in args or "--save-b" in args else "check")
	if "--save-a" in args: await save_a()
	elif "--save-b" in args: await save_b()
	elif "--menus" in args: await menus()
	elif "--shots" in args: await shots("day" in args, "night" in args)
	elif "--perf" in args: await perf()
	else: await checks()
	get_tree().quit(1 if fails > 0 else 0)

func checks() -> void:
	wipe()
	G.hud.show_title()
	var btn: Button = G.hud.title.find_children("*", "Button", true, false)[0]
	btn.pressed.emit()
	ok("Play starts the intro", btn.text == "Play" and not G.running and G.hud.story.visible and is_instance_valid(G.main.intro))
	var seen := []
	for i in 5:
		seen.append(G.hud.story_l.text)
		await secs(.6)
		var clk := InputEventMouseButton.new()
		clk.button_index = MOUSE_BUTTON_LEFT
		clk.pressed = true
		clk.position = Vector2(400, 300)
		clk.global_position = clk.position
		Input.parse_input_event(clk)
		clk = clk.duplicate()
		clk.pressed = false
		await secs(.05)
		Input.parse_input_event(clk)
		await secs(.1)
	ok("five intro scenes lead into the game", seen.size() == 5 and seen[0] != seen[4] and G.running and not G.hud.story.visible and G.hour < 8.1 and G.storm < .01 and G.day == 1, "hour %.2f storm %.2f" % [G.hour, G.storm])
	ok("intro leaves no storm salvage behind", not G.sky.storm_on and get_tree().get_nodes_in_group("creature").is_empty())
	await tap("menu")
	ok("Esc pauses", get_tree().paused and G.hud.pause.visible)
	await tap("menu")
	ok("Esc resumes", not get_tree().paused and not G.hud.pause.visible)
	G.giant.timer = 9999
	ok("Jolt is the active engine", ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics" and JoltCheck(), PhysicsServer3D.get_class())
	await secs(2)
	ok("player stands on island", P.is_on_floor(), P.global_position)
	var a: Vector3 = P.global_position
	key("fwd")
	await secs(1.5)
	key("fwd", false)
	ok("W walks forward", P.global_position.z < a.z - 4, a.z - P.global_position.z)
	await secs(.4)
	var y: float = P.global_position.y
	key("jump")
	var top := y
	for i in 30:
		await get_tree().physics_frame
		top = maxf(top, P.global_position.y)
	key("jump", false)
	ok("jump height", top - y > 1.0 and top - y < 3.0, top - y)
	# open flat arena at camp for carrying tests
	var base: Vector3 = I.site("camp") + Vector3(0, 0, -4.5)
	for b in get_tree().get_nodes_in_group("prop"):
		if b.global_position.distance_to(base) < 9: b.queue_free()
	await secs(.2)
	put(base + Vector3.UP * .1)
	var c1 = G.props.spawn("crate", base + Vector3(0, .6, -1.8))
	await secs(.6)
	ok("crate is targeted", P.target == c1)
	await tap("grab")
	await secs(.7)
	ok("E lifts crate", P.held == c1 and c1.global_position.y > base.y + .75, c1.global_position.y - base.y)
	var z0: float = c1.global_position.z
	key("act")
	await secs(.5)
	key("act", false)
	await secs(1.5)
	ok("mouse throws crate", P.held == null and z0 - c1.global_position.z > 4, z0 - c1.global_position.z)
	# lash two crates and lift one: the other must come too
	c1.queue_free()
	var lo = G.props.spawn("crate", base + Vector3(0, .5, -2.9))
	var hi = G.props.spawn("crate", base + Vector3(0, .5, -1.7))
	await secs(.5)
	P.grab(hi)
	var r0: int = G.ropes
	await secs(.6)
	hi.global_position = lo.global_position + Vector3(0, 0, .97)
	await tap("lash")
	ok("F lashes crates", G.ropes == r0 - 1 and lo.lashes.size() == 1 and hi.lashes.size() == 1, "rope %d to %d" % [r0, G.ropes])
	await secs(.3)
	var rest: float = lo.global_position.y
	var gap: float = lo.global_position.distance_to(hi.global_position)
	P.grab(hi)
	await secs(1.5)
	ok("lashed pair lifts together", lo.global_position.y > rest + .3 and absf(lo.global_position.distance_to(hi.global_position) - gap) < .2, "rose %.2f" % (lo.global_position.y - rest))
	await tap("cut")
	await secs(1)
	ok("X cuts lashing", lo.lashes.is_empty() and lo.global_position.y < base.y + .7, G.ropes)
	P.drop()
	# floating
	var w := Vector3(20, G.ocean.level + 1.5, 100)
	var fl = G.props.spawn("plank", w)
	var st = G.props.spawn("stone", w + Vector3(5, 0, 0))
	await secs(3)
	ok("plank floats", absf(fl.global_position.y - G.ocean.height_at(fl.global_position.x, fl.global_position.z)) < .5, fl.global_position.y - G.ocean.level)
	ok("stone sinks", st.global_position.y < G.ocean.level - 1.5, st.global_position.y - G.ocean.level)
	await secs(14)
	ok("current carries plank ashore", fl.global_position.z < w.z - 4, w.z - fl.global_position.z)
	# swimming
	put(Vector3(0, G.ocean.level, 98))
	await secs(2)
	ok("player swims", P.swimming and P.global_position.y > G.ocean.level - 2.2, P.global_position.y - G.ocean.level)
	# bridge: walk it end to end
	put(I.site("cliff") + Vector3(-1.5, .2, 0), PI / 2)
	await secs(1)
	var low := 99.0
	key("fwd")
	for i in 480:
		await get_tree().physics_frame
		low = minf(low, P.global_position.y)
		if P.global_position.x < -97: break
	key("fwd", false)
	ok("rope bridge can be crossed", P.global_position.x < -96 and low > 2.0, "x %.1f lowest %.1f" % [P.global_position.x, low])
	# delivery
	var pc = G.courier.parcel
	ok("parcel is waiting", is_instance_valid(pc))
	if is_instance_valid(pc):
		ok("parcel arrives intact", pc.condition > 99, pc.condition)
		var r1: int = G.ropes
		pc.global_position = G.courier.spots[G.courier.dest] + Vector3.UP * .5
		pc.linear_velocity = Vector3.ZERO
		await secs(1.5)
		ok("delivery pays rope", G.deliveries == 1 and G.ropes > r1, G.ropes - r1)
	await secs(6)
	pc = G.courier.parcel
	if is_instance_valid(pc):
		pc.global_position += Vector3(3, 9, 0)
		await secs(2.5)
		ok("dropping a parcel damages it", not is_instance_valid(pc) or pc.condition < 80, pc.condition if is_instance_valid(pc) else 0)
	# tremor
	var bo = G.props.spawn("boulder", I.site("camp") + Vector3(-3, 1.3, -5))
	await secs(3)
	var b0: Vector3 = bo.global_position
	await secs(3)
	var still := b0.distance_to(bo.global_position)
	b0 = bo.global_position
	G.giant.start_tremor()
	await secs(8)
	ok("tremor tilts gravity", G.gravity_dir.angle_to(Vector3.DOWN) > .08, "%.1f deg" % rad_to_deg(G.gravity_dir.angle_to(Vector3.DOWN)))
	await secs(8)
	ok("tremor rolls boulder", b0.distance_to(bo.global_position) > maxf(1.0, still * 3), "still %.2f, tremor %.2f" % [still, b0.distance_to(bo.global_position)])
	ok("gravity recovers", G.gravity_dir == Vector3.DOWN)
	bo.queue_free()
	# tree felling
	var t: Dictionary = I.trees[20]
	put(t.pos + Vector3(0, .3, 1.1))
	await secs(.4)
	for i in 3:
		await tap("act")
		await secs(.5)
	ok("tree falls after three hits", not t.alive)
	await secs(4)
	var logs := 0
	for b in get_tree().get_nodes_in_group("prop"): if b.kind == "log" and b.global_position.distance_to(t.pos) < 12: logs += 1
	ok("felled tree leaves logs", logs >= 2, logs)
	# shelter and storm
	G.hour = 20.1
	await secs(14)
	ok("storm builds at night", G.storm > .6 and G.sky.storm_on, G.storm)
	put(base + Vector3(-3, .1, 0))
	await secs(1)
	var w0: float = P.warmth
	await secs(3)
	ok("exposed player gets cold", not P.sheltered and P.warmth < w0 - 1, P.warmth - w0)
	var lp: Vector3 = I.site("post") + Vector3(.6, .5, 0)
	put(lp)
	P.warmth = 60
	await secs(3)
	ok("roof shelters player", P.sheltered and P.warmth > 60, P.warmth)
	# creatures
	await secs(22)
	var cr := get_tree().get_nodes_in_group("creature")
	ok("tidelings come ashore", cr.size() > 0, cr.size())
	for i in 40:
		await secs(1)
		if G.lighthouse.hp < 98: break
	ok("tidelings reach and drain lighthouse", G.lighthouse.hp < 98, G.lighthouse.hp)
	var hits := 0
	for i in 5:
		var v = preload("res://scripts/creature.gd").new()
		v.position = base + Vector3(-2, .8, -1)
		G.main.add_child(v)
		await secs(.4)
		var br = G.props.spawn("barrel", v.global_position + Vector3(0, .3, 3))
		br.linear_velocity = Vector3(0, 1, -14)
		await secs(.8)
		if not is_instance_valid(v) or v.hp < 30: hits += 1
		if is_instance_valid(v): v.queue_free()
		br.queue_free()
		await secs(.1)
	ok("thrown barrel hurts tideling", hits == 5, "%d of 5" % hits)
	G.lighthouse.hp = 40
	G.props.spawn("plank", G.lighthouse.box_pos + Vector3.UP * .5)
	await secs(.5)
	ok("wood feeds lighthouse", G.lighthouse.hp > 55, G.lighthouse.hp)
	# dawn
	var n0 := get_tree().get_nodes_in_group("prop").size()
	G.hour = 4.45
	await secs(4)
	ok("dawn washes up salvage", not G.sky.storm_on and get_tree().get_nodes_in_group("prop").size() > n0, get_tree().get_nodes_in_group("prop").size() - n0)
	# shrines: flooded refuses, low tide accepts
	for i in 3:
		var s = G.shrines[i]
		var near: Array = []
		for b in get_tree().get_nodes_in_group("prop"): if b.kind == "stone" and b.global_position.distance_to(s.global_position) < 9: near.append(b)
		ok("shrine %d has its stones" % i, near.size() >= 2, near.size())
		if near.size() < 2: near = [G.props.spawn("stone", s.global_position), G.props.spawn("stone", s.global_position)]
		if i == 0: G.hour = 17.0
		near[0].global_position = s.global_position + Vector3(-.5, 1, 0)
		near[1].global_position = s.global_position + Vector3(.5, 1, 0)
		if i == 0:
			await secs(4)
			ok("high tide blocks shrine", not s.lit and s.flooded())
			G.hour = 10.5
		await secs(4)
		ok("shrine %d lights at low tide" % i, s.lit, s.load_kg)
	ok("giant wakes", G.won)
	await secs(2)
	ok("sea streams past", G.ocean.scroll.length() > 5)
	await touch_checks()
	wipe()
	print("RESULT  %d failed" % fails)

func JoltCheck() -> bool:
	# Jolt's space state reports its own class; Godot Physics reports GodotPhysicsDirectSpaceState3D
	var c := str(G.main.get_world_3d().direct_space_state)
	print("space state: ", c)
	return "Jolt" in c

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shot_%s.png" % n)

func fps(n: String) -> void:
	var t0 := Time.get_ticks_usec()
	for i in 90: await get_tree().process_frame
	print("FPS  %s  %.1f  draws %d  tris %d" % [n, 90e6 / (Time.get_ticks_usec() - t0), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

func go() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	G.main.begin()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	G.giant.timer = 9999

func view(n: String, h: float, pos: Vector3, yaw: float, pitch := -.22) -> void:
	G.hour = h
	put(pos, yaw)
	P.pitch = pitch
	await secs(1)
	await snap(n)

func storm_now() -> void:
	G.hour = 21.0
	await secs(.1)
	G.storm = .9
	for i in 3:
		G.main.spawn_creature()
		var c = get_tree().get_nodes_in_group("creature")[-1]
		c.global_position = I.ground(I.site("light").x - 5 + i * 2.4, 15.5 + i, 1)

func shots(day: bool, night: bool) -> void:
	if day:
		G.hud.show_title()
		await secs(.5)
		await snap("title")
		go()
		await view("camp", 8.6, I.site("camp") + Vector3(1, .3, 6), .1)
		await view("shrine", 10.6, I.site("shrine0") + Vector3(-4, 1.2, 5.5), -.6)
		await view("bridge", 12.5, I.site("cliff") + Vector3(2, .2, 1), PI / 2)
		await view("post", 12.6, I.site("post") + Vector3(7, .5, 3), 1.1)
		await view("summit", 15.0, I.site("summit") + Vector3(1, .3, 2), .05)
	if night:
		go()
		await view("sunset", 18.9, I.site("light") + Vector3(-9, .5, 9), -.75)
		await storm_now()
		await view("storm", 21.0, I.site("light") + Vector3(-7, .5, 13), -.5, -.1)
		G.sky.strike()
		await get_tree().process_frame
		await snap("bolt")
		for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
		G.hour = 9.0
		G.storm = 0
		G.giant.start_tremor()
		G.giant.dir = Vector3.RIGHT
		G.giant.phase = 4.0
		put(I.site("camp") + Vector3(0, .3, -2), 0)
		await secs(3)
		await snap("tremor")
		G.main.win()
		await secs(7)
		await snap("wake")

func perf() -> void:
	print("LOAD  %.1f s" % (Time.get_ticks_msec() / 1000.0))
	go()
	await secs(1)
	for q in 3:
		G.hud.set_quality(q)
		await secs(.4)
		await fps("camp, quality %d" % q)
	G.hud.set_quality(1)
	await storm_now()
	put(I.site("light") + Vector3(-7, .5, 13), -.5)
	await secs(1)
	await fps("storm with tidelings")
	print("MEM  %.0f MB static" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))

func buttons() -> Array:
	return G.hud.menu.find_children("*", "Button", true, false).map(func(b): return b.text)

func wipe() -> void:
	for e in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(G.main.save.path + e): DirAccess.remove_absolute(G.main.save.path + e)

func save_a() -> void:   # first session: change a bit of everything, then quit
	wipe()
	G.hud.show_title()
	ok("no save: menu offers Play", buttons() == ["Play", "How to play", "Settings", "Quit"], buttons())
	G.main.begin()
	G.giant.timer = 9999
	await secs(2)
	var base: Vector3 = I.site("camp") + Vector3(0, 0, -4.5)
	for b in get_tree().get_nodes_in_group("prop"): if b.kind != "parcel" and b.global_position.distance_to(base) < 9: b.queue_free()
	await secs(.2)
	var c1 = G.props.spawn("crate", base + Vector3(-3, .5, 0))
	var c2 = G.props.spawn("crate", base + Vector3(-3, .5, .97))
	G.props.lash(c2, c1, base + Vector3(-3, .5, .48))
	var pl = G.props.spawn("plank", base + Vector3(3, .15, 0))
	G.props.lash(pl, null, base + Vector3(3, .1, 0))
	var br = get_tree().get_nodes_in_group("bridge")[0]
	G.props.lash(G.props.spawn("crate", br.global_position + Vector3(0, .6, 0)), br, br.global_position + Vector3(0, .1, 0))
	I.remove_tree(I.trees[20])
	I.trees[30].hits = 2
	G.props.fell_tree(I.trees[20])
	G.shrines[1].ignite()
	G.ropes = 13
	G.deliveries = 2
	G.day = 3
	G.hour = 21.5
	G.storm = .8
	G.sky.storm_on = true
	G.lighthouse.hp = 61.0
	G.courier.dest = 2
	G.main.add_creature(I.ground(48, 20, 1)).hp = 17.0
	put(base)
	G.courier.parcel.condition = 73.0
	G.courier.parcel.global_position = base + Vector3(0, .8, -1.3)
	P.grab(G.courier.parcel)
	P.warmth = 55
	await secs(1)
	G.main.quit()
	ok("quitting writes a save", not G.main.save._read(G.main.save.path).is_empty())

func near(a, b, tol := .02) -> bool:
	if a is Dictionary: return a.size() == b.size() and a.keys().all(func(k): return b.has(k) and near(a[k], b[k], tol))
	if a is Array: return a.size() == b.size() and range(a.size()).all(func(i): return near(a[i], b[i], tol))
	if a is Vector3 or a is Vector2: return a.distance_to(b) < tol
	if a is float: return absf(a - b) < tol
	return a == b

func save_b() -> void:   # second session, a separate launch
	var S = G.main.save
	var want: Dictionary = S.peek()
	G.hud.show_title()
	ok("menu offers Continue and New game", buttons().size() == 5 and buttons()[0].begins_with("Continue  (Day 3"), buttons())
	var b: Array = G.hud.menu.find_children("*", "Button", true, false)
	b[1].pressed.emit()
	ok("New game asks first", buttons() == ["Start new game", "Back"] and not G.running, buttons())
	G.hud._main_menu()
	G.hud.menu.find_children("*", "Button", true, false)[0].pressed.emit()
	var got: Dictionary = S.collect()
	for k in want: ok("restores " + k, near(want[k], got[k]), "" if want[k] is Array or want[k] is Dictionary else got[k])
	ok("still carrying the parcel", P.held != null and P.held == G.courier.parcel and P.held.condition == 73.0)
	ok("all three lashings kept", want.lashes.map(func(l): return l.to).size() == 3 and want.lashes.any(func(l): return l.to == "ground") and want.lashes.any(func(l): return l.to == "bridge"), want.lashes.size())
	G.giant.timer = 9999
	G.sky.set_process(false)   # hold the wind steady while checking the world is stable
	G.wind = Vector3.ZERO
	var n: int = want.props.size()
	await secs(3)
	ok("world settles without breaking", get_tree().get_nodes_in_group("prop").size() == n and S.collect().lashes.size() == 3, get_tree().get_nodes_in_group("prop").size() - n)
	var pair = null
	for x in get_tree().get_nodes_in_group("prop"):
		if x.lashes.size() > 0 and not x.lashes[0].staked and x.lashes[0].b.is_in_group("prop") and x.lashes[0].a == x: pair = x
	P.drop()
	var other = pair.lashes[0].b
	var y: float = other.global_position.y
	put(pair.global_position + Vector3(0, -.3, 1.6))
	P.grab(pair)
	await secs(1.5)
	ok("restored lashing still holds", other.global_position.y > y + .3, other.global_position.y - y)
	P.drop()
	G.sky.set_process(true)
	S.timer = .1
	var t0 := FileAccess.get_modified_time(S.path)
	var h0: float = S.peek().hour
	await secs(1)
	ok("autosave runs", S.peek().hour > h0, "%d" % t0)
	# damaged file falls back to the backup; both damaged means a clean start
	var bytes := FileAccess.get_file_as_bytes(S.path)
	var f := FileAccess.open(S.path, FileAccess.WRITE)
	f.store_buffer(bytes.slice(0, bytes.size() / 2))
	f.close()
	ok("cut-off save falls back to backup", S.peek().get("day") == 3)
	ok("saving over a damaged file keeps the backup", S.write() and not S._read(S.path + ".bak").is_empty() and not S._read(S.path).is_empty())
	for e in ["", ".bak"]:
		f = FileAccess.open(S.path + e, FileAccess.WRITE)
		f.store_string("not a save file at all")
		f.close()
	G.hud._main_menu()
	ok("unreadable saves do not crash the menu", buttons()[0] == "Play", buttons())
	# finished game
	G.running = true
	G.won = true
	S.write()
	G.won = false
	S.restore(S.peek())
	ok("finished game stays finished", G.won)
	wipe()
	print("RESULT  %d failed" % fails)

func finger(id: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = get_tree().root.get_final_transform() * at
	e.pressed = pressed
	Input.parse_input_event(e)

func drag(id: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = get_tree().root.get_final_transform() * at
	e.relative = by * get_tree().root.get_final_transform().get_scale()
	Input.parse_input_event(e)

func spot(action: String) -> Vector2:
	for b in G.hud.controls.buttons(): if b[0] == action: return b[2]
	return Vector2(-999, -999)

func touch_checks() -> void:
	G.main.cine = 0
	G.won = false
	G.giant.timer = 9999
	G.hour = 9.0
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	var base: Vector3 = I.site("camp") + Vector3(0, .1, -4.5)
	for b in get_tree().get_nodes_in_group("prop"): if b.global_position.distance_to(base) < 9: b.queue_free()
	put(base)
	finger(0, Vector2(200, 400), true)
	await secs(.1)
	finger(0, Vector2(200, 400), false)
	await secs(.2)
	ok("first touch switches to phone controls", G.touch and G.hud.controls.visible)
	var z: float = P.global_position.z
	finger(0, Vector2(150, 400), true)
	await secs(.05)
	drag(0, Vector2(150, 325), Vector2(0, -75))
	await secs(.5)
	var y0: float = P.yaw
	finger(1, Vector2(600, 200), true)
	await secs(.05)
	drag(1, Vector2(560, 200), Vector2(-40, 0))
	await secs(.3)
	ok("walk and look with two fingers at once", z - P.global_position.z > 2.5 and P.yaw > y0 + .1, "moved %.1f, turned %.2f" % [z - P.global_position.z, P.yaw - y0])
	ok("full push runs", Input.is_action_pressed("run"))
	finger(1, Vector2(560, 200), false)
	finger(0, Vector2(150, 325), false)
	await secs(.5)
	ok("lifting the finger stops", Vector2(P.velocity.x, P.velocity.z).length() < .3)
	put(base)
	var c = G.props.spawn("crate", base + Vector3(0, .5, -1.8))
	await secs(.6)
	finger(0, spot("grab"), true)
	await secs(.1)
	finger(0, Vector2(700, 400), false)
	await secs(.7)
	ok("Grab button picks up", P.held == c)
	ok("building buttons appear", spot("lash").x > 0 and spot("spin").x > 0 and spot("tip").x > 0)
	var z1: float = c.global_position.z
	finger(0, spot("act"), true)
	await secs(.5)
	finger(0, spot("act"), false)
	await secs(1)
	ok("Throw button throws", P.held == null and z1 - c.global_position.z > 4, z1 - c.global_position.z)
	finger(0, spot("jump"), true)
	await secs(.15)
	ok("Jump button jumps", P.velocity.y > 1 or not P.is_on_floor())
	finger(0, spot("jump"), false)
	await secs(1)
	finger(0, spot("menu"), true)
	await secs(.1)
	finger(0, Vector2(400, 36), false)
	await secs(.1)
	ok("pause button pauses", get_tree().paused and not G.hud.controls.visible)
	G.hud.toggle_pause()
	G.hud.set_touch(false)
	ok("hints were shown while playing", "move" in G.tips_seen and "grab" in G.tips_seen, G.tips_seen)
	var n := G.tips_seen.size()
	G.tips_seen.erase("move")
	G.hud.set_hints(false)
	G.main.tips.wait = 0
	await secs(1)
	ok("hints can be turned off", G.tips_seen.size() == n - 1)

func phone() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1266, 585))
	G.hud.set_touch(true)
	await secs(.3)

func fits(n: String, c: Control) -> void:
	var r := c.get_global_rect()
	var v := G.hud.root.get_viewport_rect().size as Vector2
	ok(n + " fits the phone screen", r.position.x >= 0 and r.position.y >= 0 and r.end.x <= v.x + 1 and r.end.y <= v.y + 1, "%s in %s" % [r, v])

func menus() -> void:
	if stage == 1:   # back here after "Save and exit to menu" reloaded the scene
		ok("menu returns with Continue", not G.running and not get_tree().paused and G.day == 1 and G.ropes == 8 and G.shrines.size() == 3, [G.day, G.ropes])
		var d: Dictionary = G.main.save.peek()
		ok("progress survived", d.get("ropes") == 11 and d.get("day") == 4)
		G.hud.show_title()
		G.main.resume()
		await secs(1)
		ok("continuing works after returning", G.running and G.ropes == 11 and G.day == 4)
		wipe()
		return
	wipe()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	G.hud.show_title()
	await secs(.3)
	await snap("menu")
	G.hud._settings()
	await secs(.2)
	await snap("settings")
	G.hud.pause.hide()
	G.main.new_game()
	G.main.intro.set_process_unhandled_input(false)   # ignore stray clicks on the test window
	for i in 5:
		if "--save-only" in OS.get_cmdline_user_args(): break
		await secs(3.4)
		await snap("intro%d" % (i + 1))
		if i < 4: G.main.intro.next()
	G.main.intro.finish()
	G.giant.timer = 9999
	var took: Array = []
	for i in 12:
		var t0 := Time.get_ticks_usec()
		G.main.save.write_later()
		took.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, .1))
		await secs(1.2)
	ok("background saves reach the disk", not G.main.save.peek().is_empty())
	var order := took.duplicate()
	order.sort()
	ok("autosave is quick", order[-1] < 25, "typical %.1f ms, all %s" % [order[6], took])
	if "--save-only" in OS.get_cmdline_user_args():
		wipe()
		return
	await phone()
	put(I.site("camp") + Vector3(3.5, .2, 5.2), .1)
	await secs(3)
	if P.target: P.grab(P.target)
	await secs(1)
	fits("hint", G.hud.tip_box)
	await snap("phone_play")
	G.hud.toggle_pause()
	await secs(.2)
	fits("pause menu", G.hud.pause)
	await snap("phone_pause")
	G.hud.toggle_pause()
	G.running = false
	G.hud.play_ui.hide()
	G.hud.marks.hide()
	G.main.title_cam.make_current()
	G.hud.show_title()
	await secs(.3)
	fits("main menu", G.hud.title.get_child(0))
	await snap("phone_menu")
	G.hud._how()
	await secs(.2)
	fits("how to play", G.hud.page)
	await snap("phone_how")
	G.hud.page.hide()
	DisplayServer.window_set_size(Vector2i(390, 700))
	await secs(.4)
	ok("portrait asks to rotate", G.hud.rotate.visible and get_tree().paused)
	DisplayServer.window_set_size(Vector2i(1266, 585))
	await secs(.4)
	ok("landscape carries on", not G.hud.rotate.visible and not get_tree().paused)
	G.hud.set_touch(false)
	wipe()
	G.running = true
	G.ropes = 11
	G.day = 4
	G.hud.save_now()
	ok("Save progress button saves", G.hud.saved.text.begins_with("Progress saved at") and not G.main.save.peek().is_empty(), G.hud.saved.text)
	wipe()
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	ok("closing the window saves", not G.main.save.peek().is_empty())
	stage = 1
	var tree := get_tree()
	G.main.to_menu()
	await tree.create_timer(30).timeout
