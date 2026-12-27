extends RefCounted
## Tiny low-poly modelling kit: flat-shaded, vertex-coloured primitives merged into one mesh.
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var jitter := 0.035
static var _mat: StandardMaterial3D

static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.metallic_specular = 0.15
	return _mat

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, center: Vector3) -> void:
	var nn := (d - a).cross(b - a)
	if nn.length_squared() < 1e-10: return
	if nn.dot((a + b + d) / 3.0 - center) < 0.0:
		var t := b
		b = d
		d = t
		nn = -nn
	nn = nn.normalized()
	var k := randf_range(-jitter, jitter)
	var cc := Color(clampf(col.r + k, 0, 1), clampf(col.g + k, 0, 1), clampf(col.b + k, 0, 1), col.a)
	v.append(a); v.append(b); v.append(d)
	for i in 3:
		n.append(nn)
		c.append(cc)

func box(xf: Transform3D, s: Vector3, col: Color, taper := 1.0) -> void:
	var p: Array[Vector3] = []
	for y in [-0.5, 0.5]:
		var t: float = taper if y > 0 else 1.0
		for q in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)]:
			p.append(xf * Vector3(q.x * s.x * t, y * s.y, q.y * s.z * t))
	for f in [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
		tri(p[f[0]], p[f[1]], p[f[2]], col, xf.origin)
		tri(p[f[0]], p[f[2]], p[f[3]], col, xf.origin)

func cyl(xf: Transform3D, rb: float, rt: float, h: float, seg: int, col: Color) -> void:
	var lo := xf * Vector3(0, -h / 2, 0)
	var hi := xf * Vector3(0, h / 2, 0)
	for i in seg:
		var a := TAU * i / seg
		var b := TAU * (i + 1) / seg
		var a0 := xf * Vector3(cos(a) * rb, -h / 2, sin(a) * rb)
		var b0 := xf * Vector3(cos(b) * rb, -h / 2, sin(b) * rb)
		var a1 := xf * Vector3(cos(a) * rt, h / 2, sin(a) * rt)
		var b1 := xf * Vector3(cos(b) * rt, h / 2, sin(b) * rt)
		tri(a0, b0, b1, col, xf.origin)
		tri(a0, b1, a1, col, xf.origin)
		tri(lo, a0, b0, col, xf.origin)
		tri(hi, a1, b1, col, xf.origin)

func rock(xf: Transform3D, s: Vector3, col: Color, rough := 0.2, sub := 1) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var p: Array = [Vector3(-1,t,0),Vector3(1,t,0),Vector3(-1,-t,0),Vector3(1,-t,0),Vector3(0,-1,t),Vector3(0,1,t),Vector3(0,-1,-t),Vector3(0,1,-t),Vector3(t,0,-1),Vector3(t,0,1),Vector3(-t,0,-1),Vector3(-t,0,1)]
	var f: Array = [[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]
	var faces: Array = []
	for q in f: faces.append([p[q[0]].normalized(), p[q[1]].normalized(), p[q[2]].normalized()])
	for i in sub:
		var nf: Array = []
		for q in faces:
			var ab: Vector3 = ((q[0] + q[1]) / 2).normalized()
			var bc: Vector3 = ((q[1] + q[2]) / 2).normalized()
			var ca: Vector3 = ((q[2] + q[0]) / 2).normalized()
			nf.append([q[0], ab, ca]); nf.append([q[1], bc, ab]); nf.append([q[2], ca, bc]); nf.append([ab, bc, ca])
		faces = nf
	var sd := randf() * 50.0
	for q in faces:
		var w: Array = []
		for u in q:
			var k: float = 1.0 + rough * sin(u.x * 3.1 + sd) * cos(u.y * 2.7 + sd * 1.3) + rough * .6 * sin(u.z * 4.3 + sd * .7)
			w.append(xf * (u * s * k))
		tri(w[0], w[1], w[2], col, xf.origin)

func mesh() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func node(shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh()
	i.material_override = mat()
	if not shadow: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

static func at(x: float, y: float, z: float, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), Vector3(x, y, z))
