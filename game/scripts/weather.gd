extends CanvasLayer


var world
var kind: = "clear"
var slot: = -1
var rain: CPUParticles2D
var snow: CPUParticles2D
var fog: ColorRect
var flash: ColorRect
var bolt_t: = 6.0
var ev_hour: = -1
var label_shown: = ""
var _graphics_last := -1
var _graphics_weather_last := ""

const NAMES: = {"clear": "Ясно", "rain": "Дождь", "storm": "Гроза", "snow": "Снегопад", "fog": "Туман"}


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	rain = _make(Vector2(1.5, 9), Color(0.7, 0.8, 1.0, 0.55), 520, Vector2(-120, 900), 0.9)
	snow = _make(Vector2(2.5, 2.5), Color(1, 1, 1, 0.9), 260, Vector2(-25, 70), 7.0)
	snow.spread = 25.0
	snow.angular_velocity_min = 0
	fog = ColorRect.new()
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.color = Color(0.8, 0.82, 0.86, 0.0)
	add_child(fog)
	flash = ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 1, 1, 0)
	add_child(flash)


func _make(sz: Vector2, col: Color, amt: int, vel: Vector2, life: float) -> CPUParticles2D:
	var img: = Image.create(int(ceil(sz.x)), int(ceil(sz.y)), false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var p: = CPUParticles2D.new()
	p.texture = ImageTexture.create_from_image(img)
	p.amount = amt
	p.lifetime = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(700, 10)
	p.position = Vector2(480, -20)
	p.direction = vel.normalized()
	p.spread = 3.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = vel.length() * 0.85
	p.initial_velocity_max = vel.length() * 1.1
	p.color = col
	p.rotation = 0.0
	p.emitting = false
	p.preprocess = life
	add_child(p)
	return p


func is_wet() -> bool:
	return kind == "rain" or kind == "storm"


func light_mul() -> Color:
	match kind:
		"rain":
			return Color(0.82, 0.85, 0.92)
		"storm":
			return Color(0.66, 0.68, 0.8)
		"snow":
			return Color(0.95, 0.97, 1.05)
		"fog":
			return Color(0.9, 0.9, 0.92)
	return Color(1, 1, 1)


func _pick() -> String:
	var p: Vector2 = world.player.position
	var b: String = world.gen.biome(floori(p.x / world.TS), floori(p.y / world.TS))
	var r: float = Game.hash01(Game.day() * 7 + slot, 4242, 17)
	if b == "snow":
		return "snow" if r < 0.55 else ("fog" if r < 0.65 else "clear")
	if b == "desert":
		return "clear" if r < 0.92 else "storm"
	if b == "cursed":
		return "fog" if r < 0.4 else ("storm" if r < 0.6 else "clear")
	if r < 0.58:
		return "clear"
	if r < 0.78:
		return "rain"
	if r < 0.88:
		return "storm"
	return "fog"


func set_kind(k: String, announce: bool = true) -> void :
	if k == kind:
		return
	kind = k
	rain.emitting = is_wet()
	_graphics_last = -1
	_apply_graphics()
	snow.emitting = k == "snow"
	var tw: = create_tween()
	tw.tween_property(fog, "color:a", 0.42 if k == "fog" else (0.12 if k == "storm" else 0.0), 3.0)
	if announce and world.hud != null and world.hud.has_method("toast"):
		var msg: = {"rain": "Пошёл дождь — грядки поливаются сами", "storm": "Надвигается гроза!", "snow": "Пошёл снег", "fog": "Опустился туман", "clear": "Небо прояснилось"}
		world.hud.toast("☁ " + str(msg.get(k, NAMES[k])), Color(0.8, 0.9, 1))


func _apply_graphics() -> void:
	var q := Game.graphics_quality()
	if q == _graphics_last and kind == _graphics_weather_last: return
	_graphics_last = q
	_graphics_weather_last = kind
	var factor: float = [0.12, 0.35, 0.7, 1.0][q]
	rain.amount = maxi(1, roundi((820 if kind == "storm" else 520) * factor))
	snow.amount = maxi(1, roundi(260 * factor))


func _process(delta: float) -> void :
	_apply_graphics()
	if world == null or world.player == null:
		return
	var outside: bool = world.mode == "over" and not world.cutscene.running
	visible = outside
	if not outside or get_tree().paused:
		return
	var s: int = int(Game.hour() / 4.0)
	if Net.guest():
		s = slot
	if s != slot:
		var first: = slot == -1
		slot = s
		set_kind(_pick(), not first)
	if kind == "storm":
		bolt_t -= delta
		if bolt_t <= 0.0:
			bolt_t = randf_range(5.0, 13.0)
			var tw: = create_tween()
			tw.tween_property(flash, "color:a", 0.7, 0.05)
			tw.tween_property(flash, "color:a", 0.0, 0.12)
			tw.tween_property(flash, "color:a", 0.45, 0.05)
			tw.tween_property(flash, "color:a", 0.0, 0.4)
			Game.sfx("bolt.ogg", -10, 0.6)
			world.shake(3.0)
	var hr: int = int(Game.minutes() / 60.0)
	if hr != ev_hour:
		var first_ev: = ev_hour == -1
		ev_hour = hr
		if not first_ev and not world.hud.modal and not Net.guest():
			_random_event()



func _random_event() -> void :
	var r: = randf()
	var night: bool = Game.is_night()
	var p: Vector2 = world.player.position
	var in_town: bool = not world.gen.town_for_tile(floori(p.x / world.TS), floori(p.y / world.TS), 2).is_empty()
	var st: Dictionary = Game.state
	if night and kind == "clear" and r < 0.1:
		star_shower()
	elif not night and in_town and r < 0.06 and int(st.get("fair_day", -1)) != Game.day():
		st["fair_day"] = Game.day()
		world.hud.toast("🎪 В городе ярмарка! Сегодня у всех торговцев скидка 20%", Color(1, 0.9, 0.4))
		Game.sfx("coin.ogg", -4)
	elif not in_town and r < 0.05 and Game.day() > 2:
		bandit_raid()
	elif night and r < 0.04 and int(st.get("blood_day", -1)) != Game.day():
		st["blood_day"] = Game.day()
		world.hud.toast("🌕 Кровавая луна! Нежити этой ночью вдвое больше", Color(1, 0.4, 0.4))
		var tw: = create_tween()
		tw.tween_property(fog, "color", Color(0.6, 0.05, 0.08, 0.16), 2.0)
		tw.tween_interval(60.0)
		tw.tween_property(fog, "color", Color(0.8, 0.82, 0.86, 0.42 if kind == "fog" else 0.0), 3.0)


func blood_moon() -> bool:
	return int(Game.state.get("blood_day", -1)) == Game.day() and Game.is_night()


func fair_today() -> bool:
	return int(Game.state.get("fair_day", -1)) == Game.day()


func star_shower() -> void :
	world.hud.toast("✨ Звездопад! Ищи упавшие осколки звёзд поблизости", Color(0.7, 0.85, 1))
	var p: Vector2 = world.player.position
	for i in 3 + randi() % 3:
		var tgt: = p + Vector2(randf_range(-220, 220), randf_range(-160, 160))
		_meteor(tgt, i * 0.6)


func _meteor(tgt: Vector2, delay: float) -> void :
	await get_tree().create_timer(delay).timeout
	if world == null or world.mode != "over":
		return
	var m: = Line2D.new()
	m.width = 3.0
	m.default_color = Color(0.85, 0.9, 1, 0.9)
	m.z_index = 20
	world.fx_layer.add_child(m)
	var start: = tgt + Vector2(-260, -320)
	var tw: = create_tween()
	tw.tween_method( func(t: float):
		var head: = start.lerp(tgt, t)
		m.points = PackedVector2Array([head - (tgt - start).normalized() * 60.0, head]), 0.0, 1.0, 0.7)
	await tw.finished
	m.queue_free()
	Game.sfx("gem.ogg", -6)
	world.drop_item("g_star_shard", 1, tgt)


func bandit_raid() -> void :
	world.hud.toast("⚔ Засада! Разбойники окружают тебя", Color(1, 0.5, 0.3))
	Game.sfx("boss.ogg", -8)
	var p: Vector2 = world.player.position
	for i in 3 + randi() % 3:
		var a: = randf() * TAU
		world.spawn_mob("bandit", p + Vector2(cos(a), sin(a)) * randf_range(220, 300), "raid")
