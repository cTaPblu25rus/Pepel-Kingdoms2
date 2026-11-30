extends Node2D


const WorldGen: = preload("res://scripts/worldgen.gd")
const PlayerScript: = preload("res://scripts/player.gd")
const MobScript: = preload("res://scripts/mob.gd")
const NpcScript: = preload("res://scripts/npc.gd")
const HudScript: = preload("res://scripts/hud.gd")
const QuestScript: = preload("res://scripts/quests.gd")
const ProjScript: = preload("res://scripts/projectile.gd")
const BossScript: = preload("res://scripts/boss.gd")
const LpcScript: = preload("res://scripts/lpc.gd")
const CutScript: = preload("res://scripts/cutscene.gd")
const AdvScript: = preload("res://scripts/adv.gd")
const VisualDirector = preload("res://scripts/visual_director.gd")
const FoliageShader = preload("res://shaders/foliage.gdshader")
const WaterShader = preload("res://shaders/water_surface.gdshader")
const PixelFX = preload("res://scripts/pixel_fx.gd")

const TS: = 32
const CHPX: = 512
const OBJ_REGROW: = {"tree": 2880.0, "ore": 4320.0, "rock": 4320.0, "bush": 1440.0, "mush": 1440.0}

var main
var gen
var mode: = "over"
var ground: Node2D
var entities: Node2D
var fx_layer: Node2D
var canvas_mod: CanvasModulate
var player
var camera: Camera2D
var hud
var weather
var quests
var chunks: Dictionary = {}
var pending: Dictionary = {}
var results: Array = []
var res_mutex: = Mutex.new()
var towns_spawned: Dictionary = {}
var lights: Array = []
var spawn_t: = 2.0
var tick_t: = 0.0
var save_t: = 0.0
var shake_amt: = 0.0
var cave_node: Node2D = null
var cave_data: Dictionary = {}
var den_state: Dictionary = {}
var last_kingdom: = ""
var last_town: = ""
var paused_time: = false
var family_spawned: = false
var cutscene
var pending_scene: Callable = Callable()
var time_mul: = 1.0
var adv
var visual_director
var foliage_material: ShaderMaterial
var foliage_quality := -1
var season_index := -1
const LAND_COLORS := [Color("#deffee"), Color.WHITE, Color("#ffcb97"), Color("#c1d9fa")]
const LEAF_COLORS := [Color("#d1ffbc"), Color.WHITE, Color("#ffae6e"), Color("#a9cccf")]


func _ready() -> void :
	foliage_material = ShaderMaterial.new()
	foliage_material.shader = FoliageShader
	_update_foliage()
	gen = WorldGen.new(int(Game.state["seed"]))
	gen.load_images()
	ground = Node2D.new()
	ground.z_index = -10
	add_child(ground)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	fx_layer = Node2D.new()
	fx_layer.z_index = 20
	add_child(fx_layer)
	canvas_mod = CanvasModulate.new()
	add_child(canvas_mod)

	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.world = self
	var P: Dictionary = Game.P()
	if float(P["x"]) == 0.0 and float(P["y"]) == 0.0:
		var t: Dictionary = gen.town(1, 1)
		P["x"] = float(t["cx"]) * TS + 16
		P["y"] = float(t["cy"] + int(t["r"]) + 3) * TS
	player.position = Vector2(float(P["x"]), float(P["y"]))
	entities.add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.offset = Vector2(0, -16)
	player.add_child(camera)
	camera.make_current()

	adv = Node.new()
	adv.set_script(AdvScript)
	adv.world = self
	add_child(adv)

	quests = Node.new()
	quests.set_script(QuestScript)
	quests.world = self
	add_child(quests)

	hud = CanvasLayer.new()
	hud.set_script(HudScript)
	hud.world = self
	add_child(hud)
	weather = CanvasLayer.new()
	weather.set_script(load("res://scripts/weather.gd"))
	weather.world = self
	add_child(weather)

	if str(Game.state["cave"]) != "":
		var cid: String = Game.state["cave"]
		Game.state["cave"] = ""
		enter_cave(cid, true)
	else:
		_update_chunks(true)
	_update_light(true)
	Game.music(pick_music())
	cutscene = Node.new()
	cutscene.set_script(CutScript)
	cutscene.world = self
	add_child(cutscene)
	if not Game.flag("intro"):
		Game.set_flag("intro")
		cutscene.prologue.call_deferred()
	visual_director = VisualDirector.new()
	visual_director.world = self
	add_child(visual_director)
	Net.on_world_ready(self)
	var rd: String = str(Game.state.get("riding", ""))
	if rd != "" and mode == "over":
		player.mount.call_deferred(rd)
	else:
		Game.state["riding"] = ""
		adv.spawn_my_horse()


func _v(a) -> Vector2:
	return Vector2(a[0], a[1])



func _process(delta: float) -> void :
	if player == null:
		return
	if not hud.modal:
		Game.state["time"] = Game.minutes() + delta * Game.MIN_PER_SEC * time_mul
	_update_light(false)
	_update_foliage()
	_collect_results()
	tick_t -= delta
	if tick_t <= 0.0:
		tick_t = 0.5
		var season := posmod(floori((Game.day() - 1) / 14.0), 4)
		if season != season_index:
			season_index = season
			ground.modulate = LAND_COLORS[season]
			for sprite in get_tree().get_nodes_in_group("foliage_visual"):
				sprite.self_modulate = LEAF_COLORS[season]
		if mode == "house" and house_node != null and player.position.y > house_node.position.y + int(house_data.get("h", 7)) * TS + 8:
			exit_house()
		if mode == "house" and Net.is_host and not Net.peers.is_empty():
			_update_chunks(false)
		if mode == "over":
			_update_chunks(false)
			_update_towns()
			_check_region_names()
			_family_check()
		_update_crops()
	if mode == "over" or (mode == "house" and Net.is_host and not Net.peers.is_empty()):
		_spawning(delta)
	save_t += delta
	if save_t > 60.0:
		save_t = 0.0
		autosave()
	if shake_amt > 0.0:
		shake_amt = max(0.0, shake_amt - delta * 30.0)
		camera.offset = Vector2(randf_range( - shake_amt, shake_amt), -16 + randf_range( - shake_amt, shake_amt))
	else:
		camera.offset = Vector2(0, -16)


func _update_foliage() -> void:
	var q := Game.graphics_quality()
	if q == foliage_quality:
		return
	foliage_quality = q
	if q < 2:
		for sprite in get_tree().get_nodes_in_group("pixelfx_optional"):
			if is_instance_valid(sprite) and is_ancestor_of(sprite):
				sprite.queue_free()
	foliage_material.set_shader_parameter("strength", [0.0, 0.0, 1.0, 2.1][q])
	for sprite in get_tree().get_nodes_in_group("foliage_visual"):
		if is_instance_valid(sprite) and is_ancestor_of(sprite):
			sprite.material = foliage_material if q >= 2 else null
	for c in chunks.keys():
		_apply_water_visual(chunks[c], q)


func _apply_water_visual(chunk: Dictionary, quality: int) -> void:
	var sprite: Sprite2D = chunk["gnode"]
	if not is_instance_valid(sprite):
		return
	if quality < 2:
		sprite.material = null
		return
	if not chunk.has("water_material"):
		var codes: PackedByteArray = chunk["codes"]
		var mask := Image.create(16, 16, false, Image.FORMAT_L8)
		mask.fill(Color.BLACK)
		var found := false
		for y in range(16):
			for x in range(16):
				if codes[(y + 1) * 18 + x + 1] == WorldGen.WATER:
					mask.set_pixel(x, y, Color.WHITE)
					found = true
		if not found:
			return
		var mat := ShaderMaterial.new()
		mat.shader = WaterShader
		mat.set_shader_parameter("water_mask", ImageTexture.create_from_image(mask))
		chunk["water_material"] = mat
	var material: ShaderMaterial = chunk["water_material"]
	material.set_shader_parameter("strength", 0.55 if quality == 2 else 1.0)
	sprite.material = material


func visual_impact(pos: Vector2, col: Color, magic: bool = false) -> void:
	if is_instance_valid(visual_director):
		visual_director.impact(pos, col, magic)


func autosave() -> void :
	var P: Dictionary = Game.P()
	if mode == "over":
		P["x"] = player.position.x
		P["y"] = player.position.y
	Game.save_game()


func shake(a: float) -> void :
	shake_amt = max(shake_amt, a)


func _update_light(instant: bool) -> void :
	var h: float = Game.hour()
	var col: = Color(1, 1, 1)
	var dark: = 0.0
	if mode == "cave":
		match Game.state.get("cave", ""):
			"rift:ember": col = Color(1.0, 0.54, 0.36)
			"rift:glass": col = Color(0.43, 0.85, 1.0)
			_: col = Color(0.32, 0.29, 0.42)
		dark = 1.0
	elif mode == "house":
		col = Color(0.95, 0.88, 0.78)
		dark = 0.4
	else:
		if h < 5.0 or h >= 21.5:
			dark = 1.0
		elif h < 7.0:
			dark = 1.0 - (h - 5.0) / 2.0
		elif h >= 19.0:
			dark = (h - 19.0) / 2.5
		var night_c: = Color(0.13, 0.12, 0.27)
		var dusk_c: = Color(1.0, 0.72, 0.55)
		if dark < 0.5:
			col = Color(1, 1, 1).lerp(dusk_c, dark * 2.0 * (1.0 if h > 12 else 0.6))
		else:
			col = dusk_c.lerp(night_c, (dark - 0.5) * 2.0)
	if weather != null and mode == "over":
		col *= weather.light_mul()
	canvas_mod.color = col
	var e: float = clamp(dark * 1.2, 0.0, 1.0)
	var quality := Game.graphics_quality()
	var light_radius: float = [180.0, 320.0, 520.0, 800.0][quality]
	for l in lights:
		if is_instance_valid(l):
			var near: bool = player == null or l.global_position.distance_squared_to(player.global_position) <= light_radius * light_radius
			l.enabled = near
			if near: l.energy = e * float(l.get_meta("e", 1.0))
	if player != null and player.light != null:
		player.light.energy = e * (0.85 if mode == "cave" else 0.4)
	Game.music(pick_music())



var _battle_until: = 0.0


func pick_music() -> String:
	if mode == "cave":
		return "night.ogg"
	var now: = Time.get_ticks_msec() / 1000.0
	if player != null and mode == "over" and Engine.get_process_frames() % 20 == 0:
		for m in mobs():
			if m.hostile and not m.dead and not m.tamed and m.position.distance_to(player.position) < 260.0 and m.get("aggro") != false:
				_battle_until = now + 8.0
				break
	if now < _battle_until or Game.is_night():
		return "chip_battle.ogg"
	if mode == "house" or (player != null and not town_at(player.position).is_empty()):
		return "chip_town.ogg"
	return "chip_day.ogg"



func ckey(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


func chunk_state(c: Vector2i) -> Dictionary:
	var k: = ckey(c)
	if not Game.state["chunks"].has(k):
		Game.state["chunks"][k] = {"rm": {}, "add": [], "bh": {}}
	return Game.state["chunks"][k]


func _update_chunks(sync: bool) -> void :
	var p: Vector2 = player.position
	var need: = {}
	var want: Array = []
	for ap in (Net.anchors() if Net.is_host else [p]):
		var r: = Rect2(ap - Vector2(820, 560), Vector2(1640, 1120))
		var c0: = Vector2i(floori(r.position.x / CHPX), floori(r.position.y / CHPX))
		var c1: = Vector2i(floori(r.end.x / CHPX), floori(r.end.y / CHPX))
		for cy in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				if not Vector2i(cx, cy) in want:
					want.append(Vector2i(cx, cy))
	for wc in want:
		if true:
			var cx: int = wc.x
			var cy: int = wc.y
			var c: = Vector2i(cx, cy)
			need[c] = true
			if not chunks.has(c) and not pending.has(c):
				if sync:
					var d: Dictionary = gen.gen_chunk(cx, cy)
					_finish_chunk(c, d)
				else:
					pending[c] = WorkerThreadPool.add_task(_gen_task.bind(c))
	for c in chunks.keys():
		if not need.has(c):
			var cd: Dictionary = chunks[c]
			cd["node"].queue_free()
			cd["gnode"].queue_free()
			chunks.erase(c)
	if mode != "over":
		return
	var pc: = Vector2i(floori(p.x / CHPX), floori(p.y / CHPX))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			Game.state["explored"][ckey(pc + Vector2i(dx, dy))] = true


func _gen_task(c: Vector2i) -> void :
	var d: Dictionary = gen.gen_chunk(c.x, c.y)
	res_mutex.lock()
	results.append([c, d])
	res_mutex.unlock()


func _collect_results() -> void :
	res_mutex.lock()
	var take: Array = []
	if results.size() > 0:
		take.append(results.pop_front())
	res_mutex.unlock()
	for r in take:
		WorkerThreadPool.wait_for_task_completion(pending[r[0]])
		pending.erase(r[0])
		if mode == "over" or (mode == "house" and Net.is_host):
			_finish_chunk(r[0], r[1])


func _finish_chunk(c: Vector2i, d: Dictionary) -> void :
	if chunks.has(c):
		return
	var g: = Sprite2D.new()
	g.texture = ImageTexture.create_from_image(d["image"])
	g.centered = false
	g.position = Vector2(c.x * CHPX, c.y * CHPX)
	ground.add_child(g)
	var node: = Node2D.new()
	node.y_sort_enabled = true
	entities.add_child(node)

	var codes: PackedByteArray = d["codes"]
	var body: = StaticBody2D.new()
	body.collision_layer = 8
	node.add_child(body)
	var W: = 18
	for y in 16:
		var run_start: = -1
		for x in 17:
			var w: bool = x < 16 and codes[(y + 1) * W + x + 1] == WorldGen.WATER
			if w and run_start < 0:
				run_start = x
			elif not w and run_start >= 0:
				var cs: = CollisionShape2D.new()
				var sh: = RectangleShape2D.new()
				sh.size = Vector2((x - run_start) * TS - 8, TS - 8)
				cs.shape = sh
				cs.position = Vector2(c.x * CHPX + (run_start + x) * TS / 2.0, c.y * CHPX + y * TS + TS / 2.0)
				body.add_child(cs)
				run_start = -1
	var cst: = chunk_state(c)
	var now: float = Game.minutes()
	for o in d["objs"]:
		var idx: = str(o["i"])
		if cst["rm"].has(idx):
			var kind: String = o["k"]
			if now - float(cst["rm"][idx]) < float(OBJ_REGROW.get(kind, 999999.0)):
				continue
			cst["rm"].erase(idx)
		_make_obj(node, o, c)
	for a in cst["add"]:
		_make_placed(node, a, c)
	chunks[c] = {"node": node, "gnode": g, "codes": codes}
	_apply_water_visual(chunks[c], Game.graphics_quality())


func tile_code(tx: int, ty: int) -> int:
	var c: = Vector2i(floori(float(tx) / 16.0), floori(float(ty) / 16.0))
	if chunks.has(c):
		var codes: PackedByteArray = chunks[c]["codes"]
		var lx: = tx - c.x * 16
		var ly: = ty - c.y * 16
		return codes[(ly + 1) * 18 + lx + 1]
	return gen.code(tx, ty)


func is_water_at(p: Vector2) -> bool:
	if mode == "cave":
		return false
	return tile_code(floori(p.x / TS), floori(p.y / TS)) == WorldGen.WATER



func _sprite_node(sname: String, pos: Vector2, parent: Node, lift: float = 4.0) -> Node2D:
	var n: = Node2D.new()
	n.position = pos
	var s: = Sprite2D.new()
	var tex: Texture2D = Game.res("res://assets/obj/%s.png" % sname)
	s.texture = tex
	s.centered = false
	if tex != null:
		s.position = Vector2( - tex.get_width() / 2.0, - tex.get_height() + lift)
	s.name = "S"
	n.add_child(s)
	parent.add_child(n)
	return n


func _add_collider(n: Node2D, size: Vector2, off: Vector2 = Vector2.ZERO) -> void :
	var b: = StaticBody2D.new()
	b.collision_layer = 1
	var cs: = CollisionShape2D.new()
	var sh: = RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = off
	b.add_child(cs)
	n.add_child(b)


func _make_obj(parent: Node, o: Dictionary, c: Vector2i) -> Node2D:
	var kind: String = o["k"]
	var pos: = Vector2(float(o["x"]), float(o["y"]))
	var n: = _sprite_node(str(o["s"]), pos, parent, 6.0 if kind == "tree" else 4.0)
	n.set_meta("o", o)
	n.set_meta("c", c)
	n.add_to_group("obj")
	if kind in ["tree", "bush"]:
		var sprite: Sprite2D = n.get_node("S")
		sprite.add_to_group("foliage_visual")
		if season_index >= 0:
			sprite.self_modulate = LEAF_COLORS[season_index]
		if Game.graphics_quality() >= 2:
			sprite.material = foliage_material
	match kind:
		"tree":
			_add_collider(n, Vector2(16, 10), Vector2(0, -2))
			n.set_meta("hp", 4)
		"ore", "rock":
			var w: float = n.get_node("S").texture.get_width()
			_add_collider(n, Vector2(w * 0.7, 14), Vector2(0, -6))
			n.set_meta("hp", 4)
		"deco":
			if o.get("solid", false):
				_add_collider(n, Vector2(20, 10), Vector2(0, -4))
		"bush":
			var cst: = chunk_state(c)
			var idx: = str(o["i"])
			if cst["bh"].has(idx) and Game.minutes() - float(cst["bh"][idx]) < 1440.0:
				n.get_node("S").modulate = Color(0.75, 0.85, 0.7)
				n.set_meta("empty", true)
		"cave":
			n.get_node("S").position.y += 8
			_add_collider(n, Vector2(12, 22), Vector2(-25, -6))
			_add_collider(n, Vector2(12, 22), Vector2(25, -6))
			_add_collider(n, Vector2(62, 26), Vector2(0, -30))
			var known: Dictionary = Game.state["towns_known"]
			known["cave:" + str(o["id"])] = [o["x"], o["y"]]
		"den":
			_make_den(n, o)
		"lair":
			_make_lair(n, o)
		"search":
			var sw: float = {"wreck": 60.0, "ruin": 90.0, "grave": 22.0}.get(str(o.get("sk", "")), 36.0)
			_add_collider(n, Vector2(sw, 14), Vector2(0, -6))
			adv.mark_searched_look(n)
		"caravan":
			_add_collider(n, Vector2(150, 16), Vector2(0, -6))
			adv.mark_searched_look(n)
			var known2: Dictionary = Game.state["towns_known"]
			known2["caravan:" + str(o["id"])] = [o["x"], o["y"]]
		"dungeon":
			_add_collider(n, Vector2(28, 14), Vector2(-40, -8))
			_add_collider(n, Vector2(28, 14), Vector2(40, -8))
			var dl: = PointLight2D.new()
			dl.texture = Game.light_texture(128)
			dl.color = Color(0.7, 0.4, 1.0)
			dl.energy = 0.8
			dl.position = Vector2(0, -30)
			n.add_child(dl)
			var known3: Dictionary = Game.state["towns_known"]
			known3["dungeon:" + str(o["id"])] = [o["x"], o["y"]]
		"loot":
			if not str(cave_data.get("id", "")).begins_with("dg:") and Game.state["caves_cleared"].has(cave_data.get("id", "") + ":" + str(o["i"])):
				n.get_node("S").texture = Game.res("res://assets/obj/chest_open.png")
				n.set_meta("opened", true)
			_add_collider(n, Vector2(28, 14), Vector2(0, -6))
	return n


const LAIR_NAMES: = {"witch": "Ведьмино болото", "leshy": "Заповедная чаща", "sandworm": "Кладбище костей"}


func _make_lair(n: Node2D, o: Dictionary) -> void :
	var b: String = o["boss"]
	var deco: = func(img: String, p: Vector2, zi: int = 0, solid: Vector2 = Vector2.ZERO) -> Sprite2D:
		var s: = Sprite2D.new()
		s.texture = Game.res("res://assets/obj/%s.png" % img)
		s.position = p - Vector2(0, s.texture.get_height() / 2.0)
		s.z_index = zi
		n.add_child(s)
		if solid != Vector2.ZERO:
			_add_collider(n, solid, p + Vector2(0, -4))
		return s
	match b:
		"witch":
			_add_collider(n, Vector2(120, 16), Vector2(0, -8))
			for i in 3:
				var pool: Sprite2D = deco.call("swamp_pool%d" % i, Vector2([-150, 150, -20][i], [60, 40, 130][i]) + Vector2(0, 40), -1)
				pool.position.y += 40
			for p in [Vector2(-90, 70), Vector2(110, 90), Vector2(-160, -20), Vector2(170, -30), Vector2(40, 150), Vector2(-60, 160)]:
				deco.call("reeds", p)
			for i in 3:
				deco.call(["tree_dead_a", "tree_dead_oak", "tree_dead_thin"][i], Vector2([-220, 230, 0][i], [-60, 20, -140][i]), 0, Vector2(16, 10))
			var cau: Sprite2D = deco.call("cauldron", Vector2(-70, 34), 0, Vector2(28, 10))
			var bub: = _campfire_fx(n, Vector2(-70, 20), true)
			bub.modulate = Color(0.5, 1, 0.4)
			deco.call("skull", Vector2(60, 40))
		"leshy":
			_add_collider(n, Vector2(46, 18), Vector2(0, -8))
			for i in 7:
				var a: = i * TAU / 7.0 + 0.3
				deco.call("rune_stone", Vector2(cos(a) * 170, sin(a) * 110 + 60), 0, Vector2(20, 10))
			for p in [Vector2(-50, 90), Vector2(70, 110), Vector2(-120, 40), Vector2(110, 20)]:
				deco.call("mushroom", p)
			var gl: = PointLight2D.new()
			gl.texture = Game.light_texture(256)
			gl.color = Color(0.5, 1, 0.5)
			gl.energy = 0.6
			gl.texture_scale = 2.0
			gl.position = Vector2(0, -60)
			n.add_child(gl)
			lights.append(gl)
		"sandworm":
			_add_collider(n, Vector2(60, 12), Vector2(0, -6))
			for p in [Vector2(-130, 50), Vector2(140, 70), Vector2(-40, 150), Vector2(90, -60), Vector2(-170, -40)]:
				deco.call("skull" if randf() < 0.5 else "bone_pile" if ResourceLoader.exists("res://assets/obj/bone_pile.png") else "skull", p)
			deco.call("ribcage", Vector2(160, 160), 0, Vector2(60, 10))
	var known: Dictionary = Game.state["towns_known"]
	known["lair:" + str(o["id"])] = [o["x"], o["y"], b]


func lair_alive(lid: String) -> bool:
	for m in mobs():
		if m.tag == "lair:" + lid and not m.dead:
			return true
	return false


func _check_lairs() -> void :
	for n in get_tree().get_nodes_in_group("obj"):
		var o: Dictionary = n.get_meta("o")
		if o["k"] != "lair":
			continue
		var lid: String = o["id"]
		var killed: = int(Game.state["flags"].get("lair_" + lid, -99))
		if Game.day() - killed < 4 or lair_alive(lid):
			continue
		var near: = false
		for t in Net.targets() if Net.is_host else [player]:
			if is_instance_valid(t) and t.position.distance_to(n.position) < 300.0:
				near = true
		if not near:
			continue
		var at: Vector2 = n.position + Vector2(0, 90)
		var bm = spawn_mob(str(o["boss"]), at, "lair:" + lid, max(1.0, difficulty_at(n.position)))
		bm.home = n.position + Vector2(0, 80)
		bm.always_aggro = true
		hud.banner(LAIR_NAMES.get(str(o["boss"]), "Логово"), "%s пробудил%s!" % [Db.MOBS[str(o["boss"])]["n"], "ась" if o["boss"] == "witch" else "ся"])
		Game.sfx("roar.ogg")
		shake(5.0)


func _make_den(n: Node2D, o: Dictionary) -> void :
	var cleared: bool = Game.state["flags"].get("den_" + str(o["id"]), false)
	var fire: = _campfire_fx(n, Vector2(30, -6), not cleared)
	fire.visible = not cleared
	_add_collider(n, Vector2(44, 14), Vector2(0, -6))
	for p in [Vector2(-40, -20), Vector2(50, 18), Vector2(-20, 30)]:
		var s: = Sprite2D.new()
		var dk: String = ["sacks", "barrels", "logs"][randi() % 3]
		s.texture = Game.res("res://assets/obj/%s.png" % dk)
		s.position = p - Vector2(0, 10)
		n.add_child(s)
		var dw: float = 50.0 if dk == "barrels" else 28.0
		_add_collider(n, Vector2(dw, 12), p + Vector2(0, -2))
	var known: Dictionary = Game.state["towns_known"]
	known["den:" + str(o["id"])] = [o["x"], o["y"]]


func _campfire_fx(parent: Node2D, off: Vector2, with_light: bool = true) -> Node2D:
	var holder: = Node2D.new()
	holder.position = off
	parent.add_child(holder)
	var p: = CPUParticles2D.new()
	p.amount = [8, 16, 30, 48][Game.graphics_quality()]
	p.add_to_group("graphics_campfire")
	p.lifetime = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0
	p.direction = Vector2(0, -1)
	p.spread = 15.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 30.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	var gr: = Gradient.new()
	gr.set_color(0, Color(1, 0.95, 0.5, 1))
	gr.set_color(1, Color(0.8, 0.1, 0.0, 0))
	p.color_ramp = gr
	p.position = Vector2(0, -6)
	holder.add_child(p)
	if with_light:
		var l: = PointLight2D.new()
		l.texture = Game.light_texture(256)
		l.texture_scale = 2.0
		l.color = Color(1, 0.65, 0.3)
		l.position = Vector2(0, -10)
		l.set_meta("e", 0.75)
		holder.add_child(l)
		lights.append(l)
	return holder


func _add_collider_l(n: Node2D, size: Vector2, off: Vector2, layer: int) -> void :
	var b: = StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var cs: = CollisionShape2D.new()
	var sh: = RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = off
	b.add_child(cs)
	n.add_child(b)



func fp_size(oid: String, r: int = 0) -> Vector2i:
	var sz: Array = Db.item(oid).get("size", [1, 1])
	return Vector2i(int(sz[0]), int(sz[1]))



func fp_rect(oid: String, t: Vector2i, r: int = 0) -> Rect2i:
	var s2: = fp_size(oid, r)
	return Rect2i(t.x, t.y - s2.y + 1, s2.x, s2.y)



func rot_count(oid: String) -> int:
	var it: Dictionary = Db.item(oid)
	var n: = int(it.get("rot", 1))
	if n > 1:
		return n
	if it.get("wall", false) or it.get("floor", false) or oid == "campfire":
		return 1
	return 2


func is_mirrored(oid: String, r: int) -> bool:
	return int(Db.item(oid).get("rot", 1)) == 1 and rot_count(oid) == 2 and r % 2 == 1


func sprite_for(oid: String, r: int) -> String:
	var it: Dictionary = Db.item(oid)
	var nrot: = int(it.get("rot", 1))
	if nrot == 4 and r % 4 != 0:
		return "%s_%d" % [it.get("obj", oid), r % 4]
	if nrot == 2 and r % 2 == 1:
		return "%s_1" % it.get("obj", oid)
	return str(it.get("obj", oid))


func placed_pos(oid: String, t: Vector2i) -> Vector2:
	var s2: = fp_size(oid)
	return Vector2(t.x * TS + s2.x * TS / 2.0, (t.y + 1) * TS - 2)


func _make_placed(parent: Node, a: Dictionary, c: Vector2i) -> Node2D:
	var oid: String = a["o"]
	var r: = int(a.get("r", 0))
	var it: Dictionary = Db.item(oid)
	var pos: = placed_pos(oid, Vector2i(int(a["x"]), int(a["y"])))
	var n: Node2D
	if oid == "campfire":
		n = Node2D.new()
		n.position = pos
		parent.add_child(n)
		var logs: = Sprite2D.new()
		logs.texture = Game.res("res://assets/icons/campfire.png")
		logs.position = Vector2(0, -12)
		n.add_child(logs)
		_campfire_fx(n, Vector2(0, -8))
	elif oid == "plot":
		n = _sprite_node("plot", pos, parent, 2.0)
		n.z_index = -5
		n.z_as_relative = false
		var crop: = Sprite2D.new()
		crop.name = "Crop"
		crop.centered = false
		crop.position = Vector2(-16, -64 + 2)
		crop.z_index = 6
		n.add_child(crop)
	elif it.get("floor", false):
		n = _sprite_node(sprite_for(oid, r), pos, parent, 2.0)
		n.z_index = -6 if oid.begins_with("floor") else -5
		n.z_as_relative = false
	else:
		n = _sprite_node(sprite_for(oid, r), pos, parent, 2.0)
		if is_mirrored(oid, r):
			var sp: Sprite2D = n.get_node("S")
			sp.flip_h = true
	if it.has("tint") and n.has_node("S"):
		n.get_node("S").modulate = Db.hexcol(str(it["tint"])).lerp(Color.WHITE, 0.15)
	n.set_meta("p", a)
	n.set_meta("c", c)
	n.add_to_group("placed")
	var vert: = int(it.get("rot", 1)) == 2 and r % 2 == 1
	if it.get("wall", false):
		_add_collider_l(n, Vector2(32, 30), Vector2(0, -14), 1 | 16)
	elif it.get("door", false):
		_add_collider_l(n, Vector2(10, 30) if vert else Vector2(32, 10), Vector2(0, -14) if vert else Vector2(0, -6), 32)
	elif it.has("solid"):
		var sv: Array = it["solid"]
		var sz: = Vector2(float(sv[0]), float(sv[1]))
		if vert:
			sz = Vector2(sz.y, 30.0)
		_add_collider_l(n, sz, Vector2(0, - sz.y / 2.0 - 1.0), 1 | 16)
	if it.has("light"):
		var l: = PointLight2D.new()
		l.texture = Game.light_texture(256)
		l.texture_scale = 1.6 if float(it["light"]) >= 0.5 else 1.0
		l.color = Db.hexcol(str(it["lcol"])).lerp(Color.WHITE, 0.3) if it.has("lcol") else Color(1, 0.75, 0.4)
		l.position = Vector2(0, float(it.get("lh", -30)))
		l.set_meta("e", float(it["light"]))
		n.add_child(l)
		lights.append(l)
	if oid == "plot":
		_refresh_crop(n)
	return n


func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TS), floori(p.y / TS))


func _fp_of(n) -> Rect2i:
	var a: Dictionary = n.get_meta("p")
	return fp_rect(str(a["o"]), Vector2i(int(a["x"]), int(a["y"])), int(a.get("r", 0)))


func _is_floorish(oid: String) -> bool:
	return Db.item(oid).get("floor", false) or oid == "plot"


func placed_at(t: Vector2i, floors_too: bool = true) -> Variant:
	var found = null
	for n in get_tree().get_nodes_in_group("placed"):
		if not _fp_of(n).has_point(t):
			continue
		var a: Dictionary = n.get_meta("p")
		if _is_floorish(str(a["o"])):
			if floors_too and found == null:
				found = n
			continue
		return n
	return found


func can_place(t: Vector2i, oid: String, r: int = 0) -> bool:
	if mode != "over":
		return false
	var rect: = fp_rect(oid, t, r)
	var is_floor: = _is_floorish(oid)
	for yy in range(rect.position.y, rect.end.y):
		for xx in range(rect.position.x, rect.end.x):
			if tile_code(xx, yy) == WorldGen.WATER:
				return false
			if not gen.town_for_tile(xx, yy, 2).is_empty() and oid != "plot":
				return false
	for n in get_tree().get_nodes_in_group("placed"):
		if not _fp_of(n).intersects(rect):
			continue
		var a: Dictionary = n.get_meta("p")
		var other_floor: = _is_floorish(str(a["o"]))
		if is_floor == other_floor or a["o"] == "plot":
			return false
	var area: = Rect2(rect.position * TS, rect.size * TS).grow(-4)
	for n in get_tree().get_nodes_in_group("obj"):
		if area.grow(6).has_point(n.position - Vector2(0, 6)):
			return false
	if not is_floor and not Db.item(oid).get("door", false) and area.grow(4).has_point(player.position):
		return false
	return true


func place(t: Vector2i, oid: String, data: Dictionary = {}, r: int = 0) -> bool:
	if not can_place(t, oid, r):
		return false
	var c: = Vector2i(floori(float(t.x) / 16.0), floori(float(t.y) / 16.0))
	var a: = {"o": oid, "x": t.x, "y": t.y, "d": data, "r": r}
	chunk_state(c)["add"].append(a)
	if chunks.has(c):
		_make_placed(chunks[c]["node"], a, c)
	Game.sfx("build.ogg")
	Net.on_place(a)
	return true



func place_remote(t: Vector2i, oid: String, data: Dictionary, r: int) -> void :
	var c: = Vector2i(floori(float(t.x) / 16.0), floori(float(t.y) / 16.0))
	for e in chunk_state(c)["add"]:
		if int(e["x"]) == t.x and int(e["y"]) == t.y and str(e["o"]) == oid:
			return
	var a: = {"o": oid, "x": t.x, "y": t.y, "d": data, "r": r}
	chunk_state(c)["add"].append(a)
	if chunks.has(c) and mode == "over":
		_make_placed(chunks[c]["node"], a, c)


func unplace_remote(t: Vector2i, oid: String) -> void :
	for n in get_tree().get_nodes_in_group("placed"):
		var a: Dictionary = n.get_meta("p")
		if int(a["x"]) == t.x and int(a["y"]) == t.y and str(a["o"]) == oid:
			chunk_state(n.get_meta("c"))["add"].erase(a)
			for l in n.get_children():
				if l is PointLight2D:
					lights.erase(l)
			n.queue_free()
			return
	var c: = Vector2i(floori(float(t.x) / 16.0), floori(float(t.y) / 16.0))
	var lst: Array = chunk_state(c)["add"]
	for e in lst.duplicate():
		if int(e["x"]) == t.x and int(e["y"]) == t.y and str(e["o"]) == oid:
			lst.erase(e)


func rm_natural_remote(ck: String, idx: String) -> void :
	var parts: = ck.split(",")
	var c: = Vector2i(int(parts[0]), int(parts[1]))
	chunk_state(c)["rm"][idx] = Game.minutes()
	for n in get_tree().get_nodes_in_group("obj"):
		if n.has_meta("c") and n.get_meta("c") == c and str(n.get_meta("o").get("i", "")) == idx:
			n.queue_free()



func player_bubble(who: Node2D, text: String) -> void :
	cutscene.bubble(who, text, 3.5)



func remove_placed(n: Node2D, give_item: bool = false, keep_data: bool = false) -> void :
	var a: Dictionary = n.get_meta("p")
	var c: Vector2i = n.get_meta("c")
	var lst: Array = chunk_state(c)["add"]
	lst.erase(a)
	Net.on_unplace(a)
	if a["o"] == "chest" and not keep_data:
		var key: = "%d,%d" % [a["x"], a["y"]]
		var cont: Array = Game.state["containers"].get(key, [])
		for s in cont:
			if not s.is_empty():
				drop_item(str(s["id"]), int(s["c"]), n.position)
		Game.state["containers"].erase(key)
	if Db.item(str(a["o"])).get("bed", false) and Game.state["home"].size() == 2 and int(Game.state["home"][0]) == int(a["x"]) and int(Game.state["home"][1]) == int(a["y"]):
		Game.state["home"] = []
	if a["o"] != "plot" and not keep_data:
		if give_item and Game.add_item(str(a["o"]), 1) == 0:
			hud.pickup_note(str(a["o"]), 1)
		else:
			drop_item(a["o"], 1, n.position)
	for l in n.get_children():
		if l is PointLight2D:
			lights.erase(l)
	n.queue_free()
	Game.sfx("build.ogg", -4)



func move_placed(n: Node2D, t: Vector2i, r: int) -> bool:
	var a: Dictionary = n.get_meta("p")
	var oid: String = a["o"]
	var old_r: = int(a.get("r", 0))
	var old_t: = Vector2i(int(a["x"]), int(a["y"]))

	n.remove_from_group("placed")
	var ok: = can_place(t, oid, r)
	n.add_to_group("placed")
	if not ok:
		return false
	var cont = null
	if oid == "chest":
		cont = Game.state["containers"].get("%d,%d" % [old_t.x, old_t.y], null)
		Game.state["containers"].erase("%d,%d" % [old_t.x, old_t.y])
	var was_home: bool = Game.state["home"].size() == 2 and int(Game.state["home"][0]) == old_t.x and int(Game.state["home"][1]) == old_t.y
	remove_placed(n, false, true)
	n.remove_from_group("placed")
	place(t, oid, a.get("d", {}), r)
	if cont != null:
		Game.state["containers"]["%d,%d" % [t.x, t.y]] = cont
	if was_home:
		Game.state["home"] = [t.x, t.y]
	return true


func remove_natural(n: Node2D) -> void :
	var o: Dictionary = n.get_meta("o")
	var c: Vector2i = n.get_meta("c")
	chunk_state(c)["rm"][str(o["i"])] = Game.minutes()
	Net.on_rm_natural(ckey(c), str(o["i"]))
	n.queue_free()



func _refresh_crop(n: Node2D) -> void :
	var a: Dictionary = n.get_meta("p")
	var d: Dictionary = a["d"]
	var crop: Sprite2D = n.get_node("Crop")
	var s: Sprite2D = n.get_node("S")
	s.modulate = Color(0.75, 0.7, 0.85) if float(d.get("wet", -9999.0)) > Game.minutes() - 720.0 else Color.WHITE
	if not d.has("crop"):
		crop.texture = null
		return
	var cd: Dictionary = Db.CROPS[d["crop"]]
	var st: = crop_stage(d)
	var at: = AtlasTexture.new()
	at.atlas = Game.res("res://assets/crops/crops.png")
	at.region = Rect2(int(cd["x"]) * 32, st * 64, 32, 64)
	crop.texture = at


func crop_stage(d: Dictionary) -> int:
	if not d.has("crop"):
		return -1
	var cd: Dictionary = Db.CROPS[d["crop"]]
	var grow: = float(cd["grow"])
	grow *= Game.perk("crop")
	var prog: = float(d.get("prog", 0.0))
	return clamp(int(prog / grow * 3.0), 0, 3)


func _update_crops() -> void :
	var now: float = Game.minutes()
	var spr_pos: Array = []
	for n in get_tree().get_nodes_in_group("placed"):
		if n.get_meta("p")["o"] == "sprinkler":
			spr_pos.append(n.position)
	for n in get_tree().get_nodes_in_group("placed"):
		var a: Dictionary = n.get_meta("p")
		if a["o"] != "plot":
			continue
		var d: Dictionary = a["d"]
		if weather != null and weather.is_wet() and mode == "over":
			d["wet"] = now
		for sp in spr_pos:
			if abs(sp.x - n.position.x) <= 2.5 * TS and abs(sp.y - n.position.y) <= 2.5 * TS:
				d["wet"] = now
				break
		if d.has("crop"):
			var last: = float(d.get("last", now))
			var dt: float = max(0.0, now - last)
			var wet: = float(d.get("wet", -9999.0)) > now - 720.0
			d["prog"] = float(d.get("prog", 0.0)) + dt * (1.0 if wet else 0.45)
			d["last"] = now
		_refresh_crop(n)



const HOUSE_DOOR: = {"b_brickhouse": [130, 262], "b_inn": [210, 250], "b_castle": [112, 372], "b_church": [128, 356], "b_alchemy": [100, 232]}



func town_layout(t: Dictionary) -> Array:
	var L: Array = []
	if t["capital"]:
		L = [
			{"s": "b_castle", "x": -240, "y": -700, "kind": "castle"}, 
			{"s": "b_statue", "x": -360, "y": -170}, {"s": "b_statue", "x": 320, "y": -170}, 
			{"s": "b_lamp", "x": -260, "y": -130}, {"s": "b_lamp", "x": 230, "y": -130}, 
			{"s": "b_brickhouse", "x": -720, "y": -620, "kind": "home"}, 
			{"s": "b_alchemy", "x": -700, "y": -300, "kind": "alchemy"}, 
			{"s": "b_church", "x": 470, "y": -720, "kind": "church"}, 
			{"s": "b_brickhouse", "x": 465, "y": -235, "kind": "shop"}, 
			{"s": "b_inn", "x": -455, "y": 90, "kind": "inn"}, 
			{"s": "b_inn", "x": 70, "y": 90, "kind": "guild"}, 
			{"s": "b_stall_a", "x": -600, "y": 400, "kind": "stall", "job": "farmer"}, 
			{"s": "b_stall_b", "x": -465, "y": 400, "kind": "stall", "job": "hunter"}, 
			{"s": "b_stall_a", "x": -330, "y": 400, "kind": "stall", "job": "healer"}, 
			{"s": "b_stall_b", "x": -195, "y": 400, "kind": "stall", "job": "baker"}, 
			{"s": "b_stall_a", "x": 70, "y": 400, "kind": "stall", "job": "carpenter"}, 
			{"s": "b_stall_b", "x": 205, "y": 400, "kind": "stall", "job": "smith"}, 
			{"s": "b_stall_a", "x": 340, "y": 400, "kind": "stall", "job": "jeweler"}, 
			{"s": "b_stall_b", "x": 475, "y": 400, "kind": "stall", "job": "merchant"}, 
			{"s": "b_well", "x": -40, "y": 190, "board": true}, 
			{"s": "b_statue", "x": -120, "y": -110}, {"s": "b_statue", "x": 90, "y": -110}, 
			{"s": "b_lamp", "x": -110, "y": -60}, {"s": "b_lamp", "x": 90, "y": -60}, {"s": "b_lamp", "x": -110, "y": 260}, {"s": "b_lamp", "x": 90, "y": 260}, 
			{"s": "b_lamp", "x": -110, "y": 560}, {"s": "b_lamp", "x": 90, "y": 560}, 
		]
	else:
		L = [
			{"s": "b_alchemy", "x": -560, "y": -500, "kind": "alchemy"}, 
			{"s": "b_church", "x": -305, "y": -580, "kind": "church"}, 
			{"s": "b_inn", "x": 80, "y": -470, "kind": "inn"}, 
			{"s": "b_inn", "x": -460, "y": 100, "kind": "guild"}, 
			{"s": "b_stall_a", "x": 80, "y": 100, "kind": "stall", "job": "farmer"}, 
			{"s": "b_stall_b", "x": 215, "y": 100, "kind": "stall", "job": "hunter"}, 
			{"s": "b_stall_a", "x": 350, "y": 100, "kind": "stall", "job": "carpenter"}, 
			{"s": "b_brickhouse", "x": 240, "y": 330, "kind": "shop"}, 
			{"s": "b_brickhouse", "x": -570, "y": 372, "kind": "home"}, 
			{"s": "b_brickhouse", "x": -300, "y": 372, "kind": "home"}, 
			{"s": "b_well", "x": -40, "y": -150, "board": true}, 
			{"s": "b_lamp", "x": -110, "y": -70}, {"s": "b_lamp", "x": 70, "y": -70}, {"s": "b_lamp", "x": -110, "y": 70}, {"s": "b_lamp", "x": 70, "y": 70}, 
			{"s": "b_lamp", "x": -110, "y": 330}, {"s": "b_lamp", "x": 70, "y": 330}, 
		]
		var rk: String = t.get("rank", "city")
		if rk == "village":
			L = L.filter( func(b): return not (b.get("kind", "") in ["guild", "shop"]) and not (b["s"] == "b_brickhouse" and int(b["y"]) > 300 and int(b["x"]) < -400) and not (b.get("job", "") == "carpenter"))
		elif rk == "town":
			L = L.filter( func(b): return b.get("kind", "") != "guild")
	return L


func town_half(t: Dictionary) -> float:
	return (int(t["r"]) + 1) * TS + 16.0


func town_center_px(t: Dictionary) -> Vector2:
	return Vector2(int(t["cx"]) * TS + 16, int(t["cy"]) * TS + 16)


func _update_towns() -> void :
	var p: Vector2 = player.position
	var want: = {}
	for t in gen.nearest_towns(floori(p.x / TS), floori(p.y / TS), 1):
		var key: = Vector2i(int(t["rx"]), int(t["ry"]))
		if town_center_px(t).distance_to(p) < 1900.0:
			want[key] = t
	for key in want.keys():
		if not towns_spawned.has(key):
			_spawn_town(want[key])
	for key in towns_spawned.keys():
		if not want.has(key):
			var t2: Dictionary = gen.town(key.x, key.y)
			if town_center_px(t2).distance_to(p) > 2700.0:
				towns_spawned[key].queue_free()
				towns_spawned.erase(key)


func _spawn_town(t: Dictionary) -> void :
	var key: = Vector2i(int(t["rx"]), int(t["ry"]))
	var node: = Node2D.new()
	node.y_sort_enabled = true
	entities.add_child(node)
	towns_spawned[key] = node
	var center: = town_center_px(t)
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash("town%d_%d_%d" % [key.x, key.y, int(Game.state["seed"])])
	var homes: Array = []
	var stalls: Array = []
	var hi: = 0
	for b in town_layout(t):
		var tex: Texture2D = Game.res("res://assets/obj/%s.png" % b["s"])
		var tl: Vector2 = center + Vector2(b["x"], b["y"])
		var h: = tex.get_height()
		var w: = tex.get_width()
		var base_y: = tl.y + h
		var n: = Node2D.new()
		n.position = Vector2(tl.x + w / 2.0, base_y)
		var s: = Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2( - w / 2.0, - h)
		n.add_child(s)
		node.add_child(n)
		var kind: String = b.get("kind", "deco")
		if not b["s"] in ["b_lamp", "b_well", "b_church", "b_alchemy"]:
			s.modulate = t.get("kinfo", {}).get("tint", Color.WHITE)
		if kind == "guild":
			s.modulate = Color(0.85, 0.9, 1.1)
			var sg: = Sprite2D.new()
			sg.texture = Game.res("res://assets/obj/wall_shield.png")
			sg.position = Vector2(w / 2.0 - 30, - h + 110)
			sg.scale = Vector2(1.5, 1.5)
			n.add_child(sg)
			var flag: = Label.new()
			flag.text = "ГИЛЬДИЯ"
			flag.add_theme_font_size_override("font_size", 11)
			flag.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
			flag.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			flag.add_theme_constant_override("outline_size", 4)
			flag.position = Vector2(-34, - h + 92)
			n.add_child(flag)
		elif kind == "shop":
			var sg2: = Sprite2D.new()
			sg2.texture = Game.res("res://assets/obj/sign.png")
			sg2.position = Vector2(48, -60)
			n.add_child(sg2)
		var solid_h: = h * 0.55
		if b["s"] == "b_lamp":
			var l: = PointLight2D.new()
			l.texture = Game.light_texture(256)
			l.texture_scale = 1.5
			l.color = Color(1, 0.82, 0.5)
			l.position = Vector2(0, - h + 10)
			l.set_meta("e", 0.6)
			n.add_child(l)
			lights.append(l)
			_add_town_collider(node, Rect2(Vector2(tl.x + w / 2.0 - 5, base_y - 8), Vector2(10, 8)))
		elif b["s"] == "b_castle":
			_add_town_collider(node, Rect2(tl + Vector2(0, 60), Vector2(w, h - 260)))
			_add_town_collider(node, Rect2(tl + Vector2(290, h - 200), Vector2(190, 190)))
		elif b["s"] == "b_church":
			_add_town_collider(node, Rect2(Vector2(tl.x + 6, base_y - 230), Vector2(w - 12, 216)))
			var bell: = PointLight2D.new()
			bell.texture = Game.light_texture(256)
			bell.texture_scale = 1.2
			bell.color = Color(1, 0.85, 0.55)
			bell.position = Vector2(0, -40)
			bell.set_meta("e", 0.5)
			n.add_child(bell)
			lights.append(bell)
		elif b["s"] == "b_statue":
			_add_town_collider(node, Rect2(Vector2(tl.x + 4, base_y - 16), Vector2(w - 8, 14)))
		elif kind == "stall":
			_add_town_collider(node, Rect2(Vector2(tl.x + 4, base_y - 46), Vector2(w - 8, 42)))
			stalls.append({"pos": Vector2(tl.x + w / 2.0, base_y - 62), "front": Vector2(tl.x + w / 2.0, base_y + 14), "job": b.get("job", "merchant"), "node": n})
		else:
			_add_town_collider(node, Rect2(Vector2(tl.x + 4, base_y - solid_h), Vector2(w - 8, solid_h - 4)))

		var sort_off: = 4.0
		if b["s"] == "b_church":
			sort_off = 14.0
		elif b["s"] == "b_castle":
			sort_off = 10.0
		elif b["s"] in ["b_lamp", "b_statue"]:
			sort_off = 0.0
		if sort_off > 0.0:
			n.position.y -= sort_off
			for c in n.get_children():
				c.position.y += sort_off
		if b["s"] == "b_castle":


			const WING_W: = 290
			const WING_H: = 368
			s.region_enabled = true
			s.region_rect = Rect2(WING_W, 0, w - WING_W, h)
			s.position.x += WING_W
			var n2: = Node2D.new()
			n2.position = Vector2(tl.x + WING_W / 2.0, tl.y + WING_H - 8)
			var s2: = Sprite2D.new()
			s2.texture = tex
			s2.centered = false
			s2.region_enabled = true
			s2.region_rect = Rect2(0, 0, WING_W, WING_H)
			s2.position = Vector2( - WING_W / 2.0, - (WING_H - 8))
			s2.modulate = s.modulate
			n2.add_child(s2)
			node.add_child(n2)
		if b.get("board", false):
			n.set_meta("board", t)
			n.add_to_group("board")
		if kind in ["home", "inn", "guild", "shop", "castle", "church", "alchemy"]:
			var dd: Array = HOUSE_DOOR[b["s"]]
			var dpos: Vector2 = tl + Vector2(float(dd[0]), float(dd[1]))
			var house: = {"id": "h%d_%d_%d" % [key.x, key.y, hi], "kind": kind, "door": [dpos.x, dpos.y], "town": t, "residents": []}
			var dn: = Node2D.new()
			dn.position = dpos
			dn.set_meta("house", house)
			dn.add_to_group("town_door")
			node.add_child(dn)
			homes.append(house)
			hi += 1
	_spawn_town_walls(node, t, center)
	_spawn_banners(node, t, center)

	var rk: String = t.get("rank", "city")
	var jobs: Array = ["merchant", "smith", "farmer", "healer", "villager", "child", "hunter", "villager", "child"]
	if t["capital"]:
		jobs = ["merchant", "smith", "healer", "farmer", "villager", "villager", "child", "hunter", "villager", "child", "knight", "lady", "jester", "villager"]
	elif rk == "city":
		jobs += ["knight", "lady", "villager"]
	elif rk == "village":
		jobs = ["farmer", "farmer", "villager", "child", "hunter", "villager", "child"]
	var ni: = 0
	var res_homes: Array = homes.filter( func(hh): return hh["kind"] == "home")
	for i in jobs.size():
		var job: String = jobs[i]
		var home: Vector2 = center + Vector2(rng.randf_range(-200, 200), rng.randf_range(-120, 200))
		var house_ref = null
		if res_homes.size() > 0:
			house_ref = res_homes[i % res_homes.size()]
			home = _v(house_ref["door"]) + Vector2(rng.randf_range(-40, 40), 30)
		var npc = _make_town_npc(node, t, key, ni, job, rng, home)
		ni += 1
		if npc != null and house_ref != null:
			house_ref["residents"].append(npc.nid)
			npc.set_meta("house", house_ref["id"])

	for hh in homes:
		var hjob: String = {"inn": "innkeeper", "guild": "guildmaster", "shop": "merchant"}.get(hh["kind"], "")
		if hjob != "":
			var keeper = _make_town_npc(node, t, key, ni, hjob, rng, _v(hh["door"]) + Vector2(20, 26))
			ni += 1
			if keeper != null:
				hh["residents"].append(keeper.nid)
				keeper.set_meta("house", hh["id"])

	for st in stalls:
		var v = _make_town_npc(node, t, key, ni, st["job"], rng, st["pos"])
		ni += 1
		if v != null:
			v.set_meta("fixed", true)
			v.position = st["pos"]
			st["node"].set_meta("vendor", v)
			st["node"].set_meta("front", st["front"])
			st["node"].add_to_group("stall")

	if not t["capital"]:
		var ru: Dictionary = t.get("ruler", {})
		var rpos: Vector2 = center + Vector2(60, -40 if rk != "village" else -150)
		var ruler = _make_town_npc(node, t, key, ni, str(ru.get("job", "elder")), rng, rpos)
		ni += 1
		if ruler != null:
			ruler.set_meta("fixed", true)
			ruler.set_meta("ruler", true)
		var esc: int = {"city": 2, "town": 1}.get(rk, 0)
		for e in esc:
			var eg = _make_town_npc(node, t, key, ni, "royal", rng, rpos + Vector2(-46 + e * 92, 30))
			ni += 1
			if eg != null:
				eg.set_meta("fixed", true)
	else:

		for gp in [Vector2(-168, -300), Vector2(-88, -300), Vector2(-168, -230), Vector2(-88, -230), Vector2(-260, -150), Vector2(10, -150)]:
			var rg = _make_town_npc(node, t, key, ni, "royal", rng, center + gp)
			ni += 1
			if rg != null:
				rg.set_meta("fixed", true)

	var half: = town_half(t)
	var gates: = [Vector2(0, half), Vector2(0, - half), Vector2(half, 0), Vector2( - half, 0)]
	if t["capital"]:
		gates.remove_at(1)
	if rk == "village":
		gates = [Vector2(0, half)]
	var frames := SpriteFrames.new()
	var banner_sheet := preload("res://assets/chronicle/standard.svg")
	for frame in 8:
		var tile := AtlasTexture.new()
		tile.atlas = banner_sheet
		tile.region = Rect2(32 * frame, 0, 32, 48)
		frames.add_frame("default", tile)
	frames.set_animation_speed("default", 8.0)
	for g in gates:
		var flag := AnimatedSprite2D.new()
		flag.sprite_frames = frames
		flag.offset = Vector2(12, -23)
		flag.position = center + g + Vector2(g.y, g.x).normalized() * 50.0
		node.add_child(flag)
		flag.play("default")
		var side: Vector2 = Vector2(g.y, g.x).normalized() * 70.0
		for sgn in [-1.0, 1.0]:
			var gd = _make_town_npc(node, t, key, ni, "militia" if rk == "village" else "guard", rng, center + g - g.normalized() * 30.0 + side * sgn)
			ni += 1
			if gd != null:
				gd.set_meta("post", true)
	for i in {"capital": 6, "city": 4, "town": 2, "village": 1}.get(rk, 2):
		_make_town_npc(node, t, key, ni, "militia" if rk == "village" else "guard", rng, center + Vector2(rng.randf_range(-260, 260), rng.randf_range(-200, 200)))
		ni += 1

	var rng2: = RandomNumberGenerator.new()
	rng2.seed = hash("life%d_%d_%d" % [key.x, key.y, int(Game.state["seed"])])
	var extra: Array = {"village": ["lumberjack"], "town": ["lumberjack", "adventurer"], "city": ["lumberjack", "lumberjack", "adventurer", "adventurer"]}.get(rk, ["lumberjack", "adventurer"])
	if t["capital"]:
		extra = ["lumberjack", "lumberjack", "adventurer", "adventurer", "adventurer"]
	for ei in extra.size():
		var eh: Vector2 = center + Vector2(rng2.randf_range(-160, 160), rng2.randf_range(-100, 160))
		if res_homes.size() > 0:
			var hr: Dictionary = res_homes[(ei * 3 + 1) % res_homes.size()]
			eh = _v(hr["door"]) + Vector2(rng2.randf_range(-40, 40), 30)
			var en = _make_town_npc(node, t, key, 300 + ei, extra[ei], rng2, eh)
			if en != null:
				hr["residents"].append(en.nid)
				en.set_meta("house", hr["id"])
		else:
			_make_town_npc(node, t, key, 300 + ei, extra[ei], rng2, eh)
	var tk: = "town:%d,%d" % [key.x, key.y]
	Game.state["towns_known"][tk] = [center.x, center.y, t["name"], t["capital"]]
	node.set_meta("houses", homes)


func _make_town_npc(node: Node2D, t: Dictionary, key: Vector2i, i: int, job: String, rng: RandomNumberGenerator, home: Vector2):
	var nid: = "n%d_%d_%d" % [key.x, key.y, i]
	var info: Dictionary = Game.state["npcs"].get(nid, {})
	var gender: = "f" if rng.randf() < 0.5 else "m"
	if job == "king":
		gender = "m"
	elif job == "queen":
		gender = "f"
	if info.get("status", "") == "spouse" or info.get("gone", false):
		return null
	var npc: = CharacterBody2D.new()
	npc.set_script(NpcScript)
	npc.world = self
	npc.setup(nid, job, gender, rng, t, home)
	dress_for_kingdom(npc, t, rng)
	npc.position = home + Vector2(rng.randf_range(-20, 20), rng.randf_range(0, 20))
	node.add_child(npc)
	return npc



func dress_for_kingdom(npc, t: Dictionary, rng: RandomNumberGenerator) -> void :
	var ki: Dictionary = t.get("kinfo", {})
	if ki.is_empty():
		return
	var col: String = ki["col"]
	match npc.job:
		"guard":
			npc.look["hat"] = ki["helm"]
			npc.look["cape"] = col
		"royal", "knight":
			npc.look["hat"] = "helm_great" if npc.job == "royal" else ki["helm"]
			npc.look["cape"] = col
		"king", "queen", "count":
			npc.look["cape"] = col
		"count", "baron", "elder":
			pass
	if npc.job in ["count", "baron", "elder"]:
		var ru: Dictionary = t.get("ruler", {})
		if not ru.is_empty():
			npc.npc_name = ru["name"]
			npc.gender = ru["g"]
			npc.look = LpcScript.random_look(rng, ru["g"], npc.job)
			if npc.job == "count":
				npc.look["cape"] = col
	if npc.job == "king":
		npc.npc_name = str(ki["king"])
	elif npc.job == "queen":
		npc.npc_name = str(ki["queen"])



func _spawn_banners(node: Node2D, t: Dictionary, center: Vector2) -> void :
	var ki: Dictionary = t.get("kinfo", {})
	if ki.is_empty():
		return
	var col: = Db.hexcol(str(ki["col"]))
	var half: = town_half(t)
	var spots: Array = [center + Vector2(-150, half - 10), center + Vector2(150, half - 10), center + Vector2(-60, -40), center + Vector2(40, -40)]
	if t["capital"]:
		spots += [center + Vector2(-200, -140), center + Vector2(-60, -140)]
	for sp in spots:
		var f: = Node2D.new()
		f.position = sp
		var pole: = Line2D.new()
		pole.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -88)])
		pole.width = 3
		pole.default_color = Color(0.35, 0.25, 0.15)
		f.add_child(pole)
		var cloth: = Polygon2D.new()
		cloth.polygon = PackedVector2Array([Vector2(2, -86), Vector2(30, -84), Vector2(28, -58), Vector2(16, -64), Vector2(2, -56)])
		cloth.color = col
		f.add_child(cloth)
		var emb: = Polygon2D.new()
		emb.polygon = PackedVector2Array([Vector2(12, -80), Vector2(20, -80), Vector2(20, -70), Vector2(16, -66), Vector2(12, -70)])
		emb.color = col.lightened(0.55) if col.get_luminance() < 0.6 else col.darkened(0.5)
		f.add_child(emb)
		node.add_child(f)
		var tw: = cloth.create_tween().set_loops()
		tw.tween_property(cloth, "skew", 0.1, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(cloth, "skew", -0.06, 1.1).set_trans(Tween.TRANS_SINE)



func _spawn_town_walls(node: Node2D, t: Dictionary, center: Vector2) -> void :
	var r: = int(t["r"]) + 1
	var gate_w: = 2
	var rk: String = t.get("rank", "city")
	var wall_tex: Texture2D = Game.res("res://assets/obj/%s.png" % {"village": "fence", "town": "wall_stone"}.get(rk, "wall_dark"))
	var cx: = int(t["cx"])
	var cy: = int(t["cy"])
	var sides: = [[Vector2i( - r, - r), Vector2i(1, 0)], [Vector2i( - r, r), Vector2i(1, 0)], [Vector2i( - r, - r), Vector2i(0, 1)], [Vector2i(r, - r), Vector2i(0, 1)]]
	for sd in sides:
		var start: Vector2i = sd[0]
		var dir: Vector2i = sd[1]
		var run_start: = -1
		for i in range(0, 2 * r + 2):
			var off: Vector2i = start + dir * i
			var along: int = off.x if dir.x != 0 else off.y
			var is_gate: = absi(along) <= gate_w and i <= 2 * r
			if t["capital"] and off.y == - r and dir.x != 0:
				is_gate = false
			var solid: = i <= 2 * r and not is_gate
			if solid:
				var tp: = Vector2((cx + off.x) * TS + 16, (cy + off.y + 1) * TS - 2)
				var sn: = Node2D.new()
				sn.position = tp
				var sp: = Sprite2D.new()
				sp.texture = wall_tex
				sp.centered = false
				sp.position = Vector2(-16, - wall_tex.get_height() + 2)
				sp.modulate = t.get("kinfo", {}).get("tint", Color.WHITE)
				sn.add_child(sp)
				node.add_child(sn)
				if run_start < 0:
					run_start = i
			if not solid and run_start >= 0:
				var a0: Vector2i = start + dir * run_start
				var a1: Vector2i = start + dir * (i - 1)
				var r0: = Vector2((cx + a0.x) * TS, (cy + a0.y) * TS)
				var r1: = Vector2((cx + a1.x + 1) * TS, (cy + a1.y + 1) * TS)
				_add_town_collider(node, Rect2(r0, r1 - r0))
				run_start = -1
	var half: = town_half(t)
	var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	if rk == "village":
		corners = []
	elif rk == "town":
		corners = [Vector2(-1, 1), Vector2(1, 1)]
	for c in corners:
		_make_tower(node, center + c * (half - 4.0))
	if t["capital"]:
		for c2 in [Vector2(-110, half), Vector2(110, half)]:
			_make_tower(node, center + c2)

	for g in [Vector2(0, half), Vector2(0, - half), Vector2(half, 0), Vector2( - half, 0)]:
		if t["capital"] and g.y < 0:
			continue
		var side: = Vector2(g.y, g.x).normalized() * (gate_w + 1.2) * TS
		for sgn in [-1.0, 1.0]:
			var fn: = _sprite_node("standing_torch", center + g + side * sgn + Vector2(0, 30), node, 2.0)
			var l: = PointLight2D.new()
			l.texture = Game.light_texture(256)
			l.texture_scale = 1.6
			l.color = Color(1, 0.7, 0.35)
			l.position = Vector2(0, -70)
			l.set_meta("e", 0.8)
			fn.add_child(l)
			lights.append(l)


class Tower extends Node2D:
	var world
	var cd: = 0.0

	func _process(delta: float) -> void :
		cd -= delta
		if cd > 0.0 or world.mode != "over":
			return
		cd = 1.1
		var best = null
		var bd: = 420.0
		for m in world.mobs():
			if m.dead or not m.hostile or m.tamed:
				continue
			var d: float = m.position.distance_to(position)
			if d < bd:
				bd = d
				best = m
		if best == null:
			return
		var from: = position + Vector2(0, -150)
		var v: Vector2 = (best.position + Vector2(0, -12) - from).normalized() * 420.0
		world.spawn_projectile(from, v, 22.0 + world.difficulty_at(position) * 8.0, "player", "arrow", best)
		Game.sfx("bow.ogg", -16, 0.2)


func _make_tower(node: Node2D, pos: Vector2) -> void :
	var tw: = Tower.new()
	tw.world = self
	tw.position = pos
	var tex: Texture2D = Game.res("res://assets/obj/b_tower.png")
	var s: = Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2( - tex.get_width() / 2.0, - tex.get_height())
	tw.add_child(s)
	node.add_child(tw)
	_add_town_collider(node, Rect2(pos - Vector2(tex.get_width() / 2.0 - 4, 30), Vector2(tex.get_width() - 8, 28)))



func safe_at(p: Vector2) -> bool:
	if mode == "house":
		return true
	if mode != "over":
		return false
	return not gen.town_for_tile(floori(p.x / TS), floori(p.y / TS), 0).is_empty()


func town_at(p: Vector2) -> Dictionary:
	return gen.town_for_tile(floori(p.x / TS), floori(p.y / TS), 1)


func _add_town_collider(parent: Node, r: Rect2) -> void :
	var b: = StaticBody2D.new()
	b.collision_layer = 1 | 16
	var cs: = CollisionShape2D.new()
	var sh: = RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	b.add_child(cs)
	parent.add_child(b)


func current_town() -> Dictionary:
	var p: Vector2 = player.position
	return gen.town_for_tile(floori(p.x / TS), floori(p.y / TS), 3)


func _check_region_names() -> void :
	var p: Vector2 = player.position
	var tx: = floori(p.x / TS)
	var ty: = floori(p.y / TS)
	var reg: Vector2i = gen.region_of(tx, ty)
	var k: Vector2i = gen.kingdom_key(reg.x, reg.y)
	var kname: String = gen.kingdom_name(k)
	if kname != last_kingdom:
		if last_kingdom != "":
			var ki: Dictionary = gen.kingdom_info(k)
			hud.banner("Королевство " + kname, "Земли %s под %s знаменем. Правит король %s" % [ki["beast"], ki["col_ins"], ki["king"]])
			hud.toast("«%s». %s" % [ki["motto"], ki["spec_txt"]], Color(1, 0.9, 0.6))
		last_kingdom = kname
	var t: = current_town()
	var tname: String = t.get("name", "")
	if tname != last_town:
		if tname != "":
			var rk: String = t.get("rank", "city")
			var ru: Dictionary = t.get("ruler", {})
			var sub: = "Королевство %s · король %s" % [t["kingdom"], t.get("kinfo", {}).get("king", "")]
			if rk != "capital" and not ru.is_empty():
				sub = "Владение: %s %s · королевство %s" % [ru["title"].to_lower(), ru["name"], t["kingdom"]]
			hud.toast(preload("res://scripts/living_world.gd").news(t), Color("#ffdda3"))
			hud.banner(tname + {"capital": " — столица", "city": " — город", "town": " — городок", "village": " — деревня"}.get(rk, ""), sub)
		last_town = tname


func kingdom_key_here() -> String:
	var p: Vector2 = player.position
	var reg: Vector2i = gen.region_of(floori(p.x / TS), floori(p.y / TS))
	var k: Vector2i = gen.kingdom_key(reg.x, reg.y)
	return "%d,%d" % [k.x, k.y]



func difficulty_at(p: Vector2) -> float:
	var home: = Vector2(96 * TS, 96 * TS)
	return 1.0 + p.distance_to(home) / (TS * 260.0)


func mobs() -> Array:
	return get_tree().get_nodes_in_group("mob")


func _spawning(delta: float) -> void :
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	spawn_t = 0.85
	if Net.guest_puppets():
		return
	var anc: Array = Net.anchors() if Net.is_host else [player.position]
	if anc.is_empty():
		return
	var p: Vector2 = anc[randi() % anc.size()]
	var hostile: = 0
	var passive: = 0
	for m in mobs():
		if m.tag == "tamed":
			continue
		var far: = true
		for ap in anc:
			if m.position.distance_to(ap) <= 1300.0:
				far = false
				break
		if far and (m.tag == "wild" or m.tag.begins_with("patrol:")):
			m.queue_free()
			continue
		if m.position.distance_to(p) > 1300.0:
			continue
		if m.hostile:
			hostile += 1
		else:
			passive += 1
	var night: bool = Game.is_night()
	var a: = randf() * TAU
	var sp: Vector2 = p + Vector2(cos(a), sin(a)) * randf_range(380, 620)
	var tx: = floori(sp.x / TS)
	var ty: = floori(sp.y / TS)
	if tile_code(tx, ty) == WorldGen.WATER or not gen.town_for_tile(tx, ty, 4).is_empty():
		return
	if not gen.town_for_tile(floori(p.x / TS), floori(p.y / TS), 2).is_empty() and not night:
		return
	var b: String = gen.biome(tx, ty)
	if not Net.guest() and hostile <= 4 and preload("res://scripts/frontier.gd").field_patrol(self, sp):
		return
	var cap_h: = 14 if night else 8
	if b == "cursed":
		cap_h += 6
	if weather != null and weather.blood_moon():
		cap_h *= 2
	if hostile < cap_h and (randf() < 0.65 or passive >= 6):
		var pool: Array = []
		match b:
			"forest":
				pool = ["slime", "snake", "bee", "goblin"]
			"plains", "autumn":
				pool = ["slime", "snake", "bee"]
			"desert", "beach":
				pool = ["snake", "worm", "bandit"]
			"cursed":
				pool = ["zombie", "skeleton", "ghost", "flower"]
		if night:
			pool += ["zombie", "zombie", "skeleton", "bat", "ghost"]
			if randf() < 0.01:
				pool = ["pumpking"]
		if pool.is_empty():
			return
		var pk: String = variant_for(pool[randi() % pool.size()], b, night, sp)
		spawn_mob(pk, sp, "wild")
		if randf() < 0.35:
			spawn_mob(variant_for(pool[randi() % pool.size()], b, night, sp), sp + Vector2(randf_range(-50, 50), randf_range(-50, 50)), "wild")
	elif passive < 12 and not night and b in ["plains", "autumn", "forest"]:
		var kinds: = ["chicken", "cow", "pig", "sheep", "llama", "chicken", "horse"]
		if b == "plains":
			kinds.append("horse")
		var k: String = variant_for(kinds[randi() % kinds.size()], b, night, sp)
		var hc: String = ["brown", "black", "gray", "white", "golden", "brown"][randi() % 6]
		for i in randi_range(2, 4):
			var am = spawn_mob(k, sp + Vector2(randf_range(-40, 40), randf_range(-40, 40)), "wild")
			if k == "horse":
				am.set_meta("color", hc)
				am.spr.texture = Game.res("res://assets/mon/horse_%s.png" % hc)



func variant_for(k: String, biome: String, night: bool, pos: Vector2) -> String:
	var opts: Array = []
	for vid in Db.GenScript.GEN_VARIANTS.keys():
		var v: Dictionary = Db.GenScript.GEN_VARIANTS[vid]
		if v["_base"] != k:
			continue
		var wh: String = v["where"]
		if wh == "passive" or wh == biome or (wh == "night" and night) or biome == "cave":
			opts.append(vid)
	if opts.is_empty():
		return k
	var ch: float = 0.18 + min(0.3, (difficulty_at(pos) - 1.0) * 0.1)
	if randf() < ch:
		return opts[randi() % opts.size()]
	return k


func spawn_mob(kind: String, pos: Vector2, tag: String, mult: float = -1.0):
	var m: = CharacterBody2D.new()
	m.set_script(BossScript if Db.MOBS.get(kind, {}).has("big") else MobScript)
	m.world = self
	m.tag = tag
	m.setup(kind, difficulty_at(pos) if mult < 0 else mult)
	m.position = pos
	if Net.is_host and mode == "over" and tag != "net":
		m.net_id = Net.next_mob_id()
	entities.add_child(m)
	return m


func count_tag(tag: String) -> int:
	var n: = 0
	for m in mobs():
		if m.tag == tag and not m.dead:
			n += 1
	return n


func on_mob_killed(m) -> void :
	preload("res://scripts/frontier.gd").defeated(self, m.kind)
	preload("res://scripts/frontier.gd").patrol_loss(m.tag)
	Net.mob_died(m)
	if Net.reward_killer(m):
		return
	var P: Dictionary = Game.P()
	P["kills"] = int(P["kills"]) + 1
	add_xp(int(m.xp))
	var hp_: float = Game.perk("hunt") if not m.hostile else 1.0
	var mult: = int(hp_) + (1 if randf() < hp_ - floor(hp_) else 0)
	var luck: = 1.5 if Game.buff("luck") else 1.0
	for d in m.drops:
		if randf() < float(d[2]) * luck:
			drop_item(str(d[0]), int(d[1]) * mult, m.position + Vector2(randf_range(-10, 10), randf_range(-6, 6)))
	if m.gold_drop > 0:
		var gd: = int(round(m.gold_drop * Game.perk("gold")))
		P["gold"] = int(P["gold"]) + gd
		hud.float_text(m.position + Vector2(0, -40), "+%d зол." % gd, Color(1, 0.85, 0.3))
	quests.on_kill(m)
	if m.tag == "dgboss":
		adv.on_boss_killed(m)

	if m.tag.begins_with("den:"):
		var did: String = m.tag.substr(4)
		if count_tag(m.tag) == 0 and did.begins_with("caravan"):
			Game.set_flag("den_" + did)
			hud.banner("Охрана каравана разбита!", "Обыщите повозки")
			Game.sfx("levelup.ogg")
		elif count_tag(m.tag) == 0:
			Game.set_flag("den_" + did)
			hud.banner("Логово зачищено!", "Добыча ждёт у костра")
			Game.sfx("levelup.ogg")
			for i in 3:
				drop_item(["gold_bar", "iron_bar", "potion_hp", "crystal", "arrow"][randi() % 5], randi_range(1, 3), m.position + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
			P["gold"] = int(P["gold"]) + 40
			quests.on_den_cleared(did)


func check_dens() -> void :
	if mode != "over":
		return
	if not Net.guest_puppets():
		_check_lairs()
	for n in get_tree().get_nodes_in_group("obj"):
		var o: Dictionary = n.get_meta("o")
		if o["k"] != "den" and o["k"] != "caravan":
			continue
		if o["k"] == "caravan" and Game.flag("car_" + str(o["id"])):
			continue
		var did: String = o["id"]
		if Game.flag("den_" + did) or den_state.has(did):
			continue
		if n.position.distance_to(player.position) < 420.0:
			den_state[did] = true
			var cnt: = randi_range(8, 12)
			var mult: float = difficulty_at(n.position)
			for i in cnt:
				var sp: Vector2 = n.position + Vector2(randf_range(-110, 110), randf_range(-80, 80))
				var mm = spawn_mob(str(o["mob"]), sp, "den:" + did, mult)
				mm.always_aggro = true
			if o.get("boss", false):
				var bb = spawn_mob("orc", n.position + Vector2(0, -50), "den:" + did, mult)
				bb.always_aggro = true
			hud.banner("Логово!" if o["k"] == "den" else "Разграбленный караван!", "Враги заметили вас" if o["k"] == "den" else "Разбойники охраняют добычу")
			Game.sfx("roar.ogg")


func add_xp(n: int) -> void :
	n = int(round(n * Game.perk("xp") * (1.5 if Game.buff("wisdom") else 1.0)))
	var P: Dictionary = Game.P()
	P["xp"] = int(P["xp"]) + n
	while int(P["xp"]) >= xp_needed():
		P["xp"] = int(P["xp"]) - xp_needed()
		P["level"] = int(P["level"]) + 1
		P["max_hp"] = float(P["max_hp"]) + 10.0
		P["max_mp"] = float(P["max_mp"]) + 6.0
		P["hp"] = float(P["max_hp"])
		P["mp"] = float(P["max_mp"])
		P["sp"] = int(P.get("sp", 0)) + 1
		hud.banner("Уровень %d!" % int(P["level"]), "Получено очко навыков — Сумка → Герой → Навыки")
		Game.sfx("levelup.ogg")
		fx(player.position + Vector2(0, -24), "res://assets/fx/heal.png", 64, 64, 6, 10.0, Vector2(1.6, 1.6), Color(1, 0.9, 0.4))


func xp_needed() -> int:
	return 40 + int(Game.P()["level"]) * 45



func drop_item(id: String, n: int, pos: Vector2) -> void :
	if n <= 0:
		return
	var s: = Sprite2D.new()
	s.texture = Db.icon(id)
	s.scale = Vector2(0.5, 0.5)
	s.position = pos + Vector2(0, -10)
	s.set_meta("item", id)
	s.set_meta("n", n)
	s.z_index = 4
	fx_layer.add_child(s)
	var tw: = s.create_tween()
	tw.tween_property(s, "position", pos + Vector2(randf_range(-12, 12), -24), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position", pos + Vector2(randf_range(-12, 12), -8), 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_callback(_fly_to_player.bind(s))


func _fly_to_player(s: Sprite2D) -> void :
	if not is_instance_valid(s):
		return
	var tw: = s.create_tween()
	tw.tween_method( func(t: float):
		if is_instance_valid(s) and player != null:
			s.position = s.position.lerp(player.position + Vector2(0, -20), t), 0.0, 1.0, 0.35)
	tw.tween_callback( func():
		if not is_instance_valid(s):
			return
		var id: String = s.get_meta("item")
		var n: int = s.get_meta("n")
		var left: int = Game.add_item(id, n)
		hud.pickup_note(id, n - left)
		if left > 0:
			hud.toast("Инвентарь полон!", Color(1, 0.5, 0.4))
		Game.sfx("pickup.ogg", -8)
		quests.on_item()
		s.queue_free())



func fx(pos: Vector2, path: String, fw: int, fh: int, count: int, fps: float, scl: Vector2 = Vector2.ONE, col: Color = Color.WHITE) -> AnimatedSprite2D:
	var a: = AnimatedSprite2D.new()
	a.sprite_frames = Game.fx_frames(path, fw, fh, count, fps)
	a.scale = scl
	a.modulate = col
	a.position = pos
	fx_layer.add_child(a)
	a.animation_finished.connect(a.queue_free)
	a.play("default")
	if path.get_file() in ["explosion.png", "ice_nova.png", "lightning.png", "heal.png", "freeze.png"]:
		var effect_color: Color = {"explosion.png": Color(1.0, 0.56, 0.22), "ice_nova.png": Color(0.45, 0.85, 1.0), "lightning.png": Color(0.78, 0.70, 1.0), "heal.png": Color(0.55, 1.0, 0.64), "freeze.png": Color(0.55, 0.85, 1.0)}[path.get_file()]
		visual_impact(pos, effect_color * col, true)
	if Game.graphics_quality() >= 2 and (not is_instance_valid(cutscene) or not cutscene.running):
		if path.get_file() == "ice_nova.png":
			PixelFX.play(fx_layer, "frost-nova", pos, 0.7)
		elif path.get_file() == "heal.png":
			PixelFX.play(fx_layer, "heal", pos, 0.55)
	if Game.graphics_quality() >= 2:
		var glow := PointLight2D.new()
		glow.texture = Game.light_texture(128)
		glow.color = col
		glow.energy = 0.65 if Game.graphics_quality() == 2 else 1.1
		glow.texture_scale = maxf(0.5, maxf(scl.x, scl.y))
		a.add_child(glow)
		var fade := a.create_tween()
		fade.tween_property(glow, "energy", 0.0, maxf(0.12, float(count) / maxf(fps, 1.0)))
	return a


func damage_number(pos: Vector2, amount: float, col: Color) -> void :
	hud.float_text(pos, str(int(round(amount))), col)


func spawn_projectile(pos: Vector2, vel: Vector2, dmg: float, team: String, kind: String, target = null) -> void :
	var pr: = Area2D.new()
	pr.set_script(ProjScript)
	pr.target = target
	pr.world = self
	pr.vel = vel
	pr.dmg = dmg
	pr.team = team
	pr.kind = kind
	pr.position = pos
	entities.add_child(pr)



func enter_cave(cid: String, restoring: bool = false) -> void :
	adv.auto_dismount()
	for h in get_tree().get_nodes_in_group("myhorse"):
		h.queue_free()
	if not restoring:
		Game.state["cave_return"] = [player.position.x, player.position.y + 40]
	Game.state["cave"] = cid
	mode = "cave"
	for c in chunks.keys():
		chunks[c]["node"].queue_free()
		chunks[c]["gnode"].queue_free()
	chunks.clear()
	for k in towns_spawned.keys():
		towns_spawned[k].queue_free()
	towns_spawned.clear()
	for m in mobs():
		m.queue_free()
	for n in get_tree().get_nodes_in_group("family"):
		n.queue_free()
	family_spawned = false
	var ret: Vector2 = _v(Game.state["cave_return"]) if Game.state["cave_return"].size() == 2 else player.position
	var mult: float = difficulty_at(ret) + 0.4
	cave_data = gen.gen_cave(cid, mult)
	cave_data["id"] = cid
	cave_node = Node2D.new()
	cave_node.position = Vector2(-100000, -100000)
	add_child(cave_node)
	var bgr: = ColorRect.new()
	bgr.color = Color(0.03, 0.02, 0.04)
	bgr.position = Vector2(-1500, -1500)
	bgr.size = Vector2(cave_data["w"] * TS + 3000, cave_data["w"] * TS + 3000)
	bgr.z_index = -11
	bgr.z_as_relative = false
	cave_node.add_child(bgr)
	var g: = Sprite2D.new()
	g.texture = ImageTexture.create_from_image(cave_data["image"])
	g.centered = false
	g.z_index = -10
	g.z_as_relative = false
	cave_node.add_child(g)
	var objs: = Node2D.new()
	objs.y_sort_enabled = true
	entities.add_child(objs)
	objs.position = Vector2.ZERO
	cave_node.set_meta("objs", objs)
	var body: = StaticBody2D.new()
	body.collision_layer = 1 | 16
	cave_node.add_child(body)
	var W: int = cave_data["w"]
	var grid: PackedByteArray = cave_data["grid"]
	for y in W:
		var rs: = -1
		for x in W + 1:
			var wall: bool = x < W and grid[y * W + x] == 1
			if wall and rs < 0:
				rs = x
			elif not wall and rs >= 0:
				var cs: = CollisionShape2D.new()
				var sh: = RectangleShape2D.new()
				sh.size = Vector2((x - rs) * TS, TS)
				cs.shape = sh
				cs.position = Vector2((rs + x) * TS / 2.0, y * TS + TS / 2.0)
				body.add_child(cs)
				rs = -1
	var cleared: Dictionary = Game.state["caves_cleared"]
	var dg: bool = cid.begins_with("dg:")
	for o in cave_data["objs"]:
		if dg and o["k"] == "loot":
			continue
		var key: String = cid + ":ore" + str(o["i"])
		if o["k"] == "ore" and cleared.has(key) and Game.minutes() - float(cleared[key]) < 4320.0:
			continue
		var og: Dictionary = o.duplicate()
		og["x"] = float(o["x"]) + cave_node.position.x
		og["y"] = float(o["y"]) + cave_node.position.y
		var n: = _make_obj(objs, og, Vector2i(-9999, -9999))
		n.set_meta("cave_key", key)
	player.position = cave_node.position + cave_data["spawn"]
	camera.reset_smoothing()
	var realm := preload("res://scripts/frontier.gd").REALMS.find(cid)
	if realm >= 0:
		preload("res://scripts/frontier.gd").populate(self, realm)
		_update_light(true)
		return
	if dg:
		adv.setup_floor(cid, objs, cave_node.position)
		_update_light(true)
		return

	var floor_cells: Array = cave_data["floor"]
	var kinds: = ["bat", "bat", "slime", "eyeball", "skeleton", "zombie", "worm"]
	for i in min(32, floor_cells.size()):
		var cell: Vector2i = floor_cells[(i * 7 + 3) % floor_cells.size()]
		var wp: Vector2 = cave_node.position + Vector2(cell.x * TS + 16, cell.y * TS + 16)
		if wp.distance_to(player.position) < 260:
			continue
		spawn_mob(variant_for(kinds[i % kinds.size()], "cave", true, wp), wp, "cave", mult)
	_update_light(true)
	hud.banner("Пещера", "Опасно! Ищите руду и сундуки")
	quests.on_enter_cave(cid)


func exit_cave(silent: bool = false) -> void :
	if mode != "cave":
		return
	mode = "over"
	Game.state["cave"] = ""
	var objs: Node2D = cave_node.get_meta("objs")
	objs.queue_free()
	cave_node.queue_free()
	for cm in mobs():
		if cm.tag in ["cave", "dungeon", "dgboss", "minion"]:
			cm.queue_free()
	cave_node = null
	cave_data = {}
	var ret: Array = Game.state["cave_return"]
	player.position = Vector2(float(ret[0]), float(ret[1])) if ret.size() == 2 else player.position
	camera.reset_smoothing()
	if silent:
		for m in mobs():
			m.queue_free()
		return
	_update_chunks(true)
	_update_light(true)
	hud.banner("На поверхности", Game.clock_text())
	adv.spawn_my_horse()


func cave_loot(n: Node2D) -> void :
	if n.has_meta("opened"):
		hud.toast("Сундук пуст", Color(0.8, 0.8, 0.8))
		return
	var o: Dictionary = n.get_meta("o")
	n.set_meta("opened", true)
	if o.has("dg"):
		n.get_node("S").texture = Game.res("res://assets/obj/chest_open.png")
		Game.sfx("chest.ogg")
		adv.chest_loot(int(o["dg"]), n.position + Vector2(0, 10))
		return
	Game.state["caves_cleared"][str(cave_data.get("id", "")) + ":" + str(o["i"])] = true
	n.get_node("S").texture = Game.res("res://assets/obj/chest_open.png")
	Game.sfx("chest.ogg")
	var loot: = ["gold_ore", "iron_bar", "crystal", "potion_hp", "potion_mp", "arrow", "gold_bar", "necklace", "book"]
	for i in randi_range(2, 4):
		drop_item(loot[randi() % loot.size()], randi_range(1, 3), n.position + Vector2(randf_range(-16, 16), 10))
	adv.gen_loot(1 + randi() % 2, n.position + Vector2(0, 10), 1, 3)
	var g: = randi_range(20, 60)
	Game.P()["gold"] = int(Game.P()["gold"]) + g
	hud.float_text(n.position + Vector2(0, -40), "+%d зол." % g, Color(1, 0.85, 0.3))
	quests.on_cave_chest(str(cave_data.get("id", "")), n.position)



var house_node: Node2D = null
var house_data: Dictionary = {}
const HOUSE_ORIGIN: = Vector2(-200000, -200000)

const ROOMS: = {
	"castle": {"w": 22, "h": 13, "floor": "floor_marble", "wall": "wall_marble", "items": [
		["floor_carpet", 10, 3, true], ["floor_carpet", 11, 3, true], ["floor_carpet", 10, 4, true], ["floor_carpet", 11, 4, true], 
		["floor_carpet", 10, 5, true], ["floor_carpet", 11, 5, true], ["floor_carpet", 10, 6, true], ["floor_carpet", 11, 6, true], 
		["floor_carpet", 10, 7, true], ["floor_carpet", 11, 7, true], ["floor_carpet", 10, 8, true], ["floor_carpet", 11, 8, true], 
		["floor_carpet", 10, 9, true], ["floor_carpet", 11, 9, true], ["floor_carpet", 10, 10, true], ["floor_carpet", 11, 10, true], 
		["floor_carpet", 10, 11, true], ["floor_carpet", 11, 11, true], ["floor_royal", 8, 2, true], ["floor_royal", 9, 2, true], ["floor_royal", 10, 2, true], ["floor_royal", 11, 2, true], ["floor_royal", 12, 2, true], ["floor_royal", 13, 2, true], 
		["chair_fancy_2", 9, 2], ["chair_fancy_2", 12, 2], 
		["wall_shield", 4, 1], ["wall_shield", 8, 1], ["wall_shield", 13, 1], ["wall_shield", 17, 1], 
		["standing_torch", 8, 4], ["standing_torch", 13, 4], ["standing_torch", 8, 8], ["standing_torch", 13, 8], 
		["fireplace", 2, 1], ["fireplace", 18, 1], ["bookshelf2", 6, 1], ["bookshelf2", 15, 1], 
		["long_table", 2, 6], ["long_table", 17, 6], ["chair_fancy_1", 1, 7], ["chair_fancy_3", 5, 7], ["chair_fancy_1", 16, 7], ["chair_fancy_3", 20, 7], 
		["armor_stand", 1, 11], ["armor_stand", 20, 11], ["spear_rack", 1, 3], ["spear_rack", 20, 3], ["plant_pot", 7, 11], ["plant_pot", 14, 11], ["candle", 3, 6], ["candle", 18, 6]]}, 
	"church": {"w": 16, "h": 14, "floor": "floor_marble", "wall": "wall_church", "items": [
		["floor_carpet", 7, 5, true], ["floor_carpet", 8, 5, true], ["floor_carpet", 7, 6, true], ["floor_carpet", 8, 6, true], ["floor_carpet", 7, 7, true], ["floor_carpet", 8, 7, true], ["floor_carpet", 7, 8, true], ["floor_carpet", 8, 8, true], ["floor_carpet", 7, 9, true], ["floor_carpet", 8, 9, true], ["floor_carpet", 7, 10, true], ["floor_carpet", 8, 10, true], ["floor_carpet", 7, 11, true], ["floor_carpet", 8, 11, true], ["floor_carpet", 7, 12, true], ["floor_carpet", 8, 12, true], ["floor_carpet", 7, 13, true], ["floor_carpet", 8, 13, true], ["floor_royal", 4, 3, true], ["floor_royal", 4, 4, true], ["floor_royal", 5, 3, true], ["floor_royal", 5, 4, true], ["floor_royal", 6, 3, true], ["floor_royal", 6, 4, true], ["floor_royal", 7, 3, true], ["floor_royal", 7, 4, true], ["floor_royal", 8, 3, true], ["floor_royal", 8, 4, true], ["floor_royal", 9, 3, true], ["floor_royal", 9, 4, true], ["floor_royal", 10, 3, true], ["floor_royal", 10, 4, true], ["floor_royal", 11, 3, true], ["floor_royal", 11, 4, true], ["altar", 7, 3], ["church_cross", 7, 1], ["candelabrum", 5, 3], ["candelabrum", 10, 3], ["lectern", 11, 4], ["font", 2, 4], ["organ", 13, 2], ["stained_glass", 1, 1], ["stained_glass_2", 3, 1], ["stained_glass", 5, 1], ["stained_glass_2", 10, 1], ["stained_glass", 12, 1], ["saint_statue", 0, 5], ["saint_statue", 15, 5], ["standing_torch", 1, 8], ["standing_torch", 14, 8], ["standing_torch", 1, 11], ["standing_torch", 14, 11], ["plant_pot", 0, 13], ["plant_pot", 15, 13], ["vase", 4, 2], ["vase", 11, 2], ["candle", 2, 2], ["candle", 13, 4], ["pew", 3, 6], ["pew", 5, 6], ["pew", 9, 6], ["pew", 11, 6], ["pew", 3, 8], ["pew", 5, 8], ["pew", 9, 8], ["pew", 11, 8], ["pew", 3, 10], ["pew", 5, 10], ["pew", 9, 10], ["pew", 11, 10]]}, 
	"home": {"w": 10, "h": 7, "floor": "floor_plank", "wall": "wall_plaster", "items": [
		["bed_simple", 1, 1], ["bed_simple", 2, 1], ["dish_cabinet", 4, 1], ["fireplace", 6, 1], ["book_cupboard", 8, 1], 
		["table_round", 4, 4], ["chair_wood_1", 3, 4], ["chair_wood_3", 5, 4], ["rug_oval", 3, 5, true], ["plant_pot", 1, 4], ["barrel", 8, 4], ["kitchen_stove", 7, 1]]}, 
	"inn": {"w": 13, "h": 8, "floor": "floor_wood", "wall": "wall_plaster", "items": [
		["kitchen_counter", 1, 2], ["kitchen_counter", 2, 2], ["kitchen_counter", 3, 2], ["dish_shelf", 1, 1], ["dish_shelf", 2, 1], ["barrel_pile", 4, 1], ["fireplace", 7, 1], 
		["bed_red", 10, 2], ["table_round", 6, 5], ["chair_wood_1", 5, 5], ["chair_wood_3", 7, 5], ["table_round", 9, 5], ["chair_wood_1", 8, 5], ["chair_wood_3", 10, 5], 
		["candle", 6, 4], ["plant_pot", 12, 1], ["rug_oval", 6, 6, true]]}, 
	"guild": {"w": 13, "h": 8, "floor": "floor_royal", "wall": "wall_dark", "items": [
		["long_table", 5, 2], ["spear_rack", 1, 1], ["armor_stand", 2, 1], ["wall_swords", 3, 1], ["rack", 9, 1], ["bookshelf2", 10, 1], ["bookshelf2", 11, 1], 
		["table_big", 2, 6], ["chair_fancy_1", 1, 5], ["chair_fancy_3", 4, 5], ["standing_torch", 7, 1], ["standing_torch", 4, 1], ["sign", 8, 3], ["plant_pot", 11, 5]]}, 
	"alchemy": {"w": 10, "h": 8, "floor": "floor_wood", "wall": "wall_dark", "items": [
		["rug_oval", 4, 5], ["potion_shelf", 1, 2], ["potion_shelf", 7, 2], ["herb_rack", 0, 1], ["herb_rack", 3, 1], ["herb_rack", 6, 1], ["herb_rack", 9, 1], 
		["cauldron", 4, 3], ["alchemy", 2, 5], ["alchemy", 7, 5], ["bookshelf2", 9, 3], ["candle", 0, 4], ["candle", 9, 6], ["plant_pot", 0, 7], ["barrel", 9, 7], ["sack_pile", 0, 6]]}, 
	"shop": {"w": 10, "h": 7, "floor": "floor_tile", "wall": "wall_plaster", "items": [
		["kitchen_counter", 3, 3], ["kitchen_counter", 4, 3], ["kitchen_counter", 5, 3], ["dish_shelf", 1, 1], ["cupboard", 2, 1], ["drawers", 3, 1], ["dish_cabinet", 4, 1], 
		["crate_apple", 7, 1], ["crate_carrot", 8, 1], ["crate_cabbage", 8, 4], ["sack_pile", 6, 5], ["barrel", 1, 5], ["lantern", 6, 1]]}, 
}


func enter_house(house: Dictionary) -> void :
	if mode != "over":
		return
	adv.auto_dismount()
	for h in get_tree().get_nodes_in_group("myhorse"):
		h.queue_free()
	var kind: String = house["kind"]
	var room: Dictionary = ROOMS.get(kind, ROOMS["home"])
	Game.state["house_return"] = [player.position.x, player.position.y + 24]
	mode = "house"
	house_data = house
	house_node = Node2D.new()
	house_node.position = HOUSE_ORIGIN
	house_node.y_sort_enabled = true
	entities.add_child(house_node)
	var W: int = room["w"]
	var H: int = room["h"]
	var bg: = ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.06)
	bg.position = HOUSE_ORIGIN + Vector2(-800, -600)
	bg.size = Vector2(W * TS + 1600, H * TS + 1200)
	bg.z_index = -12
	bg.z_as_relative = false
	add_child(bg)
	house_node.set_meta("bg", bg)
	var ftex: Texture2D = Game.res("res://assets/obj/%s.png" % room["floor"])
	for y in range(1, H):
		for x in W:
			var f: = Sprite2D.new()
			f.texture = ftex
			f.centered = false
			f.position = Vector2(800 + x * TS, 600 + y * TS)
			f.z_index = -9
			f.z_as_relative = false
			bg.add_child(f)

	var wtex: Texture2D = Game.res("res://assets/obj/%s.png" % room["wall"])
	for x in W:
		var ws: = Sprite2D.new()
		ws.texture = wtex
		ws.centered = false
		var wn: = Node2D.new()
		wn.position = Vector2(x * TS + 16, TS + 4)
		wn.add_child(ws)
		ws.position = Vector2(-16, -64 - 4 + 4)
		house_node.add_child(wn)
	var body: = StaticBody2D.new()
	body.collision_layer = 1 | 16
	house_node.add_child(body)
	for r in [Rect2(0, 0, W * TS, TS + 6), Rect2( - TS, 0, TS, H * TS), Rect2(W * TS, 0, TS, H * TS), 
			Rect2(0, H * TS, (W / 2 - 1) * TS, TS), Rect2((W / 2 + 1) * TS, H * TS, (W - W / 2 - 1) * TS, TS)]:
		var cs: = CollisionShape2D.new()
		var sh: = RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.get_center()
		body.add_child(cs)

	var bottom: = Line2D.new()
	bottom.points = PackedVector2Array([Vector2(0, H * TS), Vector2((W / 2 - 1) * TS, H * TS)])
	bottom.width = 6
	bottom.default_color = Color(0.25, 0.18, 0.12)
	house_node.add_child(bottom)
	var bottom2: = Line2D.new()
	bottom2.points = PackedVector2Array([Vector2((W / 2 + 1) * TS, H * TS), Vector2(W * TS, H * TS)])
	bottom2.width = 6
	bottom2.default_color = Color(0.25, 0.18, 0.12)
	house_node.add_child(bottom2)
	var ex: = Node2D.new()
	ex.position = Vector2(W / 2 * TS, H * TS - 4)
	ex.add_to_group("house_exit")
	house_node.add_child(ex)
	var mat: = Sprite2D.new()
	mat.texture = Game.res("res://assets/obj/rug_small.png")
	mat.position = Vector2(0, -8)
	ex.add_child(mat)

	for itm in room["items"]:
		var sname: String = itm[0]
		var oid: = sname
		if not Db.ITEMS.has(sname) and sname.length() > 2 and sname[sname.length() - 2] == "_":
			oid = sname.substr(0, sname.length() - 2)
		var pos: = Vector2(int(itm[1]) * TS, (int(itm[2]) + 1) * TS - 2) + Vector2(fp_size(oid).x * TS / 2.0, 0)
		var n: = _sprite_node(sname, pos, house_node, 2.0)
		var it: Dictionary = Db.item(oid)
		if itm.size() > 3 and itm[3]:
			n.z_index = -5
			n.z_as_relative = false
		elif it.has("solid"):
			var sv: Array = it["solid"]
			_add_collider_l(n, Vector2(float(sv[0]), float(sv[1])), Vector2(0, - float(sv[1]) / 2.0 - 1.0), 1 | 16)
		if it.has("light"):
			var l: = PointLight2D.new()
			l.texture = Game.light_texture(256)
			l.texture_scale = 1.4
			l.color = Color(1, 0.75, 0.4)
			l.position = Vector2(0, float(it.get("lh", -30)))
			l.energy = 0.7
			n.add_child(l)
		if sname == "sign" and kind == "guild":
			n.add_to_group("guild_board")
	house_data["h"] = H

	var stop: = CollisionShape2D.new()
	var ssh: = RectangleShape2D.new()
	ssh.size = Vector2(4 * TS, 12)
	stop.shape = ssh
	stop.position = Vector2(W / 2 * TS, H * TS + 30)
	body.add_child(stop)

	_spawn_house_people(house, room)
	player.position = house_node.position + Vector2(W / 2 * TS, H * TS - 30)
	player.facing = Vector2.UP
	_room_limits(Rect2(house_node.position + Vector2(-16, -2 * TS), Vector2(W * TS + 32, H * TS + 2 * TS + 48)))
	camera.reset_smoothing()
	_update_light(true)
	hud.banner({"home": "В гостях", "inn": "Таверна", "guild": "Гильдия искателей", "shop": "Лавка", "castle": "Тронный зал", "church": "Церковь", "alchemy": "Лавка алхимика"}.get(kind, "Дом"), str(house["town"].get("name", "")))
	if kind == "castle":
		var kc: = Db.hexcol(str(house["town"].get("kinfo", {}).get("col", "a8242c")))
		for c in house_node.get_children():
			if c.has_node("S") and c.get_node("S").texture != null and c.get_node("S").texture.resource_path.ends_with("wall_shield.png"):
				c.get_node("S").modulate = kc.lerp(Color.WHITE, 0.15)


func _spawn_house_people(house: Dictionary, room: Dictionary) -> void :
	var W: int = room["w"]
	var key: = Vector2i(int(house["town"]["rx"]), int(house["town"]["ry"]))
	var tnode = towns_spawned.get(key, null)
	var spots: = {"home": [Vector2(3, 3), Vector2(6, 4), Vector2(8, 5)], "inn": [Vector2(2, 1.6), Vector2(5, 4.4), Vector2(9, 4.4), Vector2(3, 6)], 
		"guild": [Vector2(6, 1.6), Vector2(2, 4), Vector2(10, 4)], "shop": [Vector2(4, 2.4), Vector2(7, 5)]}
	if house["kind"] == "castle":
		_spawn_court(house)
		return
	if house["kind"] == "church":
		_spawn_church(house)
		return
	if house["kind"] == "alchemy":
		_spawn_staff(house, [["alchemist", Vector2(5.0, 4.1), 2], ["apprentice", Vector2(7.6, 6.2), 1]])
		return
	var sp: Array = spots.get(house["kind"], spots["home"])
	var i: = 0
	var ids: Array = house["residents"].duplicate()
	if house["kind"] in ["inn", "guild"]:
		ids.append("guest_%s_a" % house["id"])
		if house["kind"] == "guild":
			ids.append("guest_%s_b" % house["id"])
	for nid in ids:
		var src = null
		if tnode != null:
			for c in tnode.get_children():
				if c is CharacterBody2D and c.get("nid") == nid:
					src = c
		var npc: = CharacterBody2D.new()
		npc.set_script(NpcScript)
		npc.world = self
		if src != null:
			npc.nid = src.nid
			npc.job = src.job
			npc.gender = src.gender
			npc.npc_name = src.npc_name
			npc.personality = src.personality
			npc.likes = src.likes
			npc.look = src.look
			npc.town = src.town
			npc.is_child = src.is_child
		else:
			var rng: = RandomNumberGenerator.new()
			rng.seed = hash(nid)
			npc.setup(nid, "guard" if house["kind"] == "guild" else "villager", "m" if rng.randf() < 0.5 else "f", rng, house["town"], Vector2.ZERO)
		var cell: Vector2 = sp[i % sp.size()]
		npc.home = house_node.position + Vector2(cell.x * TS + 16, cell.y * TS + 24)
		npc.position = npc.home
		npc.set_meta("inside", true)
		npc.set_meta("house", house["id"])
		npc.add_to_group("house_npc")
		if i == 0 and house["kind"] in ["inn", "guild", "shop"]:
			npc.set_meta("fixed", true)
		else:
			npc.set_meta("radius", 36.0)
		entities.add_child(npc)
		i += 1



func _spawn_staff(house: Dictionary, people: Array) -> void :
	var t: Dictionary = house["town"]
	var key: = "%d_%d" % [int(t["rx"]), int(t["ry"])]
	var i: = 0
	for c in people:
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("%s%s_%d_%d" % [house["kind"], key, i, int(Game.state["seed"])])
		var npc: = CharacterBody2D.new()
		npc.set_script(NpcScript)
		npc.world = self
		npc.setup("n%s_%s%d" % [key, house["kind"], i], c[0], "f" if rng.randf() < 0.5 else "m", rng, t, Vector2.ZERO)
		var cell: Vector2 = c[1]
		npc.home = house_node.position + Vector2(cell.x * TS, cell.y * TS + 24)
		npc.position = npc.home
		npc.set_meta("inside", true)
		npc.set_meta("house", house["id"])
		npc.set_meta("fixed", true)
		npc.set_meta("face", c[2])
		npc.add_to_group("house_npc")
		entities.add_child(npc)
		i += 1



func _spawn_court(house: Dictionary) -> void :
	var t: Dictionary = house["town"]
	var key: = "%d_%d" % [int(t["rx"]), int(t["ry"])]
	var court: = [["king", "m", Vector2(9.5, 2.75)], ["queen", "f", Vector2(12.5, 2.75)], ["advisor", "m", Vector2(7.3, 3.0)], ["jester", "m", Vector2(14.6, 3.2)], 
		["lady", "f", Vector2(3.5, 8.6)], ["count", "m", Vector2(18.2, 8.6)], ["knight", "m", Vector2(5.5, 4.2)], ["lady", "f", Vector2(16.5, 4.2)]]
	for y in [4.4, 6.4, 8.4, 10.4]:
		court.append(["royal", "m", Vector2(9.2, y)])
		court.append(["royal", "m", Vector2(12.8, y)])
	var i: = 0
	for c in court:
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("court%s_%d_%d" % [key, i, int(Game.state["seed"])])
		var npc: = CharacterBody2D.new()
		npc.set_script(NpcScript)
		npc.world = self
		var nid: = "n%s_court%d" % [key, i]
		npc.setup(nid, c[0], c[1] if c[0] != "royal" else ("m" if rng.randf() < 0.7 else "f"), rng, t, Vector2.ZERO)
		dress_for_kingdom(npc, t, rng)
		var cell: Vector2 = c[2]
		npc.home = house_node.position + Vector2(cell.x * TS, cell.y * TS + 24)
		npc.position = npc.home
		npc.set_meta("inside", true)
		npc.set_meta("house", house["id"])
		npc.set_meta("fixed", true)
		if c[0] in ["royal", "knight"]:
			npc.set_meta("face", 3 if cell.x < 11.0 else 1)
		else:
			npc.set_meta("face", 2)
		npc.add_to_group("house_npc")
		entities.add_child(npc)
		i += 1


func _spawn_church(house: Dictionary) -> void :
	var t: Dictionary = house["town"]
	var key: = "%d_%d" % [int(t["rx"]), int(t["ry"])]
	var people: = [["priest", "m", Vector2(8.0, 2.55), 2], ["nun", "f", Vector2(12.3, 4.6), 1], 
		["villager", "", Vector2(4.6, 6.15), 0], ["villager", "", Vector2(10.4, 8.15), 0], ["villager", "", Vector2(6.2, 10.15), 0]]
	var i: = 0
	for c in people:
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("church%s_%d_%d" % [key, i, int(Game.state["seed"])])
		var g: String = c[1] if c[1] != "" else ("f" if rng.randf() < 0.5 else "m")
		var npc: = CharacterBody2D.new()
		npc.set_script(NpcScript)
		npc.world = self
		npc.setup("n%s_church%d" % [key, i], c[0], g, rng, t, Vector2.ZERO)
		var cell: Vector2 = c[2]
		npc.home = house_node.position + Vector2(cell.x * TS, cell.y * TS + 24)
		npc.position = npc.home
		npc.set_meta("inside", true)
		npc.set_meta("house", house["id"])
		npc.set_meta("fixed", true)
		npc.set_meta("face", c[3])
		npc.add_to_group("house_npc")
		entities.add_child(npc)
		i += 1



func _room_limits(r: Rect2) -> void :
	if r.size == Vector2.ZERO:
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		return
	var view: Vector2 = get_viewport_rect().size / camera.zoom
	var c: = r.get_center()
	var hw: float = max(r.size.x, view.x) / 2.0
	var hh: float = max(r.size.y, view.y) / 2.0
	camera.limit_left = int(c.x - hw)
	camera.limit_right = int(c.x + hw)
	camera.limit_top = int(c.y - hh)
	camera.limit_bottom = int(c.y + hh)


func exit_house() -> void :
	if mode != "house":
		return
	mode = "over"
	if house_node.has_meta("bg"):
		house_node.get_meta("bg").queue_free()
	for n in get_tree().get_nodes_in_group("house_npc"):
		n.queue_free()
	house_node.queue_free()
	house_node = null
	house_data = {}
	var ret: Array = Game.state.get("house_return", [])
	if ret.size() == 2:
		player.position = Vector2(float(ret[0]), float(ret[1]))
	player.facing = Vector2.DOWN
	_room_limits(Rect2())
	camera.reset_smoothing()
	_update_light(true)
	adv.spawn_my_horse()



func sleep() -> void :
	var h: float = Game.hour()
	if h > 6.0 and h < 19.0:
		hud.toast("Спать можно только вечером и ночью", Color(0.8, 0.8, 1))
		return
	hud.fade( func():
		var m: float = Game.minutes()
		var target: = floorf(m / Game.DAY_MIN) * Game.DAY_MIN + 6.5 * 60.0
		if target <= m:
			target += Game.DAY_MIN
		Game.state["time"] = target
		var P: Dictionary = Game.P()
		P["hp"] = float(P["max_hp"])
		P["mp"] = float(P["max_mp"])
		P["st"] = 100.0
		P["food"] = max(10.0, float(P["food"]) - 15.0)
		P["drink"] = max(10.0, float(P["drink"]) - 20.0)
		_update_crops()
		for m2 in mobs():
			if m2.hostile and m2.tag == "wild":
				m2.queue_free()
		quests.on_new_day()
		_family_morning()
		autosave()
		hud.banner("Доброе утро!", Game.clock_text()))


func _family_morning() -> void :
	var sp: Dictionary = Game.state["spouse"]
	if sp.is_empty():
		return
	var preg: float = float(sp.get("baby_due", -1.0))
	if preg > 0.0 and Game.minutes() >= preg and Game.state["children"].size() < 4:
		sp["baby_due"] = -1.0
		var rng: = RandomNumberGenerator.new()
		rng.randomize()
		var g: = "f" if rng.randf() < 0.5 else "m"
		var nm: String = (Db.FEMALE_NAMES if g == "f" else Db.MALE_NAMES)[rng.randi() % 24]
		var child: = {"name": nm, "gender": g, "look": LpcScript.random_look(rng, g, "child", true), "born": Game.day()}
		Game.state["children"].append(child)
		Game.sfx("levelup.ogg")
		pending_scene = hud.talks.birth_flow.bind(child)
	_spouse_duties(sp)
	spawn_family()



func _spouse_duties(sp: Dictionary) -> void :
	var day: int = Game.day()
	if day - int(sp.get("last_talk", day)) >= 2:
		sp["aff"] = max(0, int(sp.get("aff", 80)) - 4)
	match str(sp.get("duty", "")):
		"water":
			if Game.state["home"].size() == 2:
				var home: = Vector2(int(Game.state["home"][0]) * TS, int(Game.state["home"][1]) * TS)
				var n: = 0
				for k in Game.state["chunks"].keys():
					for a in Game.state["chunks"][k]["add"]:
						if a["o"] == "plot" and Vector2(int(a["x"]) * TS, int(a["y"]) * TS).distance_to(home) < 900.0:
							a["d"]["wet"] = Game.minutes()
							n += 1
				if n > 0:
					hud.toast("%s полил%s грядки (%d)" % [sp["name"], "а" if sp["gender"] == "f" else "", n], Color(0.6, 0.85, 1))
		"cook":
			var meal: String = ["pie", "soup", "stew", "salad", "meat", "bread", "cheese"][randi() % 7]
			Game.add_item(meal, 1)
			hud.toast("%s приготовил%s завтрак: %s" % [sp["name"], "а" if sp["gender"] == "f" else "", Db.iname(meal)], Color(1, 0.85, 0.6))
		"animals":
			for t in Game.state["tamed"]:
				var kind: String = t["kind"]
				var prod: String = str(Db.MOBS.get(kind, {}).get("tame", ""))
				if prod != "" and int(t.get("day", -1)) != day:
					t["day"] = day
					Game.add_item(prod, 1)
			hud.toast("%s позаботил%s о животных" % [sp["name"], "ась" if sp["gender"] == "f" else "ся"], Color(0.8, 1, 0.8))


func spawn_family() -> void :
	for n in get_tree().get_nodes_in_group("family"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("tamed"):
		n.queue_free()
	family_spawned = true
	if mode != "over":
		return
	for t in Game.state["tamed"]:
		var tp: = Vector2(float(t["x"]), float(t["y"]))
		if tp.distance_to(player.position) > 1600.0:
			continue
		var m = spawn_mob(str(t["kind"]), tp + Vector2(randf_range(-40, 40), randf_range(-20, 20)), "tamed", 1.0)
		m.set_meta("tid", t["id"])
		m.make_tamed(tp)
		m.produce_day = int(t.get("day", -1))
	if Game.state["home"].size() != 2:
		return
	var home: = Vector2(int(Game.state["home"][0]) * TS + 16, int(Game.state["home"][1]) * TS + 60)
	if home.distance_to(player.position) > 1600.0:
		return
	var sp: Dictionary = Game.state["spouse"]
	if not sp.is_empty():
		var npc: = CharacterBody2D.new()
		npc.set_script(NpcScript)
		npc.world = self
		npc.setup_family(sp, "spouse", home)
		npc.position = home + Vector2(30, 10)
		entities.add_child(npc)
	var i: = 0
	for ch in Game.state["children"]:
		var cn: = CharacterBody2D.new()
		cn.set_script(NpcScript)
		cn.world = self
		cn.setup_family(ch, "child", home)
		cn.set_meta("info", ch)
		var stage: int = hud.talks.child_stage(ch)
		if ch.get("follow", false) and stage >= 2:
			cn.set_meta("follow", true)
			cn.set_meta("follow_pow", int(ch.get("lvl", 0)))
			cn.position = player.position + Vector2(-30, 10)
		else:
			cn.position = home + Vector2(-30 + i * 20, 30)
		entities.add_child(cn)
		cn.body.scale = Vector2.ONE * [0.62, 0.85, 1.0][stage]
		i += 1


func _family_check() -> void :
	if mode != "over":
		return
	var near: = false
	if Game.state["home"].size() == 2:
		var home: = Vector2(int(Game.state["home"][0]) * TS + 16, int(Game.state["home"][1]) * TS + 60)
		near = home.distance_to(player.position) < 1400.0
	for t in Game.state["tamed"]:
		if Vector2(float(t["x"]), float(t["y"])).distance_to(player.position) < 1400.0:
			near = true
	if near and not family_spawned:
		spawn_family()
	elif not near and family_spawned:
		for n in get_tree().get_nodes_in_group("family"):
			if n.has_meta("follow"):
				continue
			n.queue_free()
		for n in get_tree().get_nodes_in_group("tamed"):
			n.queue_free()
		family_spawned = false


func on_player_died() -> void :
	shake(8)
	await get_tree().create_timer(1.4).timeout
	hud.show_death()


func respawn() -> void :
	var P: Dictionary = Game.P()
	P["gold"] = int(int(P["gold"]) * 0.8)
	P["food"] = max(float(P["food"]), 40.0)
	P["drink"] = max(float(P["drink"]), 40.0)
	if mode == "cave":
		exit_cave()
	if mode == "house":
		exit_house()
	var pos: Vector2
	if Game.state["home"].size() == 2:
		pos = Vector2(int(Game.state["home"][0]) * TS + 16, int(Game.state["home"][1]) * TS + 70)
	else:
		var t: Dictionary = gen.nearest_towns(floori(player.position.x / TS), floori(player.position.y / TS), 2)[0] if gen.nearest_towns(floori(player.position.x / TS), floori(player.position.y / TS), 2).size() > 0 else gen.town(1, 1)
		pos = town_center_px(t) + Vector2(0, 60)
	for m in mobs():
		if m.hostile:
			m.queue_free()
	player.revive(pos)
	_update_chunks(true)


func go_menu() -> void :
	autosave()
	get_tree().paused = false
	main.show_menu()


func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player != null:
			autosave()

func _exit_tree() -> void:
	for task_id in pending.values():
		WorkerThreadPool.wait_for_task_completion(task_id)
	pending.clear()
