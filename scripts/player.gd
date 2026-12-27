extends CharacterBody3D
## Third-person castaway: run, jump, swim, carry, throw, lash.
const Kit = preload("res://scripts/meshkit.gd")
const WALK := 5.2
const RUN := 8.4
const JUMP := 8.6
var cam := Camera3D.new()
var arm := SpringArm3D.new()
var rig := Node3D.new()
var model := Node3D.new()
var parts := {}
var yaw := 0.0
var pitch := -.22
var sens := .0025
var held: RigidBody3D
var held_yaw := 0.0
var held_roll := 0.0
var target: RigidBody3D
var warmth := 100.0
var sheltered := false
var swimming := false
var charge := -1.0
var swing := 0.0
var coyote := 0.0
var jump_buf := 0.0
var stride := 0.0
var squash := 0.0
var trauma := 0.0
var knock := Vector3.ZERO
var glow := StandardMaterial3D.new()
var lantern := OmniLight3D.new()
var test_move := Vector2.ZERO
var free_cam := false
var check_t := 0.0

func _ready() -> void:
	collision_layer = G.L_PLAYER
	collision_mask = G.L_WORLD | G.L_PROP | G.L_CREATURE
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = .45
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = .36
	c.height = 1.7
	cs.shape = c
	cs.position.y = .85
	add_child(cs)
	_model()
	rig.top_level = true
	add_child(rig)
	rig.add_child(arm)
	arm.position = Vector3(.45, .15, 0)
	arm.spring_length = 5.6
	arm.collision_mask = G.L_WORLD
	arm.margin = .25
	var sp := SphereShape3D.new()
	sp.radius = .22
	arm.shape = sp
	arm.add_excluded_object(get_rid())
	arm.add_child(cam)
	cam.far = 1000
	cam.near = .08
	cam.fov = 68
	cam.make_current()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1, .85, .4, .22)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rig.global_position = global_position + Vector3.UP * 1.6

func _part(id: String, pivot: Vector3, build: Callable) -> void:
	var k := Kit.new()
	k.jitter = .02
	build.call(k)
	var n := k.node()
	n.position = pivot
	model.add_child(n)
	parts[id] = n

func _model() -> void:
	add_child(model)
	var coat := Color(.93, .72, .2)
	var skin := Color(.8, .58, .43)
	var trous := Color(.2, .3, .4)
	_part("body", Vector3(0, .72, 0), func(k):
		k.box(Kit.at(0, .3, 0), Vector3(.56, .66, .36), coat, .8)
		k.box(Kit.at(0, .02, 0), Vector3(.6, .16, .4), coat.darkened(.15))
		k.box(Kit.at(0, .33, .3), Vector3(.42, .5, .26), Color(.45, .3, .22))
		k.cyl(Kit.at(0, .62, .3, Vector3(0, 0, PI / 2)), .11, .11, .5, 6, Color(.35, .55, .5))
		k.cyl(Kit.at(0, .64, 0), .22, .19, .14, 7, Color(.82, .25, .22)))
	_part("head", Vector3(0, 1.38, 0), func(k):
		k.box(Kit.at(0, .19, 0), Vector3(.36, .36, .34), skin, .92)
		k.box(Kit.at(0, .18, -.19), Vector3(.07, .08, .06), skin.darkened(.08))
		for x in [-.09, .09]: k.box(Kit.at(x, .24, -.17), Vector3(.045, .07, .02), Color(.1, .1, .12))
		k.cyl(Kit.at(0, .36, .02), .33, .24, .08, 8, coat.darkened(.08))
		k.cyl(Kit.at(0, .45, .02), .23, .14, .18, 8, coat))
	_part("scarf", Vector3(.1, 1.36, .14), func(k):
		k.box(Kit.at(0, -.02, .28), Vector3(.13, .04, .56), Color(.82, .25, .22)))
	for s in [-1, 1]:
		_part("arm%d" % s, Vector3(.33 * s, 1.24, 0), func(k):
			k.box(Kit.at(0, -.2, 0), Vector3(.17, .46, .19), coat.darkened(.05))
			k.box(Kit.at(0, -.48, 0), Vector3(.14, .14, .15), skin))
		_part("leg%d" % s, Vector3(.14 * s, .74, 0), func(k):
			k.box(Kit.at(0, -.25, 0), Vector3(.2, .5, .22), trous)
			k.box(Kit.at(0, -.6, -.04), Vector3(.22, .26, .32), Color(.32, .22, .17)))
	lantern.light_color = Color(1, .75, .42)
	lantern.light_energy = 0
	lantern.omni_range = 9
	lantern.position = Vector3(.3, 1.2, -.3)
	model.add_child(lantern)

func _unhandled_input(e: InputEvent) -> void:
	if not G.running: return
	if e is InputEventMouse and e.device == -1: return   # mouse events faked from touches
	if OS.has_feature("web") and not G.touch and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(e.relative)
	elif e.is_action_pressed("jump"): jump_buf = .14
	elif e.is_action_pressed("grab"): toggle_grab()
	elif e.is_action_pressed("lash"): try_lash()
	elif e.is_action_pressed("cut"): cut_lash()
	elif e.is_action_pressed("spin"): held_yaw += PI / 4
	elif e.is_action_pressed("tip"): held_roll = 0.0 if held_roll > 0 else PI / 2
	elif e.is_action_pressed("act"):
		if held: charge = 0.0
		else: shove()
	elif e.is_action_released("act") and charge >= 0 and held: throw()

func turn(v: Vector2) -> void:
	yaw -= v.x * sens
	pitch = clampf(pitch - v.y * sens, -1.25, .75)

func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func _physics_process(d: float) -> void:
	if not G.running: return
	var iv := Input.get_vector("left", "right", "fwd", "back") if test_move == Vector2.ZERO else test_move
	var dir := (Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)).limit_length(1)
	var p := global_position
	var sea: float = G.ocean.height_at(p.x, p.z)
	var sub := sea - p.y
	var was := swimming
	swimming = sub > 1.15
	if swimming and not was: 
		G.play("splash", p)
		G.puff(Vector3(p.x, sea, p.z), Color(.85, .96, .97), 14, .12, 5.0)
	var run := Input.is_action_pressed("run")
	var sp := RUN if run else WALK
	if held: sp *= clampf(1.12 - held.mass / 110.0, .45, 1.0)
	if sub > .4: sp *= .62
	var on := is_on_floor()
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = hv.move_toward(dir * sp, (48.0 if on else 18.0) * d)
	hv += Vector3(G.gravity_dir.x, 0, G.gravity_dir.z) * (14.0 if on else 20.0) * d
	hv += G.wind * 1.6 * d * (0.0 if sheltered else 1.0)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity += knock
	knock = Vector3.ZERO
	coyote = .12 if on else coyote - d
	jump_buf -= d
	if swimming:
		velocity.y = lerpf(velocity.y, clampf((sub - 1.25) * 5.0, -2, 3.5), 1.0 - exp(-6 * d))
		if jump_buf > 0:
			velocity.y = 5.5
			jump_buf = 0
	else:
		var hold := Input.is_action_pressed("jump") and velocity.y > 0
		velocity.y -= (17.0 if hold else 27.0) * d
		if jump_buf > 0 and coyote > 0:
			velocity.y = JUMP
			coyote = 0
			jump_buf = 0
			squash = -.22
			G.play("step", p, 0, 1.4)
	var air_v := velocity.y
	move_and_slide()
	if is_on_floor() and not on and air_v < -5:
		squash = clampf(-air_v * .025, 0, .35)
		G.play("thud", p, -8, 1.2)
		G.puff(global_position, Color(.8, .74, .58), 7, .12, 1.8)
		if air_v < -19: hurt((-air_v - 19) * 5, Vector3.ZERO)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b = c.get_collider()
		if b is RigidBody3D and b != held:
			if c.get_normal().y > .6: b.apply_force(Vector3.DOWN * 420, c.get_position() - b.global_position)
			else: b.apply_central_impulse(-c.get_normal() * minf(b.mass, 60.0) * 4.0 * d * (2.0 if run else 1.0))
	if p.y < -20 or Vector2(p.x, p.z).length() > 240: respawn("The current dragged you home.")
	_carry()
	_warmth(d)
	if charge >= 0: charge = minf(charge + d * 1.6, 1.0)
	var face := yaw if held or swing > 0 else (atan2(-dir.x, -dir.z) if dir.length() > .1 else model.rotation.y)
	model.rotation.y = lerp_angle(model.rotation.y, face, 1.0 - exp(-13 * d))
	var spd := Vector2(velocity.x, velocity.z).length()
	var before := stride
	stride += spd * d * 1.75
	if is_on_floor() and spd > 1 and int(before / PI) != int(stride / PI): G.play("step", p, -12, randf_range(.85, 1.15))

func _carry() -> void:
	if held and not is_instance_valid(held): held = null
	if held:
		var reach: float = .75 + held.radius
		var goal := global_position + forward() * reach + Vector3.UP * clampf(1.45 + pitch * 1.6, .35, 2.9)
		var off := goal - held.global_position
		if off.length() > 3.6:
			drop()
			return
		held.sleeping = false
		held.linear_velocity = (off * 13.0).limit_length(clampf(260.0 / held.mass, 4.0, 15.0)) + Vector3(velocity.x, 0, velocity.z) * .6
		var want := Basis(Vector3.UP, yaw + held_yaw) * Basis(Vector3.RIGHT, held_roll)
		var q := (want * held.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
		if q.w < 0: q = -q
		var ang := q.get_angle()
		held.angular_velocity = q.get_axis() * ang * 9.0 if ang > .01 else Vector3.ZERO
	var best: RigidBody3D = null
	if held == null:
		var bs := 99.0
		for b in get_tree().get_nodes_in_group("prop"):
			var to: Vector3 = b.global_position - (global_position + Vector3.UP * .7)
			var ds := maxf(to.length() - b.radius * .6, 0)
			if ds > 2.4 or b.mass > 90: continue
			var look: Vector3 = (b.global_position - cam.global_position).normalized()
			var s := ds + (1.0 - look.dot(-cam.global_basis.z)) * 7.0
			if s < bs:
				bs = s
				best = b
	if not is_instance_valid(target): target = null
	if best != target:
		if target: target.view.material_overlay = null
		target = best
		if target: target.view.material_overlay = glow

func toggle_grab() -> void:
	if held: drop()
	elif target: grab(target)

func grab(b: RigidBody3D) -> void:
	held = b
	b.held = true
	b.gravity_scale = 0
	b.add_collision_exception_with(self)
	add_collision_exception_with(b)
	held_yaw = 0
	held_roll = 0
	b.view.material_overlay = null
	target = null
	G.play("pick", global_position, -6)

func drop() -> void:
	if held == null: return
	var b := held
	held = null
	charge = -1
	b.held = false
	b.gravity_scale = 1
	b.linear_velocity = b.linear_velocity.limit_length(5)
	get_tree().create_timer(.35).timeout.connect(func():
		if is_instance_valid(b) and b != held:
			b.remove_collision_exception_with(self)
			remove_collision_exception_with(b))

func throw() -> void:
	var b := held
	var power := lerpf(6, 17, maxf(charge, 0)) * clampf(sqrt(16.0 / b.mass), .35, 1.1)
	drop()
	var dir := (-cam.global_basis.z + Vector3.UP * .28).normalized()
	b.linear_velocity = dir * power + Vector3(velocity.x, 0, velocity.z) * .5
	b.angular_velocity = cam.global_basis.x * -3.0
	swing = 1
	trauma = maxf(trauma, .15)
	G.play("whoosh", global_position)

func shove() -> void:
	if swing > .3: return
	swing = 1
	G.play("whoosh", global_position, -6, 1.3)
	var c := global_position + forward() * 1.1 + Vector3.UP * .8
	G.island.chop(c - Vector3.UP * .8)
	for g in ["creature", "prop"]:
		for b in get_tree().get_nodes_in_group(g):
			if b.global_position.distance_to(c) < 1.3 + b.radius * .6:
				if g == "creature": b.damage(14, (forward() + Vector3.UP * .35) * 9)
				else:
					b.sleeping = false
					b.apply_central_impulse((forward() + Vector3.UP * .15) * minf(b.mass * 5.0, 420))
				trauma = maxf(trauma, .22)
				G.play("thud", c, -2)
				G.puff(b.global_position + Vector3.UP * .4, Color(1, .93, .75), 6, .09, 3.5)

func lash_spot() -> Dictionary:
	if held == null: return {}
	var sp := get_world_3d().direct_space_state
	for mask in [G.L_PROP, G.L_WORLD]:
		for cs in held.get_children():
			if not cs is CollisionShape3D: continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cs.shape
			q.transform = cs.global_transform
			q.margin = .22
			q.collision_mask = mask
			q.exclude = [held.get_rid(), get_rid()]
			var r := sp.get_rest_info(q)
			if r.has("point"): return {"point": r.point, "body": instance_from_id(r.collider_id)}
	return {}

func try_lash() -> bool:
	if held == null:
		G.say("Hold something against another object, then lash it.", 2.5)
		return false
	if G.ropes < 1:
		G.say("No rope left. Deliver parcels to earn more.", 3)
		return false
	var s := lash_spot()
	if s.is_empty():
		G.say("Nothing close enough to lash to.", 2)
		return false
	var b := held
	drop()
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	G.props.lash(b, s.body, s.point)
	G.ropes -= 1
	G.play("creak", s.point, 0, 1.4)
	return true

func cut_lash() -> void:
	var b = held if held else target
	if b and b.lashes.size() > 0:
		b.lashes[-1].cut()
		G.ropes += 1
		G.play("snap", b.global_position)

func _warmth(d: float) -> void:
	check_t -= d
	if check_t < 0:
		check_t = .3
		var from := global_position + Vector3.UP * 1.75
		var ex: Array[RID] = [get_rid()]
		if held: ex.append(held.get_rid())
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 7, G.L_WORLD | G.L_PROP, ex)
		sheltered = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var r := 1.2
	if G.storm > .25: r = .4 if sheltered else -1.5 * G.storm
	if swimming: r -= 1.4
	if G.main.fire_pos.distance_to(global_position) < 4.5: r += 5.0 if sheltered or G.storm < .25 else 1.3
	warmth = clampf(warmth + r * d, 0, 100)
	if warmth <= 0: respawn("The cold took you. You wake by the fire.")

func hurt(amount: float, push: Vector3) -> void:
	warmth = maxf(warmth - amount, 0)
	knock += push
	trauma = minf(trauma + .45, 1)
	G.hud.hit()
	G.play("thud", global_position, 2, .8)

func respawn(msg: String) -> void:
	drop()
	global_position = G.island.site("camp") + Vector3(2, .6, 3)
	velocity = Vector3.ZERO
	warmth = 70
	G.ropes = maxi(G.ropes - 1, 0)
	G.say(msg, 4)

func _process(d: float) -> void:
	# the camera leans with gravity so the whole island seems to tip
	if not free_cam:
		var gp := global_position + Vector3.UP * 1.6
		rig.global_position = rig.global_position.lerp(gp, 1.0 - exp(-16 * d)) if rig.global_position.distance_to(gp) < 6 else gp
		var up := Vector3(-G.gravity_dir.x * 1.6, -G.gravity_dir.y, -G.gravity_dir.z * 1.6).normalized()
		var lean := Basis(Quaternion(Vector3.UP, up)) if G.gravity_dir.y > -.99999 else Basis.IDENTITY
		rig.global_basis = lean * Basis.from_euler(Vector3(pitch, yaw, 0))
	trauma = maxf(trauma - d * 1.3, 0)
	var sh := trauma * trauma
	var tm := Time.get_ticks_msec() * .001
	cam.h_offset = sin(tm * 47) * sh * .28
	cam.v_offset = sin(tm * 53 + 2) * sh * .28
	var spd := Vector2(velocity.x, velocity.z).length()
	cam.fov = lerpf(cam.fov, 68 + clampf(spd - 5, 0, 4) * 2.0 - maxf(charge, 0) * 6, 1.0 - exp(-7 * d))
	# procedural animation
	var amt := clampf(spd / RUN, 0, 1)
	var s := sin(stride)
	var air := not is_on_floor() and not swimming and G.running
	swing = maxf(swing - d * 3.6, 0)
	for k in [-1, 1]:
		var leg: Node3D = parts["leg%d" % k]
		var ar: Node3D = parts["arm%d" % k]
		var lr: float = s * k * amt * 1.05
		var arx: float = -s * k * amt * .95 + sin(tm * 1.6 + k) * .04
		if air:
			lr = .5 * k
			arx = -.9
		if swimming:
			lr = sin(tm * 7 + k) * .5
			arx = 2.2 + sin(tm * 4.5 + k * PI / 2) * .8
		if held: arx = 1.35 + pitch * .5 - maxf(charge, 0) * .5
		if swing > 0 and k == 1: arx = lerpf(arx, 2.4, sin(swing * PI))
		leg.rotation.x = lerpf(leg.rotation.x, lr, 1.0 - exp(-18 * d))
		ar.rotation.x = lerpf(ar.rotation.x, arx, 1.0 - exp(-16 * d))
		ar.rotation.z = k * .09
	squash = lerpf(squash, 0, 1.0 - exp(-11 * d))
	model.scale = Vector3(1 + squash * .5, 1 - squash, 1 + squash * .5)
	model.position.y = absf(cos(stride)) * amt * .07
	model.rotation.x = lerpf(model.rotation.x, (-1.0 if swimming and spd > 1 else -amt * .13), 1.0 - exp(-6 * d))
	parts.body.scale.y = 1 + sin(tm * 2) * .012
	parts.head.rotation.x = clampf(pitch * .4, -.4, .3)
	parts.scarf.rotation = Vector3(.9 - amt * .8 - G.storm * .5 + sin(tm * 9) * (.08 + amt * .15), sin(tm * 5) * .2, 0)
	lantern.light_energy = lerpf(lantern.light_energy, 1.5 if G.sky.is_night() else 0.0, minf(d * 2, 1))
	lantern.visible = lantern.light_energy > .02
