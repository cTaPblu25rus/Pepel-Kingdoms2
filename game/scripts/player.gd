extends CharacterBody2D


const LpcScript: = preload("res://scripts/lpc.gd")
const RideScript: = preload("res://scripts/ride.gd")
const MOUNT_SPD: = {"horse": 1.75, "ghost": 2.0, "fire": 2.25}
const WG: = preload("res://scripts/worldgen.gd")
const DIRV: = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]

var world
var body: Node2D
var light: PointLight2D
var facing: = Vector2.DOWN
var move_input: = Vector2.ZERO
var busy: = 0.0
var invuln: = 0.0
var dead: = false
var knock: = Vector2.ZERO
var action_cd: = 0.0
var swing_time := 0.0
var swing_dir := Vector2.RIGHT
var heavy_swing := false
var combo_left := 0.0
var combo_hits := 0
var cur_weapon_look: = "?"
var fishing: = 0.0
var warn_t: = 0.0
var pending_hit: Callable = Callable()
var ride
var riding: = ""
var trail_t: = 0.0
var search_t: = -1.0
var search_tgt = null


func _ready() -> void :
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs: = CollisionShape2D.new()
	var sh: = CircleShape2D.new()
	sh.radius = 7.0
	cs.shape = sh
	cs.position = Vector2(0, -5)
	add_child(cs)
	body = Node2D.new()
	body.set_script(LpcScript)
	add_child(body)
	body.finished.connect(_on_anim_done)
	ride = RideScript.new()
	add_child(ride)
	add_child(ride.back)
	move_child(ride.back, 0)
	add_child(ride.front)
	light = PointLight2D.new()
	light.texture = Game.light_texture(256)
	light.texture_scale = 1.8
	light.color = Color(0.95, 0.85, 1.0)
	light.energy = 0.0
	light.position = Vector2(0, -20)
	add_child(light)
	refresh_look()


func _draw() -> void :
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3))


	if swing_time > 0.0:
		draw_set_transform(Vector2(0, -22), 0.0, Vector2(1, 0.72))
		var progress := 1.0 - swing_time / 0.22
		var end := swing_dir.angle() - 1.2 + progress * 2.4
		var tint := Color("#ffc66b") if heavy_swing else Color("#dcf3fa")
		tint.a = sin(progress * PI)
		draw_arc(Vector2.ZERO, 44 if heavy_swing else 34, end - 0.95, end, 12, tint, 3.5 if heavy_swing else 2.0)


func P() -> Dictionary:
	return Game.P()


func weapon_kind() -> String:
	var it: Dictionary = Db.item(Game.selected_id())
	if it.get("t", "") == "weapon":
		return str(it["w"])
	if it.get("t", "") == "tool":
		return "tool"
	return "none"


func refresh_look() -> void :
	var l: Dictionary = P()["look"].duplicate()
	var arm: String = P()["equip"].get("armor", "")
	var fem: bool = P()["gender"] == "f"
	if arm != "":
		var lk: String = Db.item(arm).get("look", "leather")
		l["torso"] = "%s_%s" % [lk, "f" if fem else "m"]
		l["torso_col"] = ""
	var eq: Dictionary = P()["equip"]
	if eq.get("outfit", "") != "":
		var of: Dictionary = Db.item(eq["outfit"]).get("outfit", {}).get("f" if fem else "m", {})
		for k in of.keys():
			l[k] = of[k]
	if eq.get("head", "") != "":
		var hi: Dictionary = Db.item(eq["head"])
		l["hat"] = hi.get("hat", "helmet")
		l["hat_col"] = ""
		if hi.get("veil", false):
			l["veil"] = true
	if eq.get("back", "") != "":
		l["cape"] = Db.item(eq["back"]).get("cape", "")
	var wk: = weapon_kind()
	var wl: = ""
	if wk == "melee" or wk == "tool":
		wl = "dagger"
	elif wk == "bow":
		wl = "bow"
	elif wk == "staff":
		wl = "staff"
	l["weapon"] = wl
	var key: = str(l)
	if key == cur_weapon_look:
		return
	cur_weapon_look = key
	var d: int = body.dir
	body.set_look(l)
	body.dir = d


func front_point(dist: float = 30.0) -> Vector2:
	return position + Vector2(0, -8) + facing * dist


func front_tile() -> Vector2i:
	return world.tile_of(position + Vector2(0, -6) + facing * 28.0)


func _physics_process(delta: float) -> void :
	var rg: = Game.perk("regen", 0.0) + (1.5 if not Game.state.is_empty() and Game.buff("regen") else 0.0)
	if body != null and not Game.state.is_empty():
		var gs: = 1.3 if Game.buff("giant") else 1.0
		if abs(body.scale.x - gs) > 0.01:
			body.scale = body.scale.lerp(Vector2(gs, gs), 0.15)
	if rg > 0.0 and not dead and not Game.state.is_empty():
		var PP: Dictionary = Game.P()
		PP["hp"] = min(float(PP["max_hp"]), float(PP["hp"]) + rg * delta)
	if dead:
		return
	var P: Dictionary = P()
	warn_t -= delta
	action_cd -= delta
	if swing_time > 0:
		swing_time = maxf(0.0, swing_time - delta)
		queue_redraw()
	combo_left = maxf(0, combo_left - delta)
	invuln -= delta
	_survival(delta, P)
	var v: = move_input
	var kv: = Input.get_vector("left", "right", "up", "down")
	if kv.length() > 0.1:
		v = kv
	if world.hud.modal:
		v = Vector2.ZERO
	if v.length() > 1.0:
		v = v.normalized()
	var spd: = 112.0 * float(get_meta("speed_mul", 1.0)) * Game.perk("speed") * (Game.perk("mount") if riding != "" else 1.0) * (1.0 + Game.gear("spd")) * (1.3 if Game.buff("speed") else 1.0)
	if riding != "":
		spd *= float(MOUNT_SPD.get(riding, 1.6))
	if float(P["st"]) < 5.0:
		spd *= 0.7
	if busy > 0.0:
		busy -= delta
		spd *= 0.35
	if fishing > 0.0:
		v = Vector2.ZERO
		fishing -= delta
		if fishing <= 0.0:
			_fish_result()
	velocity = v * spd + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	if v.length() > 0.15:
		facing = v.normalized()
		if busy <= 0.0:
			body.set_dir_vec(facing)
	body.walk(v.length() > 0.15 and riding == "")
	body.speed_mul = clamp(v.length(), 0.5, 1.0)
	if riding != "":
		ride.update(body.dir, v.length() > 0.15, delta)
		body.position.y = ride.rider_offset()
		if riding == "fire" and v.length() > 0.15:
			_fire_trail(delta)
	elif body.position.y != 0.0:
		body.position.y = 0.0
	if search_t >= 0.0:
		search_t += delta
		if search_t >= 0.9:
			search_t = -1.0
			if is_instance_valid(search_tgt):
				world.adv.search_done(search_tgt)
	refresh_look()
	if not world.hud.modal:
		if Input.is_action_pressed("attack"):
			action()
		if Input.is_action_just_pressed("use"):
			interact()
		for i in 8:
			if Input.is_action_just_pressed("slot%d" % i):
				P["sel"] = i
	if world.mode == "over" and Engine.get_process_frames() % 30 == 0:
		world.check_dens()


func _survival(delta: float, P: Dictionary) -> void :
	if world.hud.modal:
		return
	var mins: = delta * Game.MIN_PER_SEC * (1.0 - Game.skill("survival") * 0.08)
	P["food"] = max(0.0, float(P["food"]) - mins / 13.0)
	P["drink"] = max(0.0, float(P["drink"]) - mins / 9.0)
	P["st"] = min(100.0, float(P["st"]) + delta * 9.0)
	P["mp"] = min(float(P["max_mp"]), float(P["mp"]) + delta * (2.0 + int(P["level"]) * 0.2))
	var hp: = float(P["hp"])
	if float(P["food"]) <= 0.0 or float(P["drink"]) <= 0.0:
		hp -= delta * 1.5
		if warn_t <= 0.0:
			warn_t = 6.0
			world.hud.toast("Вы голодаете или страдаете от жажды!" if float(P["food"]) <= 0.0 else "Нужно попить воды!", Color(1, 0.5, 0.4))
	elif float(P["food"]) > 50.0 and float(P["drink"]) > 50.0:
		hp += delta * 0.8
	P["hp"] = min(hp, float(P["max_hp"]))
	if hp <= 0.0:
		die()


func _warn(t: String) -> void :
	if warn_t <= 0.0:
		warn_t = 1.0
		world.hud.toast(t, Color(0.8, 0.85, 1))



func action() -> void :
	if dead or action_cd > 0.0 or world.hud.modal or fishing > 0.0:
		return
	var id: String = Game.selected_id()
	var it: Dictionary = Db.item(id)
	var t: String = it.get("t", "")
	if world.hud.demolish:
		_demolish()
		return
	match t:
		"weapon":
			_attack(it)
		"tool":
			_use_tool(id, it)
		"food", "potion":
			_consume(id, it)
		"seed":
			_plant(id, it)
		"magic":
			world.adv.use_magic(id, it)
			action_cd = 0.6
		"spell":
			world.adv.cast_spell(id, it)
			action_cd = 0.7
		"book":
			world.adv.read_book(id, it)
			action_cd = 0.6
		"bag":
			world.adv.open_bag(id)
			action_cd = 0.5
		"place":
			_place(id, it)
		"":
			_attack({"w": "melee", "dmg": 4})
		_:
			_warn("Этот предмет нельзя использовать. Его можно подарить или продать.")
			action_cd = 0.4



func find_target(rng: float):
	var look: = facing
	if move_input.length() > 0.3:
		look = move_input.normalized()
	var best = null
	var best_score: = 1000000000.0
	for m in world.mobs():
		if m.dead or not m.hostile or m.tamed:
			continue
		var to: Vector2 = (m.position + Vector2(0, -14)) - (position + Vector2(0, -20))
		var d: = to.length()
		if d > rng:
			continue
		if not clear_line(position + Vector2(0, -6), m.position + Vector2(0, -6)):
			continue
		var ang: float = abs(look.angle_to(to))
		var score: = d * (1.0 + ang * 1.6)
		if ang > 1.3:
			score += rng * 0.6
		if score < best_score:
			best_score = score
			best = m
	return best



func clear_line(a: Vector2, b: Vector2) -> bool:
	var q: = PhysicsRayQueryParameters2D.create(a, b, 16)
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _auto_aim(rng: float):
	var best = find_target(rng)
	if best != null:
		facing = (best.position - position).normalized()
		body.set_dir_vec(facing)
	return best


func _aim_vec(t, origin: Vector2, speed: float) -> Vector2:
	if t == null or not is_instance_valid(t) or t.dead:
		return facing
	var tp: Vector2 = t.position + Vector2(0, -14)
	var tv: Vector2 = t.velocity if "velocity" in t else Vector2.ZERO
	var tt: float = origin.distance_to(tp) / speed
	return ((tp + tv * tt * 0.8) - origin).normalized()


func power_mul() -> float:
	var m: = 1.0 + (int(P()["level"]) - 1) * 0.08
	m *= Game.perk("melee")
	if Game.buff("giant"):
		m *= 1.3
	m *= 1.0 + Game.skill("str") * 0.08 + Game.gear("atk")
	m *= 1.0 + Game.upg(Game.selected_id()) * 0.12
	if Game.buff("str"):
		m *= 1.25
	return m


func _attack(it: Dictionary) -> void :
	var w: String = it.get("w", "melee")
	var P: Dictionary = P()
	if float(P["st"]) < 4.0:
		_warn("Нет сил! Отдохните или поешьте")
		action_cd = 0.4
		return
	match w:
		"melee":
			var reach: = 46.0 * float(it.get("reach", 1.0))
			_auto_aim(70.0 * float(it.get("reach", 1.0)))
			body.play("thrust" if it.has("reach") else "slash")
			action_cd = 0.42 * (1.35 if it.get("slow", false) else (0.7 if it.get("fast", false) else 1.0))
			busy = 0.3
			P["st"] = float(P["st"]) - 4.0
			Game.sfx("swing.ogg", -8)
			var dmg: = float(it.get("dmg", 5)) * power_mul()
			combo_hits = combo_hits + 1 if combo_left > 0.0 else 1
			combo_left = action_cd + 0.48
			swing_time = 0.22
			swing_dir = facing
			heavy_swing = combo_hits == 3
			if heavy_swing:
				combo_hits = 0
				combo_left = 0.0
				dmg *= 1.6
				reach *= 1.2
				body.play("thrust")
				world.hud.float_text(position + Vector2(0, -48), "Прорыв!", Color("#ffe0a0"))
			get_tree().create_timer(0.16).timeout.connect(_melee_hit.bind(dmg, reach, float(it.get("undead", 1.0))))
		"bow":
			var fire_ar: = Game.count_item("arrow_fire") > 0
			if Game.count_item("arrow") <= 0 and not fire_ar:
				_warn("Нет стрел! Скрафтите на верстаке")
				action_cd = 0.5
				return
			var tgt = _auto_aim(380.0)
			body.play("shoot")
			action_cd = 0.6 * (1.0 - Game.skill("archery") * 0.06)
			busy = 0.5
			P["st"] = float(P["st"]) - 3.0
			var dmg2: = float(it.get("dmg", 10)) * (1.0 + (int(P["level"]) - 1) * 0.1) * Game.perk("bow")
			dmg2 *= (1.0 + Game.skill("archery") * 0.08 + Game.gear("atk")) * (1.0 + Game.upg(Game.selected_id()) * 0.12) * (1.25 if Game.buff("str") else 1.0)
			if fire_ar:
				dmg2 *= 1.4
			get_tree().create_timer(0.36).timeout.connect( func():
				if dead:
					return
				Game.remove_item("arrow_fire" if fire_ar else "arrow", 1)
				var o: = position + Vector2(0, -26) + facing * 12
				world.spawn_projectile(o, _aim_vec(tgt, o, 440.0) * 440.0, dmg2, "player", "fire" if fire_ar else "arrow", tgt)
				Game.sfx("swing.ogg", -4, 0.3))
		"staff":
			var cost: = 10.0 * (1.0 - Game.skill("magic") * 0.08)
			if float(P["mp"]) < cost:
				_warn("Не хватает маны!")
				action_cd = 0.4
				return
			var tgt2 = _auto_aim(380.0)
			body.play("spellcast")
			action_cd = 0.5
			busy = 0.4
			P["mp"] = float(P["mp"]) - cost
			var dmg3: = float(it.get("dmg", 14)) * (1.0 + (int(P["level"]) - 1) * 0.12) * Game.perk("magic") * (Game.perk("night") if Game.is_night() else 1.0)
			dmg3 *= (1.0 + Game.skill("magic") * 0.08 + Game.gear("atk")) * (1.0 + Game.upg(Game.selected_id()) * 0.12)
			get_tree().create_timer(0.25).timeout.connect( func():
				if dead:
					return
				var o2: = position + Vector2(0, -26) + facing * 12
				world.spawn_projectile(o2, _aim_vec(tgt2, o2, 360.0) * 360.0, dmg3, "player", "fire", tgt2)
				Game.sfx("fire.ogg", -6))


func _melee_hit(dmg: float, reach: float, undead: float = 1.0) -> void :
	if dead:
		return
	var hit: = false
	var fp: = position + Vector2(0, -10)
	for m in world.mobs():
		if m.dead:
			continue
		var to: Vector2 = m.position + Vector2(0, -10) - fp
		if to.length() < reach + 10 and (to.length() < 18 or to.normalized().dot(facing) > 0.3) and clear_line(position + Vector2(0, -6), m.position + Vector2(0, -6)):
			m.take_damage(dmg * (undead if m.kind in ["zombie", "skeleton", "ghost", "pumpking"] else 1.0), position)
			world.visual_impact(m.position + Vector2(0, -12), Color(1.0, 0.87, 0.58))
			hit = true
	if not hit:
		_hit_object(1)


func _hit_object(power: int) -> void :
	var tgt = _object_in_front(["tree", "ore", "rock"], 40.0)
	if tgt == null:
		return
	var o: Dictionary = tgt.get_meta("o")
	var kind: String = o["k"]
	var tool_id: = Game.selected_id()
	if kind in ["ore", "rock"] and Db.item(tool_id).get("tool", "") != "pickaxe":
		_warn("Нужна кирка")
		return
	var tit: Dictionary = Db.item(tool_id)
	if kind == "tree" and tit.get("tool", "") == "axe":
		power = 1 + int(tit.get("pow", 1)) + (1 if Game.upg(tool_id) >= 2 else 0)
	elif kind in ["ore", "rock"]:
		power = int(tit.get("pow", 1)) + (1 if Game.upg(tool_id) >= 2 else 0)
	power += int(Game.perk("gather", 0.0))
	if Game.skill("gather") >= 2:
		power += 1
	var hp: int = int(tgt.get_meta("hp", 4)) - power
	tgt.set_meta("hp", hp)
	Game.sfx("chop.ogg" if kind == "tree" else "mine.ogg", -4)
	var s: Sprite2D = tgt.get_node("S")
	var tw: = s.create_tween()
	tw.tween_property(s, "position:x", s.position.x + 2, 0.05)
	tw.tween_property(s, "position:x", s.position.x - 2, 0.05)
	tw.tween_property(s, "position:x", s.position.x, 0.05)
	if hp > 0:
		return
	var pos: Vector2 = tgt.position
	var extra: = randf() < Game.skill("gather") * 0.1
	match kind:
		"tree":
			if extra:
				world.drop_item("wood", 3, pos)
			if randf() < 0.12:
				world.drop_item(["nut", "cherry", "orange", "lemon", "banana"][randi() % 5], randi_range(1, 2), pos)
			world.drop_item("wood", int(round(randi_range(3, 5) * Game.perk("wood"))), pos)
			if str(o["s"]) == "tree_round":
				world.drop_item("pear", randi_range(1, 3), pos)
			if randf() < 0.15:
				world.drop_item(["seed_carrot", "seed_potato", "seed_corn", "seed_beet"][randi() % 4], 1, pos)
			Game.P()["xp"] = int(Game.P()["xp"]) + 1
		"rock":
			world.drop_item("stone", randi_range(3, 5) + (3 if extra else 0), pos)
			if randf() < 0.3:
				world.drop_item("clay", 1, pos)
			if randf() < 0.12:
				world.drop_item("silver_ore", 1, pos)
		"ore":
			var mult: = int(Game.perk("ore"))
			var s2: String = o["s"]
			world.drop_item("stone", randi_range(1, 3), pos)
			match s2:
				"ore_iron":
					world.drop_item("iron_ore", randi_range(1, 2) * mult, pos)
				"ore_gold":
					world.drop_item("gold_ore", randi_range(1, 2) * mult, pos)
				"ore_coal":
					world.drop_item("coal", randi_range(2, 3) * mult, pos)
				"ore_crystal":
					world.drop_item("crystal", randi_range(1, 2) * mult, pos)
					if randf() < 0.15:
						world.drop_item(["ruby", "sapphire", "emerald"][randi() % 3], 1, pos)
					if randf() < 0.04:
						world.drop_item("diamond", 1, pos)
				_:
					world.drop_item("stone", 2 * mult, pos)
					if randf() < 0.35:
						world.drop_item("silver_ore", 1 * mult, pos)
			if extra:
				world.drop_item("stone", 2, pos)
			world.add_xp(2)
	if tgt.has_meta("cave_key"):
		Game.state["caves_cleared"][tgt.get_meta("cave_key")] = Game.minutes()
		tgt.queue_free()
	else:
		world.remove_natural(tgt)
	world.quests.on_item()


func _object_in_front(kinds: Array, reach: float):
	var fp: = position + Vector2(0, -4) + facing * 18.0
	var best = null
	var bd: = reach
	for n in get_tree().get_nodes_in_group("obj"):
		var o: Dictionary = n.get_meta("o")
		if not (o["k"] in kinds):
			continue
		var d: float = n.position.distance_to(fp)
		if d < bd:
			bd = d
			best = n
	return best


func _use_tool(id: String, it: Dictionary) -> void :
	var tool: String = it["tool"]
	action_cd = 0.45
	match tool:
		"axe", "pickaxe":
			if float(P()["st"]) < 3.0:
				_warn("Нет сил!")
				return
			P()["st"] = float(P()["st"]) - 3.0
			_auto_aim(50.0)
			body.play("slash")
			busy = 0.3
			var dmg: = float(it.get("dmg", 5)) * power_mul()
			get_tree().create_timer(0.18).timeout.connect(_melee_hit.bind(dmg, 40.0))
		"hoe":
			var t: Vector2i = front_tile()
			var c: int = world.tile_code(t.x, t.y)
			if world.mode == "over" and c == WG.SAND:
				body.play("thrust")
				busy = 0.4
				P()["st"] = float(P()["st"]) - 2.0
				world.drop_item("sand", randi_range(1, 2), front_point(20))
				if randf() < 0.25:
					world.drop_item("clay", 1, front_point(20))
				return
			var near_water: = false
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if world.tile_code(t.x + dv.x, t.y + dv.y) == WG.WATER:
					near_water = true
			if world.mode == "over" and near_water and c != WG.WATER:
				body.play("thrust")
				busy = 0.4
				P()["st"] = float(P()["st"]) - 2.0
				world.drop_item("clay", randi_range(1, 2), front_point(20))
				return
			if world.mode == "cave" or c in [WG.WATER, WG.COBBLE, WG.SAND]:
				_warn("Здесь нельзя вспахать землю")
				return
			body.play("thrust")
			busy = 0.4
			if world.place(t, "plot", {}):
				P()["st"] = float(P()["st"]) - 2.0
			else:
				_warn("Мешает другой объект")
		"hammer":
			var hn = world.placed_at(front_tile(), false)
			if hn == null:
				hn = world.placed_at(front_tile(), true)
			if hn == null:
				world.hud.build.toggle(true)
				world.hud.build.set_tool("hammer")
				return
			body.play("slash")
			busy = 0.3
			world.remove_placed(hn, true)
		"can":
			if world.is_water_at(front_point(34)):
				world.hud.toast("Лейка наполнена", Color(0.6, 0.8, 1))
				return
			var n = world.placed_at(front_tile())
			if n != null and n.get_meta("p")["o"] == "plot":
				var ar: = int(it.get("area", 0))
				for dy in range( - ar, ar + 1):
					for dx in range( - ar, ar + 1):
						var nn = world.placed_at(front_tile() + Vector2i(dx, dy))
						if nn != null and nn.get_meta("p")["o"] == "plot":
							nn.get_meta("p")["d"]["wet"] = Game.minutes()
							world._refresh_crop(nn)
				body.play("thrust")
				Game.sfx("drink.ogg", -6)
				world.fx(n.position + Vector2(0, -10), "res://assets/fx/freeze.png", 64, 64, 4, 12.0, Vector2(0.5, 0.5), Color(0.6, 0.8, 1, 0.7))
			else:
				_warn("Встаньте лицом к грядке")
		"saddle":
			_warn("Подойдите к дикой лошади и нажмите «Оседлать»")
		"whistle":
			action_cd = 1.0
			world.adv.whistle()
		"mount":
			action_cd = 0.8
			if riding != "":
				dismount()
			elif world.mode != "over":
				_warn("Здесь нельзя призвать скакуна")
			else:
				mount(str(it["mount"]))
				world.fx(position + Vector2(0, -24), "res://assets/fx/smoke.png", 50, 47, 19, 30.0, Vector2(1.2, 1.2), Color(0.7, 0.9, 1) if it["mount"] == "ghost" else Color(1, 0.6, 0.3))
		"fert":
			var fn = world.placed_at(front_tile())
			if fn == null or fn.get_meta("p")["o"] != "plot" or not fn.get_meta("p")["d"].has("crop"):
				_warn("Встаньте лицом к грядке с растением")
				return
			var fd: Dictionary = fn.get_meta("p")["d"]
			if world.crop_stage(fd) >= 3:
				_warn("Урожай уже созрел")
				return
			var grow: = float(Db.CROPS[fd["crop"]]["grow"]) * Game.perk("crop")
			fd["prog"] = float(fd.get("prog", 0.0)) + grow / 3.0
			Game.remove_slot(int(P()["sel"]), 1)
			world._refresh_crop(fn)
			body.play("thrust")
			world.fx(fn.position + Vector2(0, -14), "res://assets/fx/heal.png", 64, 64, 6, 12.0, Vector2(0.6, 0.6), Color(0.6, 1, 0.5))
			action_cd = 0.5
		"rod":
			if not world.is_water_at(front_point(40)) and not world.is_water_at(front_point(64)):
				_warn("Встаньте лицом к воде")
				return
			body.play("thrust")
			fishing = randf_range(2.0, 4.0)
			world.hud.toast("Закинули удочку...", Color(0.6, 0.8, 1))


func _fish_result() -> void :
	if randf() < 0.7:
		var catch: = "raw_fish"
		if randf() < min(0.95, 0.55 * sqrt(Game.perk("fish") * (2.0 if Game.buff("luck") else 1.0))):
			var fish: = ["carp", "perch", "crucian", "bream", "pike", "trout", "catfish", "eel", "salmon", "sturgeon", "goldfish", "moonfish"]
			var k: = int(pow(randf(), 1.8 / Game.perk("fish")) * fish.size())
			catch = "g_fish_" + fish[min(k, fish.size() - 1)]
			if k >= 10:
				world.hud.banner("Редкий улов!", Db.iname(catch))
		world.drop_item(catch, 1, position + facing * 20)
		world.add_xp(3)
		Game.sfx("pickup.ogg")
	else:
		world.hud.toast("Рыба сорвалась", Color(0.8, 0.8, 0.8))


func _consume(id: String, it: Dictionary) -> void :
	var P: Dictionary = P()
	action_cd = 0.6
	var fm: float = Game.perk("food") if str(it.get("t", "")) == "food" else 1.0
	var hm: float = Game.perk("heal") if str(it.get("t", "")) == "potion" else fm
	P["food"] = min(100.0, float(P["food"]) + float(it.get("food", 0)) * fm)
	P["drink"] = min(100.0, float(P["drink"]) + float(it.get("drink", 0)))
	P["hp"] = clamp(float(P["hp"]) + float(it.get("hp", 0)) * hm, 1.0, float(P["max_hp"]))
	P["mp"] = min(float(P["max_mp"]), float(P["mp"]) + float(it.get("mp", 0)))
	P["st"] = min(100.0, float(P["st"]) + float(it.get("st", 0)))
	if it.has("buff"):
		if not P.has("buffs"):
			P["buffs"] = {}
		P["buffs"][it["buff"]] = Game.minutes() + float(it.get("dur", 120))
		world.hud.toast({"speed": "Скорость повышена!", "str": "Сила повышена!", "def": "Защита повышена!"}.get(it["buff"], ""), Color(1, 0.9, 0.5))
	if it.has("xp"):
		world.add_xp(int(it["xp"]))
	if it.has("sp"):
		P["sp"] = int(P.get("sp", 0)) + int(it["sp"])
		world.hud.banner("Новое очко навыков!", "Откройте Сумка → Герой → Навыки")
	Game.remove_slot(int(P["sel"]), 1)
	Game.sfx("drink.ogg" if it.has("drink") and not it.has("food") or it.get("t", "") == "potion" else "eat.ogg")
	world.hud.toast("Вы употребили: " + str(it["n"]), Color(0.7, 1, 0.7))
	if it.get("t", "") == "potion":
		world.fx(position + Vector2(0, -24), "res://assets/fx/heal.png", 64, 64, 6, 12.0, Vector2(1.2, 1.2))


func _plant(id: String, it: Dictionary) -> void :
	action_cd = 0.4
	var n = world.placed_at(front_tile())
	if n == null or n.get_meta("p")["o"] != "plot":
		_warn("Сначала вскопайте грядку мотыгой")
		return
	var d: Dictionary = n.get_meta("p")["d"]
	if d.has("crop"):
		_warn("Здесь уже что-то растёт")
		return
	d["crop"] = it["crop"]
	d["prog"] = 0.0
	d["last"] = Game.minutes()
	Game.remove_slot(int(P()["sel"]), 1)
	body.play("thrust")
	world._refresh_crop(n)
	Game.sfx("pickup.ogg", -6)


func _place(id: String, it: Dictionary) -> void :
	action_cd = 0.25
	var t: = front_tile()
	if world.place(t, id, {}):
		Game.remove_slot(int(P()["sel"]), 1)
		if it.get("bed", false) and Game.state["home"].is_empty():
			Game.state["home"] = [t.x, t.y]
			world.hud.banner("Новый дом!", "Кровать отмечает ваш дом. Здесь вы будете просыпаться")
		world.quests.on_item()
	else:
		_warn("Сюда нельзя поставить")


func _demolish() -> void :
	action_cd = 0.3
	var n = world.placed_at(front_tile(), false)
	if n == null:
		n = world.placed_at(front_tile(), true)
	if n == null:
		_warn("Перед вами нет построек")
		return
	body.play("slash")
	world.remove_placed(n, true)



func interact() -> void :
	if dead or world.hud.modal:
		return
	var c: Dictionary = context()
	if c.is_empty():
		return
	var tgt = c["target"]
	match c["kind"]:
		"npc":
			world.hud.talks.talk(tgt)
		"bush":
			if tgt.has_meta("empty"):
				world.hud.toast("Ягоды ещё не созрели", Color(0.8, 0.8, 0.8))
				return
			var o: Dictionary = tgt.get_meta("o")
			world.chunk_state(tgt.get_meta("c"))["bh"][str(o["i"])] = Game.minutes()
			tgt.set_meta("empty", true)
			tgt.get_node("S").modulate = Color(0.75, 0.85, 0.7)
			world.drop_item("berries", randi_range(2, 4), tgt.position)
			if randf() < 0.25:
				world.drop_item(["strawberry", "grapes", "cherry"][randi() % 3], randi_range(1, 3), tgt.position)
			if randf() < 0.3:
				world.drop_item(["seed_cabbage", "seed_pepper", "seed_watermelon", "seed_pumpkin"][randi() % 4], 1, tgt.position)
			body.play("thrust")
		"mush":
			world.drop_item("mushroom", 1, tgt.position)
			world.remove_natural(tgt)
		"cave":
			world.enter_cave(str(tgt.get_meta("o")["id"]))
		"dungeon":
			world.adv.dungeon_menu(tgt)
		"stairs":
			world.adv.next_floor()
		"search":
			if search_t < 0.0:
				search_t = 0.0
				search_tgt = tgt
				busy = 0.9
				body.play("thrust")
				Game.sfx("chest.ogg", -10)
		"saddle_up":
			world.adv.saddle_horse(tgt)
		"ride":
			mount("horse")
		"dismount":
			dismount()
		"exit":
			world.exit_cave()
		"loot":
			world.cave_loot(tgt)
		"water":
			var P: Dictionary = P()
			P["drink"] = min(100.0, float(P["drink"]) + 35.0)
			Game.sfx("drink.ogg")
			if Game.count_item("water") < 3 and randf() < 1.0:
				Game.add_item("water", 1)
				world.hud.toast("Вы напились и наполнили флягу", Color(0.6, 0.8, 1))
			else:
				world.hud.toast("Вы напились воды", Color(0.6, 0.8, 1))
		"board":
			world.hud.open_board(tgt.get_meta("board"))
		"stall":
			world.hud.talks.vendor(tgt.get_meta("vendor"))
		"door":
			world.hud.talks.door(tgt.get_meta("house"))
		"house_exit":
			world.exit_house()
		"guild_board":
			world.hud.talks.guild_board(world.house_data)
		"bed":
			var a: Dictionary = tgt.get_meta("p")
			Game.state["home"] = [a["x"], a["y"]]
			world.sleep()
		"chest":
			world.hud.open_chest(tgt)
		"station":
			world.hud.open_inventory("craft")
		"anvil":
			world.hud.open_anvil()
		"harvest":
			_harvest(tgt)
		"tamed":
			tgt.collect()
		"tame":
			Game.remove_slot(int(P()["sel"]), 1)
			var home: Vector2 = position
			if Game.state["home"].size() == 2:
				home = Vector2(int(Game.state["home"][0]) * 32 + 16, int(Game.state["home"][1]) * 32 + 90)
			var tid: = "a%d" % randi()
			tgt.set_meta("tid", tid)
			tgt.make_tamed(home)
			Game.state["tamed"].append({"id": tid, "kind": tgt.kind, "x": home.x, "y": home.y, "day": -1})
			world.hud.banner("Животное приручено!", "%s будет жить у вашего дома" % Db.MOBS[tgt.kind]["n"])
			Game.sfx("levelup.ogg", -6)


func _harvest(n) -> void :
	var d: Dictionary = n.get_meta("p")["d"]
	var crop: String = d["crop"]
	var cd: Dictionary = Db.CROPS[crop]
	var y: Array = cd["yield"]
	var cnt: = randi_range(int(y[0]), int(y[1]))
	cnt += int(Game.perk("harvest", 0.0))
	for sc in get_tree().get_nodes_in_group("placed"):
		if sc.get_meta("p")["o"] == "scarecrow" and sc.position.distance_to(n.position) < 140.0:
			cnt += 1
			break
	world.drop_item(crop, cnt, n.position)
	if randf() < 0.6:
		world.drop_item("seed_" + crop, randi_range(1, 2), n.position)
	d.erase("crop")
	d["prog"] = 0.0
	world._refresh_crop(n)
	world.add_xp(4)
	body.play("thrust")



func context() -> Dictionary:
	var fp: = position + Vector2(0, -6) + facing * 16.0
	var best: = {}
	var bd: = 50.0
	for n in get_tree().get_nodes_in_group("town_door"):
		if n.position.distance_to(fp) < 30.0:
			var hk0: String = n.get_meta("house")["kind"]
			return {"kind": "door", "target": n, "label": "Постучать" if hk0 == "home" else "Войти"}
	for n in get_tree().get_nodes_in_group("house_exit"):
		if n.global_position.distance_to(fp) < 34.0:
			return {"kind": "house_exit", "target": n, "label": "Выйти"}
	for n in get_tree().get_nodes_in_group("npc"):
		if not n.visible:
			continue
		var d: float = n.position.distance_to(fp)
		if d < bd:
			bd = d
			best = {"kind": "npc", "target": n, "label": "Говорить"}
	var sid: String = Game.selected_id()
	if riding == "":
		for h in get_tree().get_nodes_in_group("myhorse"):
			if h.position.distance_to(fp) < 60.0:
				return {"kind": "ride", "target": h, "label": "Верхом"}
		if sid == "saddle":
			for m in get_tree().get_nodes_in_group("mob"):
				if m.kind == "horse" and not m.dead and m.position.distance_to(fp) < 70.0:
					return {"kind": "saddle_up", "target": m, "label": "Оседлать"}
	if sid in ["carrot", "cabbage", "corn", "beet", "potato", "pumpkin"]:
		for m in get_tree().get_nodes_in_group("mob"):
			if m.can_tame() and m.position.distance_to(fp) < bd:
				return {"kind": "tame", "target": m, "label": "Приручить"}
	for n in get_tree().get_nodes_in_group("tamed"):
		var d2: float = n.position.distance_to(fp)
		if d2 < bd and n.ready_to_collect():
			bd = d2
			best = {"kind": "tamed", "target": n, "label": "Собрать"}
	if not best.is_empty():
		return best
	bd = 44.0
	for n in get_tree().get_nodes_in_group("obj"):
		var o: Dictionary = n.get_meta("o")
		var k: String = o["k"]
		var r: = 70.0 if k in ["cave", "den", "dungeon", "caravan"] else 44.0
		var d3: float = n.position.distance_to(fp)
		if d3 > r or d3 > bd + (26.0 if k == "cave" else 0.0):
			continue
		match k:
			"bush":
				best = {"kind": "bush", "target": n, "label": "Собрать"}
			"mush":
				best = {"kind": "mush", "target": n, "label": "Сорвать"}
			"cave":
				best = {"kind": "cave", "target": n, "label": "Войти"}
			"exit":
				best = {"kind": "exit", "target": n, "label": "Выйти"}
			"loot":
				best = {"kind": "loot", "target": n, "label": "Открыть"}
			"search", "caravan":
				if world.adv.can_search(n):
					best = {"kind": "search", "target": n, "label": "Обыскать"}
				else:
					continue
			"dungeon":
				best = {"kind": "dungeon", "target": n, "label": "Спуститься"}
			"stairs":
				best = {"kind": "stairs", "target": n, "label": "Ниже"}
			_:
				continue
		bd = d3
	for n in get_tree().get_nodes_in_group("board"):
		if n.position.distance_to(fp) < 70.0:
			best = {"kind": "board", "target": n, "label": "Задания"}
	for n in get_tree().get_nodes_in_group("stall"):
		var fr: Vector2 = n.get_meta("front")
		if fr.distance_to(fp) < 58.0 and n.has_meta("vendor") and is_instance_valid(n.get_meta("vendor")):
			return {"kind": "stall", "target": n, "label": "Торговать"}
	for n in get_tree().get_nodes_in_group("town_door"):
		if n.position.distance_to(fp) < 44.0:
			var hk: String = n.get_meta("house")["kind"]
			return {"kind": "door", "target": n, "label": "Постучать" if hk == "home" else "Войти"}
	for n in get_tree().get_nodes_in_group("house_exit"):
		if n.global_position.distance_to(fp) < 46.0:
			return {"kind": "house_exit", "target": n, "label": "Выйти"}
	for n in get_tree().get_nodes_in_group("guild_board"):
		if n.global_position.distance_to(fp) < 50.0:
			best = {"kind": "guild_board", "target": n, "label": "Контракты"}
	for n in get_tree().get_nodes_in_group("placed"):
		var a: Dictionary = n.get_meta("p")
		var d4: float = n.position.distance_to(fp)
		if d4 > 40.0:
			continue
		var pit: Dictionary = Db.item(str(a["o"]))
		if pit.get("bed", false):
			best = {"kind": "bed", "target": n, "label": "Спать"}
		elif a["o"] == "chest":
			best = {"kind": "chest", "target": n, "label": "Открыть"}
		elif str(pit.get("station", "")) == "anvil":
			best = {"kind": "anvil", "target": n, "label": "Улучшить"}
		elif pit.has("station"):
			best = {"kind": "station", "target": n, "label": "Крафт"}
		elif a["o"] == "plot" and world.crop_stage(a["d"]) == 3:
			best = {"kind": "harvest", "target": n, "label": "Урожай"}
	if best.is_empty() and world.is_water_at(front_point(36)):
		best = {"kind": "water", "target": null, "label": "Пить"}
	if best.is_empty() and riding != "":
		best = {"kind": "dismount", "target": null, "label": "Слезть"}
	return best



func mount(kind: String) -> void :
	var c: = "brown"
	if kind == "horse":
		var hs: Dictionary = Game.state.get("horse", {})
		if hs.is_empty():
			return
		c = str(hs.get("color", "brown"))
		for h in get_tree().get_nodes_in_group("myhorse"):
			h.queue_free()
	riding = kind
	Game.state["riding"] = kind
	ride.setup(kind, c)
	Game.sfx("pickup.ogg")
	world.hud.toast({"horse": "Вы в седле! Скорость выше", "ghost": "Призрачный конь откликнулся на зов", "fire": "Огненный скакун готов к скачке!"}.get(kind, ""), Color(1, 0.9, 0.6))


func dismount(silent: bool = false) -> void :
	if riding == "":
		return
	var was: = riding
	riding = ""
	Game.state["riding"] = ""
	ride.setup("", "")
	body.position.y = 0.0
	if was == "horse":
		var hs: Dictionary = Game.state.get("horse", {})
		hs["x"] = position.x + 34.0
		hs["y"] = position.y + 6.0
		if world.mode == "over":
			world.adv.spawn_my_horse()
	elif not silent:
		world.fx(position + Vector2(0, -24), "res://assets/fx/smoke.png", 50, 47, 19, 30.0, Vector2(1.2, 1.2), Color(0.7, 0.9, 1) if was == "ghost" else Color(1, 0.6, 0.3))


func _fire_trail(delta: float) -> void :
	trail_t -= delta
	if trail_t > 0.0:
		return
	trail_t = 0.12
	world.fx(position + Vector2(randf_range(-6, 6), -4), "res://assets/fx/fireball.png", 64, 64, 8, 18.0, Vector2(0.6, 0.6), Color(1, 0.75, 0.45, 0.9))
	for m in world.mobs():
		if m.hostile and not m.dead and m.position.distance_to(position) < 46.0:
			m.take_damage(8.0, position)



func take_damage(amount: float, src: Vector2) -> void :
	if dead or invuln > 0.0:
		return
	if world.safe_at(position):
		if warn_t <= 0.0:
			warn_t = 3.0
			world.hud.toast("Вы под защитой городской стражи", Color(0.7, 0.9, 1))
		return
	var P: Dictionary = P()
	var def: = Game.gear("def")
	if Game.buff("def"):
		def += 6.0
	amount = max(1.0, amount - def) * Game.perk("taken")
	if Game.buff("shield"):
		amount = max(1.0, amount * 0.5)
	combo_left = 0.0
	P["hp"] = float(P["hp"]) - amount
	invuln = 0.45
	knock = (position - src).normalized() * 170.0
	body.modulate = Color(1, 0.35, 0.35)
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.3)
	Game.sfx("phurt.ogg", -6)
	world.damage_number(position + Vector2(0, -50), amount, Color(1, 0.35, 0.35))
	world.shake(3)
	fishing = 0.0
	if float(P["hp"]) <= 0.0:
		die()


func die() -> void :
	if dead:
		return
	dead = true
	P()["hp"] = 0.0
	velocity = Vector2.ZERO
	body.play("hurt")
	world.on_player_died()


func revive(pos: Vector2) -> void :
	dead = false
	position = pos
	var P: Dictionary = P()
	P["hp"] = float(P["max_hp"])
	P["st"] = 100.0
	invuln = 2.0
	body.play("walk")
	world.camera.reset_smoothing()


func _on_anim_done(_a: String) -> void :
	pass
