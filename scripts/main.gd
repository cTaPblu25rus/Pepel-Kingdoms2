extends Node2D

const WORLD_SIZE := Vector2(960, 540)
const PLAYER_SPEED := 190.0
const TILE := 32

var player_position := Vector2(480, 290)
var creator_mode := false
var coins := 0
var day_time := 0.0
var target_position := Vector2(-1, -1)

func _ready() -> void:
	get_window().title = "Pepel Kingdoms 2 — Prototype"
	# Creator tools are intentionally opt-in for test builds only.
	creator_mode = OS.get_environment("PEPEL_CREATOR_BUILD") == "1"

func _process(delta: float) -> void:
	day_time = fmod(day_time + delta * 0.035, 1.0)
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
			player_position += step.normalized() * PLAYER_SPEED * delta
	player_position.x = clampf(player_position.x, 24, WORLD_SIZE.x - 24)
	player_position.y = clampf(player_position.y, 100, WORLD_SIZE.y - 36)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12 and OS.is_debug_build():
			creator_mode = not creator_mode
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_global_mouse_position()
		if point.y > 105 and point.y < WORLD_SIZE.y - 22:
			target_position = point
	if event is InputEventScreenTouch and event.pressed:
		var point := event.position * WORLD_SIZE / get_viewport_rect().size
		if point.y > 105 and point.y < WORLD_SIZE.y - 22:
			target_position = point

func _draw() -> void:
	_draw_world()
	_draw_player()
	_draw_hud()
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
	for i in range(9):
		var x := 60 + i * 105
		var y := 164 + ((i * 73) % 270)
		_draw_tree(Vector2(x, y))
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
	draw_string(font, Vector2(28, 98), "Day 1   •   Coins: %03d" % coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.90, 0.78))
	draw_string(font, Vector2(680, 43), "WASD / arrows • tap to move", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.87, 0.86, 0.80))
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
