extends Node
## Saves the whole world to disk. Writes to a temporary file first and keeps the previous
## save as a backup, so a crash or power cut mid-save cannot lose progress.
const VERSION := 1
const EVERY := 30.0
var path := "user://stormback.save"
var timer := EVERY
var task := -1
var task_ok := true

func _process(d: float) -> void:
	if task >= 0 and WorkerThreadPool.is_task_completed(task): finish()
	if not G.running: return
	timer -= d
	if timer <= 0: write_later()

func collect() -> Dictionary:
	var P = G.player
	var props: Array = []
	var index := {}
	for b in get_tree().get_nodes_in_group("prop"):
		if b.is_queued_for_deletion(): continue
		index[b] = props.size()
		props.append({"kind": b.kind, "pos": b.global_position, "rot": b.global_basis.get_euler(), "condition": b.condition})
	var planks := get_tree().get_nodes_in_group("bridge")
	var ropes: Array = []
	for b in index:
		for l in b.lashes:
			if l.a != b: continue
			var r := {"a": index[b], "point": b.to_global(l.la), "to": "ground", "b": -1}
			if not l.staked:
				if index.has(l.b): r.merge({"to": "prop", "b": index[l.b]}, true)
				elif l.b in planks: r.merge({"to": "bridge", "b": planks.find(l.b)}, true)
				else: continue
			ropes.append(r)
	for b in get_tree().get_nodes_in_group("falling"):   # a tree still toppling becomes its logs
		var up: Vector3 = b.global_basis.y
		for i in 2: props.append({"kind": "log", "pos": b.global_position + up * (1.2 + i * 2.5) + Vector3.UP * .3, "rot": G.props.log_rotation(up), "condition": 100.0})
	var crabs: Array = []
	for c in get_tree().get_nodes_in_group("creature"): crabs.append({"pos": c.global_position, "hp": c.hp})
	var felled: Array = []
	var hits := {}
	for i in G.island.trees.size():
		var t: Dictionary = G.island.trees[i]
		if not t.alive: felled.append(i)
		elif t.hits > 0: hits[i] = t.hits
	return {
		"version": VERSION, "hour": G.hour, "day": G.day, "storm": G.storm, "storm_on": G.sky.storm_on, "wave_t": G.main.wave_t,
		"ropes": G.ropes, "deliveries": G.deliveries, "won": G.won, "scroll": G.ocean.scroll,
		"shrines": G.shrines.map(func(s): return s.lit), "lighthouse": G.lighthouse.hp,
		"player": {"pos": P.global_position, "yaw": P.yaw, "pitch": P.pitch, "warmth": P.warmth, "held": index.get(P.held, -1) if P.held else -1},
		"courier": {"dest": G.courier.dest, "wait": G.courier.wait, "parcel": index.get(G.courier.parcel, -1) if is_instance_valid(G.courier.parcel) else -1},
		"giant": {"timer": G.giant.timer, "phase": G.giant.phase, "dir": G.giant.dir, "strength": G.giant.strength},
		"props": props, "lashes": ropes, "creatures": crabs, "felled": felled, "hits": hits, "tips": G.tips_seen.duplicate(),
	}

## Saves right now and reports whether it worked. Used for pausing, quitting and "Save progress".
func write() -> bool:
	finish()
	timer = EVERY
	var good := _store(collect())
	if not good: _failed()
	return good

## Autosave: gathers the world here, then writes the file in the background so a slow disk
## never makes the game stutter.
func write_later() -> void:
	timer = EVERY
	if task >= 0: return
	var data := collect()
	task = WorkerThreadPool.add_task(func(): task_ok = _store(data))

func finish() -> void:
	if task < 0: return
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	if not task_ok: _failed()

func _exit_tree() -> void: finish()

func _failed() -> void: G.say("Could not save your progress. Is the disk full?", 5)

func _store(data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	var good := f.store_var(data)
	f.close()
	if not good or _read(tmp).is_empty(): return false
	if not _read(path).is_empty(): DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK

func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() < 8: return {}
	var size := f.get_32()   # store_var writes the length first: catches cut-off files
	if size != f.get_length() - 4: return {}
	f.seek(0)
	var v = f.get_var()
	if v is Dictionary and v.get("version") == VERSION and v.has("props") and v.has("hits"): return v
	return {}

func peek() -> Dictionary:
	finish()
	var d := _read(path)
	return d if not d.is_empty() else _read(path + ".bak")

func restore(s: Dictionary) -> void:
	for b in get_tree().get_nodes_in_group("prop"): b.free()
	G.hour = s.hour
	G.day = s.day
	G.storm = s.storm
	G.sky.storm_on = s.storm_on
	G.main.wave_t = s.wave_t
	G.ropes = s.ropes
	G.deliveries = s.deliveries
	G.won = s.won
	G.tips_seen = s.get("tips", []).duplicate()
	G.ocean.scroll = s.scroll
	G.ocean._physics_process(0.0)
	G.lighthouse.hp = s.lighthouse
	for i in 3: if s.shrines[i]: G.shrines[i].show_lit()
	for i in s.felled: G.island.remove_tree(G.island.trees[i])
	for i in s.hits: G.island.trees[i].hits = s.hits[i]
	var made: Array = []
	for p in s.props:
		var b = G.props.spawn(p.kind, p.pos, p.rot)
		b.condition = p.condition
		made.append(b)
	var planks := get_tree().get_nodes_in_group("bridge")
	for r in s.lashes:
		var other = null
		if r.to == "prop": other = made[r.b]
		elif r.to == "bridge": other = planks[r.b]
		G.props.lash(made[r.a], other, r.point)
	for c in s.creatures: G.main.add_creature(c.pos).hp = c.hp
	G.courier.dest = s.courier.dest
	G.courier.wait = s.courier.wait
	G.courier.parcel = null
	if s.courier.parcel >= 0: G.courier.track(made[s.courier.parcel])
	G.giant.timer = s.giant.timer
	G.giant.phase = s.giant.phase
	G.giant.dir = s.giant.dir
	G.giant.strength = s.giant.strength
	var P = G.player
	P.global_position = s.player.pos
	P.velocity = Vector3.ZERO
	P.yaw = s.player.yaw
	P.pitch = s.player.pitch
	P.model.rotation.y = P.yaw
	P.warmth = s.player.warmth
	if s.player.held >= 0: P.grab(made[s.player.held])
