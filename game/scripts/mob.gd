extends CharacterBody2D


const LpcScript: = preload("res://scripts/lpc.gd")

var world
var kind: = "slime"
var data: Dictionary = {}
var tag: = "wild"
var hp: = 10.0
var max_hp: = 10.0
var speed: = 40.0
var dmg: = 5.0
var xp: = 5
var hostile: = true
var drops: Array = []
var gold_drop: = 0
var scl: = 1.0
var dead: = false
var always_aggro: = false
var spr: Sprite2D = null
var lpc: Node2D = null
var dir: = 2
var anim_t: = 0.0
var atk_cd: = 0.0
var attack_t: = -1.0
var hit_done: = false
var knock: = Vector2.ZERO
var wander_t: = 0.0
var wander_v: = Vector2.ZERO
var flee_t: = 0.0
var stuck_t: = 0.0
var detour_t: = 0.0
var detour_v: = Vector2.ZERO
var show_bar: = false
var is_boss: = false
var tamed: = false
var produce_day: = -1
var range_atk: = false
var _p_safe: = false
var _flee_town: = Vector2.ZERO

var net_id: = 0
var puppet: = false
var _pt: = Vector2.ZERO
var _pmoving: = false
var _patk: = false
var _target = null


func setup(k: String, mult: float) -> void :
	kind = k
	data = Db.MOBS[k]
	max_hp = float(data["hp"]) * mult
	hp = max_hp
	speed = float(data["spd"]) * randf_range(0.9, 1.1)
	dmg = float(data.get("dmg", 0)) * (0.7 + mult * 0.3)
	xp = int(float(data["xp"]) * mult)
	hostile = bool(data["hostile"])
	drops = data["drops"]
	scl = float(data.get("scale", 1.0))
	is_boss = bool(data.get("boss", false))
	if data.has("gold"):
		var g: Array = data["gold"]
		gold_drop = int(randi_range(int(g[0]), int(g[1])) * mult)


func _ready() -> void :
	add_to_group("mob")
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8 | 32
	if data.get("fly", false):
		collision_mask = 2 | 4 | 16 | 32
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs: = CollisionShape2D.new()
	var sh: = CircleShape2D.new()
	sh.radius = 8.0 * scl
	cs.shape = sh
	cs.position = Vector2(0, -5)
	add_child(cs)
	match data["kind"]:
		"lpc":
			lpc = Node2D.new()
			lpc.set_script(LpcScript)
			lpc.scale = Vector2(scl, scl)
			add_child(lpc)
			lpc.set_look(data["look"])
		_:
			spr = Sprite2D.new()
			spr.texture = Game.res("res://assets/mon/%s.png" % data["sheet"])
			spr.hframes = int(data.get("cols", 3))
			spr.vframes = 4
			spr.scale = Vector2(scl, scl)
			spr.offset = Vector2(0, - float(data["fh"]) / 2.0 + (4.0 if data["kind"] == "mon" else 14.0))
			if data["kind"] == "anim" and int(data["fw"]) == 128:
				spr.offset.y = -40
			add_child(spr)
	if data.has("tint"):
		var tc: Color = Db.hexcol(str(data["tint"]))
		if spr != null:
			spr.modulate = tc
		if lpc != null:
			lpc.modulate = tc.lerp(Color.WHITE, 0.25)
	if is_boss:
		always_aggro = true
	wander_t = randf_range(0.5, 2.5)


func _draw() -> void :
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 10.0 * scl, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if show_bar and not dead:
		var y: = -58.0 * scl if lpc != null else - float(data.get("fh", 32)) * scl - 6.0
		draw_rect(Rect2(-14, y, 28, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-13, y + 1, 26.0 * clamp(hp / max_hp, 0.0, 1.0), 2), Color(0.9, 0.2, 0.2) if hostile else Color(0.3, 0.9, 0.3))
	if tamed:
		draw_string(Game.font, Vector2(-4, -50 * scl), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.4, 0.6))


func _set_dir(v: Vector2) -> void :
	if v.length() < 0.01:
		return
	if abs(v.x) > abs(v.y):
		dir = 3 if v.x > 0 else 1
	else:
		dir = 2 if v.y > 0 else 0
	if lpc != null:
		lpc.dir = dir


func _anim(delta: float, moving: bool) -> void :
	if lpc != null:
		lpc.walk(moving)
		return
	var cols: = spr.hframes
	if moving or data["kind"] == "mon":
		anim_t += delta * (8.0 if data["kind"] == "mon" else 6.0)
	var f: = int(anim_t) % cols
	if not moving and data["kind"] == "anim":
		f = 0
	spr.frame = dir * cols + f


func _physics_process(delta: float) -> void :
	if dead:
		return
	if puppet:
		_puppet_process(delta)
		return
	var p = world.player
	if Net.is_host:
		if _target == null or not is_instance_valid(_target) or Engine.get_physics_frames() % 20 == (get_instance_id() % 20):
			_target = Net.nearest_target(position)
		p = _target
	atk_cd -= delta
	flee_t -= delta
	var to: Vector2 = p.position - position
	var dist: = to.length()
	var v: = Vector2.ZERO
	var chasing: = false
	if tamed:
		v = _tamed_ai(delta)
	elif hostile and _town_check():
		v = _flee_town
	elif hostile:
		var aggro: = 260.0 * (1.5 if Game.is_night() else 1.0)
		if attack_t >= 0.0:
			attack_t += delta
			if attack_t >= 0.3 and not hit_done:
				hit_done = true
				if dist < 38.0 * scl and not p.dead and not _p_safe and p.clear_line(p.position + Vector2(0, -6), position + Vector2(0, -6)):
					p.take_damage(dmg, position)
			if attack_t >= 0.6:
				attack_t = -1.0
		elif not p.dead and (always_aggro or dist < aggro) and dist < 900.0 and not (p == world.player and Game.buff("invis")):
			chasing = true
			if dist < 26.0 * scl + 6.0 and atk_cd <= 0.0:
				attack_t = 0.0
				hit_done = false
				atk_cd = 1.1
				_set_dir(to)
				if lpc != null:
					lpc.play("slash")
			elif is_boss and atk_cd <= 0.0 and dist < 260.0 and randf() < 0.02:
				atk_cd = 2.0
				for i in 6:
					world.spawn_projectile(position + Vector2(0, -30), to.normalized().rotated((i - 2.5) * 0.25) * 170.0, dmg * 0.6, "enemy", "dark")
			elif speed > 0.0:
				v = to / max(dist, 0.01)
				if detour_t > 0.0:
					detour_t -= delta
					v = (detour_v + v * 0.3).normalized()
		else:
			v = _wander(delta)
	else:
		if flee_t > 0.0:
			v = - to.normalized() * 1.6
		else:
			v = _wander(delta)
	if speed <= 0.0:
		v = Vector2.ZERO
	velocity = v * speed + knock
	knock = knock.move_toward(Vector2.ZERO, 600.0 * delta)
	move_and_slide()
	if chasing and v.length() > 0.1 and knock.length() < 10.0 and get_real_velocity().length() < speed * 0.3:
		stuck_t += delta
		if stuck_t > 0.3:
			stuck_t = 0.0
			detour_t = 0.8
			detour_v = to.normalized().rotated(PI / 2.0 * (1.0 if randf() < 0.5 else -1.0))
	else:
		stuck_t = 0.0
	if v.length() > 0.1 and attack_t < 0.0:
		_set_dir(v)
	elif chasing:
		_set_dir(to)
	_anim(delta, v.length() > 0.1)



func _town_check() -> bool:
	if Engine.get_physics_frames() % 15 == (get_instance_id() % 15):
		_p_safe = world.safe_at(_target.position if (_target != null and is_instance_valid(_target)) else world.player.position)
		var t: Dictionary = world.town_at(position) if world.mode == "over" else {}
		if t.is_empty() or is_boss:
			_flee_town = Vector2.ZERO
		else:
			var c: Vector2 = world.town_center_px(t)
			_flee_town = (position - c).normalized() * 1.3
	return _flee_town != Vector2.ZERO


func _wander(delta: float) -> Vector2:
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(1.5, 4.0)
		wander_v = Vector2.ZERO if randf() < 0.45 else Vector2.from_angle(randf() * TAU) * 0.5
	return wander_v


func _tamed_ai(delta: float) -> Vector2:
	var home: Vector2 = get_meta("home", position)
	if position.distance_to(home) > 120.0:
		return (home - position).normalized() * 0.6
	return _wander(delta)


func apply_slow(t: float) -> void :
	speed *= 0.6
	get_tree().create_timer(t).timeout.connect( func(): speed /= 0.6)


const UNDEAD: = ["zombie", "skeleton", "ghost", "necro", "mummy", "banshee", "lich"]


func take_damage(d: float, src: Vector2) -> void :
	if dead:
		return
	if Game.buff("invis") and src.distance_to(world.player.position) < 260.0:
		Game.P()["buffs"].erase("invis")
		world.hud.toast("Невидимость рассеялась", Color(0.8, 0.8, 1))
	for u in UNDEAD:
		if kind.begins_with(u):
			d *= Game.perk("undead")
			break
	if puppet:

		var pv: CanvasItem = lpc if lpc != null else spr
		pv.modulate = Color(1, 0.4, 0.4)
		create_tween().tween_property(pv, "modulate", Color.WHITE, 0.2)
		world.damage_number(position + Vector2(0, -40 * scl), d, Color(1, 0.9, 0.4))
		Game.sfx("slime.ogg" if kind == "slime" else ("animal.ogg" if not hostile else "zhurt.ogg"), -10.0, 0.25)
		show_bar = true
		queue_redraw()
		Net.mob_hit_local(net_id, d, src)
		return
	if tamed:
		return
	hp -= d
	show_bar = true
	queue_redraw()
	knock = (position - src).normalized() * (40.0 if is_boss else 150.0)
	var vis: CanvasItem = lpc if lpc != null else spr
	vis.modulate = Color(1, 0.4, 0.4)
	create_tween().tween_property(vis, "modulate", Color.WHITE, 0.2)
	world.damage_number(position + Vector2(0, -40 * scl), d, Color(1, 0.9, 0.4))
	Game.sfx("slime.ogg" if kind == "slime" else ("animal.ogg" if not hostile else "zhurt.ogg"), -10.0, 0.25)
	always_aggro = true
	if not hostile:
		flee_t = 4.0
	if hp <= 0.0:
		die()


func die() -> void :
	dead = true
	remove_from_group("mob")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	queue_redraw()
	world.on_mob_killed(self)
	if lpc != null:
		lpc.play("hurt")
	Game.sfx("zdie.ogg" if hostile else "animal.ogg", -8.0, 0.2)
	var tw: = create_tween()
	tw.tween_interval(0.8 if lpc != null else 0.1)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)



func make_puppet(id: int) -> void :
	puppet = true
	net_id = id
	tag = "net"
	collision_layer = 4
	collision_mask = 0


func puppet_update(p: Vector2, d: int, moving: bool, h: float, mh: float, atk: bool, is_tamed: bool) -> void :
	_pt = p
	dir = d
	if lpc != null:
		lpc.dir = d
	_pmoving = moving
	if h < hp:
		show_bar = true
	hp = h
	max_hp = max(1.0, mh)
	tamed = is_tamed
	if atk and not _patk and lpc != null:
		lpc.play("slash")
	_patk = atk
	set_meta("gone", 0.0)
	queue_redraw()


func puppet_missing() -> void :
	set_meta("gone", float(get_meta("gone", 0.0)) + 0.1)


func _puppet_process(delta: float) -> void :
	if _pt == Vector2.ZERO:
		_pt = position
	if position.distance_to(_pt) > 300.0:
		position = _pt
	else:
		position = position.lerp(_pt, clampf(delta * 10.0, 0.0, 1.0))
	_anim(delta, _pmoving)


func puppet_die() -> void :
	dead = true
	remove_from_group("mob")
	collision_layer = 0
	queue_redraw()
	if lpc != null:
		lpc.play("hurt")
	Game.sfx("zdie.ogg" if hostile else "animal.ogg", -8.0, 0.2)
	var tw: = create_tween()
	tw.tween_interval(0.8 if lpc != null else 0.1)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)



func can_tame() -> bool:
	return not hostile and data.has("tame") and not tamed


func make_tamed(home: Vector2) -> void :
	tamed = true
	tag = "tamed"
	set_meta("home", home)
	add_to_group("tamed")
	queue_redraw()


func ready_to_collect() -> bool:
	return tamed and produce_day != Game.day()


func collect() -> void :
	produce_day = Game.day()
	var item: String = data.get("tame", "milk")
	world.drop_item(item, 1, position)
	for t in Game.state["tamed"]:
		if t.get("id", "") == get_meta("tid", ""):
			t["day"] = Game.day()
