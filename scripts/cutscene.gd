extends Control
## Comic-panel cutscene: full-screen ink illustration with a slow push-in,
## letterbox bars and typewriter text (English + Thai). Click / tap / Space to advance.

signal finished

const U = preload("res://scripts/util.gd")

var panels: Array = []
var idx := -1
var pic: TextureRect
var en: Label
var th: Label
var typing: Tween
var zoom: Tween


func setup(p: Array) -> void:
	panels = p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	pic = TextureRect.new()
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pic)
	# letterbox + text box
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.92)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 46
		else:
			bar.offset_top = -170
		add_child(bar)
	en = U.label("", 27, Color(0.95, 0.92, 0.85))
	en.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	en.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	en.offset_left = 60; en.offset_right = -60; en.offset_top = -158; en.offset_bottom = -70
	add_child(en)
	th = U.label("", 20, Color(0.85, 0.3, 0.3))
	th.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	th.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	th.offset_left = 60; th.offset_right = -60; th.offset_top = -66; th.offset_bottom = -12
	add_child(th)
	var skip := U.button("SKIP »", 20, 110)
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -130; skip.offset_right = -14; skip.offset_top = 6; skip.offset_bottom = 42
	skip.pressed.connect(_finish)
	add_child(skip)
	var hint := U.label("click / tap / space  >>", 14, Color(0.6, 0.55, 0.5))
	hint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hint.position = Vector2(16, 12)
	add_child(hint)
	next()


func next() -> void:
	idx += 1
	if idx >= panels.size():
		_finish()
		return
	var p: Array = panels[idx]
	var tex: Texture2D = load("res://game/cutscenes/%s.webp" % p[0])
	var same := pic.texture == tex
	pic.texture = tex
	if not same:
		# slow push-in (Ken Burns) + fade from black
		pic.pivot_offset = get_viewport_rect().size / 2
		pic.scale = Vector2.ONE
		pic.modulate.a = 0.0
		if zoom: zoom.kill()
		zoom = create_tween().set_parallel(true)
		zoom.tween_property(pic, "modulate:a", 1.0, 0.6)
		zoom.tween_property(pic, "scale", Vector2(1.08, 1.08), 9.0)
	en.text = p[1]
	th.text = p[2]
	en.visible_ratio = 0.0
	th.visible_ratio = 0.0
	if typing: typing.kill()
	typing = create_tween()
	typing.tween_property(en, "visible_ratio", 1.0, 0.025 * p[1].length())
	typing.tween_property(th, "visible_ratio", 1.0, 0.6)


func advance() -> void:
	if typing and typing.is_running():
		typing.kill()
		en.visible_ratio = 1.0
		th.visible_ratio = 1.0
	else:
		next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		advance()
	elif event.pressed and event.physical_keycode == KEY_ESCAPE:
		_finish()


func _finish() -> void:
	if idx >= 999: return
	idx = 999
	finished.emit()
