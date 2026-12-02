extends Node
## Autoload "Music": looping CC0 BGM from OpenGameArt.org (see CREDITS.md).
## Browsers block audio until the first user gesture, so playback starts on the
## first key / click / tap. M key or the HUD / title button cycles volume:
## Loud -> Soft -> Off. The choice is saved in user://dw2_settings.cfg.

const TRACKS := {
	"title":    "res://audio/title_dark_shrine_loop.ogg",
	"cutscene": "res://audio/cutscene_evil_approach.ogg",
	"level_a":  "res://audio/level_determined_pursuit.ogg",
	"level_b":  "res://audio/level_battle_theme_a.ogg",
	"boss":     "res://audio/boss_battle_9_metal_loop.ogg",
}
const LEVELS := [[-4.0, "Music: Loud"], [-14.0, "Music: Soft"], [-80.0, "Music: Off"]]
const CFG := "user://dw2_settings.cfg"

var vol_i := 0
var unlocked := false
var wanted := ""
var current := ""
var players: Array[AudioStreamPlayer] = []
var active := 0
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		players.append(p)
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		vol_i = clampi(int(cfg.get_value("audio", "volume", 0)), 0, LEVELS.size() - 1)
	_apply_mute()
	# desktop builds may start right away; the web waits for a gesture
	if not OS.has_feature("web"):
		unlocked = true


func _input(event: InputEvent) -> void:
	if unlocked: return
	var gesture: bool = (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if gesture:
		unlocked = true
		if wanted != "":
			_switch(wanted)


func play(track: String) -> void:
	wanted = track
	if unlocked and track != current:
		_switch(track)


func _stream(track: String) -> AudioStream:
	if not _cache.has(track):
		var s: AudioStream = load(TRACKS[track])
		if s is AudioStreamOggVorbis:
			s.loop = true
		_cache[track] = s
	return _cache[track]


func _switch(track: String) -> void:
	if not TRACKS.has(track): return
	current = track
	var old := players[active]
	active = 1 - active
	var nw := players[active]
	nw.stream = _stream(track)
	nw.volume_db = -40.0
	nw.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nw, "volume_db", _target_db(), 1.2)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, 1.2)
		tw.chain().tween_callback(old.stop)


func _target_db() -> float:
	return maxf(LEVELS[vol_i][0], -40.0)


func cycle_volume() -> void:
	vol_i = (vol_i + 1) % LEVELS.size()
	players[active].volume_db = _target_db()
	_apply_mute()
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", vol_i)
	cfg.save(CFG)


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, vol_i == LEVELS.size() - 1)


func label() -> String:
	return LEVELS[vol_i][1]
