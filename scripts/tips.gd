extends Node
## One-time hints that appear when they become useful. Seen hints are kept in the save.
var on := true
var wait := 2.0
var list: Array = []

func key(k: String, touch: String) -> String:
	return touch if G.touch else k

func _held(kinds: Array) -> bool:
	return G.player.held != null and (kinds.is_empty() or G.player.held.kind in kinds)

func _near(p: Vector3, r: float) -> bool:
	return G.player.global_position.distance_to(p) < r

func _ready() -> void:
	list = [
		["move", func(): return true, func(): return key("Move with W A S D and look around with the mouse. Hold Shift to run.", "Drag on the left side to move, and push further to run. Drag on the right side to look around.")],
		["grab", func(): return G.player.target != null and G.player.held == null, func(): return key("The glowing object is within reach. Press E to pick it up.", "The glowing object is within reach. Tap Grab to pick it up.")],
		["throw", func(): return _held([]) and not _held(["parcel"]), func(): return key("Hold the left mouse button, then let go to throw. Longer means further. E puts it down gently.", "Hold Throw, then let go. Longer means further. Drop puts it down gently.")],
		["lash", func(): return _held([]) and G.hour > 8.4 and not G.player.lash_spot().is_empty() and not _held(["parcel", "stone"]), func(): return key("You are holding this against something. Press F to tie them together with rope.", "You are holding this against something. Tap Lash to tie them together with rope.")],
		["turn", func(): return _held(["plank", "sheet", "log"]), func(): return key("Building? R turns what you hold, and T stands it on end.", "Building? Turn rotates what you hold, and Stand tips it upright.")],
		["parcel", func(): return is_instance_valid(G.courier.parcel) and G.hour > 9.2, func(): return "A parcel is waiting at the post hut. Follow the gold marker. Deliveries earn rope."],
		["fragile", func(): return _held(["parcel"]), func(): return "Parcels are fragile. Carry it to the gold ring and set it down gently."],
		["shrine", func(): return G.shrines.any(func(s): return not s.lit and not s.flooded() and _near(s.global_position, 22)), func(): return "This shrine is above the tide. Put two of the heavy banded stones on its plate."],
		["flood", func(): return G.shrines.any(func(s): return not s.lit and s.flooded() and _near(s.global_position, 14)), func(): return "This shrine is under water. The tide is lowest around 11:00 and 23:00."],
		["shelter", func(): return G.hour > 15.0 and G.hour < 20.0, func(): return "Night is coming. Lay a red roof sheet across two stacks of crates and lash it down. Any roof keeps you warm."],
		["tide", func(): return G.player.swimming, func(): return "Cold water drains your warmth. Do not swim for long."],
		["cold", func(): return G.player.warmth < 55, func(): return "You are getting cold. Stand under a roof or by the campfire. The post hut has a roof too."],
		["crab", func(): return get_tree().get_nodes_in_group("creature").any(func(c): return _near(c.global_position, 16)), func(): return key("Tidelings! Throw something heavy at them, or shove them with the left mouse button.", "Tidelings! Throw something heavy at them, or tap Shove when they are close.")],
		["light", func(): return G.lighthouse.hp < 75, func(): return "The lighthouse is fading. Drop wood into the firebox beside it to feed the flame."],
		["quake", func(): return G.giant.phase > 0, func(): return "While the ground tilts, boulders roll downhill. Stay out from below them!"],
		["dawn", func(): return G.day > 1 and not G.sky.storm_on and G.hour > 4.6, func(): return "You made it through the night. Storms wash up fresh salvage, so check the beaches."],
		["rope", func(): return G.ropes <= 2, func(): return key("Low on rope. Deliver parcels to earn more, or press X on a lashed object to get a rope back.", "Low on rope. Deliver parcels to earn more, or tap Cut on a lashed object to get a rope back.")],
		["chop", func(): return G.hour > 12.0 and G.island.trees.any(func(t): return t.alive and _near(t.pos, 2.5)), func(): return key("Need wood? Shove a tree three times with empty hands to fell it.", "Need wood? Tap Shove at a tree three times to fell it.")],
		["bridge", func(): return _near(G.island.site("cliff"), 12), func(): return "The rope bridge sways, but it will hold you. Walk, do not run."],
	]

func _process(d: float) -> void:
	if not G.running or not on or G.main.cine > 0 or G.won: return
	wait -= d
	if wait > 0: return
	wait = .5
	for h in list:
		if h[0] in G.tips_seen or not h[1].call(): continue
		G.tips_seen.append(h[0])
		G.hud.tip(h[2].call())
		wait = 13.0
		return
