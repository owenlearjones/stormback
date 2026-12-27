extends CanvasLayer
## Title screen, status, objectives, world markers, messages and the pause menu.
const INK := Color(.05, .1, .14, .62)
const CREAM := Color(.98, .95, .87)
const GOLD := Color(1, .8, .36)
var root := Control.new()
var play_ui := Control.new()
var marks := Control.new()
var title := Control.new()
var menu := VBoxContainer.new()
var saved := Label.new()
var pause := PanelContainer.new()
var clock := Label.new()
var rope := Label.new()
var goals := Label.new()
var hint := Label.new()
var msg := Label.new()
var warm := ProgressBar.new()
var beacon := ProgressBar.new()
var warm_l := Label.new()
var vig := TextureRect.new()
var loading := Label.new()
var curtain := ColorRect.new()
var msg_t := 0.0
var hit_t := 0.0
var quality := 1
var qb: Button
var font := SystemFont.new()
var controls := preload("res://scripts/touch.gd").new()
var tip_box := PanelContainer.new()
var tip_l := Label.new()
var tip_t := 0.0
var story := Control.new()
var story_l := Label.new()
var fade := ColorRect.new()
var rotate := ColorRect.new()
var page := PanelContainer.new()
var page_l := Label.new()
var big := Label.new()
var pause_t := Label.new()
var play_col := VBoxContainer.new()
var keys_l := Label.new()
var resume_b: Button
var hints_b: Button
var hints_on := true
var sens := .0025
var volume := 1.0
var captured := false
var last_toggle := 0
var cfg := ConfigFile.new()
const CFG := "user://settings.cfg"

func _style(c: Color, r := 10, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

func _lab(l: Label, size: int, col := CREAM) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _bar(b: ProgressBar, col: Color) -> void:
	b.show_percentage = false
	b.custom_minimum_size = Vector2(210, 12)
	b.add_theme_stylebox_override("background", _style(Color(0, 0, 0, .45), 6, 0))
	b.add_theme_stylebox_override("fill", _style(col, 6, 0))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Noto Sans"])
	var th := Theme.new()
	th.default_font = font
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
	g.offsets = PackedFloat32Array([0, .55, 1])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(.5, .5)
	gt.fill_to = Vector2(1.05, 1.05)
	vig.texture = gt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.modulate = Color(0, 0, 0, 0)
	for c in [vig, play_ui, marks, controls, title, story]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(c)
	marks.draw.connect(_draw_marks)
	_status()
	_title()
	_pause()
	_lab(loading, 24)
	loading.text = "Raising the island..."
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	curtain.color = Color(.06, .12, .17)
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(curtain)
	root.add_child(loading)
	controls.font = font
	_story()
	_page()
	_rotate()
	play_ui.hide()
	marks.hide()
	title.hide()
	_load_settings()

func _status() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(INK))
	p.position = Vector2(18, 18)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(_lab(clock, 17))
	v.add_child(_lab(warm_l, 13))
	_bar(warm, Color(1, .56, .3))
	v.add_child(warm)
	v.add_child(_lab(_text("Lighthouse"), 13))
	_bar(beacon, GOLD)
	v.add_child(beacon)
	v.add_child(_lab(rope, 14, GOLD))
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", _style(INK))
	q.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	q.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	q.offset_left = -18
	q.offset_right = -18
	q.offset_top = 18
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(q)
	q.add_child(_lab(goals, 14))
	_lab(hint, 15)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_ui.add_child(hint)
	_lab(msg, 22)
	msg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	msg.offset_top = 150
	msg.offset_left = 250
	msg.offset_right = -250
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_ui.add_child(msg)
	tip_box.add_theme_stylebox_override("panel", _style(Color(.05, .16, .19, .9), 10, 14))
	tip_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tip_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tip_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip_box.offset_top = -62
	tip_box.offset_bottom = -62
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(tip_box)
	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.add_child(tv)
	tv.add_child(_lab(_text("HINT"), 12, GOLD))
	_lab(tip_l, 17)
	tip_l.custom_minimum_size.x = 430
	tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tip_l)
	tip_box.modulate.a = 0

func _text(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l

func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(270, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _style(Color(.1, .2, .26, .92), 8, 8))
	b.add_theme_stylebox_override("hover", _style(Color(.18, .38, .42, .95), 8, 8))
	b.add_theme_stylebox_override("pressed", _style(Color(.1, .3, .33, 1), 8, 8))
	b.pressed.connect(f)
	return b

func _title() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = 80
	v.add_theme_constant_override("separation", 10)
	title.add_child(v)
	big.text = "STORMBACK"
	v.add_child(_lab(big, 78))
	v.add_child(_lab(_text("Salvage. Build. Deliver. Keep the light burning.\nAnd try not to wake what you are standing on."), 19))
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	v.add_child(sp)
	menu.add_theme_constant_override("separation", 10)
	v.add_child(menu)

func _pause() -> void:
	pause.add_theme_stylebox_override("panel", _style(Color(.04, .09, .12, .95), 14, 24))
	pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(pause)
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 12)
	pause.add_child(out)
	out.add_child(_lab(pause_t, 28))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	out.add_child(h)
	play_col.add_theme_constant_override("separation", 10)
	h.add_child(play_col)
	play_col.add_child(_button("Resume", func(): toggle_pause()))
	play_col.add_child(_button("Save progress", save_now))
	play_col.add_child(_button("Save and exit to menu", func(): G.main.to_menu()))
	if not OS.has_feature("web"): play_col.add_child(_button("Save and quit", func(): G.main.quit()))
	play_col.add_child(_lab(saved, 14, GOLD))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	qb = _button("", func(): set_quality((quality + 1) % 3); _store())
	v.add_child(qb)
	hints_b = _button("", func(): set_hints(not hints_on); _store())
	v.add_child(hints_b)
	v.add_child(_button("Fullscreen", fullscreen))
	v.add_child(_lab(_text("Look sensitivity"), 14))
	var s := HSlider.new()
	s.min_value = .0008
	s.max_value = .006
	s.step = .0002
	v.add_child(s)
	v.add_child(_lab(_text("Volume"), 14))
	var a := HSlider.new()
	a.max_value = 1
	a.step = .05
	v.add_child(a)
	_load_cfg()
	s.value = sens
	a.value = volume
	s.value_changed.connect(func(x): sens = x; apply_settings(); _store())
	a.value_changed.connect(func(x): volume = x; apply_settings(); _store())
	resume_b = _button("Back", func(): pause.hide(); title.show())
	v.add_child(resume_b)
	keys_l.text = "W A S D  move\nShift  run\nSpace  jump / swim up\nE  pick up / put down\nLeft mouse  hold, release to throw\nLeft mouse, empty hands  shove, chop\nR  turn held object\nT  stand it on end / lay it flat\nF  lash held object to what it touches\nX  cut a lashing\nEsc  pause"
	h.add_child(_lab(keys_l, 16))
	pause.hide()

func save_now() -> void:
	var good: bool = G.main.save.write()
	saved.text = "Progress saved at %s" % Time.get_time_string_from_system().left(5) if good else "Could not save!"
	G.play("pick", null, -4)

func fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if full and not OS.has_feature("web") else DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _load_cfg() -> void:
	if G.testing or cfg.load(CFG) != OK: return
	quality = clampi(cfg.get_value("s", "quality", 1), 0, 2)
	hints_on = cfg.get_value("s", "hints", true)
	sens = cfg.get_value("s", "sens", .0025)
	volume = cfg.get_value("s", "volume", 1.0)

func _store() -> void:
	if G.testing: return
	for k in {"quality": quality, "hints": hints_on, "sens": sens, "volume": volume}: cfg.set_value("s", k, {"quality": quality, "hints": hints_on, "sens": sens, "volume": volume}[k])
	cfg.save(CFG)

func _load_settings() -> void:
	var phone := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	set_touch(phone or (G.touch and not G.testing))
	apply_settings()

func apply_settings() -> void:
	set_quality(quality)
	set_hints(hints_on)
	if G.player: G.player.sens = sens
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, .0001)))

func set_hints(v: bool) -> void:
	hints_on = v
	hints_b.text = "Hints: " + ("On" if v else "Off")
	if G.main.tips: G.main.tips.on = v
	if not v: tip_t = 0

## Bigger interface, finger controls and lighter graphics when a touch screen is used.
func set_touch(v: bool) -> void:
	G.touch = v
	get_window().content_scale_factor = 1.35 if v else 1.0
	if v and not cfg.has_section_key("s", "quality"): quality = 0
	big.add_theme_font_size_override("font_size", 54 if v else 78)
	msg.offset_top = 84 if v else 150
	msg.add_theme_font_size_override("font_size", 19 if v else 22)
	keys_l.visible = not v
	tip_l.custom_minimum_size.x = 400 if v else 430
	tip_l.add_theme_font_size_override("font_size", 15 if v else 17)
	set_quality(quality)
	if v and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_quality(q: int) -> void:
	quality = q
	qb.text = "Graphics: " + ["Fast", "Balanced", "Best"][q]
	var vp := get_viewport()
	# never draw more 3D lines than needed: phone screens are very dense
	vp.scaling_3d_scale = clampf(minf([.6, .8, 1.0][q], [560.0, 900.0, 1440.0][q] / maxf(get_window().size.y, 1)), .25, 1.0)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	if G.sky:
		G.sky.sun.shadow_enabled = q > 0
		G.sky.sun.directional_shadow_max_distance = [40, 50, 80][q]

func toggle_pause() -> void:
	if not G.running: return
	if OS.has_feature("web"):   # Esc can arrive twice in a browser
		if Time.get_ticks_msec() - last_toggle < 300: return
		last_toggle = Time.get_ticks_msec()
	var p := not get_tree().paused
	get_tree().paused = p
	pause_t.text = "Paused"
	play_col.show()
	resume_b.hide()
	pause.visible = p
	if p: save_now()
	captured = false
	if not G.touch: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED

func _settings() -> void:
	title.hide()
	pause_t.text = "Settings"
	play_col.hide()
	resume_b.show()
	pause.show()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and G.touch and not G.testing: set_touch(false)
	if e.is_action_pressed("menu"): toggle_pause()

func _story() -> void:
	story.hide()
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(.02, .04, .06)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if top: b.offset_bottom = 54
		else: b.offset_top = -112
		story.add_child(b)
	fade.color = Color(.02, .04, .06)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story.add_child(fade)
	_lab(story_l, 22)
	story_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	story_l.offset_top = -104
	story_l.offset_bottom = -34
	story_l.offset_left = 90
	story_l.offset_right = -90
	story_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story.add_child(story_l)
	var n := _lab(_text("Click or tap to continue"), 13, Color(CREAM, .6))
	n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	n.offset_top = -28
	n.offset_bottom = -8
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_child(n)
	var sk := _button("Skip intro", func(): G.main.intro.finish())
	sk.custom_minimum_size = Vector2(120, 40)
	sk.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sk.offset_left = -138
	sk.offset_right = -18
	sk.offset_top = 7
	sk.offset_bottom = 47
	story.add_child(sk)

func show_intro(v: bool) -> void: story.visible = v
func caption(t: String) -> void: story_l.text = t
func intro_fade(a: float) -> void: fade.color.a = clampf(a, 0, 1)

func _page() -> void:
	page.add_theme_stylebox_override("panel", _style(Color(.04, .09, .12, .95), 14, 24))
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(page)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	page.add_child(v)
	v.add_child(_lab(_text("How to play"), 28))
	page_l.custom_minimum_size.x = 660
	page_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lab(page_l, 16))
	var b := _button("Back", func(): page.hide(); title.show())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	page.hide()

func _how() -> void:
	title.hide()
	page_l.text = "By day, gather planks, crates and roof sheets from the beaches, and lash them together with rope.\n\nAt 20:00 a storm arrives. Get under a roof to stay warm, and stop the tidelings putting out the lighthouse. Wood in its firebox feeds the flame.\n\nCarry parcels from the post hut to the gold ring to earn more rope.\n\nTo finish the game, wake all three shrines. At low tide, place heavy banded stones on each plate.\n\n" + ("Left side: move. Right side: look. Buttons appear when you can use them." if G.touch else "Controls are listed under Settings and on the pause screen.") + " Hints will guide you, and your progress saves by itself."
	page.show()

func _rotate() -> void:
	rotate.color = Color(.04, .1, .13)
	rotate.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(rotate)
	var l := _lab(_text("Turn your phone sideways to play"), 34)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotate.add_child(l)
	rotate.hide()

func _check_rotation() -> void:
	var w := get_window().size
	var tall := G.touch and w.y > w.x
	if tall == rotate.visible: return
	rotate.visible = tall
	rotate.move_to_front()
	if G.main.save == null: return   # still loading, already paused
	if tall: get_tree().paused = true
	else: get_tree().paused = pause.visible and G.running

func tip(t: String) -> void:
	tip_l.text = t
	tip_box.reset_size()
	tip_t = 10.0
	G.play("pick", null, -10, .8)

func _menu(items: Array) -> void:
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()
	for i in items:
		if i is Label: menu.add_child(i)
		else:
			var b := _button(i[0], i[1])
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			menu.add_child(b)

func _main_menu() -> void:
	var s: Dictionary = G.main.save.peek()
	var items: Array = []
	if s.is_empty(): items.append(["Play", func(): G.main.new_game()])
	else:
		items.append(["Continue  (Day %d, %02d:%02d)" % [s.day, int(s.hour), int(fmod(s.hour, 1) * 60)], func(): G.main.resume()])
		items.append(["New game", _confirm_new])
	items.append(["How to play", _how])
	items.append(["Settings", _settings])
	if not OS.has_feature("web"): items.append(["Quit", func(): G.main.quit()])
	_menu(items)

func _confirm_new() -> void:
	_menu([_lab(_text("Start again? This replaces your saved game."), 17), ["Start new game", func(): G.main.new_game()], ["Back", _main_menu]])

func progress(v: float) -> void:
	loading.text = "Raising the island...  %d%%" % (v * 100) if v < .9 else "Preparing light and weather...\nThis takes longest on the first visit."

func show_title() -> void:
	loading.hide()
	curtain.hide()
	_main_menu()
	title.show()

func start() -> void:
	loading.hide()
	curtain.hide()
	title.hide()
	play_ui.show()
	marks.show()

func say(t: String, secs := 4.0) -> void:
	msg.text = t
	msg_t = secs

func hit() -> void:
	hit_t = 1.0

func _process(d: float) -> void:
	_check_rotation()
	if not G.running: return
	if OS.has_feature("web") and not G.touch and not get_tree().paused:   # the browser frees the mouse on Esc
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: captured = true
		elif captured: toggle_pause()
	if not get_tree().paused: tip_t -= d
	tip_box.modulate.a = clampf(tip_t * 2, 0, 1)
	msg_t -= d
	msg.modulate.a = clampf(msg_t * 2, 0, 1)
	hit_t = move_toward(hit_t, 0, d * 2)
	var pl = G.player
	var cold := clampf(1 - pl.warmth / 45.0, 0, 1)
	vig.modulate = Color(.55, .8, 1, cold * .7).lerp(Color(.85, .15, .1, .8), hit_t)
	var rising: bool = G.ocean.tide_level(fmod(G.hour + .1, 24)) > G.ocean.level
	clock.text = "Day %d   %02d:%02d   Tide %s" % [G.day, int(G.hour), int(fmod(G.hour, 1) * 6) * 10, "rising" if rising else "falling"]
	warm.value = pl.warmth
	warm_l.text = "Warmth" + ("  (sheltered)" if pl.sheltered and G.storm > .25 else "  (exposed!)" if G.storm > .25 else "")
	beacon.value = G.lighthouse.hp
	rope.text = "Rope  %d      Deliveries  %d" % [G.ropes, G.deliveries]
	goals.text = _goals()
	hint.text = _hint(pl)
	marks.queue_redraw()

func _goals() -> String:
	if G.won: return "The giant is awake, and carrying you home.\nExplore as long as you like."
	var n := 0
	for s in G.shrines: if s.lit: n += 1
	var t := "Tide shrines awakened: %d / 3\n   weigh the plate down at low tide" % n
	if is_instance_valid(G.courier.parcel):
		t += "\nDeliver the parcel to\n   %s (%d%%)" % [G.courier.names[G.courier.dest], G.courier.parcel.condition]
	else: t += "\nA new parcel is coming to the post hut"
	if G.storm > .1: t += "\nStorm! Find a roof, guard the lighthouse"
	elif G.hour > 15 and G.hour < 20: t += "\nStorm at 20:00. Build a shelter"
	else: t += "\nGather salvage from the beaches"
	return t

func _hint(pl) -> String:
	if pl.held and not G.touch:
		var rs: String = "   F  lash (%d rope)" % G.ropes
		return "E  put down   Hold left mouse  throw   R  turn   T  stand up" + rs
	if pl.target and not G.touch: return "E  pick up " + pl.target.kind + ("   X  cut lashing" if pl.target.lashes.size() > 0 else "") + "   Left mouse  shove"
	for s in G.shrines:
		if not s.lit and s.global_position.distance_to(pl.global_position) < 6:
			if s.flooded(): return "The tide is too high for this shrine. Come back when it falls."
			return "Plate load: %d / %d kg. Pile heavy stones on it." % [s.load_kg, s.NEED]
	return ""

func _draw_marks() -> void:
	var list: Array = []
	if is_instance_valid(G.courier.parcel):
		if G.player.held == G.courier.parcel: list.append([G.courier.spots[G.courier.dest], "Deliver", GOLD])
		else: list.append([G.courier.parcel.global_position, "Parcel", GOLD])
	if not G.won:
		for s in G.shrines:
			if not s.lit: list.append([s.global_position + Vector3.UP * 4, "Shrine", Color(.5, .95, .88)])
	if G.storm > .1: list.append([G.lighthouse.global_position + Vector3.UP * 6, "Lighthouse", Color(1, .6, .4)])
	var cam := get_viewport().get_camera_3d()
	var sz := marks.size
	for m in list:
		var w: Vector3 = m[0]
		var ds := G.player.global_position.distance_to(w) as float
		if ds < 7: continue
		if cam.is_position_behind(w): continue
		var p := cam.unproject_position(w + Vector3.UP * .8)
		if p.x < 20 or p.y < 20 or p.x > sz.x - 20 or p.y > sz.y - 20: continue
		var c: Color = m[2]
		marks.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7), p + Vector2(-6, 0)]), c)
		var t := "%s %dm" % [m[1], ds]
		marks.draw_string_outline(font, p + Vector2(-60, -13), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, 4, Color(0, 0, 0, .55))
		marks.draw_string(font, p + Vector2(-60, -13), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, c)
