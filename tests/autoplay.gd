extends SceneTree
## Headless smoke test for Dragon Warrior II : Betrayal.
##   godot --headless --path . --script res://tests/autoplay.gd
## 1) Plays the whole of level 1 with an autopilot (god mode) until the boss dies.
## 2) Spawns every boss (levels 2-10) and runs its patterns for 40 simulated seconds
##    with hp drained in steps, so every phase and attack pattern executes.
## Prints AUTOPLAY RESULT lines; exits 1 on failure.

const Game = preload("res://scripts/game.gd")
const Data = preload("res://scripts/data.gd")
const DT := 1.0 / 60.0

func _initialize() -> void:
	_run.call_deferred()


func _make(level: int) -> Node:
	var g := Game.new()
	g.setup(level)
	g.manual = true
	g.god = true
	g.bot = true
	root.add_child(g)
	return g


func _run() -> void:
	var ok := true
	# --- 1. full level 1
	var g := _make(0)
	var res := {"won": false}          # lambdas capture by value -> use a dictionary
	g.level_finished.connect(func(w, _s): res["won"] = w)
	var steps := 0
	while not res["won"] and steps < 60 * 400:
		g.simulate(DT)
		steps += 1
		if steps % 600 == 0:
			await process_frame       # let queued frees / tweens run
	print("AUTOPLAY RESULT: level 1 won=%s score=%d sim_time=%.1fs items: weapon=%d helper=%d heal=%d reverted=%d helper_shots=%d" % [res["won"], g.score, steps * DT, g.stats["weapon_items"], g.stats["helper_items"], g.stats["heal_items"], g.stats["reverted"], g.stats["helper_shots"]])
	ok = ok and res["won"] and g.stats["weapon_items"] >= 1 and g.stats["helper_items"] >= 1 and g.stats["helper_shots"] > 0
	g.queue_free()
	await process_frame
	# --- 1b. item timers: weapon + helper last 30 s, then revert to the basic shot
	var it := _make(0)
	it.bot = false
	it.drops_enabled = false
	for i in 10: it.simulate(DT)
	var basic_start: bool = it.player["weapon"] == 0 and it.helper_time == 0.0
	it._take_item({"kind": "W", "w": 2, "pos": Vector2.ZERO})
	it._take_item({"kind": "D", "w": 0, "pos": Vector2.ZERO})
	var on: bool = it.player["weapon"] == 2 and it.helper_time > 29.0 and it.helper_sprite.visible == false
	for i in 60 * 10: it.simulate(DT)
	var mid: bool = it.player["weapon"] == 2 and it.helper_sprite.visible
	for i in 60 * 21: it.simulate(DT)
	var after: bool = it.player["weapon"] == 0 and it.helper_time == 0.0 and not it.helper_sprite.visible
	print("AUTOPLAY RESULT: item timers basic_start=%s picked=%s active_at_10s=%s reverted_at_31s=%s (weapon=%d helper_t=%.1f)" % [basic_start, on, mid, after, it.player["weapon"], it.helper_time])
	ok = ok and basic_start and mid and after
	it.queue_free()
	await process_frame
	# --- 2. every other boss: patterns + phases
	for lv in range(1, 10):
		var b := _make(lv)
		b.t = Data.LEVELS[lv]["duration"] + 1.0
		var max_b := 0
		for i in 60 * 40:
			b.simulate(DT)
			if b.state == "boss" and b.boss["entered"] and i % 600 == 0:
				b.boss["hp"] -= b.boss["max"] * 0.2       # walk through the phases
			max_b = maxi(max_b, b.ebullets.size())
			if i % 600 == 0:
				await process_frame
		print("AUTOPLAY RESULT: boss %d (%s) state=%s phase=%d max_bullets=%d" % [lv + 1, Data.BOSSES[lv]["name"], b.state, b.boss.get("phase", -1), max_b])
		ok = ok and b.state in ["boss", "boss_dead", "done"]
		b.queue_free()
		await process_frame
	print("AUTOPLAY DONE ok=%s" % ok)
	quit(0 if ok else 1)
