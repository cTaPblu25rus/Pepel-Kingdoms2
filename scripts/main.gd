extends Node2D

const WORLD_SIZE := Vector2(960, 540)
const PLAYER_SPEED := 190.0
const TILE := 32
const PixelFX = preload("res://scripts/pixel_fx.gd")

var player_position := Vector2(480, 290)
var creator_mode := false
var coins := 0
var wood := 0
var stone := 0
var gather_cooldown := 0.0
var resource_nodes: Array[Vector2] = []
var walls: Array[Vector2] = []
var save_clock := 0.0
var notice := ""
var notice_time := 0.0
const SAVE_PATH := "user://kingdom2.json"
var health := 100.0
var mana := 100.0
var cooldown := 0.0
var enemies: Array[Vector2] = [Vector2(220, 240), Vector2(730, 340), Vector2(600, 180)]
var effects: Array[Dictionary] = []
var elapsed := 0.0
var walking := false
var facing := 1.0
var walk_phase := 0.0
var terrain: ImageTexture
var quality := 1
var fps_limit := 60
var show_fps := true
var settings_open := false
const QUALITY_NAMES := ["Низкая", "Средняя", "Высокая", "Ультра"]
const FPS_OPTIONS := [30, 60, 90, 120, 0]
const SETTINGS_PATH := "user://graphics.cfg"
var day := 1
var day_time := 0.0
var target_position := Vector2(-1, -1)

func _ready() -> void:
	get_window().title = "Pepel Kingdoms 2 — Prototype"
	# Creator tools are intentionally opt-in for test builds only.
	creator_mode = OS.is_debug_build() and OS.get_environment("PEPEL_CREATOR_BUILD") == "1"
	_reset_resources()
	_load_graphics()
	_make_terrain()
	_load_game()

func _process(delta: float) -> void:
	if settings_open:
		queue_redraw()
		return
	elapsed += delta
	gather_cooldown = maxf(0.0, gather_cooldown - delta)
	notice_time = maxf(0.0, notice_time - delta)
	save_clock += delta
	if save_clock >= 15.0:
		save_clock = 0.0
		_save_game()
	var previous := day_time
	day_time = fmod(day_time + delta * 0.035, 1.0)
	if day_time < previous: day += 1
	cooldown = maxf(0.0, cooldown - delta)
	mana = minf(100.0, mana + delta * 9.0)
	for i in range(effects.size() - 1, -1, -1):
		effects[i]["age"] += delta
		if effects[i]["age"] >= 0.65: effects.remove_at(i)
	for i in range(enemies.size()):
		var diff := player_position - enemies[i]
		if diff.length() > 28.0: enemies[i] += diff.normalized() * delta * 25.0
		else: health = maxf(0.0, health - delta * 7.0)
	if health <= 0.0:
		health = 100.0
		mana = 100.0
		player_position = Vector2(480, 290)
		enemies.assign([Vector2(220, 240), Vector2(730, 340), Vector2(600, 180)])
		target_position = Vector2(-1, -1)
	var old_position := player_position
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1
	if direction != Vector2.ZERO:
		player_position += direction.normalized() * PLAYER_SPEED * delta
		target_position = Vector2(-1, -1)
	elif target_position.x >= 0:
		var step := target_position - player_position
		if step.length() < 5:
			player_position = target_position
			target_position = Vector2(-1, -1)
		else:
			player_position = player_position.move_toward(target_position, PLAYER_SPEED * delta)
	player_position.x = clampf(player_position.x, 24, WORLD_SIZE.x - 24)
	player_position.y = clampf(player_position.y, 100, WORLD_SIZE.y - 36)
	var motion := player_position - old_position
	walking = motion.length_squared() > 0.01
	if absf(motion.x) > 0.01: facing = signf(motion.x)
	if walking: walk_phase += delta * 14.0
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		settings_open = not settings_open
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _graphics_click(get_global_mouse_position()): return
	if event is InputEventScreenTouch and event.pressed:
		if _graphics_click(event.position): return
	if settings_open: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE: _cast()
		if event.keycode == KEY_E: _gather()
		if event.keycode == KEY_B: _build()
		if event.keycode == KEY_F5: _save_game()
		if event.keycode == KEY_Q: _set_quality((quality + 1) % 4)
		if creator_mode and OS.is_debug_build():
			if event.keycode == KEY_F1: coins += 10
			if event.keycode == KEY_F2: player_position = Vector2(480, 290)
			if event.keycode == KEY_F3: day_time = fmod(day_time + 0.5, 1.0)
		if event.keycode == KEY_F12 and OS.is_debug_build():
			creator_mode = not creator_mode
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_global_mouse_position()
		if Rect2(690, 420, 120, 42).has_point(point):
			_gather()
			return
		if Rect2(690, 466, 120, 42).has_point(point):
			_build()
			return
		if Rect2(820, 420, 120, 88).has_point(point):
			_cast()
			return
		if point.y > 105 and point.y < WORLD_SIZE.y - 22:
			target_position = point
	if event is InputEventScreenTouch and event.pressed:
		var point: Vector2 = event.position
		if Rect2(690, 420, 120, 42).has_point(point):
			_gather()
			return
		if Rect2(690, 466, 120, 42).has_point(point):
			_build()
			return
		if Rect2(820, 420, 120, 88).has_point(point):
			_cast()
			return
		if point.y > 105 and point.y < WORLD_SIZE.y - 22:
			target_position = point

func _draw() -> void:
	_draw_world()
	_draw_resources()
	_draw_enemies()
	_draw_player()
	_draw_atmosphere()
	_draw_effects()
	_draw_hud()
	_draw_resource_hud()
	if creator_mode:
		_draw_creator_panel()
	_draw_graphics_menu()

func _make_terrain() -> void:
	var sizes := [Vector2i(160, 90), Vector2i(320, 180), Vector2i(480, 270), Vector2i(960, 540)]
	var size: Vector2i = sizes[quality]
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 24671
	noise.frequency = 0.027
	for y in range(size.y):
		for x in range(size.x):
			var sx := float(x) * 480.0 / float(size.x)
			var sy := float(y) * 270.0 / float(size.y)
			var n := noise.get_noise_2d(sx, sy)
			var c := Color("#304b39").lerp(Color("#536047"), clampf(n + 0.4, 0.0, 1.0))
			var road := absf(sy - (145.0 + sin(sx * 0.018) * 24.0))
			if road < 10.0 + n * 4.0: c = Color("#76694d").lerp(Color("#4b4838"), absf(n))
			if sx > 340 and sy < 130 and n > 0.05: c = Color("#334651").lerp(Color("#486067"), n)
			if quality >= 2 and (x * 37 + y * 61) % 97 == 0: c = c.lightened(0.13)
			image.set_pixel(x, y, c)
	terrain = ImageTexture.create_from_image(image)

func _draw_world() -> void:
	var night := (1.0 - cos(day_time * TAU)) * 0.5
	if terrain != null:
		draw_texture_rect(terrain, Rect2(Vector2.ZERO, WORLD_SIZE), false, Color.WHITE.lerp(Color("#586994"), night * 0.72))
	else:
		draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#304b39"))
	draw_rect(Rect2(0, 0, 960, 112), Color("#111820"))
	draw_rect(Rect2(0, 110, 960, 2), Color("#a38958"))
	draw_rect(Rect2(0, 520, 960, 20), Color("#111820"))

func _draw_tree(pos: Vector2) -> void:
	var shade := Color("#142b25")
	var leaf := Color("#34583e")
	if quality >= 1: draw_rect(Rect2(pos + Vector2(-22, 12), Vector2(44, 9)), Color(0.04, 0.09, 0.08, 0.45))
	draw_rect(Rect2(pos + Vector2(-5, -12), Vector2(10, 34)), Color("#473628"))
	draw_rect(Rect2(pos + Vector2(-3, -9), Vector2(3, 29)), Color("#886447"))
	for layer in range(2 if quality == 0 else 4):
		var w := 20 + layer * 10
		var p := pos + Vector2(-w * 0.5, -49 + layer * 11)
		draw_rect(Rect2(p, Vector2(w, 16)), shade)
		draw_rect(Rect2(p + Vector2(4, 0), Vector2(w - 8, 8)), leaf.lightened(0.05 * float(3-layer)))
	draw_rect(Rect2(pos + Vector2(-7, -45), Vector2(5, 5)), Color("#76905a"))

func _draw_player() -> void:
	var p := player_position.round()
	var stride := roundf(sin(walk_phase) * 4.0) if walking else 0.0
	var bob := roundf(absf(sin(walk_phase)) * 2.0) if walking else 0.0
	if quality >= 1: draw_rect(Rect2(p + Vector2(-12, 12), Vector2(24, 5)), Color(0.04, 0.06, 0.08, 0.55))
	p.y -= bob
	draw_rect(Rect2(p + Vector2(-6, 4), Vector2(5, 9 + stride)), Color("#21242e"))
	draw_rect(Rect2(p + Vector2(2, 4), Vector2(5, 9 - stride)), Color("#21242e"))
	draw_rect(Rect2(p + Vector2(-11, -13), Vector2(22, 18)), Color("#202837"))
	draw_rect(Rect2(p + Vector2(-8, -12), Vector2(16, 15)), Color("#526582"))
	draw_rect(Rect2(p + Vector2(-8, 0), Vector2(16, 3)), Color("#b38a4a"))
	draw_rect(Rect2(p + Vector2(-8, -25), Vector2(16, 13)), Color("#252e3d"))
	draw_rect(Rect2(p + Vector2(-5, -21), Vector2(10, 7)), Color("#d9aa79"))
	draw_rect(Rect2(p + Vector2(facing * 3, -19), Vector2(2, 2)), Color("#25212a"))
	draw_rect(Rect2(p + Vector2(facing * 12 - 2, -17), Vector2(4, 29)), Color("#7d6248"))
	draw_rect(Rect2(p + Vector2(facing * 12 - 4, -22), Vector2(8, 8)), Color("#7ee1e9"))
	draw_rect(Rect2(p + Vector2(facing * 12 - 2, -22), Vector2(3, 3)), Color("#e8ffff"))

func _draw_atmosphere() -> void:
	if quality == 0: return
	var night := (1.0 - cos(day_time * TAU)) * 0.5
	for i in range([0, 12, 36, 72][quality]):
		var x := fposmod(float(i * 83) + elapsed * (4.0 + float(i % 3)), 940.0) + 10.0
		var y := 128.0 + fposmod(float(i * 47) + sin(elapsed * 0.7 + float(i)) * 8.0, 375.0)
		var pulse := (sin(elapsed * 2.0 + float(i)) + 1.0) * 0.5
		draw_rect(Rect2(Vector2(x,y).round(), Vector2(2,2)), Color(0.85, 0.89, 0.52, pulse * night * 0.8))

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(490, 60, 200, 8), Color("#34252d"))
	draw_rect(Rect2(490, 60, health * 2.0, 8), Color("#bd5154"))
	draw_rect(Rect2(490, 75, 200, 8), Color("#263849"))
	draw_rect(Rect2(490, 75, mana * 2.0, 8), Color("#59bcd9"))
	if show_fps: draw_string(font, Vector2(700, 80), "FPS %d" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#b9c9cc"))
	draw_string(font, Vector2(24, 43), "PEPEL KINGDOMS II", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.96, 0.84, 0.59))
	draw_string(font, Vector2(28, 98), "Day %d  |  Coins: %03d  |  HP: %d  |  MP: %d" % [day, coins, int(health), int(mana)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.90, 0.78))
	draw_string(font, Vector2(680, 43), "WASD / tap • SPACE / magic", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.87, 0.86, 0.80))
	draw_string(font, Vector2(24, 535), "Prototype build — world, quests, and systems are in progress", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.83, 0.80, 0.71))

func _draw_creator_panel() -> void:
	draw_rect(Rect2(680, 125, 250, 175), Color(0.04, 0.05, 0.08, 0.94))
	draw_rect(Rect2(680, 125, 250, 2), Color(0.95, 0.52, 0.22))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(698, 152), "CREATOR TEST PANEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.68, 0.31))
	draw_string(font, Vector2(698, 183), "F1  Add 10 coins", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_string(font, Vector2(698, 207), "F2  Move to spawn", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_string(font, Vector2(698, 231), "F3  Toggle day/night", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_string(font, Vector2(698, 270), "Test build only • F12 hide", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.72, 0.72, 0.75))

func _cast() -> void:
	if cooldown > 0.0 or mana < 20.0: return
	mana -= 20.0
	cooldown = 0.6
	if quality == 0 or not PixelFX.play(self, "frost-nova", player_position):
		effects.append({"pos": player_position, "age": 0.0})
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].distance_to(player_position) < 112.0:
			enemies.remove_at(i)
			coins += 5
	if enemies.is_empty():
		enemies.assign([Vector2(60, 140), Vector2(900, 160), Vector2(70, 480)])

func _draw_enemies() -> void:
	for p in enemies:
		draw_rect(Rect2(p + Vector2(-11, 9), Vector2(22, 4)), Color(0.04, 0.06, 0.08, 0.5))
		draw_rect(Rect2(p + Vector2(-8, -13), Vector2(16, 20)), Color("#35483b"))
		draw_rect(Rect2(p + Vector2(-7, -22), Vector2(14, 11)), Color("#849b70"))
		draw_rect(Rect2(p + Vector2(-5, -19), Vector2(3, 2)), Color("#ff794d"))
		draw_rect(Rect2(p + Vector2(2, -19), Vector2(3, 2)), Color("#ff794d"))

func _draw_effects() -> void:
	for fx in effects:
		var p: Vector2 = fx["pos"]
		var t: float = fx["age"] / 0.65
		var radius := 12.0 + 100.0 * t
		var count: int = [8, 20, 40, 64][quality]
		for i in range(count):
			var angle := TAU * float(i) / float(count)
			var q := (p + Vector2.from_angle(angle) * radius).snapped(Vector2(3, 3))
			draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color(0.25, 0.8, 1.0, 1.0 - t))
			if quality > 0:
				draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(0.9, 1.0, 1.0, 1.0 - t))
	draw_rect(Rect2(820, 420, 120, 88), Color("#18283d"))
	draw_rect(Rect2(820, 420, 120, 88), Color("#73cce8"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(840, 465), "MAGIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(840, 486), "20 MP", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#73cce8"))

func _reset_resources() -> void:
	resource_nodes.clear()
	for i in range(9):
		resource_nodes.append(Vector2(60 + i * 105, 164 + ((i * 73) % 270)))
	for i in range(5):
		resource_nodes.append(Vector2(140 + i * 145, 375 + (i % 2) * 55))

func _gather() -> void:
	if gather_cooldown > 0.0: return
	var best := -1
	var distance := 55.0
	for i in range(resource_nodes.size()):
		var d := player_position.distance_to(resource_nodes[i])
		if d < distance:
			distance = d
			best = i
	if best < 0:
		_notify("Подойди к дереву или камню")
		return
	gather_cooldown = 0.6
	if resource_nodes[best].y >= 375.0:
		stone += 2
		_notify("+2 камня")
	else:
		wood += 3
		_notify("+3 дерева")
	resource_nodes.remove_at(best)
	if resource_nodes.is_empty(): _reset_resources()

func _build() -> void:
	if wood < 3 or stone < 1:
		_notify("Нужно 3 дерева и 1 камень")
		return
	var p := (player_position + Vector2(32, 0)).snapped(Vector2(32, 32))
	if not Rect2(24, 120, 640, 380).has_point(p) or walls.has(p) or walls.size() >= 128:
		_notify("Здесь нельзя строить")
		return
	wood -= 3
	stone -= 1
	walls.append(p)
	_notify("Стена построена (декоративная)")

func _notify(message: String) -> void:
	notice = message
	notice_time = 2.5

func _draw_resources() -> void:
	for p in resource_nodes:
		if p.y >= 375.0:
			draw_rect(Rect2(p - Vector2(10, 8), Vector2(20, 15)), Color("#59616e"))
			draw_rect(Rect2(p - Vector2(7, 11), Vector2(13, 5)), Color("#a2adb4"))
		else:
			_draw_tree(p)
	for p in walls:
		draw_rect(Rect2(p - Vector2(16, 16), Vector2(32, 32)), Color("#3d2c23"))
		for j in range(4):
			draw_rect(Rect2(p + Vector2(-14, -14 + j * 8), Vector2(28, 6)), Color("#98714b"))

func _draw_resource_hud() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(28, 68), "Дерево: %d  |  Камень: %d" % [wood, stone], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ead2a2"))
	for i in range(2):
		var rect := Rect2(690, 420 + i * 46, 120, 42)
		draw_rect(rect, Color("#202b31"))
		draw_rect(rect, Color("#ad9261"), false, 1.0)
		draw_string(font, rect.position + Vector2(10, 27), ["Сбор [E]", "Стройка [B]"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	if notice_time > 0.0:
		draw_string(font, Vector2(24, 135), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe4a1"))

func _save_game() -> void:
	var data := {"version": 1, "coins": coins, "wood": wood, "stone": stone, "day": day, "pos": [player_position.x, player_position.y], "walls": [], "resources": []}
	for p in walls: data["walls"].append([p.x, p.y])
	for p in resource_nodes: data["resources"].append([p.x, p.y])
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_PATH + ".tmp"), ProjectSettings.globalize_path(SAVE_PATH))

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or data.get("version") != 1: return
	coins = maxi(0, int(data.get("coins", 0)))
	wood = maxi(0, int(data.get("wood", 0)))
	stone = maxi(0, int(data.get("stone", 0)))
	day = maxi(1, int(data.get("day", 1)))
	var pos: Variant = data.get("pos", [])
	if pos is Array and pos.size() == 2:
		player_position = Vector2(clampf(float(pos[0]), 24, 936), clampf(float(pos[1]), 120, 504))
	walls.clear()
	for item in data.get("walls", []):
		if item is Array and item.size() == 2 and walls.size() < 128:
			walls.append(Vector2(float(item[0]), float(item[1])))
	if data.has("resources"):
		resource_nodes.clear()
		for item in data["resources"]:
			if item is Array and item.size() == 2 and resource_nodes.size() < 14:
				resource_nodes.append(Vector2(float(item[0]), float(item[1])))
		if resource_nodes.is_empty(): _reset_resources()

func _notification(what: int) -> void:
	if is_node_ready() and (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED):
		_save_game()

func _load_graphics() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		quality = clampi(int(cfg.get_value("graphics", "quality", 1)), 0, 3)
		fps_limit = int(cfg.get_value("graphics", "fps", 60))
		if not FPS_OPTIONS.has(fps_limit): fps_limit = 60
		show_fps = bool(cfg.get_value("graphics", "show_fps", true))
	Engine.max_fps = fps_limit

func _save_graphics() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "fps", fps_limit)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.save(SETTINGS_PATH)

func _set_quality(value: int) -> void:
	if quality != value:
		quality = value
		_make_terrain()
	_save_graphics()

func _graphics_click(point: Vector2) -> bool:
	if not settings_open:
		if Rect2(818, 58, 130, 44).has_point(point):
			settings_open = true
			return true
		return false
	for i in range(4):
		if Rect2(280, 150 + i * 49, 400, 44).has_point(point):
			_set_quality(i)
			return true
	if Rect2(280, 355, 400, 44).has_point(point):
		fps_limit = FPS_OPTIONS[(FPS_OPTIONS.find(fps_limit) + 1) % FPS_OPTIONS.size()]
		Engine.max_fps = fps_limit
		_save_graphics()
	elif Rect2(280, 405, 190, 44).has_point(point):
		show_fps = not show_fps
		_save_graphics()
	elif Rect2(490, 405, 190, 44).has_point(point):
		settings_open = false
	return true

func _settings_button(rect: Rect2, title: String, selected: bool = false) -> void:
	draw_rect(rect, Color("#344b50") if selected else Color("#202b35"))
	draw_rect(rect, Color("#d4af69") if selected else Color("#65717a"), false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 28), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

func _draw_graphics_menu() -> void:
	_settings_button(Rect2(818, 58, 130, 44), "Графика")
	if not settings_open: return
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.02, 0.03, 0.05, 0.86))
	draw_rect(Rect2(250, 85, 460, 390), Color("#151e28"))
	draw_rect(Rect2(250, 85, 460, 390), Color("#b99a61"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(280, 125), "Настройки графики", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#e8cb94"))
	for i in range(4):
		_settings_button(Rect2(280, 150 + i * 49, 400, 44), QUALITY_NAMES[i], quality == i)
	var fps_text := str(fps_limit) if fps_limit > 0 else "Без лимита"
	_settings_button(Rect2(280, 355, 400, 44), "Ограничение FPS: " + fps_text)
	_settings_button(Rect2(280, 405, 190, 44), "FPS: " + ("Вкл" if show_fps else "Выкл"), show_fps)
	_settings_button(Rect2(490, 405, 190, 44), "Продолжить")
