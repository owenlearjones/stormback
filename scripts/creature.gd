extends RigidBody3D
## Tideling: a crab-like thing that crawls ashore in storms to smother the lighthouse.
const Kit = preload("res://scripts/meshkit.gd")
var hp := 30.0
var radius := .8
var stun := 0.0
var bite := 0.0
var legs: Array = []
var view := Node3D.new()
var tm := randf() * 9
var speed := randf_range(2.3, 3.2)
var stuck := 0.0
static var parts: Array = []

func _ready() -> void:
	add_to_group("creature")
	mass = 26
	collision_layer = G.L_CREATURE
	collision_mask = G.L_WORLD | G.L_PROP | G.L_PLAYER | G.L_CREATURE
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.friction = .1
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = .6
	cs.shape = s
	add_child(cs)
	if parts.is_empty():
		var k := Kit.new()
		k.rock(Transform3D.IDENTITY, Vector3(.85, .42, .65), Color(.23, .24, .42), .1)
		k.rock(Kit.at(0, .22, .1), Vector3(.55, .35, .45), Color(.33, .3, .55), .15)
		for x in [-.68, .68]: k.rock(Kit.at(x, -.05, -.65), Vector3(.24, .2, .34), Color(.75, .3, .4), .1, 0)
		parts.append(k.mesh())
		var e := Kit.new()
		for x in [-.22, .22]: e.box(Kit.at(x, .42, -.5), Vector3(.13, .17, .1), Color(.5, 1, .85))
		parts.append(e.mesh())
		var l := Kit.new()
		l.box(Kit.at(.3, .05, 0, Vector3(0, 0, .5)), Vector3(.6, .1, .1), Color(.2, .2, .36))
		l.box(Kit.at(.62, -.15, 0, Vector3(0, 0, -1.0)), Vector3(.6, .08, .08), Color(.2, .2, .36))
		parts.append(l.mesh())
	add_child(view)
	_add(parts[0], Kit.mat())
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(.55, 1, .85)
	_add(parts[1], em)
	for i in 6:
		var n := _add(parts[2], Kit.mat())
		var right := i < 3
		var row := (i % 3) - 1
		n.rotation.y = (0.0 if right else PI) - row * .5 * (1 if right else -1)
		n.position = Vector3(.35 if right else -.35, -.1, row * .3)
		legs.append(n)
	body_entered.connect(_hit)

func _add(m: Mesh, mt: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mt
	view.add_child(i)
	return i

func _hit(b: Node) -> void:
	if b.is_in_group("prop"):
		var v: Vector3 = b.prev_v - linear_velocity
		if v.length() > 3.5: damage((v.length() - 2.5) * minf(b.mass, 80) * .22, v.normalized() * minf(b.mass * .35, 12))

func damage(a: float, push: Vector3) -> void:
	hp -= a
	stun = .9
	apply_central_impulse(push * mass * .8)
	G.play("squeak", global_position, 0, randf_range(.8, 1.2))
	if hp <= 0: die()

func die() -> void:
	if not is_in_group("creature"): return
	remove_from_group("creature")
	G.puff(global_position, Color(.4, .85, .8), 12, .16, 4.0)
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	var tw := create_tween()
	tw.tween_property(view, "scale", Vector3(1.5, .1, 1.5), .16)
	tw.tween_property(view, "scale", Vector3.ONE * .01, .2)
	tw.tween_callback(queue_free)

func _physics_process(d: float) -> void:
	var p := global_position
	stun -= d
	bite -= d
	tm += d * 9
	for i in 6: legs[i].rotation.z = sin(tm + i * 1.9) * .28
	if p.y < -12:
		queue_free()
		return
	if stun > 0: return
	var goal: Vector3 = G.lighthouse.global_position
	var flee: bool = not G.sky.storm_on
	var tp: Vector3 = G.player.global_position - p
	var dist_l := Vector2(goal.x - p.x, goal.z - p.z).length()
	if tp.length() < 7 and not flee: goal = G.player.global_position
	if flee: goal = p + p.normalized() * 10
	var to := goal - p
	to.y = 0
	var dir := to.normalized()
	if not flee and dist_l < 5.2 and tp.length() >= 7:
		G.lighthouse.attack(1.7 * d)
		dir *= .1
		view.position.y = absf(sin(tm)) * .15
	else: view.position.y = 0
	if not flee and tp.length() < 1.7 and bite < 0:
		bite = 1.5
		G.player.hurt(9, tp.normalized() * 7 + Vector3.UP * 3)
	# sidestep when blocked
	var flat := Vector2(linear_velocity.x, linear_velocity.z).length()
	stuck = stuck + d if flat < .5 and dir.length() > .5 else maxf(stuck - d * .5, 0)
	if stuck > .8: dir = dir.rotated(Vector3.UP, 1.3)
	var v := dir * speed
	linear_velocity = Vector3(lerpf(linear_velocity.x, v.x, .15), linear_velocity.y + (.6 if stuck > .4 and linear_velocity.y < 2 else 0.0), lerpf(linear_velocity.z, v.z, .15))
	if dir.length() > .05: view.rotation.y = lerp_angle(view.rotation.y, atan2(-dir.x, -dir.z), .1)
	if flee and G.ocean.height_at(p.x, p.z) - p.y > 1.5: queue_free()
