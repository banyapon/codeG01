extends SceneTree
## Headless smoke test: a dumb bot plays the whole run.
## Run:  godot --headless --path . --script res://tests/autoplay.gd
## Exits with code 0 if the game ran without script errors (win or lose).

var main: Node

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main._start_run()
	var steps := 0
	while steps < 400:
		steps += 1
		await create_timer(0.05).timeout
		if main.overlay.visible:
			# reward screen -> take the first offered card; end screen -> stop
			if main.player_hp <= 0 or (main.battle_index >= 2 and main._all_enemies_dead()):
				break
			main._on_reward_chosen(main.GameData.REWARD_POOL[steps % 5])
			continue
		if main.busy:
			continue
		var played := false
		for i in main.hand.size():
			var id: String = main.hand[i]
			if main.GameData.CARDS[id]["cost"] <= main.energy:
				main._on_card_pressed(i)
				played = true
				break
		if not played and not main.busy:
			main._on_end_turn_pressed()
	var won: bool = main.player_hp > 0 and main._all_enemies_dead() and main.battle_index >= 2
	print("AUTOPLAY RESULT: battle=%d hp=%d won=%s deck=%d steps=%d" % [main.battle_index + 1, main.player_hp, won, main.deck.size(), steps])
	quit(0)
