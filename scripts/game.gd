extends Node2D
## =====================================================================
##  game.gd — one level of Dragon Warrior II : Betrayal: waves -> boss warning -> boss -> clear
##  All simulation runs in simulate(dt) so the headless test can step it.
##  Sections: setup · input · simulate · player/weapons · powers · enemies
##            · boss & patterns · bullets · collisions · drawing · HUD
## =====================================================================

signal level_finished(won: bool, score: int)
signal pause_requested

const Data = preload("res://scripts/data.gd")
const U = preload("res://scripts/util.gd")

# ------------------------------------------------------------ config
var level := 0
var god := false          # test mode: invulnerable
var manual := false       # test mode: simulate() is called by the test
var bot := false          # test mode: simple autopilot

# ------------------------------------------------------------ state
var vs := Vector2(1280, 720)        # visible viewport size (stretch: expand)
var rng := RandomNumberGenerator.new()
var state := "waves"                # waves | warning | boss | boss_dead | dead | done
var t := 0.0                        # level time
var state_t := 0.0
var scroll := 0.0
var score := 0
var shake := 0.0
var flash := 0.0
var flash_color := Color(1, 0, 0)

var player := {}
var helper := {}
var pbullets: Array = []
var ebullets: Array = []
var lasers: Array = []
var enemies: Array = []
var pickups: Array = []
var bolts: Array = []               # thunder chain visuals
var boss := {}
var spawn_t := 1.0
var uid := 0
const ITEM_TIME := 30.0
var drops_enabled := true          # tests switch item drops off            # every weapon / helper item lasts 30 s
var weapon_time := 0.0             # seconds left on the picked-up weapon (0 = basic Iron Bolt)
var helper_time := 0.0             # seconds left before Sliver (helper dragon) leaves
var item_t := 6.0                  # countdown to the next scheduled item drop
var item_count := 0
var stats := {"weapon_items": 0, "helper_items": 0, "heal_items": 0, "reverted": 0, "helper_shots": 0}
var tex := {}                      # bullet / item textures
var power_cd := [0.0, 0.0, 0.0, 0.0]
var power_on := [0.0, 0.0, 0.0, 0.0]

# ------------------------------------------------------------ input
var use_mouse := false
var mouse_target := Vector2.ZERO
var drag_touches := {}              # touch index -> true when it drags the ship
var key_dir := Vector2.ZERO

# ------------------------------------------------------------ nodes
var back_layers: Array = []
var front_layers: Array = []
var world: Node2D
var fx: Node2D
var draw_node: Node2D
var player_sprite: AnimatedSprite2D
var helper_sprite: AnimatedSprite2D
var boss_sprite: Sprite2D
var hud: CanvasLayer
var hp_bar: ProgressBar
var score_label: Label
var level_label: Label
var weapon_name: Label
var weapon_icon: TextureRect
var weapon_bar: ProgressBar
var weapon_secs: Label
var helper_panel: Panel
var helper_bar: ProgressBar
var helper_secs: Label
var mute_button: Button
var boss_bar: ProgressBar
var boss_name: Label
var banner: Label
var power_buttons: Array = []
var red_overlay: ColorRect
var hint_label: Label


# =============================================================== SETUP
func setup(level_index: int) -> void:
	level = level_index
	rng.seed = 1000 + level


func _ready() -> void:
	vs = get_viewport_rect().size
	var L: Dictionary = Data.LEVELS[level]
	var tint: Color = L["tint"]
	# --- parallax: 3 back layers, 2 front layers (speed factor, tint)
	var back := Node2D.new(); back.z_index = -10; add_child(back)
	back_layers = [
		_layer(back, "res://game/bg/%s.webp" % L["far"], 0.06, Color(1, 1, 1)),
		_layer(back, "res://game/bg/bg2_mid.webp", 0.22, tint),
		_layer(back, "res://game/bg/bg3_near.webp", 0.5, tint * Color(0.85, 0.85, 0.85)),
	]
	world = Node2D.new(); add_child(world)
	draw_node = Node2D.new(); draw_node.z_index = 5; add_child(draw_node)
	draw_node.draw.connect(_draw_bullets)
	fx = Node2D.new(); fx.z_index = 6; add_child(fx)
	var front := Node2D.new(); front.z_index = 10; add_child(front)
	front_layers = [
		_layer(front, "res://game/bg/fg1_spires.webp", 1.25, tint * Color(0.8, 0.75, 0.75, 0.95)),
		_layer(front, "res://game/bg/fg2_tendrils.webp", 1.9, tint * Color(0.7, 0.6, 0.6, 0.85)),
	]
	# --- player (8-frame wing cycle) + helper dragon (8 frames)
	player = {"pos": Vector2(vs.x * 0.2, vs.y * 0.5), "hp": 100.0, "inv": 2.0, "fire_t": 0.0,
		"weapon": 0, "wlv": 1, "r": 13.0, "vel": Vector2.ZERO}
	player_sprite = AnimatedSprite2D.new()
	player_sprite.sprite_frames = U.strip_frames("res://game/sprites/player_fly8.webp", 8, 12.0)
	player_sprite.scale = Vector2.ONE * 0.62
	player_sprite.play()
	world.add_child(player_sprite)
	helper = {"pos": player["pos"], "ang": 0.0, "fire_t": 0.0}
	helper_sprite = AnimatedSprite2D.new()
	helper_sprite.sprite_frames = U.strip_frames("res://game/sprites/helper_fly8.webp", 8, 14.0)
	helper_sprite.scale = Vector2.ONE * 0.55
	helper_sprite.play()
	helper_sprite.visible = false
	world.add_child(helper_sprite)
	for k in ["basic", "bone", "frost", "flame", "wisp", "helper", "orb"]:
		tex["b_" + k] = load("res://game/fx/b_%s.png" % k)
	for k in ["bone", "frost", "flame", "wisp", "thunder", "helper"]:
		tex["i_" + k] = load("res://game/items/item_%s.png" % k)
	_build_hud()
	_banner("%d · %s" % [level + 1, L["name"]], 3.0)
	_music("level_a" if level % 2 == 0 else "level_b")


func _music(track: String) -> void:
	var m := get_node_or_null("/root/Music")
	if m: m.play(track)


func _layer(parent: Node2D, path: String, speed: float, tint: Color) -> Dictionary:
	var tex: Texture2D = load(path)
	var sprites := []
	for i in 3:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.modulate = tint
		parent.add_child(s)
		sprites.append(s)
	return {"tex": tex, "speed": speed, "sprites": sprites}


func _update_layer(L: Dictionary) -> void:
	var tex: Texture2D = L["tex"]
	var sc := vs.y / tex.get_height()
	var w := tex.get_width() * sc
	var x0 := -fmod(scroll * L["speed"], w)
	for i in L["sprites"].size():
		var s: Sprite2D = L["sprites"][i]
		s.scale = Vector2(sc, sc)
		s.position = Vector2(floor(x0 + i * w), 0)


# =============================================================== INPUT
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			drag_touches[event.index] = not _on_button(event.position)
			use_mouse = false
		else:
			drag_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if drag_touches.get(event.index, false) and not player.is_empty():
			player["pos"] += event.relative * 1.25        # relative drag
	elif event is InputEventMouseMotion:
		if event.device != InputEvent.DEVICE_ID_EMULATION:   # ignore touch-emulated mouse
			use_mouse = true
			mouse_target = event.position
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		pass
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Z, KEY_1: use_power(0)
			KEY_X, KEY_2: use_power(1)
			KEY_C, KEY_3: use_power(2)
			KEY_V, KEY_4: use_power(3)
			KEY_ESCAPE, KEY_P: pause_requested.emit()


func _on_button(p: Vector2) -> bool:
	for b in power_buttons + [mute_button]:
		if b.get_global_rect().grow(8).has_point(p):
			return true
	return false


func _process(delta: float) -> void:
	if manual:
		return
	simulate(minf(delta, 1.0 / 30.0))


# =============================================================== SIMULATE
func simulate(dt: float) -> void:
	vs = get_viewport_rect().size
	t += dt
	state_t += dt
	var slow := 0.35 if power_on[1] > 0.0 else 1.0     # Time Rift slows the enemy side
	var edt := dt * slow
	scroll += 170.0 * dt * (0.4 if state == "boss" else 1.0)
	for L in back_layers + front_layers:
		_update_layer(L)
	for i in 4:
		power_cd[i] = maxf(0.0, power_cd[i] - dt)
		power_on[i] = maxf(0.0, power_on[i] - dt)
	_update_items(dt)
	match state:
		"waves":
			spawn_t -= dt
			if spawn_t <= 0.0:
				_spawn_formation()
				spawn_t = Data.LEVELS[level]["rate"] * rng.randf_range(0.8, 1.25)
			if t > Data.LEVELS[level]["duration"]:
				_set_state("warning")
				_banner("WARNING\n%s" % Data.BOSSES[level]["name"], 3.0, Color(1, 0.2, 0.2))
		"warning":
			flash = 0.25 + 0.2 * sin(state_t * 10.0)
			flash_color = Color(0.6, 0, 0)
			if state_t > 3.0:
				_spawn_boss()
				_set_state("boss")
		"boss":
			_update_boss(edt)
		"boss_dead":
			if fmod(state_t, 0.18) < dt:
				U.blood_burst(fx, boss["pos"] + Vector2(rng.randf_range(-170, 170), rng.randf_range(-200, 200)), rng.randf_range(1.2, 2.4))
				shake = 14.0
			if boss_sprite:
				boss_sprite.modulate.a = maxf(0.0, 1.0 - state_t / 2.5)
			if state_t > 3.0:
				_set_state("done")
				level_finished.emit(true, score)
		"dead":
			if state_t > 2.0:
				_set_state("done")
				level_finished.emit(false, score)
	if state != "dead" and state != "done":
		_update_player(dt)
	_update_helper(dt)
	_update_enemies(edt)
	_update_bullets(dt, edt)
	_update_pickups(dt)
	_collide()
	# feedback
	shake = maxf(0.0, shake - 40.0 * dt)
	position = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake))
	flash = maxf(0.0, flash - dt * 1.5)
	for b in bolts:
		b["life"] -= dt
	bolts = bolts.filter(func(b): return b["life"] > 0.0)
	draw_node.queue_redraw()
	_update_hud()


func _set_state(s: String) -> void:
	state = s
	state_t = 0.0


# ========================================================= PLAYER & WEAPONS
func _update_player(dt: float) -> void:
	var p := player
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var speed := 520.0
	if dir != Vector2.ZERO:
		use_mouse = false
		p["pos"] += dir.normalized() * speed * dt
	elif use_mouse:
		var to: Vector2 = mouse_target - p["pos"]
		p["pos"] += to.limit_length(speed * 1.4 * dt)
	if bot:
		_bot_control(dt)
	p["pos"] = p["pos"].clamp(Vector2(40, 40), vs - Vector2(40, 40))
	p["inv"] = maxf(0.0, p["inv"] - dt)
	player_sprite.position = p["pos"] + Vector2(0, sin(t * 3.0) * 4.0)
	player_sprite.modulate = Color(1, 1, 1, 0.45 if (p["inv"] > 0.0 and fmod(t, 0.16) < 0.08) else 1.0)
	if power_on[3] > 0.0:
		player_sprite.modulate *= Color(1.4, 0.6, 0.6)
	# auto-fire
	p["fire_t"] -= dt * (2.0 if power_on[3] > 0.0 else 1.0)
	if p["fire_t"] <= 0.0 and state != "dead":
		var w: Dictionary = Data.WEAPONS[p["weapon"]]
		p["fire_t"] = w["rate"]
		_fire(p["weapon"], p["wlv"])


func _dmg_mul() -> float:
	return 1.6 if power_on[3] > 0.0 else 1.0


func _fire(wi: int, lv: int) -> void:
	var w: Dictionary = Data.WEAPONS[wi]
	var o: Vector2 = player["pos"] + Vector2(70, -6)
	var dmg: float = w["dmg"] * _dmg_mul() * (1.0 + 0.25 * (lv - 1))
	match w["id"]:
		"basic":    # Iron Bolt: twin straight bolts, the default shot
			for k in [-1, 1]:
				pbullets.append({"pos": o + Vector2(0, k * 7), "vel": Vector2(1150, 0), "dmg": dmg * 0.75, "type": "basic", "life": 1.3, "pierce": 0, "r": 8.0})
		"bone":     # spread of shards
			var n: int = 1 + lv * 2
			for i in n:
				var a := deg_to_rad((i - (n - 1) / 2.0) * 7.0)
				pbullets.append({"pos": o, "vel": Vector2(950, 0).rotated(a), "dmg": dmg, "type": "bone", "life": 1.4, "pierce": 0, "r": 8.0})
		"frost":    # fast piercing lance(s)
			for k in (1 if lv < 3 else 2):
				pbullets.append({"pos": o + Vector2(0, (k * 2 - 1) * 14 if lv >= 3 else 0), "vel": Vector2(1500, 0), "dmg": dmg, "type": "frost", "life": 1.0, "pierce": 2 + lv * 2, "r": 10.0, "hit": {}})
		"flame":    # short-range stream
			for k in lv:
				pbullets.append({"pos": o, "vel": Vector2(620, 0).rotated(rng.randf_range(-0.16, 0.16)), "dmg": dmg, "type": "flame", "life": 0.35 + 0.1 * lv, "age": 0.0, "pierce": 1, "r": 14.0, "hit": {}})
		"wisp":     # homing souls
			for k in 1 + lv:
				pbullets.append({"pos": o, "vel": Vector2(380, 0).rotated(deg_to_rad(-40 + 80.0 * k / maxf(1, lv))), "dmg": dmg, "type": "wisp", "life": 2.2, "pierce": 0, "r": 9.0, "target": null})
		"thunder":  # instant chain lightning
			var chain := 1 + lv
			var from: Vector2 = o
			var hitlist := []
			var targets := _targets()
			for c in chain + 1:
				var best = null
				var bd := 700.0 if c == 0 else 280.0
				for e in targets:
					if hitlist.has(e["id"]): continue
					var d: float = from.distance_to(e["pos"])
					if d < bd:
						bd = d
						best = e
				if best == null:
					break
				hitlist.append(best["id"])
				bolts.append({"a": from, "b": best["pos"], "life": 0.09})
				_hit(best, dmg)
				from = best["pos"]
			if hitlist.is_empty():
				bolts.append({"a": o, "b": o + Vector2(420, rng.randf_range(-60, 60)), "life": 0.06})


# ============================================================ ITEMS (30 s)
## Weapons (5 types) and the helper dragon only come from item pickups.
## Each pickup lasts ITEM_TIME seconds, then the ship falls back to the basic Iron Bolt
## / Sliver flies away. Same weapon again = +1 level (max 3) and a fresh 30 s.
func _update_items(dt: float) -> void:
	if player.is_empty(): return
	if weapon_time > 0.0:
		weapon_time -= dt
		if weapon_time <= 0.0:
			weapon_time = 0.0
			player["weapon"] = 0
			player["wlv"] = 1
			stats["reverted"] += 1
			_banner("Iron Bolt", 0.8, Color(0.85, 0.8, 0.75), 30)
	if helper_time > 0.0:
		helper_time -= dt
		if helper_time <= 0.0:
			helper_time = 0.0
			_banner("Sliver returns to the dark", 1.0, Color(0.6, 0.75, 1.0), 28)
	if state == "waves" or state == "boss":
		item_t -= dt
		if item_t <= 0.0:
			item_t = rng.randf_range(10.0, 14.0)
			_drop_item(Vector2(vs.x + 20, rng.randf_range(120.0, vs.y - 170.0)))


func _drop_item(pos: Vector2, from_enemy := false) -> void:
	if not drops_enabled: return
	var kind := "W"
	if helper_time <= 0.0 and (item_count % 3 == 1 or (from_enemy and rng.randf() < 0.3)):
		kind = "D"
	item_count += 1
	var k := {"pos": pos, "kind": kind, "w": 0, "age": 0.0}
	if kind == "W":
		# favour a different weapon than the one already held, but allow stacking
		var wi := rng.randi_range(1, Data.WEAPONS.size() - 1)
		if wi == player.get("weapon", 0) and rng.randf() < 0.5:
			wi = 1 + posmod(wi, Data.WEAPONS.size() - 1)
		k["w"] = wi
	pickups.append(k)


func _take_item(k: Dictionary) -> void:
	match k["kind"]:
		"W":
			var wi: int = k["w"]
			if player["weapon"] == wi:
				player["wlv"] = mini(3, player["wlv"] + 1)
			else:
				player["weapon"] = wi
				player["wlv"] = 1
			weapon_time = ITEM_TIME
			stats["weapon_items"] += 1
			var w: Dictionary = Data.WEAPONS[wi]
			_banner("%s  Lv%d" % [w["name"], player["wlv"]], 1.0, w["color"], 40)
		"D":
			if helper_time <= 0.0:
				helper["pos"] = player["pos"] + Vector2(-60, 0)
			helper_time = ITEM_TIME
			stats["helper_items"] += 1
			_banner("Sliver joins the hunt", 1.0, Color(0.55, 0.75, 1.0), 40)
		"H":
			player["hp"] = minf(100.0, player["hp"] + 20.0)
			stats["heal_items"] += 1
			_banner("+20 HP", 0.8, Color(1.0, 0.35, 0.35), 34)


func _update_helper(dt: float) -> void:
	if player.is_empty(): return
	var active := helper_time > 0.0 and state != "dead"
	helper_sprite.visible = active
	if not active:
		helper["pos"] = player["pos"]
		return
	# blink during the last 4 seconds
	helper_sprite.modulate.a = 0.35 if (helper_time < 4.0 and fmod(t, 0.3) < 0.15) else 1.0
	helper["ang"] += dt * 2.2
	var side := -1.0 if player["pos"].y > vs.y * 0.4 else 1.0   # fly above the rider, or below near the top edge
	var target: Vector2 = player["pos"] + Vector2(-30 + cos(helper["ang"]) * 30, side * 140 + sin(helper["ang"]) * 20)
	helper["pos"] = helper["pos"].lerp(target, minf(1.0, dt * 6.0))
	helper_sprite.position = helper["pos"]
	helper["fire_t"] -= dt
	if helper["fire_t"] <= 0.0:
		helper["fire_t"] = 0.3
		stats["helper_shots"] += 1
		pbullets.append({"pos": helper["pos"] + Vector2(30, 0), "vel": Vector2(820, 0), "dmg": 6.0 * _dmg_mul(), "type": "helper", "life": 1.6, "pierce": 0, "r": 7.0})


func _bot_control(dt: float) -> void:
	# test autopilot: stay left, line up with the nearest target, use powers/weapons
	var targets := _targets()
	var ty: float = vs.y * 0.5
	if not targets.is_empty():
		ty = targets[0]["pos"].y
	for k in pickups:       # grab items drifting in
		if k["pos"].x > player["pos"].x - 10 and k["pos"].x < vs.x - 10:
			ty = k["pos"].y
			break
	var goal := Vector2(vs.x * 0.2, ty)
	player["pos"] += (goal - player["pos"]).limit_length(400.0 * dt)
	for i in 4:
		if power_cd[i] <= 0.0 and fmod(t, 5.0) < dt:
			use_power(i)


# =============================================================== POWERS
func use_power(i: int) -> void:
	if power_cd[i] > 0.0 or state == "dead" or state == "done" or player.is_empty():
		return
	var P: Dictionary = Data.POWERS[i]
	power_cd[i] = P["cd"]
	power_on[i] = P["dur"]
	flash = 0.5
	flash_color = P["color"]
	match P["id"]:
		"aegis": _banner("AEGIS", 1.0, P["color"])
		"rift": _banner("TIME RIFT", 1.0, P["color"])
		"rage": _banner("BLOOD RAGE", 1.0, P["color"])
		"roar":   # screen-clearing roar
			_banner("DRAGON ROAR", 1.2, P["color"])
			ebullets.clear()
			lasers.clear()
			shake = 22.0
			for e in _targets():
				_hit(e, boss["max"] * 0.05 if e.get("is_boss", false) else 140.0)


# =============================================================== ENEMIES
func _spawn_formation() -> void:
	var mix: Dictionary = Data.LEVELS[level]["mix"]
	var total := 0
	for k in mix: total += mix[k]
	var roll := rng.randi_range(1, total)
	var kind := "wasp"
	for k in mix:
		roll -= mix[k]
		if roll <= 0:
			kind = k
			break
	var y0 := rng.randf_range(110, vs.y - 110)
	match kind:
		"wasp":       # sine train
			for i in 5: _spawn_enemy(kind, Vector2(vs.x + 60 + i * 90, y0), {"amp": 80.0, "ph": i * 0.5})
		"skullbat":   # V formation, swoops at the player
			for i in 5: _spawn_enemy(kind, Vector2(vs.x + 60 + abs(i - 2) * 70, y0 + (i - 2) * 60), {})
		"eye":        # one heavy turret
			_spawn_enemy(kind, Vector2(vs.x + 80, y0), {})
		"leech":      # column
			for i in 3: _spawn_enemy(kind, Vector2(vs.x + 80, clampf(y0 + (i - 1) * 120, 80, vs.y - 80)), {"ph": i})


func _spawn_enemy(kind: String, pos: Vector2, extra: Dictionary) -> void:
	var def: Dictionary = Data.ENEMIES[kind]
	var hp: float = def["hp"] * (1.0 + level * 0.15)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = U.strip_frames("res://game/sprites/%s.webp" % def["sprite"], 8, 10.0)
	s.scale = Vector2.ONE * def["scale"]
	s.position = pos
	s.frame = rng.randi_range(0, 7)
	s.play()
	world.add_child(s)
	uid += 1
	var e := {"id": uid, "kind": kind, "pos": pos, "base_y": pos.y, "hp": hp, "max": hp, "r": def["r"], "t": 0.0,
		"fire_t": rng.randf_range(0.8, 2.0), "sprite": s, "score": def["score"], "flash": 0.0}
	e.merge(extra)
	enemies.append(e)


func _update_enemies(dt: float) -> void:
	var bs := 1.0 + level * 0.05     # bullet speed scales per level
	for e in enemies:
		if e["hp"] <= 0.0:
			continue                      # killed this frame; sprite already queued for free
		e["t"] += dt
		var p: Vector2 = e["pos"]
		match e["kind"]:
			"wasp":
				p.x -= 210 * dt
				p.y = e["base_y"] + sin(e["t"] * 2.4 + e.get("ph", 0.0)) * e.get("amp", 60.0)
				e["fire_t"] -= dt
				if e["fire_t"] <= 0.0 and p.x < vs.x - 40:
					e["fire_t"] = 1.8
					_eshot(p, (player["pos"] - p).normalized() * 260 * bs, 9.0, Color(1, 0.3, 0.3))
			"skullbat":
				p.x -= 330 * dt
				if p.x < vs.x * 0.85:
					p.y = move_toward(p.y, player["pos"].y, 170 * dt)
			"eye":
				if p.x > vs.x * 0.75: p.x -= 160 * dt
				elif e["t"] > 7.0: p.x -= 220 * dt
				p.y = e["base_y"] + sin(e["t"]) * 30
				e["fire_t"] -= dt
				if e["fire_t"] <= 0.0 and p.x < vs.x - 40:
					e["fire_t"] = 1.6
					var n := 10 + level
					for i in n:
						_eshot(p, Vector2(170 * bs, 0).rotated(TAU * i / n + e["t"]), 8.0, Color(0.9, 0.2, 0.5))
			"leech":
				p.x -= 270 * dt
				p.y = e["base_y"] + sin(e["t"] * 5.0 + e.get("ph", 0)) * 26
				e["fire_t"] -= dt
				if e["fire_t"] <= 0.0 and p.x < vs.x - 40:
					e["fire_t"] = 2.2
					for k in 3:
						_eshot(p, (player["pos"] - p).normalized().rotated((k - 1) * 0.25) * 230 * bs, 8.0, Color(1, 0.55, 0.3))
		e["pos"] = p
		e["flash"] = maxf(0.0, e["flash"] - dt)
		var s: AnimatedSprite2D = e["sprite"]
		s.position = p
		s.modulate = Color(3, 3, 3) if e["flash"] > 0.0 else Color.WHITE
	var alive := []
	for e in enemies:
		if e["hp"] <= 0.0:
			continue                      # sprite already freed in _hit()
		if e["pos"].x < -150:
			e["sprite"].queue_free()
			continue
		alive.append(e)
	enemies = alive


## Living things the player can shoot (enemies + boss).
func _targets() -> Array:
	var arr := enemies.filter(func(e): return e["hp"] > 0.0)
	if state == "boss" and not boss.is_empty() and boss["hp"] > 0.0 and boss["entered"]:
		arr.append(boss)
	if not player.is_empty():
		arr.sort_custom(func(a, b): return a["pos"].distance_squared_to(player["pos"]) < b["pos"].distance_squared_to(player["pos"]))
	return arr


func _hit(e: Dictionary, dmg: float) -> void:
	if e["hp"] <= 0.0: return
	e["hp"] -= dmg
	e["flash"] = 0.05
	if e["hp"] > 0.0: return
	if e.get("is_boss", false):
		_boss_killed()
		return
	score += int(e["score"])
	U.blood_burst(fx, e["pos"], e["r"] / 55.0)
	shake = maxf(shake, 5.0)
	e["sprite"].queue_free()
	var roll := rng.randf()
	if roll < 0.04: _drop_item(e["pos"], true)
	elif roll < 0.075 and drops_enabled: pickups.append({"pos": e["pos"], "kind": "H", "w": 0, "age": 0.0})


# =============================================================== BOSS
func _spawn_boss() -> void:
	var B: Dictionary = Data.BOSSES[level]
	boss_sprite = Sprite2D.new()
	boss_sprite.texture = load("res://game/bosses/boss%02d.webp" % (level + 1))
	var sc := clampf(vs.y * 0.78 / boss_sprite.texture.get_height(), 0.6, 1.2)
	boss_sprite.scale = Vector2(sc, sc)
	world.add_child(boss_sprite)
	var hp: float = B["hp"] * 2.5
	boss = {"pos": Vector2(vs.x + 320, vs.y * 0.5), "hp": hp, "max": hp, "r": 150.0 * sc, "phase": 0,
		"pi": 0, "pt": 0.0, "acc": 0.0, "ang": 0.0, "t": 0.0, "entered": false, "flash": 0.0,
		"home": Vector2(vs.x - 250 * sc - 40, vs.y * 0.5), "charge": 0.0, "scale": sc, "id": -1, "is_boss": true}
	boss_bar.visible = true
	boss_name.visible = true
	boss_name.text = B["name"]
	_music("boss")


func _update_boss(dt: float) -> void:
	if boss.is_empty(): return
	var B: Dictionary = Data.BOSSES[level]
	boss["t"] += dt
	boss["flash"] = maxf(0.0, boss["flash"] - dt)
	boss["home"] = Vector2(vs.x - 250 * boss["scale"] - 40, vs.y * 0.5)
	if not boss["entered"]:
		boss["pos"] = boss["pos"].move_toward(boss["home"], 260 * dt)
		if boss["pos"].distance_to(boss["home"]) < 4.0:
			boss["entered"] = true
	else:
		# phase changes at hp thresholds
		var ph := 0
		for th in B["thresholds"]:
			if boss["hp"] / boss["max"] < th: ph += 1
		if ph != boss["phase"]:
			boss["phase"] = ph
			_drop_item(boss["pos"] + Vector2(-120, 0))
			boss["pi"] = 0
			boss["pt"] = 0.0
			ebullets.clear()
			lasers.clear()
			shake = 25.0
			flash = 0.8
			flash_color = Color(0.8, 0, 0)
			U.blood_burst(fx, boss["pos"], 2.5)
			_banner("PHASE %d" % (ph + 1), 1.5, Color(1, 0.2, 0.2))
		var pats: Array = B["phases"][boss["phase"]]
		var pat: String = pats[boss["pi"] % pats.size()]
		boss["pt"] += dt
		if pat != "charge":
			boss["pos"] = boss["pos"].lerp(boss["home"] + Vector2(sin(boss["t"] * 0.7) * 40, sin(boss["t"] * 0.9) * vs.y * 0.18), minf(1.0, dt * 2.0))
		_boss_pattern(pat, dt)
		var dur := 6.5 if pat in ["laser_sweep", "cross_lasers", "charge"] else 5.0
		if boss["pt"] > dur:
			boss["pt"] = 0.0
			boss["acc"] = 0.0
			boss["pi"] += 1
			boss.erase("ci")
			lasers.clear()
	# visuals: breathing scale + hit flash
	var br := 1.0 + sin(boss["t"] * 2.5) * 0.025
	boss_sprite.position = boss["pos"]
	boss_sprite.scale = Vector2(boss["scale"] * br, boss["scale"] / br)
	boss_sprite.modulate = Color(2.2, 1.6, 1.6) if boss["flash"] > 0.0 else Color.WHITE


## Every boss attack pattern. `acc` is a fire accumulator, `pt` time in pattern.
func _boss_pattern(pat: String, dt: float) -> void:
	var b := boss
	var o: Vector2 = b["pos"] + Vector2(-110 * b["scale"], -10)
	var bs := 1.0 + level * 0.05
	var col: Color = Data.BOSSES[level]["color"]
	b["acc"] += dt
	match pat:
		"aimed_fan":
			if b["acc"] > 0.55:
				b["acc"] = 0.0
				var n := 5 + level / 3 * 2
				var base: float = (player["pos"] - o).angle()
				for i in n:
					_eshot(o, Vector2(300 * bs, 0).rotated(base + (i - (n - 1) / 2.0) * 0.16), 10.0, col)
		"ring":
			if b["acc"] > 0.85:
				b["acc"] = 0.0
				var n := 20 + level * 2
				var off := rng.randf() * TAU
				for i in n:
					_eshot(b["pos"], Vector2(210 * bs, 0).rotated(off + TAU * i / n), 9.0, col.lightened(0.2))
		"spiral":
			if b["acc"] > 0.06:
				b["acc"] = 0.0
				b["ang"] += 0.23
				for k in 3:
					_eshot(o, Vector2(240 * bs, 0).rotated(b["ang"] + TAU * k / 3.0), 8.0, col)
		"double_spiral":
			if b["acc"] > 0.07:
				b["acc"] = 0.0
				b["ang"] += 0.19
				for k in 4:
					_eshot(b["pos"], Vector2(220 * bs, 0).rotated(b["ang"] + TAU * k / 4.0), 8.0, col)
					_eshot(b["pos"], Vector2(180 * bs, 0).rotated(-b["ang"] * 1.3 + TAU * k / 4.0), 7.0, Color(0.95, 0.9, 0.75))
		"flower":
			if b["acc"] > 0.09:
				b["acc"] = 0.0
				b["ang"] += 0.5
				var n := 8
				for k in n:
					var a: float = TAU * k / n + sin(b["pt"] * 1.5) * 1.2
					_eshot(b["pos"], Vector2(150 * bs + 60 * sin(b["ang"]), 0).rotated(a), 8.0, Color(1, 0.4, 0.7))
		"wall_gap":
			if b["acc"] > 1.25:
				b["acc"] = 0.0
				var gap := rng.randf_range(120, vs.y - 120)
				var y := 20.0
				while y < vs.y:
					if absf(y - gap) > 85:
						_eshot(Vector2(vs.x + 10, y), Vector2(-260 * bs, 0), 11.0, Color(0.95, 0.9, 0.75))
					y += 34.0
		"rain":
			if b["acc"] > 0.08:
				b["acc"] = 0.0
				_eshot(Vector2(rng.randf_range(vs.x * 0.05, vs.x), -10), Vector2(-90, 260 * bs).rotated(rng.randf_range(-0.1, 0.1)), 8.0, Color(0.8, 0.05, 0.1))
		"homing_swarm":
			if b["acc"] > 0.32:
				b["acc"] = 0.0
				var s := _eshot(o, Vector2(-160, rng.randf_range(-200, 200)), 12.0, Color(0.9, 1.0, 0.5))
				s["homing"] = 2.4
				s["life"] = 5.0
		"blood_burst":
			if b["acc"] > 1.0:
				b["acc"] = 0.0
				for k in 3:
					var s := _eshot(o, (player["pos"] - o).normalized().rotated((k - 1) * 0.5) * 220 * bs, 18.0, Color(0.7, 0.0, 0.05))
					s["split"] = 0.9
		"summon":
			if b["acc"] > 2.2:
				b["acc"] = 0.0
				for k in 2:
					_spawn_enemy(["wasp", "skullbat", "leech"][rng.randi() % 3], b["pos"] + Vector2(-60, (k * 2 - 1) * 140), {"amp": 60.0})
			if fmod(b["pt"], 0.7) < dt:
				var base: float = (player["pos"] - o).angle()
				for i in 3: _eshot(o, Vector2(260 * bs, 0).rotated(base + (i - 1) * 0.2), 9.0, col)
		"laser_sweep":
			if lasers.is_empty():
				var start: float = (player["pos"] - o).angle() - 0.8
				lasers.append({"o": o, "ang": start, "vel": 0.32, "warn": 1.0, "w": 34.0, "follow": true})
			if fmod(b["pt"], 0.9) < dt:
				for i in 10: _eshot(b["pos"], Vector2(180, 0).rotated(TAU * i / 10.0 + b["pt"]), 8.0, col)
		"cross_lasers":
			if lasers.is_empty():
				for k in 4:
					lasers.append({"o": b["pos"], "ang": TAU * k / 4.0 + 0.4, "vel": 0.28 + level * 0.01, "warn": 1.2, "w": 26.0, "follow": true})
		"charge":
			# telegraph (red line at the player's height), then dash across the screen and back
			var cycle := fmod(b["pt"], 3.2)
			var ci := int(b["pt"] / 3.2)
			if ci != int(b.get("ci", -1)):
				b["ci"] = ci
				b["charge_y"] = player["pos"].y
				lasers = [{"o": Vector2(vs.x, b["charge_y"]), "ang": PI, "vel": 0.0, "warn": 1.0, "w": 150.0 * b["scale"], "follow": false, "ttl": 1.0}]
			if cycle < 1.0:
				b["pos"] = b["pos"].lerp(Vector2(b["home"].x + 40, b["charge_y"]), minf(1.0, dt * 4.0))
			elif cycle < 1.8:
				b["pos"] = b["pos"] - Vector2((vs.x + 300) * dt * 1.6, 0)
				if fmod(b["pt"], 0.12) < dt:
					_eshot(b["pos"], Vector2(0, -200), 9.0, col); _eshot(b["pos"], Vector2(0, 200), 9.0, col)
			else:
				b["pos"] = b["pos"].lerp(b["home"], minf(1.0, dt * 3.0))
			b["pos"] = Vector2(maxf(b["pos"].x, -200.0), b["pos"].y)


func _boss_killed() -> void:
	score += 5000 + level * 1500 + int(player["hp"]) * 20
	ebullets.clear()
	lasers.clear()
	for e in enemies:
		e["hp"] = 0.0
		U.blood_burst(fx, e["pos"], 1.0)
		e["sprite"].queue_free()
	_set_state("boss_dead")
	_banner("%s\nSLAIN" % Data.BOSSES[level]["name"], 3.0, Color(1, 0.15, 0.15))
	flash = 1.0
	flash_color = Color(0.7, 0, 0)


# =============================================================== BULLETS
func _eshot(pos: Vector2, vel: Vector2, r: float, color: Color) -> Dictionary:
	var s := {"pos": pos, "vel": vel, "r": r, "color": color, "life": 9.0}
	if ebullets.size() < 900:
		ebullets.append(s)
	return s


func _update_bullets(dt: float, edt: float) -> void:
	var targets := _targets()
	for b in pbullets:
		b["life"] -= dt
		if b["type"] == "wisp":
			if b["target"] == null or b["target"]["hp"] <= 0.0:
				b["target"] = targets[0] if not targets.is_empty() else null
			if b["target"] != null:
				var want: Vector2 = (b["target"]["pos"] - b["pos"]).normalized() * 720.0
				b["vel"] = b["vel"].lerp(want, minf(1.0, dt * 5.0))
		elif b["type"] == "flame":
			b["age"] += dt
			b["r"] = 12.0 + b["age"] * 60.0
		b["pos"] += b["vel"] * dt
	pbullets = pbullets.filter(func(b): return b["life"] > 0.0 and b["pos"].x < vs.x + 60 and b["pos"].y > -60 and b["pos"].y < vs.y + 60)
	var splits := []
	for s in ebullets:
		s["life"] -= edt
		if s.has("homing") and not player.is_empty():
			var want: Vector2 = (player["pos"] - s["pos"]).normalized() * 230.0
			s["vel"] = s["vel"].lerp(want, minf(1.0, edt * s["homing"] * 0.5))
		if s.has("split"):
			s["split"] -= edt
			if s["split"] <= 0.0:
				s["life"] = 0.0
				for k in 10:
					splits.append({"pos": s["pos"], "vel": Vector2(190, 0).rotated(TAU * k / 10.0), "r": 8.0, "color": Color(1, 0.15, 0.2), "life": 6.0})
		s["pos"] += s["vel"] * edt
	ebullets.append_array(splits)
	ebullets = ebullets.filter(func(s): return s["life"] > 0.0 and s["pos"].x > -40 and s["pos"].x < vs.x + 60 and s["pos"].y > -60 and s["pos"].y < vs.y + 60)
	for L in lasers:
		L["warn"] -= edt
		if L.has("ttl"):
			L["ttl"] -= edt
		if L["follow"] and not boss.is_empty():
			L["o"] = boss["pos"] + Vector2(-60, 0)
		if L["warn"] <= 0.0:
			L["ang"] += L["vel"] * edt
	lasers = lasers.filter(func(L): return not L.has("ttl") or L["ttl"] > 0.0)


func _update_pickups(dt: float) -> void:
	for k in pickups:
		k["pos"] = k["pos"] - Vector2(90 * dt, 0)
		if not player.is_empty() and k["pos"].distance_to(player["pos"]) < 190:
			k["pos"] = k["pos"].move_toward(player["pos"], 520 * dt)
		k["age"] = k.get("age", 0.0) + dt
		if not player.is_empty() and state != "dead" and k["pos"].distance_to(player["pos"]) < 40:
			k["taken"] = true
			_take_item(k)
	pickups = pickups.filter(func(k): return not k.get("taken", false) and k["pos"].x > -30)


# =============================================================== COLLISIONS
func _collide() -> void:
	# player bullets -> enemies / boss
	var targets := _targets()
	for b in pbullets:
		for e in targets:
			if e["hp"] <= 0.0: continue
			if b["pos"].distance_squared_to(e["pos"]) < pow(b["r"] + e["r"], 2):
				if b.has("hit"):
					if b["hit"].has(e["id"]): continue
					b["hit"][e["id"]] = true
				_hit(e, b["dmg"])
				if b["pierce"] <= 0:
					b["life"] = 0.0
					break
				b["pierce"] -= 1
	if state == "dead" or state == "done" or player.is_empty():
		return
	var pp: Vector2 = player["pos"]
	var pr: float = player["r"]
	var shield: bool = power_on[0] > 0.0
	for s in ebullets:
		var d2: float = s["pos"].distance_squared_to(pp)
		if shield and d2 < 95.0 * 95.0:
			s["life"] = 0.0
		elif d2 < pow(s["r"] * 0.8 + pr, 2):
			s["life"] = 0.0
			_player_hit(12.0 + level * 0.8)
	for L in lasers:
		if L["warn"] > 0.0: continue
		var dirv := Vector2.RIGHT.rotated(L["ang"])
		var rel: Vector2 = pp - L["o"]
		var along := rel.dot(dirv)
		if along > 0.0 and absf(rel.cross(dirv)) < L["w"] * 0.5 + pr and not shield:
			_player_hit(20.0)
	for e in enemies:
		if e["hp"] > 0.0 and e["pos"].distance_to(pp) < e["r"] + pr + 10:
			_hit(e, 60.0)
			_player_hit(15.0)
	if state == "boss" and not boss.is_empty() and boss["pos"].distance_to(pp) < boss["r"] * 0.8 + pr:
		_player_hit(25.0)


func _player_hit(dmg: float) -> void:
	if god or player["inv"] > 0.0 or power_on[0] > 0.0:
		return
	player["hp"] -= dmg
	player["inv"] = 1.1
	shake = 12.0
	flash = 0.6
	flash_color = Color(0.9, 0, 0)
	U.blood_burst(fx, player["pos"], 0.5)
	if player["hp"] <= 0.0:
		player["hp"] = 0.0
		U.blood_burst(fx, player["pos"], 2.0)
		player_sprite.visible = false
		helper_sprite.visible = false
		_banner("YOU HAVE FALLEN", 2.0, Color(1, 0.1, 0.1))
		_set_state("dead")


# =============================================================== DRAWING
func _draw_bullets() -> void:
	var n := draw_node
	for L in lasers:
		var dirv := Vector2.RIGHT.rotated(L["ang"])
		var a: Vector2 = L["o"]
		var b2: Vector2 = a + dirv * 2600.0
		if L["warn"] > 0.0:
			n.draw_line(a, b2, Color(1, 0.1, 0.1, 0.25 + 0.25 * sin(t * 30.0)), 3.0 if L["w"] < 100 else L["w"])
		else:
			n.draw_line(a, b2, Color(0.8, 0.0, 0.05, 0.55), L["w"] * 1.6)
			n.draw_line(a, b2, Color(1, 0.3, 0.3, 0.9), L["w"])
			n.draw_line(a, b2, Color(1, 0.95, 0.9), L["w"] * 0.35)
	var orb: Texture2D = tex["b_orb"]
	for s in ebullets:
		var rr: float = s["r"] * 1.35
		n.draw_texture_rect(orb, Rect2(s["pos"] - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, s["color"])
		n.draw_circle(s["pos"], s["r"] * 0.38, Color(1, 0.97, 0.92))
	for b in pbullets:
		var p: Vector2 = b["pos"]
		var tx: Texture2D = tex.get("b_" + b["type"])
		if tx == null: continue
		var sc := 1.0
		var col := Color.WHITE
		if b["type"] == "flame":
			var k: float = clampf(b["age"] / 0.6, 0.0, 1.0)
			sc = b["r"] / 14.0
			col = Color(1, 1, 1, 1.0 - k)
		n.draw_set_transform(p, b["vel"].angle(), Vector2(sc, sc))
		n.draw_texture(tx, -tx.get_size() * 0.5, col)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for bo in bolts:
		var pts := PackedVector2Array()
		var a2: Vector2 = bo["a"]
		var b3: Vector2 = bo["b"]
		for i in 9:
			var q := a2.lerp(b3, i / 8.0)
			if i > 0 and i < 8:
				q += (b3 - a2).orthogonal().normalized() * randf_range(-16, 16)
			pts.append(q)
		n.draw_polyline(pts, Color(0.05, 0.0, 0.05, 0.7), 10.0)
		n.draw_polyline(pts, Color(0.65, 0.45, 1.0, 0.75), 6.0)
		n.draw_polyline(pts, Color.WHITE, 2.0)
	for k in pickups:
		var pos: Vector2 = k["pos"] + Vector2(0, sin(t * 4.0 + k["pos"].x * 0.01) * 4.0)
		var pulse := 1.0 + 0.08 * sin(t * 8.0)
		if k["kind"] == "H":
			n.draw_circle(pos, 22 * pulse, Color(0.6, 0.0, 0.05, 0.35))
			n.draw_circle(pos, 16, Color(0.08, 0.02, 0.03))
			n.draw_arc(pos, 16, 0, TAU, 24, Color(0.9, 0.85, 0.75), 2.0)
			n.draw_rect(Rect2(pos - Vector2(9, 3), Vector2(18, 6)), Color(0.9, 0.08, 0.1))
			n.draw_rect(Rect2(pos - Vector2(3, 9), Vector2(6, 18)), Color(0.9, 0.08, 0.1))
			continue
		var id: String = "helper" if k["kind"] == "D" else String(Data.WEAPONS[k["w"]]["id"])
		var glow: Color = Color(0.4, 0.6, 1.0) if k["kind"] == "D" else Data.WEAPONS[k["w"]]["color"]
		n.draw_circle(pos, 38 * pulse, Color(glow, 0.18))
		n.draw_arc(pos, 34 * pulse, 0, TAU, 32, Color(glow, 0.7), 2.5)
		var it: Texture2D = tex["i_" + id]
		n.draw_texture_rect(it, Rect2(pos - Vector2(30, 30), Vector2(60, 60)), false)
	if not player.is_empty() and state != "dead" and state != "done":
		var pp: Vector2 = player["pos"]
		if power_on[0] > 0.0:   # Aegis bubble
			n.draw_arc(pp, 95.0, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.75), 4.0)
			n.draw_circle(pp, 92.0, Color(0.3, 0.6, 1.0, 0.12))
		n.draw_circle(pp, player["r"], Color(1, 1, 1, 0.25))     # hitbox marker
		n.draw_circle(pp, 4.0, Color(1, 0.9, 0.6))
	if power_on[1] > 0.0:
		n.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.4, 0.2, 0.8, 0.08))


# =============================================================== HUD
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	red_overlay = ColorRect.new()
	red_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red_overlay.color = Color(1, 0, 0, 0)
	root.add_child(red_overlay)
	# top-left: HP + score
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.max_value = 100
	hp_bar.position = Vector2(20, 18)
	hp_bar.size = Vector2(260, 20)
	hp_bar.add_theme_stylebox_override("background", U.stylebox(Color(0.03, 0.02, 0.02, 0.85), Color(0.8, 0.74, 0.62), 2, 2))
	hp_bar.add_theme_stylebox_override("fill", U.stylebox(Color(0.72, 0.03, 0.06), Color(0.25, 0.0, 0.02), 2, 1))
	root.add_child(hp_bar)
	score_label = U.label("", 22, Color(0.95, 0.85, 0.6), true)
	score_label.position = Vector2(20, 42)
	root.add_child(score_label)
	level_label = U.label("", 16, Color(0.8, 0.75, 0.7))
	level_label.position = Vector2(20, 74)
	root.add_child(level_label)
	# top-centre: boss bar
	boss_name = U.label("", 26, Color(1, 0.8, 0.7), true)
	_place(boss_name, Control.PRESET_CENTER_TOP, Rect2(-300, 8, 600, 34))
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.visible = false
	root.add_child(boss_name)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	_place(boss_bar, Control.PRESET_CENTER_TOP, Rect2(-300, 46, 600, 16))
	boss_bar.add_theme_stylebox_override("background", U.stylebox(Color(0.1, 0.05, 0.06, 0.8), Color(0.6, 0.3, 0.2), 3, 2))
	boss_bar.add_theme_stylebox_override("fill", U.stylebox(Color(0.85, 0.1, 0.05), Color(0, 0, 0, 0), 3, 0))
	boss_bar.visible = false
	root.add_child(boss_bar)
	# centre banner
	banner = U.label("", 56, Color(0.95, 0.88, 0.75), true)
	_place(banner, Control.PRESET_CENTER, Rect2(-500, -170, 1000, 220))
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0
	root.add_child(banner)
	# bottom-left: current weapon (30 s timer) + helper dragon timer
	var wp := Panel.new()
	wp.add_theme_stylebox_override("panel", U.panel_style())
	_place(wp, Control.PRESET_BOTTOM_LEFT, Rect2(16, -96, 300, 80))
	wp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wp)
	weapon_icon = TextureRect.new()
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.position = Vector2(10, 10); weapon_icon.size = Vector2(60, 60)
	wp.add_child(weapon_icon)
	weapon_name = U.label("", 24, Color(0.95, 0.9, 0.82), true)
	weapon_name.position = Vector2(80, 6); weapon_name.size = Vector2(210, 30)
	wp.add_child(weapon_name)
	weapon_bar = U.timer_bar(Color(0.85, 0.1, 0.12))
	weapon_bar.max_value = ITEM_TIME
	weapon_bar.position = Vector2(80, 44); weapon_bar.size = Vector2(150, 14)
	wp.add_child(weapon_bar)
	weapon_secs = U.label("", 18, Color(0.95, 0.9, 0.82))
	weapon_secs.position = Vector2(238, 36); weapon_secs.size = Vector2(60, 26)
	wp.add_child(weapon_secs)
	helper_panel = Panel.new()
	helper_panel.add_theme_stylebox_override("panel", U.panel_style())
	_place(helper_panel, Control.PRESET_BOTTOM_LEFT, Rect2(326, -96, 200, 80))
	helper_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(helper_panel)
	var hi := TextureRect.new()
	hi.texture = load("res://game/items/item_helper.png")
	hi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hi.position = Vector2(8, 10); hi.size = Vector2(60, 60)
	helper_panel.add_child(hi)
	var hn := U.label("Sliver", 22, Color(0.7, 0.8, 1.0), true)
	hn.position = Vector2(76, 6)
	helper_panel.add_child(hn)
	helper_bar = U.timer_bar(Color(0.3, 0.5, 1.0))
	helper_bar.max_value = ITEM_TIME
	helper_bar.position = Vector2(76, 44); helper_bar.size = Vector2(70, 14)
	helper_panel.add_child(helper_bar)
	helper_secs = U.label("", 18, Color(0.85, 0.9, 1.0))
	helper_secs.position = Vector2(150, 36); helper_secs.size = Vector2(48, 26)
	helper_panel.add_child(helper_secs)
	# bottom-right: 4 power buttons (touch / mouse) — keys Z X C V
	for i in 4:
		var P: Dictionary = Data.POWERS[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(92, 92)
		_place(b, Control.PRESET_BOTTOM_RIGHT, Rect2(-(4 - i) * 102 - 10, -112, 92, 92))
		b.add_theme_font_override("font", U.title_font())
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(0.95, 0.9, 0.82))
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1))
		b.add_theme_color_override("font_outline_color", Color.BLACK)
		b.add_theme_constant_override("outline_size", 6)
		b.icon = load("res://game/ui/icons/pw_%s.png" % P["id"])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 52)
		var c: Color = P["color"]
		b.add_theme_stylebox_override("normal", U.stylebox(Color(0.04, 0.02, 0.03, 0.85), Color(0.75, 0.68, 0.58), 46, 3))
		b.add_theme_stylebox_override("hover", U.stylebox(Color(0.12, 0.02, 0.04, 0.9), c, 46, 3))
		b.add_theme_stylebox_override("pressed", U.stylebox(Color(0.5, 0.02, 0.06, 1), Color.WHITE, 46, 3))
		b.add_theme_stylebox_override("disabled", U.stylebox(Color(0.02, 0.02, 0.02, 0.85), Color(0.3, 0.06, 0.08), 46, 3))
		b.pressed.connect(use_power.bind(i))
		root.add_child(b)
		power_buttons.append(b)
	# pause
	var pause := U.button("II", 22, 56)
	_place(pause, Control.PRESET_TOP_RIGHT, Rect2(-76, 14, 56, 44))
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func(): pause_requested.emit())
	root.add_child(pause)
	mute_button = U.button("", 18, 150)
	_place(mute_button, Control.PRESET_TOP_RIGHT, Rect2(-236, 14, 150, 44))
	mute_button.focus_mode = Control.FOCUS_NONE
	mute_button.pressed.connect(func():
		var m := get_node_or_null("/root/Music")
		if m: m.cycle_volume())
	root.add_child(mute_button)
	hint_label = U.label("Move: WASD / arrows / mouse / drag  ·  Powers: Z X C V  ·  Grab items: weapons & Sliver last 30 s  ·  Music: M", 14, Color(0.75, 0.7, 0.65, 0.8))
	_place(hint_label, Control.PRESET_CENTER_TOP, Rect2(-330, 66, 660, 20))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint_label)


func _update_hud() -> void:
	if player.is_empty(): return
	hp_bar.value = player["hp"]
	score_label.text = "SCORE  %d" % score
	level_label.text = "Level %d/10 · %s" % [level + 1, Data.LEVELS[level]["name"]]
	var w: Dictionary = Data.WEAPONS[player["weapon"]]
	var powered: bool = player["weapon"] > 0 and weapon_time > 0.0
	weapon_name.text = ("%s  Lv%d" % [w["name"], player["wlv"]]) if powered else "Iron Bolt"
	weapon_name.add_theme_color_override("font_color", w["color"] if powered else Color(0.85, 0.8, 0.75))
	weapon_icon.texture = tex["i_" + String(w["id"])] if powered else tex["b_basic"]
	weapon_bar.visible = powered
	weapon_bar.value = weapon_time
	var low := fmod(t, 0.4) < 0.2
	weapon_secs.text = ("%ds" % ceili(weapon_time)) if powered else "basic"
	weapon_secs.add_theme_color_override("font_color", Color(1, 0.2, 0.2) if (powered and weapon_time < 5.0 and low) else Color(0.95, 0.9, 0.82))
	var hon := helper_time > 0.0
	helper_panel.modulate = Color(1, 1, 1, 1.0 if hon else 0.4)
	helper_bar.visible = hon
	helper_bar.value = helper_time
	helper_secs.text = ("%ds" % ceili(helper_time)) if hon else "—"
	helper_secs.add_theme_color_override("font_color", Color(1, 0.2, 0.2) if (hon and helper_time < 5.0 and low) else Color(0.85, 0.9, 1.0))
	var m := get_node_or_null("/root/Music")
	mute_button.text = m.label() if m else "Music"
	for i in 4:
		var P: Dictionary = Data.POWERS[i]
		var b: Button = power_buttons[i]
		b.disabled = power_cd[i] > 0.0
		b.text = ("%d" % ceili(power_cd[i])) if power_cd[i] > 0.0 else P["key"]
	if state == "boss" and not boss.is_empty():
		boss_bar.max_value = boss["max"]
		boss_bar.value = boss["hp"]
	elif state != "boss_dead":
		boss_bar.visible = state == "boss"
	red_overlay.color = Color(flash_color, clampf(flash, 0.0, 0.5))
	if player["hp"] < 30.0 and state != "dead":
		red_overlay.color.a = maxf(red_overlay.color.a, 0.12 + 0.08 * sin(t * 6.0))
	hint_label.visible = t < 12.0


func _banner(text: String, dur: float, color := Color(0.95, 0.88, 0.75), size := 56) -> void:
	if banner == null: return
	banner.text = text
	banner.add_theme_font_size_override("font_size", size)
	banner.add_theme_color_override("font_color", color)
	var tw := create_tween()
	banner.modulate.a = 1.0
	banner.scale = Vector2.ONE
	tw.tween_interval(dur)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


## Anchor a control to a preset corner and give it pixel offsets from that anchor.
func _place(c: Control, preset: int, r: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.position.x + r.size.x
	c.offset_bottom = r.position.y + r.size.y
