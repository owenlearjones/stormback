extends Node3D
## Parcel jobs: carry fragile cargo across the island to earn rope.
var parcel: RigidBody3D
var dest := 0
var wait := 1.0
var names := ["the summit lookout", "the lighthouse", "the islet across the rope bridge", "camp"]
var spots: Array = []
var ring: MeshInstance3D

func build() -> void:
	spots = [G.island.site("summit"), G.island.site("light") + Vector3(4.2, 0, 3.5), G.island.site("islet"), G.island.site("camp") + Vector3(4.5, 0, -2)]
	ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.75
	t.outer_radius = 1.95
	t.rings = 20
	t.ring_segments = 4
	ring.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, .8, .3)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func porch() -> Vector3:
	return G.island.site("post") + Vector3(3.4, .8, 1.2)

func next_job() -> void:
	track(G.props.spawn("parcel", porch()))

func track(b: RigidBody3D) -> void:
	parcel = b
	ring.position = spots[dest] + Vector3.UP * .12

func _physics_process(d: float) -> void:
	ring.visible = is_instance_valid(parcel)
	if not G.running: return
	if not is_instance_valid(parcel):
		wait -= d
		if wait <= 0: next_job()
		return
	if parcel.condition <= 0:
		G.play("snap", parcel.global_position)
		G.puff(parcel.global_position, Color(.87, .72, .5), 14, .14, 4.5)
		G.say("The parcel was wrecked. Another is on its way to the post hut.", 4)
		finish(6)
		return
	ring.scale = Vector3.ONE * (1 + sin(Time.get_ticks_msec() * .004) * .05)
	if not parcel.held and parcel.linear_velocity.length() < 1.2 and parcel.global_position.distance_to(spots[dest]) < 2.4:
		var pay := 2 + ceili(parcel.condition / 25.0)
		G.ropes += pay
		G.deliveries += 1
		G.play("chime", null, 0, 1.3)
		G.say("Delivered at %d%% condition. +%d rope!" % [parcel.condition, pay], 5)
		dest = (dest + 1) % spots.size()
		finish(5)

func finish(t: float) -> void:
	if G.player.held == parcel: G.player.drop()
	parcel.queue_free()
	parcel = null
	wait = t
