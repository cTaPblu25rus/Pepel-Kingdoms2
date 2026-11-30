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
var quality := 1
var day := 1
var day_time := 0.0
var target_position := Vector2(-1, -1)

func _ready() -> void:
	get_window().title = "Pepel Kingdoms 2 — Prototype"
	# Creator tools are intentionally opt-in for test builds only.
	creator_mode = OS.is_debug_build() and OS.get_environment("PEPEL_CREATOR_BUILD") == "1"
	_reset_resources()
	_load_game()

func _process(delta: float) -> void:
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
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE: _cast()
		if event.keycode == KEY_E: _gather()
		if event.keycode == KEY_B: _build()
		if event.keycode == KEY_F5: _save_game()
		if event.keycode == KEY_Q: quality = (quality + 1) % 3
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
		var point := event.position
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
	_draw_effects()
	_draw_hud()
	_draw_resource_hud()
	if creator_mode:
		_draw_creator_panel()

func _draw_world() -> void:
	var night := sin(day_time * TAU) * 0.5 + 0.5
	var grass := Color(0.20, 0.43, 0.25).lerp(Color(0.10, 0.19, 0.28), night * 0.65)
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), grass)
	# Temporary handcrafted tile patterns; replace with the original game's art in the port.
	for y in range(110, 540, TILE):
		for x in range(0, 960, TILE):
			var n := (x * 17 + y * 31) % 11
			if n < 3:
				draw_rect(Rect2(x + 7, y + 8, 3, 3), Color(0.39, 0.56, 0.29, 0.45))
	
	draw_rect(Rect2(0, 78, WORLD_SIZE.x, 34), Color(0.10, 0.12, 0.13, 0.92))
	draw_rect(Rect2(0, 110, WORLD_SIZE.x, 3), Color(0.79, 0.63, 0.34))
	draw_rect(Rect2(0, WORLD_SIZE.y - 20, WORLD_SIZE.x, 20), Color(0.08, 0.10, 0.12, 0.78))

func _draw_tree(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 4, pos.y + 7, 9, 18), Color(0.31, 0.19, 0.12))
	draw_rect(Rect2(pos.x - 15, pos.y - 5, 30, 18), Color(0.12, 0.28, 0.16))
	draw_rect(Rect2(pos.x - 11, pos.y - 13, 22, 12), Color(0.18, 0.37, 0.20))
	draw_rect(Rect2(pos.x - 8, pos.y - 9, 4, 3), Color(0.36, 0.51, 0.25))

func _draw_player() -> void:
	var p := player_position
	draw_rect(Rect2(p.x - 8, p.y - 13, 16, 20), Color(0.23, 0.37, 0.69))
	draw_rect(Rect2(p.x - 7, p.y - 21, 14, 11), Color(0.88, 0.69, 0.48))
	draw_rect(Rect2(p.x - 9, p.y - 23, 18, 5), Color(0.68, 0.22, 0.16))
	draw_rect(Rect2(p.x - 5, p.y + 7, 4, 8), Color(0.18, 0.15, 0.14))
	draw_rect(Rect2(p.x + 2, p.y + 7, 4, 8), Color(0.18, 0.15, 0.14))

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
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
	if not PixelFX.play(self, "frost-nova", player_position):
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
		var count := 16 + quality * 12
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
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()
