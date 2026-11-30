extends Node2D
## Cosmetic-only world-space effects; no gameplay or global RNG changes.
const WG = preload("res://scripts/worldgen.gd")
const ATMOSPHERE = preload("res://shaders/atmosphere.gdshader")
var world
var rng := RandomNumberGenerator.new()
var motes: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var clock := 0.0
var step_clock := 0.0
var prev_position := Vector2.ZERO
var prev_mode := ""
var prev_quality := -1
var was_rendering := false
var overlay: ColorRect
var overlay_material: ShaderMaterial
var layer: CanvasLayer

func _ready() -> void:
	z_index = 21
	rng.randomize()
	layer = CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	overlay = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_material = ShaderMaterial.new()
	overlay_material.shader = ATMOSPHERE
	overlay.material = overlay_material
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.hide()

func _process(delta: float) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player):
		return
	var q := Game.graphics_quality()
	var p: Vector2 = world.player.global_position
	var mode: String = world.mode
	var cinematic: bool = is_instance_valid(world.cutscene) and world.cutscene.running
	var changed := mode != prev_mode or q != prev_quality or prev_position.distance_to(p) > 160.0
	if changed:
		motes.clear()
		bursts.clear()
		rings.clear()
		step_clock = 0.0
		prev_mode = mode
		prev_quality = q
	clock += delta
	overlay.visible = q >= 2 and not cinematic
	if overlay.visible:
		var h := Game.hour()
		var dark := 1.0 if mode == "cave" else clampf(absf(h - 12.0) / 9.0 - 0.28, 0.0, 1.0)
		var weather_kind: String = world.weather.kind if is_instance_valid(world.weather) else "clear"
		var fog_factor := 1.0 if weather_kind == "fog" else 0.45 if weather_kind in ["storm", "rain"] else 0.0
		overlay_material.set_shader_parameter("strength", 0.68 if q == 2 else 1.0)
		overlay_material.set_shader_parameter("night", dark)
		overlay_material.set_shader_parameter("mist", fog_factor if mode == "over" else 0.0)
		overlay_material.set_shader_parameter("sun", (1.0 - dark) if q == 3 and mode == "over" and weather_kind == "clear" else 0.0)
	var movement: Vector2 = p - prev_position
	prev_position = p
	if q == 0 or cinematic:
		if was_rendering or changed:
			motes.clear()
			bursts.clear()
			rings.clear()
			queue_redraw()
		was_rendering = false
		return
	was_rendering = true
	_update_particles(delta)
	if mode == "over" and not cinematic:
		_update_motes(p, delta, q)
	else:
		motes.clear()
	if not changed and q >= 2 and not world.hud.modal and not world.player.dead and movement.length_squared() > 0.01:
		step_clock += movement.length()
		if step_clock >= 15.0:
			step_clock = 0.0
			_footstep(p, movement.normalized(), q)
	queue_redraw()

func _update_particles(dt: float) -> void:
	for i in range(bursts.size() - 1, -1, -1):
		var b: Dictionary = bursts[i]
		b["age"] += dt
		if b["age"] >= b["life"]:
			bursts.remove_at(i)
			continue
		b["pos"] += b["vel"] * dt
		b["vel"] *= maxf(0.0, 1.0 - dt * 2.4)
	for i in range(rings.size() - 1, -1, -1):
		rings[i]["age"] += dt
		if rings[i]["age"] >= rings[i]["life"]:
			rings.remove_at(i)

func _update_motes(p: Vector2, dt: float, q: int) -> void:
	var count: int = [0, 8, 24, 48][q]
	var ext := get_viewport_rect().size * 0.65 + Vector2(32, 32)
	while motes.size() < count:
		motes.append({"pos": p + Vector2(rng.randf_range(-ext.x, ext.x), rng.randf_range(-ext.y, ext.y)), "phase": rng.randf_range(0.0, TAU)})
	while motes.size() > count:
		motes.pop_back()
	for m in motes:
		var v: Vector2 = m["pos"]
		v += Vector2(6.0 + sin(clock + float(m["phase"])) * 4.0, -3.0 + cos(clock * 0.7 + float(m["phase"])) * 4.0) * dt
		v.x = p.x + fposmod(v.x - p.x + ext.x, ext.x * 2.0) - ext.x
		v.y = p.y + fposmod(v.y - p.y + ext.y, ext.y * 2.0) - ext.y
		m["pos"] = v

func _particle(pos: Vector2, velocity: Vector2, color: Color, life: float, size: float) -> void:
	if bursts.size() >= 192:
		return
	bursts.append({"pos": pos, "vel": velocity, "col": color, "age": 0.0, "life": life, "size": size})

func _footstep(p: Vector2, direction: Vector2, q: int) -> void:
	if world.mode == "house":
		return
	var col := Color(0.76, 0.65, 0.47)
	var wet: bool = is_instance_valid(world.weather) and world.weather.is_wet() and world.mode == "over"
	if wet:
		col = Color(0.59, 0.78, 0.92)
	elif world.mode == "over":
		var code: int = world.tile_code(floori(p.x / 32.0), floori(p.y / 32.0))
		if code in [WG.GRASS, WG.FLOWERS, WG.FOREST]:
			col = Color(0.47, 0.65, 0.34)
		elif code == WG.COBBLE:
			return
	for i in range(2 if q == 2 else 4):
		_particle(p + Vector2(rng.randf_range(-4.0, 4.0), 0.0), -direction * rng.randf_range(8.0, 22.0) + Vector2(rng.randf_range(-9.0, 9.0), -10.0), col, 0.36, 1.5)

func impact(p: Vector2, col: Color, magic: bool = false) -> void:
	var q := Game.graphics_quality()
	if q == 0 or not is_instance_valid(world.player) or p.distance_squared_to(world.player.global_position) > 800.0 * 800.0:
		return
	var n: int = [0, 5, 12, 22][q]
	for i in range(n):
		var angle := rng.randf_range(0.0, TAU)
		var v := Vector2.from_angle(angle) * rng.randf_range(20.0, 75.0 if magic else 48.0)
		_particle(p, v, col, rng.randf_range(0.2, 0.48), rng.randf_range(1.0, 2.8))
	if q >= 2 and magic and rings.size() < 12:
		rings.append({"pos": p, "col": col, "age": 0.0, "life": 0.38, "radius": 27.0 if q == 2 else 42.0})

func _draw() -> void:
	var night := Game.is_night()
	for m in motes:
		var p: Vector2 = m["pos"]
		var a := 0.20 + 0.35 * (0.5 + 0.5 * sin(clock * 1.8 + float(m["phase"])))
		var c := Color(0.91, 0.92, 0.51, a) if night else Color(0.94, 0.87, 0.65, a * 0.55)
		draw_rect(Rect2(p.round(), Vector2(2, 2) if night else Vector2.ONE), c)
	for b in bursts:
		var p: Vector2 = b["pos"]
		var c: Color = b["col"]
		var t := clampf(float(b["age"]) / float(b["life"]), 0.0, 1.0)
		c.a *= (1.0 - t)
		var sz := maxf(1.0, float(b["size"]) * (1.0 - t * 0.6))
		draw_rect(Rect2(p.round(), Vector2(sz, sz)), c)
	for r in rings:
		var t := clampf(float(r["age"]) / float(r["life"]), 0.0, 1.0)
		var c: Color = r["col"]
		c.a *= (1.0 - t) * 0.65
		draw_arc(r["pos"], 4.0 + float(r["radius"]) * t, 0.0, TAU, 24, c, 1.5, false)
