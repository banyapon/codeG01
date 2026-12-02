extends Node
## =====================================================================
##  main.gd — Dragon Warrior II : Betrayal (codeG01) screen flow
##  title -> (cutscene) -> level -> result -> next level ... -> ending
##  Progress is saved by the Save autoload (user:// -> IndexedDB on web).
## =====================================================================

const Data = preload("res://scripts/data.gd")
const U = preload("res://scripts/util.gd")
const Game = preload("res://scripts/game.gd")
const Cutscene = preload("res://scripts/cutscene.gd")

var screen: Node          # current screen (title / cutscene / game / result)
var pause_layer: CanvasLayer
var current_level := 0
var music_button: Button


func _ready() -> void:
	get_tree().root.min_size = Vector2i(640, 360)
	show_title()
	var args := OS.get_cmdline_user_args()
	if "--shots" in args:
		_shots(args[args.find("--shots") + 1])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			toggle_fullscreen()
		elif event.physical_keycode == KEY_M:
			Music.cycle_volume()
			if music_button: music_button.text = Music.label()


func _clear() -> void:
	get_tree().paused = false
	if pause_layer:
		pause_layer.queue_free()
		pause_layer = null
	if screen:
		screen.queue_free()
		screen = null


func toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(!document.fullscreenElement){document.documentElement.requestFullscreen().then(function(){if(screen.orientation&&screen.orientation.lock){screen.orientation.lock('landscape').catch(function(){});}}).catch(function(){});}else{document.exitFullscreen();}", true)
	else:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


# =============================================================== TITLE
func show_title() -> void:
	_clear()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = root
	add_child(root)
	var art := TextureRect.new()
	art.texture = load("res://game/ui/keyart.webp")
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(art)
	# slow breathing zoom on the key art
	art.pivot_offset = root.get_viewport_rect().size / 2
	var tw := art.create_tween().set_loops()
	tw.tween_property(art, "scale", Vector2(1.06, 1.06), 12.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(art, "scale", Vector2.ONE, 12.0).set_trans(Tween.TRANS_SINE)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.01, 0.06, 0.3)
	root.add_child(shade)
	_embers(root)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	box.offset_left = 70; box.offset_top = -320; box.offset_right = 760; box.offset_bottom = 320#; box.offset_bottom = 300
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	box.add_child(U.label("codeG01", 26, Color(0.85, 0.65, 0.3), true))
	var title := U.label("Dragon Warrior II", 92, Color(0.93, 0.87, 0.74), true)
	title.add_theme_color_override("font_shadow_color", Color(0.6, 0.0, 0.05, 0.9))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("outline_size", 14)
	box.add_child(title)
	var sub := U.label(": Betrayal", 64, Color(0.9, 0.25, 0.25), true)
	sub.add_theme_constant_override("outline_size", 10)
	box.add_child(sub)
	box.add_child(U.label("Branded a traitor. Ten abominations. One name to reclaim.", 20))
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 14); box.add_child(gap)
	if Save.has_progress():
		var cont := U.button("Continue  ·  Level %d" % Save.unlocked, 30)
		cont.pressed.connect(start_level.bind(Save.unlocked - 1))
		box.add_child(cont)
		cont.grab_focus.call_deferred()
	var new_game := U.button("New Game", 30)
	new_game.pressed.connect(start_level.bind(0))
	box.add_child(new_game)
	var sel := U.button("Level Select", 30)
	sel.pressed.connect(show_level_select)
	box.add_child(sel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var fs := U.button("Fullscreen", 22, 150)
	fs.pressed.connect(toggle_fullscreen)
	row.add_child(fs)
	music_button = U.button(Music.label(), 22, 170)
	music_button.pressed.connect(func():
		Music.cycle_volume()
		music_button.text = Music.label())
	row.add_child(music_button)
	var cr := U.button("Credits", 22, 130)
	cr.pressed.connect(show_credits)
	row.add_child(cr)
	Music.play("title")
	var credit := U.label("Art: AI-generated · Music: CC0, OpenGameArt.org · Fonts: Pirata One & Crimson Text (OFL) · by Banyapon Poolsawas", 15, Color(0.75, 0.7, 0.65))
	credit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	credit.offset_left = 20; credit.offset_top = -30; credit.offset_right = 900; credit.offset_bottom = -8
	root.add_child(credit)


func _embers(parent: Control) -> void:
	var p := CPUParticles2D.new()
	var vsz := parent.get_viewport_rect().size
	p.position = Vector2(vsz.x * 0.5, vsz.y + 20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vsz.x * 0.6, 10)
	p.amount = 70
	p.lifetime = 7.0
	p.direction = Vector2(0.2, -1)
	p.spread = 20
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 30
	p.initial_velocity_max = 90
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	p.color = Color(1.0, 0.35, 0.2, 0.8)
	p.preprocess = 7.0
	parent.add_child(p)


# =============================================================== CREDITS
const MUSIC_CREDITS := [
	["Title / menu", "Dark Shrine Loop", "qubodup", "https://opengameart.org/content/dark-shrine-loop"],
	["Cutscenes", "Evil Approach", "nene", "https://opengameart.org/content/evil-approach"],
	["Levels 1, 3, 5, 7, 9", "Determined Pursuit (epic orchestra loop)", "Emma_MA", "https://opengameart.org/content/determined-pursuit-epic-orchestra-loop"],
	["Levels 2, 4, 6, 8, 10", "Battle Theme A", "cynicmusic", "https://opengameart.org/content/battle-theme-a"],
	["Boss fights", "Boss Battle #9 [Metal]", "nene", "https://opengameart.org/content/boss-battle-9-metal"],
]

func show_credits() -> void:
	_clear()
	music_button = null
	var root := ColorRect.new()
	root.color = Color(0.02, 0.01, 0.01)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = root
	add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	center.add_child(v)
	var head := U.label("Credits", 64, Color(0.93, 0.87, 0.74), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	v.add_child(U.label("Music — all tracks CC0 (public domain) from OpenGameArt.org", 22, Color(0.85, 0.15, 0.15)))
	for c in MUSIC_CREDITS:
		v.add_child(U.label("%s:  \"%s\" by %s" % [c[0], c[1], c[2]], 20))
		v.add_child(U.label("      " + c[3], 15, Color(0.65, 0.6, 0.55)))
	v.add_child(U.label("Fonts: Pirata One & Crimson Text (SIL Open Font License 1.1)", 20))
	v.add_child(U.label("Art: AI-generated from the author's prompts · Game: Banyapon Poolsawas (codeG01)", 20))
	var back := U.button("Back", 24, 200)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(show_title)
	v.add_child(back)
	back.grab_focus.call_deferred()


# =============================================================== LEVEL SELECT
func show_level_select() -> void:
	_clear()
	music_button = null
	Music.play("title")
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = root
	add_child(root)
	var bg := TextureRect.new()
	bg.texture = load("res://game/cutscenes/cut04.webp")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.35, 0.3, 0.3)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	var head := U.label("Choose Your Hunt", 56, Color(0.93, 0.87, 0.74), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for i in 10:
		var L: Dictionary = Data.LEVELS[i]
		var open := i < Save.unlocked
		var best := int(Save.best.get(i, 0))
		var b := U.button(("%d · %s" % [i + 1, L["name"]]) + (("   best %d" % best) if best > 0 else "") if open else "%d · — sealed —" % (i + 1), 22, 440)
		b.disabled = not open
		b.pressed.connect(start_level.bind(i))
		grid.add_child(b)
	var back := U.button("Back", 24, 200)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(show_title)
	v.add_child(back)


# =============================================================== FLOW
func start_level(i: int, with_cutscene := true) -> void:
	current_level = i
	var key := "before_%d" % i
	if with_cutscene and Data.CUTSCENES.has(key):
		play_cutscene(Data.CUTSCENES[key], start_level.bind(i, false))
		return
	_clear()
	music_button = null
	var g := Game.new()
	g.setup(i)
	g.level_finished.connect(_on_level_finished)
	g.pause_requested.connect(_pause)
	screen = g
	add_child(g)


func play_cutscene(panels: Array, then: Callable) -> void:
	_clear()
	music_button = null
	Music.play("cutscene")
	var c := Cutscene.new()
	c.setup(panels)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.finished.connect(then, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	screen = c
	add_child(c)


func _on_level_finished(won: bool, score: int) -> void:
	if won:
		Save.level_cleared(current_level, score)
		if current_level == 9:
			play_cutscene(Data.CUTSCENES["ending"], _show_result.bind(true, score, true))
			return
	_show_result(won, score)


func _show_result(won: bool, score: int, ending := false) -> void:
	_clear()
	music_button = null
	Music.play("title")
	var root := ColorRect.new()
	root.color = Color(0.04, 0.0, 0.02, 1)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = root
	add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	var t := "THE END" if ending else ("Abomination Slain" if won else "You Have Fallen")
	var head := U.label(t, 72, Color(0.95, 0.25, 0.2) if not won else Color(0.93, 0.87, 0.74), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var info := U.label("Level %d · %s\nScore %d   ·   Best %d" % [current_level + 1, Data.LEVELS[current_level]["name"], score, int(Save.best.get(current_level, 0))], 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	if won and not ending:
		var nb := U.button("Next Level  »", 30)
		nb.pressed.connect(start_level.bind(current_level + 1))
		v.add_child(nb)
		nb.grab_focus.call_deferred()
	elif not won:
		var rb := U.button("Retry", 30)
		rb.pressed.connect(start_level.bind(current_level, false))
		v.add_child(rb)
		rb.grab_focus.call_deferred()
	var tb := U.button("Title", 26)
	tb.pressed.connect(show_title)
	v.add_child(tb)


func _pause() -> void:
	if pause_layer: return
	get_tree().paused = true
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 20
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)
	v.add_child(U.label("Paused", 64, Color(0.93, 0.87, 0.74), true))
	var r := U.button("Resume", 28)
	r.pressed.connect(func():
		get_tree().paused = false
		pause_layer.queue_free()
		pause_layer = null)
	v.add_child(r)
	var q := U.button("Quit to Title", 28)
	q.pressed.connect(show_title)
	v.add_child(q)


# --------------------------------------------------------------- dev: screenshots
## godot --path . -- --shots /some/dir   (needs a display; used to make README images)
func _shots(dir: String) -> void:
	var snap := func(name: String):
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))
	await get_tree().create_timer(1.5).timeout
	await snap.call("00_title")
	var seen := {}
	for key in ["before_0", "before_1", "before_3", "before_6", "before_9", "ending"]:
		for pi in Data.CUTSCENES[key].size():
			var id: String = Data.CUTSCENES[key][pi][0]
			if seen.has(id): continue
			seen[id] = true
			play_cutscene([Data.CUTSCENES[key][pi]], show_title)
			await get_tree().create_timer(1.2).timeout
			screen.advance()
			await snap.call("cs_" + id)
	# gameplay with the basic shot only
	start_level(0, false)
	var g = screen
	g.god = true; g.manual = true; g.bot = true
	g.item_t = 999.0
	await get_tree().process_frame
	for i in 60 * 4: g.simulate(1.0 / 60.0)
	await snap.call("10_gameplay_basic")
	# powered weapon + helper: force pickups, then fight
	start_level(2, false)
	g = screen
	g.god = true; g.manual = true; g.bot = true
	g.item_t = 999.0
	await get_tree().process_frame
	g.drops_enabled = false
	for i in 60 * 8: g.simulate(1.0 / 60.0)
	g._take_item({"kind": "W", "w": 3, "pos": Vector2.ZERO})
	g._take_item({"kind": "W", "w": 3, "pos": Vector2.ZERO})
	g._take_item({"kind": "D", "w": 0, "pos": Vector2.ZERO})
	for i in 60 * 3: g.simulate(1.0 / 60.0)
	g.drops_enabled = true
	g.item_count = 0
	# show some items drifting in
	g._drop_item(Vector2(g.vs.x - 260, 200)); g._drop_item(Vector2(g.vs.x - 180, 470))
	g.pickups.append({"pos": Vector2(g.vs.x - 340, 330), "kind": "H", "w": 0, "age": 0.0})
	g.simulate(1.0 / 60.0)
	await snap.call("11_gameplay_powered_helper")
	start_level(5, false)
	g = screen
	g.god = true; g.manual = true; g.bot = true
	await get_tree().process_frame
	g.t = 999.0
	g._take_item({"kind": "W", "w": 2, "pos": Vector2.ZERO})
	g._take_item({"kind": "D", "w": 0, "pos": Vector2.ZERO})
	for i in 60 * 9: g.simulate(1.0 / 60.0)
	await snap.call("12_boss")
	for lv in [4, 7, 9]:
		start_level(lv, false)
		g = screen
		g.god = true; g.manual = true; g.bot = true
		await get_tree().process_frame
		for i in 60 * 12: g.simulate(1.0 / 60.0)
		await snap.call("15_gameplay_level%02d" % (lv + 1))
	start_level(9, false)
	g = screen
	g.god = true; g.manual = true; g.bot = true
	await get_tree().process_frame
	g.t = 999.0
	for i in 60 * 9: g.simulate(1.0 / 60.0)
	await snap.call("16_boss10")
	show_level_select()
	await snap.call("13_level_select")
	show_credits()
	await snap.call("14_credits")
	get_tree().quit()
