extends Node
## Autoload "Save": level progress + best scores.
## On the web, user:// is stored in the browser's IndexedDB, so progress survives reloads.

const PATH := "user://dw2_betrayal.save"
var unlocked := 1                 # number of levels the player may start (1..10)
var best := {}                    # level index -> best score
var cleared := false              # finished the whole game


func _ready() -> void:
	load_game()


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, 10)
	cleared = bool(cfg.get_value("progress", "cleared", false))
	best = cfg.get_value("progress", "best", {})


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "cleared", cleared)
	cfg.set_value("progress", "best", best)
	cfg.save(PATH)


func level_cleared(level: int, score: int) -> void:
	unlocked = clampi(maxi(unlocked, level + 2), 1, 10)
	if level == 9:
		cleared = true
	if score > int(best.get(level, 0)):
		best[level] = score
	save_game()


func has_progress() -> bool:
	return unlocked > 1 or not best.is_empty()


func reset() -> void:
	unlocked = 1
	best = {}
	cleared = false
	save_game()
