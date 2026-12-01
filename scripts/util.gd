extends RefCounted
## Small shared helpers (fonts, 8-frame sprite strips, styled buttons).

static var _frames_cache := {}
static var _font_title: FontFile
static var _font_body: FontFile


## Build SpriteFrames from a horizontal strip of `n` equal frames.
static func strip_frames(path: String, n := 8, fps := 12.0, loop := true) -> SpriteFrames:
	var key := "%s|%d|%f|%s" % [path, n, fps, loop]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: Texture2D = load(path)
	var fw := tex.get_width() / n
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", loop)
	for i in n:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		sf.add_frame("default", at)
	_frames_cache[key] = sf
	return sf


static func body_font() -> FontFile:
	if _font_body == null:
		_font_body = load("res://fonts/Sarabun-Bold.ttf")
	return _font_body


## Gothic title font (Pirata One) with Thai fallback (Sarabun).
static func title_font() -> FontFile:
	if _font_title == null:
		_font_title = load("res://fonts/PirataOne-Regular.ttf")
		_font_title.fallbacks = [body_font()]
	return _font_title


static func label(text: String, size: int, color := Color(0.91, 0.86, 0.75), title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, size / 8))
	if title:
		l.add_theme_font_override("font", title_font())
	return l


static func stylebox(bg: Color, border: Color, radius := 6, bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(8)
	return s


## Gothic menu button.
static func button(text: String, size := 30, min_w := 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, size * 1.8)
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(0.91, 0.86, 0.75))
	b.add_theme_color_override("font_hover_color", Color(1, 0.85, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.4, 0.4))
	b.add_theme_stylebox_override("normal", stylebox(Color(0.25, 0.03, 0.06, 0.85), Color(0.6, 0.45, 0.2)))
	b.add_theme_stylebox_override("hover", stylebox(Color(0.4, 0.04, 0.08, 0.95), Color(0.95, 0.75, 0.35)))
	b.add_theme_stylebox_override("pressed", stylebox(Color(0.55, 0.05, 0.1, 1), Color(1, 0.9, 0.5)))
	b.add_theme_stylebox_override("disabled", stylebox(Color(0.1, 0.08, 0.1, 0.8), Color(0.3, 0.25, 0.25)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## Blood burst: 8-frame splatter sprite + gore droplets with gravity.
static func blood_burst(parent: Node, pos: Vector2, size := 1.0) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = strip_frames("res://game/fx/blood8.webp", 8, 18.0, false)
	s.position = pos
	s.scale = Vector2.ONE * size
	s.rotation = randf() * TAU
	parent.add_child(s)
	s.play()
	s.animation_finished.connect(s.queue_free)
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = int(24 * clampf(size, 0.6, 3.0))
	p.lifetime = 1.1
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 120.0 * size
	p.initial_velocity_max = 420.0 * size
	p.gravity = Vector2(0, 700)
	p.scale_amount_min = 2.5 * size
	p.scale_amount_max = 6.0 * size
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.05, 0.08, 1))
	grad.set_color(1, Color(0.3, 0.0, 0.02, 0))
	p.color_ramp = grad
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(1.4).timeout.connect(p.queue_free)
