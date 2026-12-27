extends Node3D
## Factory for every loose object in the world.
const Kit = preload("res://scripts/meshkit.gd")
const Prop = preload("res://scripts/prop.gd")
const Lash = preload("res://scripts/lash.gd")
const WOOD := Color(.66, .47, .29)
var cache := {}

func _box(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = s
	return b

func spec(kind: String) -> Dictionary:
	if cache.has(kind): return cache[kind]
	var k := Kit.new()
	var s := {"mass": 10.0, "float": 1.7, "hh": .3, "r": .6, "wood": true, "fr": .8}
	match kind:
		"plank":
			k.box(Transform3D.IDENTITY, Vector3(.42, .13, 3.0), WOOD)
			k.box(Kit.at(0, .02, 1.2), Vector3(.44, .13, .12), WOOD.darkened(.25))
			k.box(Kit.at(0, .02, -1.2), Vector3(.44, .13, .12), WOOD.darkened(.25))
			s.merge({"mass": 8.0, "hh": .1, "r": .9, "shape": _box(Vector3(.42, .13, 3))}, true)
		"crate":
			k.box(Transform3D.IDENTITY, Vector3.ONE * .86, WOOD.lightened(.08))
			for x in [-.43, .43]:
				for z in [-.43, .43]: k.box(Kit.at(x, 0, z), Vector3(.12, .96, .12), WOOD.darkened(.22))
			for y in [-.43, .43]:
				for q in [-.43, .43]:
					k.box(Kit.at(0, y, q), Vector3(.9, .1, .1), WOOD.darkened(.22))
					k.box(Kit.at(q, y, 0), Vector3(.1, .1, .9), WOOD.darkened(.22))
			s.merge({"mass": 12.0, "hh": .46, "r": .6, "shape": _box(Vector3.ONE * .94)}, true)
		"barrel":
			k.cyl(Kit.at(0, .25, 0), .46, .36, .5, 9, Color(.55, .3, .22))
			k.cyl(Kit.at(0, -.25, 0), .36, .46, .5, 9, Color(.55, .3, .22))
			for y in [-.27, .27]: k.cyl(Kit.at(0, y, 0), .44, .44, .07, 9, Color(.35, .36, .38))
			var c := CylinderShape3D.new()
			c.radius = .43
			c.height = 1.0
			s.merge({"mass": 14.0, "hh": .45, "r": .6, "shape": c}, true)
		"sheet":
			k.box(Transform3D.IDENTITY, Vector3(2.4, .1, 2.2), Color(.72, .38, .3))
			for i in 5: k.box(Kit.at(-1.0 + i * .5, .06, 0), Vector3(.09, .08, 2.2), Color(.6, .3, .25))
			s.merge({"mass": 13.0, "hh": .1, "r": 1.0, "shape": _box(Vector3(2.4, .13, 2.2))}, true)
		"log":
			k.cyl(Kit.at(0, 0, 0, Vector3(PI / 2, 0, 0)), .27, .23, 2.4, 7, Color(.45, .32, .21))
			k.cyl(Kit.at(0, 0, 0, Vector3(PI / 2, 0, 0)), .2, .17, 2.44, 7, Color(.82, .66, .43))
			var c := CapsuleShape3D.new()
			c.radius = .25
			c.height = 2.4
			s.merge({"mass": 20.0, "hh": .25, "r": .7, "shape": c, "rot": Vector3(PI / 2, 0, 0)}, true)
		"stone":
			k.cyl(Kit.at(0, -.16, 0), .46, .52, .32, 8, Color(.5, .55, .58))
			k.cyl(Kit.at(0, .16, 0), .52, .42, .32, 8, Color(.55, .6, .62))
			k.cyl(Transform3D.IDENTITY, .535, .535, .1, 8, Color(.35, .75, .72))
			var c := CylinderShape3D.new()
			c.radius = .5
			c.height = .64
			s.merge({"mass": 60.0, "hh": .32, "r": .55, "float": .35, "wood": false, "shape": c, "adamp": 2.5}, true)
		"boulder":
			k.rock(Transform3D.IDENTITY, Vector3.ONE * 1.2, Color(.5, .47, .45), .07)
			var c := SphereShape3D.new()
			c.radius = 1.2
			s.merge({"mass": 400.0, "hh": 1.2, "r": 1.3, "float": .35, "wood": false, "shape": c, "adamp": .25}, true)
		"parcel":
			k.box(Transform3D.IDENTITY, Vector3(.7, .55, .7), Color(.87, .72, .5))
			k.box(Transform3D.IDENTITY, Vector3(.72, .57, .12), Color(.85, .25, .25))
			k.box(Transform3D.IDENTITY, Vector3(.12, .57, .72), Color(.85, .25, .25))
			k.box(Kit.at(0, .32, 0, Vector3(0, .8, 0)), Vector3(.3, .1, .12), Color(.95, .35, .3))
			s.merge({"mass": 9.0, "hh": .28, "r": .5, "wood": false, "shape": _box(Vector3(.7, .55, .7))}, true)
		"sledge":
			k.box(Transform3D.IDENTITY, Vector3(1.5, .12, 2.4), WOOD)
			for x in [-.65, .65]:
				k.box(Kit.at(x, -.17, 0), Vector3(.12, .24, 2.6), Color(.4, .28, .2))
				k.box(Kit.at(x * 1.08, .24, 0), Vector3(.1, .4, 2.4), WOOD.darkened(.12))
			k.box(Kit.at(0, .24, 1.2), Vector3(1.5, .4, .1), WOOD.darkened(.12))
			s.merge({"mass": 26.0, "hh": .3, "r": 1.0, "fr": .12, "wood": false, "shape": _box(Vector3(1.5, .36, 2.5))}, true)
	s["mesh"] = k.mesh()
	cache[kind] = s
	return s

func spawn(kind: String, pos: Vector3, rot := Vector3.ZERO) -> RigidBody3D:
	var s := spec(kind)
	var b = Prop.new()
	b.kind = kind
	b.mass = s.mass
	b.float_factor = s.float
	b.half_h = s.hh
	b.radius = s.r
	b.is_wood = s.wood
	b.collision_layer = G.L_PROP
	b.collision_mask = G.L_WORLD | G.L_PROP | G.L_PLAYER | G.L_CREATURE
	b.angular_damp = s.get("adamp", .3)
	b.continuous_cd = kind == "stone"
	var pm := PhysicsMaterial.new()
	pm.friction = s.fr
	pm.bounce = .08
	b.physics_material_override = pm
	var cs := CollisionShape3D.new()
	cs.shape = s.shape
	cs.rotation = s.get("rot", Vector3.ZERO)
	b.add_child(cs)
	if kind == "sledge":
		cs.position.y = -.11
		for q in [[Vector3(-.7, .24, 0), Vector3(.1, .4, 2.4)], [Vector3(.7, .24, 0), Vector3(.1, .4, 2.4)], [Vector3(0, .24, 1.2), Vector3(1.5, .4, .1)]]:
			var c := CollisionShape3D.new()
			c.shape = _box(q[1])
			c.position = q[0]
			b.add_child(c)
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh
	mi.material_override = Kit.mat()
	mi.visibility_range_end = 130.0
	b.add_child(mi)
	b.view = mi
	b.position = pos
	b.rotation = rot
	add_child(b)
	return b

func lash(a: RigidBody3D, other, point: Vector3) -> Node3D:
	var l = Lash.new()
	add_child(l)
	l.setup(a, other, point)
	return l

func log_rotation(up: Vector3) -> Vector3:
	return Basis.looking_at(up, Vector3.UP if absf(up.y) < .95 else Vector3.RIGHT).get_euler()

func fell_tree(t: Dictionary) -> void:
	var b := RigidBody3D.new()
	b.mass = 45
	b.collision_layer = G.L_PROP
	b.collision_mask = G.L_WORLD | G.L_PROP
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = .3
	c.height = 5.0
	cs.shape = c
	cs.position.y = 2.6
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = t.mm.mesh
	mi.material_override = G.island.foliage
	mi.scale = t.xf.basis.get_scale()
	b.add_child(mi)
	b.position = t.pos + Vector3.UP * .2
	b.add_to_group("falling")
	add_child(b)
	var away: Vector3 = t.pos - G.player.global_position
	away.y = 0
	b.apply_impulse(away.normalized() * 110, Vector3.UP * 4)
	G.play("creak", t.pos, 3, .7)
	await get_tree().create_timer(3.0, false).timeout
	if not is_instance_valid(b): return
	var up := b.global_basis.y
	var rot := log_rotation(up)
	for i in 2: spawn("log", b.global_position + up * (1.2 + i * 2.5) + Vector3.UP * .3, rot)
	b.remove_from_group("falling")
	G.puff(b.global_position + up * 2.5, Color(.3, .55, .32), 18, .22, 4.0)
	G.play("snap", b.global_position)
	b.queue_free()

func wash_ashore(n: int, near := false) -> void:
	var loose: Array = []
	for p in get_tree().get_nodes_in_group("prop"):
		if p.is_wood and p.lashes.is_empty() and not p.held and p.global_position.distance_to(G.player.global_position) > 45: loose.append(p)
	var excess := get_tree().get_nodes_in_group("prop").size() + n - 78
	for i in mini(excess, loose.size()): loose[i].queue_free()
	var kinds := ["plank", "plank", "crate", "plank", "sheet", "barrel", "log", "crate", "sheet"]
	for i in n:
		var an := randf_range(PI * .25, PI * .75) if near else randf_range(-.2, PI * 1.2)
		var dir := Vector2(cos(an), sin(an))
		var r := 60.0
		while r < 115 and G.island.height_at(dir.x * r, dir.y * r) > -1.6: r += 1.0
		r += randf_range(0, 7)
		spawn(kinds[i % kinds.size()], Vector3(dir.x * r, G.ocean.level + .4, dir.y * r), Vector3(0, randf() * TAU, 0))
