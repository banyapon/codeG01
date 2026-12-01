extends Control
## =====================================================================
##  main.gd  —  codeG01 Card Deck RPG (game flow + UI)
## =====================================================================
##  Structure (read top to bottom):
##    1. Constants & state       – run state (whole game) / battle state
##    2. _ready + UI building    – every node is created from code, so the
##                                 scene file stays tiny and easy to read
##    3. Run flow                – start run -> battle -> reward -> ... -> win
##    4. Battle: player turn     – draw, play cards, resolve effects
##    5. Battle: enemy turn      – enemies perform their telegraphed intent
##    6. UI refresh & helpers    – redraw labels, hand, effects
##  All card / enemy CONTENT lives in game_data.gd.
## =====================================================================

const GameData = preload("res://scripts/game_data.gd")

# ---------------------------------------------------------------- 1. constants
const STARTING_HP := 60
const ENERGY_PER_TURN := 3
const HAND_SIZE := 5          # cards drawn at the start of each turn
const MAX_HAND := 10          # extra draws beyond this go to discard
const REST_HEAL := 8          # HP restored after every won battle

const TYPE_COLORS := {
	"attack": Color(0.62, 0.20, 0.20),
	"skill": Color(0.18, 0.38, 0.62),
	"power": Color(0.55, 0.42, 0.12),
}

# ---------------------------------------------------------------- run state
var battle_index := 0                 # which encounter (0..ENCOUNTERS.size()-1)
var deck: Array[String] = []          # master deck (card ids), grows with rewards
var player_max_hp := STARTING_HP
var player_hp := STARTING_HP

# ---------------------------------------------------------------- battle state
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var exhaust_pile: Array[String] = []
var hand: Array[String] = []
var energy := 0
var player_block := 0
var player_strength := 0
var enemies: Array[Dictionary] = []   # runtime copy of each enemy
var target_index := 0                 # which enemy single-target attacks hit
var turn := 0
var busy := false                     # true while animations / enemy turn run

# ---------------------------------------------------------------- UI nodes
var title_label: Label
var deck_label: Label
var enemy_row: HBoxContainer
var enemy_views: Array[Dictionary] = []
var player_hp_bar: ProgressBar
var player_hp_label: Label
var player_stats_label: Label
var player_panel: PanelContainer
var energy_label: Label
var draw_label: Label
var discard_label: Label
var hint_label: Label
var hand_row: HBoxContainer
var end_turn_button: Button
var log_label: RichTextLabel
var overlay: ColorRect
var overlay_box: VBoxContainer


# =============================================================== 2. UI BUILD
func _ready() -> void:
	randomize()
	_build_ui()
	_show_title_screen()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# --- top bar ---
	title_label = _label("codeG01", 22, Color.WHITE)
	title_label.position = Vector2(20, 14)
	add_child(title_label)
	deck_label = _label("", 16, Color(0.75, 0.8, 0.9))
	deck_label.position = Vector2(900, 18)
	deck_label.size = Vector2(360, 24)
	deck_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(deck_label)

	# --- player panel (left) ---
	player_panel = _panel(Color(0.13, 0.15, 0.2), Color(0.35, 0.55, 0.85))
	player_panel.position = Vector2(20, 60)
	player_panel.size = Vector2(250, 250)
	add_child(player_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	player_panel.add_child(pv)
	pv.add_child(_label("HERO", 24, Color(0.6, 0.8, 1.0)))
	var avatar := ColorRect.new()  # placeholder "art": a simple shape
	avatar.color = Color(0.25, 0.45, 0.8)
	avatar.custom_minimum_size = Vector2(60, 60)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(avatar)
	player_hp_bar = _hp_bar(Color(0.8, 0.2, 0.25))
	pv.add_child(player_hp_bar)
	player_hp_label = _label("", 18, Color.WHITE)
	pv.add_child(player_hp_label)
	player_stats_label = _label("", 16, Color(0.85, 0.85, 0.85))
	pv.add_child(player_stats_label)

	# --- enemy row (centre) ---
	enemy_row = HBoxContainer.new()
	enemy_row.position = Vector2(290, 60)
	enemy_row.size = Vector2(740, 260)
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 30)
	add_child(enemy_row)

	# --- battle log (right) ---
	var log_panel := _panel(Color(0.1, 0.11, 0.15), Color(0.25, 0.27, 0.33))
	log_panel.position = Vector2(1045, 60)
	log_panel.size = Vector2(215, 260)
	add_child(log_panel)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.custom_minimum_size = Vector2(195, 240)
	log_label.add_theme_font_size_override("normal_font_size", 13)
	log_label.add_theme_font_size_override("bold_font_size", 13)
	log_panel.add_child(log_label)

	# --- hint line (middle) ---
	hint_label = _label("", 16, Color(0.8, 0.82, 0.6))
	hint_label.position = Vector2(290, 335)
	hint_label.size = Vector2(740, 30)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint_label)

	# --- energy + draw pile (bottom left) ---
	energy_label = _label("", 40, Color(1.0, 0.85, 0.3))
	energy_label.position = Vector2(30, 470)
	energy_label.size = Vector2(130, 60)
	energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(energy_label)
	var en_caption := _label("ENERGY", 14, Color(1.0, 0.85, 0.3))
	en_caption.position = Vector2(30, 530)
	en_caption.size = Vector2(130, 20)
	en_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(en_caption)
	draw_label = _label("", 16, Color(0.8, 0.85, 0.95))
	draw_label.position = Vector2(30, 600)
	draw_label.size = Vector2(130, 60)
	draw_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(draw_label)

	# --- hand (bottom centre) ---
	hand_row = HBoxContainer.new()
	hand_row.position = Vector2(170, 380)
	hand_row.size = Vector2(930, 330)
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 10)
	add_child(hand_row)

	# --- end turn + discard (bottom right) ---
	end_turn_button = Button.new()
	end_turn_button.text = "END TURN"
	end_turn_button.position = Vector2(1110, 500)
	end_turn_button.size = Vector2(150, 60)
	end_turn_button.add_theme_font_size_override("font_size", 20)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_button)
	discard_label = _label("", 16, Color(0.8, 0.85, 0.95))
	discard_label.position = Vector2(1110, 600)
	discard_label.size = Vector2(150, 60)
	discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(discard_label)

	# --- full-screen overlay used for title / reward / win / lose ---
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.82)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	overlay_box = VBoxContainer.new()
	overlay_box.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay_box.add_theme_constant_override("separation", 18)
	center.add_child(overlay_box)


# =============================================================== 3. RUN FLOW
func _show_title_screen() -> void:
	_open_overlay()
	overlay_box.add_child(_center_label("codeG01", 56, Color(1.0, 0.85, 0.3)))
	overlay_box.add_child(_center_label("Card Deck RPG  —  Turn-based Prototype", 24, Color.WHITE))
	overlay_box.add_child(_center_label(
		"Win 3 battles. Click a card to play it, click an enemy to target it.\n" +
		"Each card costs Energy. Watch the enemy INTENT above their heads!", 16, Color(0.8, 0.8, 0.85)))
	overlay_box.add_child(_overlay_button("START RUN", _start_run))


func _start_run() -> void:
	deck.clear()
	for id in GameData.STARTER_DECK:
		deck.append(id)
	player_max_hp = STARTING_HP
	player_hp = STARTING_HP
	battle_index = 0
	log_label.clear()
	_start_battle()


func _start_battle() -> void:
	_close_overlay()
	# Fresh piles: shuffle a COPY of the master deck into the draw pile.
	draw_pile = deck.duplicate()
	draw_pile.shuffle()
	discard_pile.clear()
	exhaust_pile.clear()
	hand.clear()
	player_block = 0
	player_strength = 0
	turn = 0
	target_index = 0
	# Create runtime enemy dictionaries from the data definitions.
	enemies.clear()
	for enemy_id in GameData.ENCOUNTERS[battle_index]:
		var def: Dictionary = GameData.ENEMIES[enemy_id]
		enemies.append({
			"name": def["name"], "hp": def["hp"], "max_hp": def["hp"],
			"block": 0, "strength": 0, "color": def["color"],
			"pattern": def["pattern"], "intent_i": 0,
		})
	_build_enemy_views()
	_log("[color=yellow]— Battle %d/%d —[/color]" % [battle_index + 1, GameData.ENCOUNTERS.size()])
	_start_player_turn()


func _on_battle_won() -> void:
	busy = true
	_log("[color=lime]Victory![/color]")
	await get_tree().create_timer(0.7).timeout
	if battle_index >= GameData.ENCOUNTERS.size() - 1:
		_show_end_screen(true)
	else:
		player_hp = mini(player_max_hp, player_hp + REST_HEAL)
		_show_reward_screen()


func _show_reward_screen() -> void:
	_open_overlay()
	overlay_box.add_child(_center_label("VICTORY!", 44, Color(0.5, 1.0, 0.5)))
	overlay_box.add_child(_center_label("You rest and recover %d HP  (HP %d/%d)" % [REST_HEAL, player_hp, player_max_hp], 18, Color.WHITE))
	overlay_box.add_child(_center_label("Choose a card to add to your deck:", 20, Color(1.0, 0.85, 0.3)))
	# Pick 3 different random cards from the reward pool.
	var pool: Array = GameData.REWARD_POOL.duplicate()
	pool.shuffle()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	overlay_box.add_child(row)
	for i in 3:
		var id: String = pool[i]
		var card := _make_card(id, true)
		card.pressed.connect(_on_reward_chosen.bind(id))
		row.add_child(card)
	overlay_box.add_child(_overlay_button("Skip", _on_reward_chosen.bind("")))


func _on_reward_chosen(card_id: String) -> void:
	if card_id != "":
		deck.append(card_id)
		_log("Added [b]%s[/b] to deck." % GameData.CARDS[card_id]["name"])
	battle_index += 1
	_start_battle()


func _show_end_screen(won: bool) -> void:
	busy = true
	_open_overlay()
	if won:
		overlay_box.add_child(_center_label("YOU WIN!", 56, Color(0.5, 1.0, 0.5)))
		overlay_box.add_child(_center_label("The Orc Warlord is defeated. Final deck: %d cards." % deck.size(), 20, Color.WHITE))
	else:
		overlay_box.add_child(_center_label("DEFEAT", 56, Color(1.0, 0.35, 0.35)))
		overlay_box.add_child(_center_label("You fell in battle %d. Try a different strategy!" % (battle_index + 1), 20, Color.WHITE))
	overlay_box.add_child(_overlay_button("RESTART", _start_run))


# ===================================================== 4. PLAYER TURN & CARDS
func _start_player_turn() -> void:
	turn += 1
	player_block = 0          # Block only lasts one round
	energy = ENERGY_PER_TURN
	_draw_cards(HAND_SIZE)
	busy = false
	_log("Turn %d" % turn)
	_refresh_ui()


## Draw n cards. When the draw pile is empty, shuffle the discard pile into it.
func _draw_cards(n: int) -> void:
	for i in n:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			draw_pile = discard_pile.duplicate()
			draw_pile.shuffle()
			discard_pile.clear()
			_log("[i]Reshuffled discard into draw pile.[/i]")
		var id: String = draw_pile.pop_back()
		if hand.size() >= MAX_HAND:
			discard_pile.append(id)
		else:
			hand.append(id)


func _on_card_pressed(hand_pos: int) -> void:
	if busy or hand_pos >= hand.size():
		return
	var id: String = hand[hand_pos]
	var card: Dictionary = GameData.CARDS[id]
	if card["cost"] > energy:
		_set_hint("Not enough energy!", Color(1, 0.4, 0.4))
		return
	energy -= card["cost"]
	hand.remove_at(hand_pos)
	_log("Played [b]%s[/b]" % card["name"])
	_apply_effects(card)
	# Where does the card go after it is played?
	if card.get("exhaust", false):
		exhaust_pile.append(id)
	else:
		discard_pile.append(id)
	_refresh_ui()
	if _all_enemies_dead():
		_on_battle_won()


## The heart of the data-driven system: every card is just a list of effects.
func _apply_effects(card: Dictionary) -> void:
	for effect in card["effects"]:
		var amount: int = effect.get("amount", 0)
		match effect["type"]:
			"damage":
				for h in effect.get("hits", 1):
					var t := _current_target()
					if t < 0:
						break
					_damage_enemy(t, amount + player_strength)
			"damage_all":
				for i in enemies.size():
					if enemies[i]["hp"] > 0:
						_damage_enemy(i, amount + player_strength)
			"block":
				player_block += amount
				_float_text(player_panel, "+%d Block" % amount, Color(0.5, 0.75, 1.0))
			"heal":
				player_hp = mini(player_max_hp, player_hp + amount)
				_float_text(player_panel, "+%d HP" % amount, Color(0.4, 1.0, 0.5))
			"strength":
				player_strength += amount
				_float_text(player_panel, "+%d STR" % amount, Color(1.0, 0.8, 0.3))
			"draw":
				_draw_cards(amount)
			"energy":
				energy += amount
			_:
				push_warning("Unknown effect type: %s" % effect["type"])


## Returns the index of the selected enemy, or the first living one (-1 if none).
func _current_target() -> int:
	if target_index < enemies.size() and enemies[target_index]["hp"] > 0:
		return target_index
	for i in enemies.size():
		if enemies[i]["hp"] > 0:
			target_index = i
			return i
	return -1


func _damage_enemy(i: int, dmg: int) -> void:
	var e: Dictionary = enemies[i]
	var blocked := mini(e["block"], dmg)
	e["block"] -= blocked
	var through := dmg - blocked
	e["hp"] = maxi(0, e["hp"] - through)
	_float_text(enemy_views[i]["panel"], "-%d" % through if through > 0 else "Blocked", Color(1, 0.4, 0.4))
	_shake(enemy_views[i]["panel"])
	if e["hp"] == 0:
		_log("%s is defeated!" % e["name"])


func _damage_player(dmg: int) -> void:
	var blocked := mini(player_block, dmg)
	player_block -= blocked
	var through := dmg - blocked
	player_hp = maxi(0, player_hp - through)
	_float_text(player_panel, "-%d" % through if through > 0 else "Blocked", Color(1, 0.4, 0.4))
	_shake(player_panel)


func _all_enemies_dead() -> bool:
	for e in enemies:
		if e["hp"] > 0:
			return false
	return true


func _on_end_turn_pressed() -> void:
	if busy:
		return
	busy = true
	# Discard the whole hand at end of turn.
	discard_pile.append_array(hand)
	hand.clear()
	_refresh_ui()
	await _enemy_turn()
	if player_hp <= 0:
		_show_end_screen(false)
	else:
		_start_player_turn()


func _on_enemy_clicked(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if enemies[i]["hp"] > 0:
			target_index = i
			_refresh_ui()


# =============================================================== 5. ENEMY TURN
func _enemy_turn() -> void:
	_set_hint("Enemy turn...", Color(1, 0.6, 0.5))
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		if e["hp"] <= 0:
			continue
		e["block"] = 0   # enemy Block expires at the start of its own turn
		await get_tree().create_timer(0.45).timeout
		var intent: Dictionary = e["pattern"][e["intent_i"]]
		match intent["type"]:
			"attack":
				for h in intent.get("hits", 1):
					_damage_player(intent["amount"] + e["strength"])
				_log("%s attacks!" % e["name"])
			"block":
				e["block"] += intent["amount"]
				_float_text(enemy_views[i]["panel"], "+%d Block" % intent["amount"], Color(0.5, 0.75, 1.0))
				_log("%s defends." % e["name"])
			"buff":
				e["strength"] += intent["amount"]
				_float_text(enemy_views[i]["panel"], "+%d STR" % intent["amount"], Color(1.0, 0.8, 0.3))
				_log("%s grows stronger!" % e["name"])
		# Advance to the next intent in the pattern (loops forever).
		e["intent_i"] = (e["intent_i"] + 1) % e["pattern"].size()
		_refresh_ui()
		if player_hp <= 0:
			return
	await get_tree().create_timer(0.35).timeout


## Human-readable intent text (shown BEFORE the enemy acts = telegraph).
func _intent_text(e: Dictionary) -> Array:
	var intent: Dictionary = e["pattern"][e["intent_i"]]
	match intent["type"]:
		"attack":
			var dmg: int = intent["amount"] + e["strength"]
			var hits: int = intent.get("hits", 1)
			return ["ATTACK %d" % dmg if hits == 1 else "ATTACK %dx%d" % [dmg, hits], Color(1, 0.45, 0.4)]
		"block":
			return ["DEFEND %d" % intent["amount"], Color(0.5, 0.75, 1.0)]
		"buff":
			return ["BUFF +%d STR" % intent["amount"], Color(1.0, 0.8, 0.3)]
	return ["?", Color.WHITE]


# ========================================================= 6. UI REFRESH
func _build_enemy_views() -> void:
	for c in enemy_row.get_children():
		c.queue_free()
	enemy_views.clear()
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		var panel := _panel(Color(0.14, 0.12, 0.14), Color(0.3, 0.3, 0.35))
		panel.custom_minimum_size = Vector2(220, 250)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_enemy_clicked.bind(i))
		enemy_row.add_child(panel)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(v)
		var intent := _center_label("", 18, Color.WHITE)
		v.add_child(intent)
		var body := ColorRect.new()   # placeholder enemy "art"
		body.color = e["color"]
		body.custom_minimum_size = Vector2(90, 90) if e["max_hp"] < 50 else Vector2(120, 100)
		body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(body)
		v.add_child(_center_label(e["name"], 18, Color.WHITE))
		var bar := _hp_bar(Color(0.75, 0.2, 0.2))
		v.add_child(bar)
		var stats := _center_label("", 15, Color(0.85, 0.85, 0.85))
		v.add_child(stats)
		enemy_views.append({"panel": panel, "intent": intent, "bar": bar, "stats": stats})


func _refresh_ui() -> void:
	title_label.text = "codeG01  ·  Battle %d/%d  ·  Turn %d" % [battle_index + 1, GameData.ENCOUNTERS.size(), turn]
	deck_label.text = "Deck: %d cards" % deck.size()
	# player
	player_hp_bar.max_value = player_max_hp
	player_hp_bar.value = player_hp
	player_hp_label.text = "HP  %d / %d" % [player_hp, player_max_hp]
	player_stats_label.text = "Block: %d\nStrength: %d" % [player_block, player_strength]
	energy_label.text = "%d / %d" % [energy, ENERGY_PER_TURN]
	draw_label.text = "Draw pile\n%d" % draw_pile.size()
	discard_label.text = "Discard %d\nExhaust %d" % [discard_pile.size(), exhaust_pile.size()]
	end_turn_button.disabled = busy
	# enemies
	var t := _current_target()
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		var view: Dictionary = enemy_views[i]
		var alive: bool = e["hp"] > 0
		view["bar"].max_value = e["max_hp"]
		view["bar"].value = e["hp"]
		view["stats"].text = "HP %d/%d   Block %d   STR %d" % [e["hp"], e["max_hp"], e["block"], e["strength"]] if alive else "DEFEATED"
		if alive:
			var it: Array = _intent_text(e)
			view["intent"].text = "Intent: " + it[0]
			view["intent"].add_theme_color_override("font_color", it[1])
		else:
			view["intent"].text = ""
		view["panel"].modulate = Color(1, 1, 1, 1) if alive else Color(1, 1, 1, 0.35)
		var border := Color(1.0, 0.85, 0.3) if (i == t and alive) else Color(0.3, 0.3, 0.35)
		(view["panel"].get_theme_stylebox("panel") as StyleBoxFlat).border_color = border
	# hand
	for c in hand_row.get_children():
		c.queue_free()
	for i in hand.size():
		var card := _make_card(hand[i], not busy and GameData.CARDS[hand[i]]["cost"] <= energy)
		card.pressed.connect(_on_card_pressed.bind(i))
		hand_row.add_child(card)
	if not busy:
		_set_hint("Click a card to play it  ·  click an enemy to target  ·  gold border = target", Color(0.8, 0.82, 0.6))


## Builds a clickable card widget from its data.
func _make_card(id: String, playable: bool) -> Button:
	var data: Dictionary = GameData.CARDS[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(140, 200)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.focus_mode = Control.FOCUS_NONE
	var col: Color = TYPE_COLORS[data["type"]]
	var normal := _stylebox(col.darkened(0.25), col.lightened(0.4))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", _stylebox(col, Color(1.0, 0.9, 0.4)))
	b.add_theme_stylebox_override("pressed", _stylebox(col.lightened(0.15), Color.WHITE))
	b.add_theme_stylebox_override("disabled", normal)
	if not playable:
		b.modulate = Color(0.6, 0.6, 0.6)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8; v.offset_right = -8; v.offset_top = 6; v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var cost := _label("%d" % data["cost"], 26, Color(1.0, 0.9, 0.35))
	v.add_child(cost)
	var name_l := _center_label(data["name"], 18, Color.WHITE)
	v.add_child(name_l)
	v.add_child(_center_label(String(data["type"]).to_upper(), 12, Color(0.85, 0.85, 0.85)))
	var desc := _center_label(data["desc"], 14, Color(0.95, 0.95, 0.95))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(desc)
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Small hover "lift" for juice.
	b.mouse_entered.connect(func(): b.pivot_offset = b.size / 2; b.scale = Vector2(1.07, 1.07); b.z_index = 1)
	b.mouse_exited.connect(func(): b.scale = Vector2.ONE; b.z_index = 0)
	return b


# --------------------------------------------------------------- helpers
func _open_overlay() -> void:
	for c in overlay_box.get_children():
		c.queue_free()
	overlay.visible = true


func _close_overlay() -> void:
	overlay.visible = false


func _log(text: String) -> void:
	log_label.append_text(text + "\n")


func _set_hint(text: String, color: Color) -> void:
	hint_label.text = text
	hint_label.add_theme_color_override("font_color", color)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _center_label(text: String, font_size: int, color: Color) -> Label:
	var l := _label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _overlay_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(callback)
	return b


func _stylebox(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(10)
	return s


func _panel(bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _stylebox(bg, border))
	return p


func _hp_bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(180, 18)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.2, 0.2, 0.22)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


## Floating combat text that rises and fades out.
func _float_text(target: Control, text: String, color: Color) -> void:
	var l := _label(text, 26, color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 10
	add_child(l)
	l.global_position = target.global_position + Vector2(target.size.x / 2 - 30 + randf_range(-20, 20), 40)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## Quick horizontal shake used when something takes a hit.
func _shake(target: Control) -> void:
	var tw := create_tween()
	for k in 4:
		tw.tween_property(target, "self_modulate", Color(1.6, 0.6, 0.6) if k % 2 == 0 else Color.WHITE, 0.05)
