extends Node3D
## Generates the island: terrain mesh, collision, trees and grass.
const Kit = preload("res://scripts/meshkit.gd")
const N := 128
const CELL := 2.0
const HALF := 128.0
# centre, height, flat radius, blend radius
const SITES := {
	"camp": [Vector2(0, 57), 1.9, 8.0, 16.0],
	"light": [Vector2(56, 8), 4.0, 8.0, 22.0],
	"post": [Vector2(-50, 30), 2.6, 7.0, 14.0],
	"cliff": [Vector2(-72, -18), 5.0, 4.5, 10.0],
	"islet": [Vector2(-98, -18), 5.0, 4.5, 10.0],
	"summit": [Vector2(5, -20), 19.0, 6.0, 13.0],
	"shrine0": [Vector2(38, 60), -0.9, 4.0, 10.0],
	"shrine1": [Vector2(-55, -46), -0.9, 4.0, 10.0],
	"shrine2": [Vector2(52, -50), -0.9, 4.0, 10.0],
}
var hs := PackedFloat32Array()
var foliage := ShaderMaterial.new()
var trees: Array = []
var tree_body: StaticBody3D

func site(k: String) -> Vector3:
	var s: Array = SITES[k]
	return Vector3(s[0].x, s[1], s[0].y)

func height_at(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0, N - 0.001)
	var fz := clampf((z + HALF) / CELL, 0, N - 0.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var w := N + 1
	return lerpf(lerpf(hs[j * w + i], hs[j * w + i + 1], fx), lerpf(hs[(j + 1) * w + i], hs[(j + 1) * w + i + 1], fx), fz)

func ground(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + up, z)

var _noise: FastNoiseLite

func build_heights() -> void:
	var a := FastNoiseLite.new()
	a.seed = 11
	a.frequency = 0.017
	var b := FastNoiseLite.new()
	b.seed = 5
	b.frequency = 0.05
	var plates := FastNoiseLite.new()
	plates.noise_type = FastNoiseLite.TYPE_CELLULAR
	plates.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	plates.seed = 3
	plates.frequency = 0.045
	var w := N + 1
	hs.resize(w * w)
	for j in w:
		for i in w:
			var p := Vector2(i * CELL - HALF, j * CELL - HALF)
			var d := Vector2(p.x / 92.0, p.y / 104.0).length() + a.get_noise_2dv(p) * 0.13
			var land := 1.0 - smoothstep(0.5, 1.0, d)
			var h := lerpf(-7.0, 3.2, land)
			h += 16.0 * exp(-(p - Vector2(5, -20)).length_squared() / 1250.0)
			h += (b.get_noise_2dv(p) * 2.6 + a.get_noise_2dv(p * 1.7) * 2.0) * land * land
			# shell plates of the sleeping giant
			h += clampf((plates.get_noise_2dv(p) + 1.0) * 5.0, 0.0, 1.8) * smoothstep(5.0, 11.0, h)
			for k in SITES:
				var s: Array = SITES[k]
				var t := 1.0 - smoothstep(s[2], s[3], p.distance_to(s[0]))
				h = lerpf(h, s[1], t)
			hs[j * w + i] = h
	_noise = b

func build_terrain() -> void:
	var noise := _noise
	seed(4)
	var kit := Kit.new()
	kit.jitter = 0.018
	var w := N + 1
	for j in N:
		for i in N:
			var x := i * CELL - HALF
			var z := j * CELL - HALF
			var p := Vector3(x, hs[j * w + i], z)
			var q := Vector3(x + CELL, hs[j * w + i + 1], z)
			var r := Vector3(x, hs[(j + 1) * w + i], z + CELL)
			var s := Vector3(x + CELL, hs[(j + 1) * w + i + 1], z + CELL)
			if maxf(maxf(p.y, q.y), maxf(r.y, s.y)) < -6.7: continue
			if (i + j) % 2 == 0:
				_tri(kit, p, q, s, noise)
				_tri(kit, p, s, r, noise)
			else:
				_tri(kit, p, q, r, noise)
				_tri(kit, q, s, r, noise)
	add_child(kit.node())
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(kit.v)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	body.physics_material_override = pm
	add_child(body)

func _tri(kit, a: Vector3, b: Vector3, c: Vector3, noise: FastNoiseLite) -> void:
	var m := (a + b + c) / 3.0
	var up := absf((b - a).cross(c - a).normalized().y)
	var nz := noise.get_noise_2d(m.x, m.z)
	var col: Color
	if m.y < -0.2: col = Color(0.66, 0.58, 0.42).lerp(Color(0.3, 0.42, 0.42), clampf(-m.y / 5.0, 0, 1))
	elif m.y < 1.45 + nz * 0.8: col = Color(0.93, 0.83, 0.6)
	elif m.y < 9.0 + nz * 4.0: col = Color(0.46, 0.66, 0.3).lerp(Color(0.33, 0.55, 0.28), clampf(nz * 1.5 + 0.5, 0, 1))
	else: col = Color(0.36, 0.5, 0.33).lerp(Color(0.5, 0.53, 0.42), clampf(nz + 0.5, 0, 1))
	if up < 0.80 and m.y > -0.5: col = Color(0.5, 0.46, 0.42).lerp(Color(0.4, 0.38, 0.38), clampf(nz + 0.5, 0, 1))
	kit.tri(a, b, c, col, m - Vector3.UP)

func _clear(p: Vector2, pad: float) -> bool:
	for k in SITES:
		if p.distance_to(SITES[k][0]) < SITES[k][2] + pad: return false
	return true

func build_foliage() -> void:
	foliage.shader = preload("res://shaders/foliage.gdshader")
	seed(77)
	var pine := Kit.new()
	pine.cyl(Kit.at(0, 1, 0), .24, .16, 2.4, 5, Color(.42, .3, .2))
	pine.cyl(Kit.at(0, 2.7, 0), 1.6, .5, 1.9, 6, Color(.17, .4, .27))
	pine.cyl(Kit.at(0, 4.0, 0, Vector3(0, .5, 0)), 1.25, .3, 1.7, 6, Color(.21, .46, .29))
	pine.cyl(Kit.at(0, 5.2, 0), .85, 0.02, 1.7, 6, Color(.27, .53, .32))
	var palm := Kit.new()
	for i in 5:
		palm.cyl(Kit.at(sin(i * .35) * .25, .5 + i * .95, 0, Vector3(0, i, 0)), .21 - i * .015, .16 - i * .012, 1.02, 5, Color(.6, .47, .32))
	for i in 7:
		var an := TAU * i / 7
		var o := Vector3(.25, 4.9, 0)
		var out := Vector3(cos(an), 0, sin(an))
		var sd := Vector3(-sin(an), 0, cos(an)) * .38
		var m := o + out * 1.2 + Vector3.UP * .35
		var e := o + out * 2.5 - Vector3.UP * .75
		for q in [[o, m + sd, m], [o, m, m - sd], [m, m + sd, e], [m, e, m - sd]]:
			palm.tri(q[0], q[1], q[2], Color(.36, .62, .27), Vector3(.25, 2, 0))
	var pts := [[], []]   # pines, palms
	var tries := 0
	while tries < 2600 and pts[0].size() + pts[1].size() < 210:
		tries += 1
		var p := Vector2(randf_range(-90, 90), randf_range(-95, 90))
		var h := height_at(p.x, p.y)
		if h < 1.3 or h > 15.5 or not _clear(p, 2.0): continue
		var slope := absf(height_at(p.x + 1, p.y) - h) + absf(height_at(p.x, p.y + 1) - h)
		if slope > 1.1: continue
		var ty := 1 if h < 2.6 else 0
		if ty == 1 and randf() < .55: continue
		var ok := true
		for o in pts[ty]:
			if o.distance_squared_to(p) < 9.0:
				ok = false
				break
		if ok: pts[ty].append(p)
	tree_body = StaticBody3D.new()
	tree_body.collision_layer = G.L_WORLD
	tree_body.collision_mask = 0
	add_child(tree_body)
	for ty in 2:
		var mm := _multi((palm if ty == 1 else pine).mesh(), pts[ty].size(), true)
		for i in pts[ty].size():
			var p: Vector2 = pts[ty][i]
			var sc := randf_range(.8, 1.35)
			var xf := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(sc, sc * randf_range(.9, 1.15), sc)), ground(p.x, p.y, -.15))
			mm.set_instance_transform(i, xf)
			mm.set_instance_color(i, Color.WHITE.darkened(randf() * .18))
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = .28
			cy.height = 4.0
			cs.shape = cy
			cs.position = xf.origin + Vector3.UP * 2
			tree_body.add_child(cs)
			trees.append({"pos": xf.origin, "xf": xf, "hits": 0, "mm": mm, "idx": i, "shape": cs, "alive": true})
	# grass tufts
	var g := Kit.new()
	for i in 4:
		var an := TAU * i / 4 + .4
		var o := Vector3(cos(an), 0, sin(an)) * .13
		var sd := Vector3(-sin(an), 0, cos(an)) * .07
		g.tri(o - sd, o + sd, o * 2.4 + Vector3.UP * randf_range(.45, .75), Color(.43, .63, .26), Vector3.ZERO)
	for i in g.n.size(): g.n[i] = Vector3.UP
	var spots: Array = []
	tries = 0
	while spots.size() < 1500 and tries < 7000:
		tries += 1
		var p := Vector2(randf_range(-85, 85), randf_range(-90, 80))
		var h := height_at(p.x, p.y)
		if h > 1.7 and h < 10.0 and _clear(p, -2.0): spots.append(p)
	var gm := _multi(g.mesh(), spots.size(), false)
	for i in spots.size():
		var s := randf_range(.45, .95)
		gm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(1.2, 1, 1.2) * s), ground(spots[i].x, spots[i].y, -.03)))
		gm.set_instance_color(i, Color(1, 1, 1).darkened(randf() * .25))
	# scattered shore rocks
	var r := Kit.new()
	r.rock(Transform3D.IDENTITY, Vector3(1, .75, 1), Color(.52, .5, .48), .22)
	var rm := _multi(r.mesh(), 70, true)
	for i in 70:
		var p := Vector2.ZERO
		for t in 40:
			var an := randf() * TAU
			p = Vector2(cos(an) * 70, sin(an) * 80) * randf_range(.8, 1.2)
			var h := height_at(p.x, p.y)
			if h > -2.5 and h < 1.2 and _clear(p, 3.0): break
		var s := randf_range(.4, 1.9)
		var xf := Transform3D(Basis.from_euler(Vector3(randf(), randf() * TAU, randf())).scaled(Vector3.ONE * s), ground(p.x, p.y, 0))
		rm.set_instance_transform(i, xf)
		rm.set_instance_color(i, Color.WHITE.darkened(randf() * .25))
		if s > .8:
			var cs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = s * .85
			cs.shape = sp
			cs.position = xf.origin
			tree_body.add_child(cs)

func _multi(m: Mesh, count: int, shadow: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = count
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = foliage
	if not shadow: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return mm

func remove_tree(t: Dictionary) -> void:
	t.alive = false
	t.shape.set_deferred("disabled", true)
	t.mm.set_instance_transform(t.idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .001), Vector3(0, -50, 0)))

func chop(p: Vector3) -> bool:
	for t in trees:
		if t.alive and Vector2(t.pos.x - p.x, t.pos.z - p.z).length() < 1.3 and absf(t.pos.y - p.y) < 3.0:
			t.hits += 1
			G.play("thud", p, 0, 1.3)
			if t.hits >= 3:
				remove_tree(t)
				G.props.fell_tree(t)
			return true
	return false

func _process(_d: float) -> void:
	if G.ocean == null: return
	foliage.set_shader_parameter("wt", G.ocean.t)
	foliage.set_shader_parameter("wind", Vector2(G.wind.x, G.wind.z) * .5)
