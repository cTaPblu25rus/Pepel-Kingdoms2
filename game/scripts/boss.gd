extends "res://scripts/mob.gd"


var home: = Vector2.ZERO
var big: = ""
var t_cast: = 1.5
var t_summon: = 6.0
var t_special: = 4.0
var phase2: = false
var seal_timer := 4.0
var _bob: = 0.0
var _swing: = -1.0
var _target_pos: = Vector2.ZERO

var state: = "under"
var st_t: = 2.5
var rise: = 0.0
var emerges_left: = 0
var dust: CPUParticles2D
var hazards: Array = []


func _ready() -> void :
	big = str(data.get("big", ""))
	add_to_group("bigboss")
	if data["kind"] == "lpc":
		super._ready()
	else:
		add_to_group("mob")
		collision_layer = 4
		collision_mask = 1 | 2 | 4 | 8 | 32
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		var cs: = CollisionShape2D.new()
		var sh: = CircleShape2D.new()
		sh.radius = 22.0 if big == "leshy" else 26.0
		cs.shape = sh
		cs.position = Vector2(0, -8)
		add_child(cs)
		if big == "leshy":
			spr = Sprite2D.new()
			spr.texture = Game.res("res://assets/mon/leshy_boss.png")
			spr.scale = Vector2(scl, scl)
			spr.offset = Vector2(0, -66)
			add_child(spr)
		always_aggro = true
	if big == "worm":
		spr = Sprite2D.new()
		spr.visible = false
		add_child(spr)
		dust = CPUParticles2D.new()
		dust.amount = 40
		dust.lifetime = 0.8
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 18.0
		dust.direction = Vector2(0, -1)
		dust.spread = 70.0
		dust.gravity = Vector2(0, 120)
		dust.initial_velocity_min = 30.0
		dust.initial_velocity_max = 90.0
		dust.scale_amount_min = 2.0
		dust.scale_amount_max = 4.0
		dust.color = Color(0.85, 0.7, 0.45, 0.85)
		add_child(dust)
		_set_under(true)
	if home == Vector2.ZERO:
		home = position


func _set_under(on: bool) -> void :
	if on:
		collision_layer = 0
		remove_from_group("mob")
	else:
		collision_layer = 4
		if not is_in_group("mob"):
			add_to_group("mob")


func _physics_process(delta: float) -> void :
	if dead or puppet:
		super._physics_process(delta)
		return
	atk_cd -= delta
	var p = Net.nearest_target(position) if Net.is_host else world.player
	_target_pos = p.position
	if not phase2 and hp < max_hp * 0.5:
		phase2 = true
		world.hud.banner(data["n"] + " в ярости!", "Вторая фаза боя")
		Game.sfx("roar.ogg")

	if position.distance_to(home) > 650.0 or p.dead or position.distance_to(p.position) > 900.0:
		var back: = home - position
		velocity = back.normalized() * speed * 0.6 if back.length() > 20.0 else Vector2.ZERO
		hp = min(max_hp, hp + max_hp * 0.02 * delta)
		move_and_slide()
		_anim_custom(delta, velocity.length() > 5.0)
		return
	if kind in ["ash_regent", "glass_oracle"]:
		seal_timer -= delta
		if seal_timer <= 0:
			seal_timer = 3.0 if phase2 else 5.0
			var glass := kind == "glass_oracle"
			var tint := Color("#66ddeda0") if glass else Color("#ff924ba0")
			for i in (6 if glass else 3):
				var offset := Vector2.from_angle(i * TAU / 6.0) * 64.0 if glass else Vector2(i - 1, 0) * 56.0
				_add_hazard(p.position + offset, 27, 2.5, dmg * 0.7, tint)
	match big:
		"witch":
			_witch(delta, p)
		"leshy":
			_leshy(delta, p)
		"worm":
			_worm(delta, p)
	_tick_hazards(delta, p)



func _witch(delta: float, p) -> void :
	var to: Vector2 = p.position - position
	var dist: = to.length()
	var want: = 190.0
	var v: = Vector2.ZERO
	if dist > want + 40.0:
		v = to.normalized()
	elif dist < want - 50.0:
		v = - to.normalized()
	else:
		v = to.normalized().orthogonal() * (1.0 if fmod(Time.get_ticks_msec() / 2000.0, 2.0) < 1.0 else -1.0) * 0.6
	velocity = v * speed
	move_and_slide()
	_set_dir(to)
	if lpc != null:
		lpc.walk(velocity.length() > 5.0)
	t_cast -= delta
	if t_cast <= 0.0:
		t_cast = 1.1 if phase2 else 1.7
		if lpc != null:
			lpc.play("spellcast")
		var n: = 5 if phase2 else 3
		for i in n:
			var dir: = to.normalized().rotated((i - (n - 1) / 2.0) * 0.22)
			world.spawn_projectile(position + Vector2(0, -34), dir * 190.0, dmg * 0.7, "enemy", "poison")
		Game.sfx("magic.ogg", -10, 0.2)
	t_summon -= delta
	if t_summon <= 0.0:
		t_summon = 9.0
		for i in 3:
			var a: = randf() * TAU
			var mm = world.spawn_mob("bat" if i % 2 == 0 else "slime", position + Vector2(cos(a), sin(a)) * 50.0, "minion", 1.2)
			if mm != null:
				mm.always_aggro = true
		world.hud.toast("%s призывает слуг!" % data["n"], Color(0.7, 1, 0.6))
	if phase2:
		t_special -= delta
		if t_special <= 0.0:
			t_special = 6.0
			_add_hazard(p.position, 46.0, 5.0, dmg * 0.25, Color(0.4, 0.9, 0.3, 0.4))

			var tw: = create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 0.25)
			tw.tween_callback( func():
				var a: = randf() * TAU
				position = home + Vector2(cos(a), sin(a)) * randf_range(60, 180)
				world.cutscene.sparkle(position + Vector2(0, -30), Color(0.6, 1, 0.5)))
			tw.tween_property(self, "modulate:a", 1.0, 0.25)



func _leshy(delta: float, p) -> void :
	var to: Vector2 = p.position - position
	var dist: = to.length()
	if _swing >= 0.0:
		_swing += delta
		spr.rotation = sin(_swing / 0.5 * PI) * 0.35 * (1.0 if to.x > 0 else -1.0)
		if _swing >= 0.3 and not hit_done:
			hit_done = true
			if dist < 95.0 and not p.dead:
				p.take_damage(dmg, position)
				world.shake(4.0)
		if _swing >= 0.6:
			_swing = -1.0
			spr.rotation = 0.0
		velocity = Vector2.ZERO
	elif dist < 80.0 and atk_cd <= 0.0:
		_swing = 0.0
		hit_done = false
		atk_cd = 1.4
		Game.sfx("swing.ogg", -4, 0.1)
	else:
		velocity = to.normalized() * speed * (1.35 if phase2 else 1.0)
	move_and_slide()
	spr.flip_h = to.x < 0
	_anim_custom(delta, velocity.length() > 5.0)
	t_special -= delta
	if t_special <= 0.0:
		t_special = 3.5 if phase2 else 5.0
		_roots(p.position)
	t_summon -= delta
	if t_summon <= 0.0:
		t_summon = 10.0
		for i in 3:
			var a: = randf() * TAU
			var mm = world.spawn_mob("bee", position + Vector2(cos(a), sin(a)) * 60.0, "minion", 1.2)
			if mm != null:
				mm.always_aggro = true
		world.hud.toast("Леший будит лесных тварей!", Color(0.7, 1, 0.6))
	if phase2:
		t_cast -= delta
		if t_cast <= 0.0:
			t_cast = 6.0
			for i in 12:
				world.spawn_projectile(position + Vector2(0, -60), Vector2.RIGHT.rotated(i * TAU / 12.0) * 150.0, dmg * 0.5, "enemy", "leaf")
			Game.sfx("magic.ogg", -8, 0.3)


func _roots(at: Vector2) -> void :
	var ring: = Node2D.new()
	ring.position = at
	ring.z_index = -1
	world.entities.add_child(ring)
	var c: = Polygon2D.new()
	var pts: = PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(i * TAU / 20), sin(i * TAU / 20) * 0.55) * 46.0)
	c.polygon = pts
	c.color = Color(0.35, 0.22, 0.1, 0.0)
	ring.add_child(c)
	var tw: = create_tween()
	tw.tween_property(c, "color:a", 0.6, 0.9)
	tw.tween_callback( func():
		for i in 7:
			var sp: = Polygon2D.new()
			var x: = randf_range(-36, 36)
			var y: = randf_range(-16, 16)
			sp.polygon = PackedVector2Array([Vector2(x - 5, y), Vector2(x + 5, y), Vector2(x + randf_range(-3, 3), y - randf_range(26, 42))])
			sp.color = Color(0.42, 0.28, 0.14)
			ring.add_child(sp)
		Game.sfx("hit.ogg", -4, 0.2)
		world.shake(3.0)
		for t in Net.targets() if Net.is_host else [world.player]:
			if not t.dead and t.position.distance_to(at) < 52.0:
				t.take_damage(dmg * 0.9, at))
	tw.tween_interval(0.7)
	tw.tween_property(ring, "modulate:a", 0.0, 0.4)
	tw.tween_callback(ring.queue_free)



func _worm(delta: float, p) -> void :
	st_t -= delta
	match state:
		"under":
			var to: Vector2 = p.position - position
			velocity = to.normalized() * speed * (1.3 if phase2 else 1.0) if to.length() > 10.0 else Vector2.ZERO
			move_and_slide()
			dust.emitting = true
			dust.amount = 40
			if Engine.get_physics_frames() % 40 == 0 and position.distance_to(world.player.position) < 400.0:
				world.shake(1.5)
			if st_t <= 0.0 or (to.length() < 30.0 and st_t < 1.5):
				state = "warn"
				st_t = 0.9 if not phase2 else 0.7
				velocity = Vector2.ZERO
				Game.sfx("roar.ogg", -10, 0.3)
		"warn":
			dust.emitting = true
			queue_redraw()
			if st_t <= 0.0:
				state = "emerge"
				st_t = 0.35
				_set_under(false)
				world.shake(6.0)
				Game.sfx("boom.ogg", -2, 0.2)
				for t in Net.targets() if Net.is_host else [world.player]:
					if not t.dead and t.position.distance_to(position) < 72.0:
						t.take_damage(dmg * 1.2, position)
		"emerge":
			rise = clampf(1.0 - st_t / 0.35, 0.0, 1.0)
			queue_redraw()
			if st_t <= 0.0:
				state = "up"
				st_t = 3.6
				t_cast = 1.0
		"up":
			rise = 1.0
			dust.emitting = false
			t_cast -= delta
			if t_cast <= 0.0:
				t_cast = 1.0 if phase2 else 1.3
				var to2: Vector2 = p.position - (position + Vector2(0, -100))
				for i in 3:
					world.spawn_projectile(position + Vector2(0, -100), to2.normalized().rotated((i - 1) * 0.2) * 200.0, dmg * 0.55, "enemy", "acid")
				Game.sfx("slime.ogg", -6, 0.2)
			queue_redraw()
			if st_t <= 0.0:
				state = "dive"
				st_t = 0.45
		"dive":
			rise = clampf(st_t / 0.45, 0.0, 1.0)
			queue_redraw()
			if st_t <= 0.0:
				if phase2 and emerges_left <= 0:
					emerges_left = 1
				state = "under"
				st_t = randf_range(1.2, 2.0) if (phase2 and emerges_left > 0) else randf_range(2.2, 3.6)
				if emerges_left > 0 and phase2:
					emerges_left -= 1
				rise = 0.0
				_set_under(true)


func take_damage(d: float, src: Vector2) -> void :
	if big == "worm" and state in ["under", "warn"] and not puppet:
		return
	_flash = 0.3
	super.take_damage(d, src)
	knock = Vector2.ZERO


func _draw() -> void :
	if big != "worm":
		super._draw()
		return

	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.5))
	var rr: = 34.0 if state != "under" else 18.0
	draw_circle(Vector2.ZERO, rr + 6.0, Color(0.55, 0.42, 0.26, 0.55))
	draw_circle(Vector2.ZERO, rr, Color(0.3, 0.22, 0.14, 0.7 if state != "under" else 0.35))
	if state == "warn":
		var k: = 1.0 - st_t / 0.9
		draw_arc(Vector2.ZERO, 70.0, 0, TAU, 40, Color(1, 0.3, 0.2, 0.4 + 0.4 * k), 3.0)
		for i in 8:
			var a: = i * TAU / 8.0 + 0.3
			draw_line(Vector2.from_angle(a) * 10.0, Vector2.from_angle(a) * (20.0 + 46.0 * k), Color(0.25, 0.16, 0.1), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if rise <= 0.01:
		return
	var segt: Texture2D = Game.res("res://assets/mon/worm_seg.png")
	var headt: Texture2D = Game.res("res://assets/mon/worm_head.png")
	var h: = 120.0 * rise
	var sway: = sin(Time.get_ticks_msec() / 260.0) * 10.0 * rise
	var n: = 6
	for i in n:
		var f: = float(i) / float(n)
		var pos: = Vector2(sway * f * f, - h * f)
		var sc: = 1.0 - f * 0.15
		draw_set_transform(pos, 0.0, Vector2(sc, sc))
		draw_texture(segt, - Vector2(segt.get_width(), segt.get_height()) / 2.0, Color(1, 1 - hit_flash_v(), 1 - hit_flash_v()))
	var hp_: = Vector2(sway, - h - 10.0)
	draw_set_transform(hp_, 0.0, Vector2(0.95, 0.8))
	draw_texture(headt, - Vector2(headt.get_width(), headt.get_height()) / 2.0, Color(1, 1 - hit_flash_v(), 1 - hit_flash_v()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _flash: = 0.0


func hit_flash_v() -> float:
	return clampf(_flash, 0.0, 0.6)


func _process(delta: float) -> void :
	if _flash > 0.0:
		_flash -= delta
		if big == "worm":
			queue_redraw()


func _anim(delta: float, moving: bool) -> void :
	if data["kind"] == "custom":
		_anim_custom(delta, moving)
	else:
		super._anim(delta, moving)


func _anim_custom(delta: float, moving: bool) -> void :
	if spr == null or not spr.visible:
		if lpc != null:
			lpc.walk(moving)
		return
	_bob += delta * (6.0 if moving else 2.0)
	spr.position.y = - abs(sin(_bob)) * (4.0 if moving else 1.5)
	if _swing < 0.0:
		spr.rotation = sin(_bob * 0.5) * (0.06 if moving else 0.02)



func _add_hazard(at: Vector2, r: float, life: float, dps: float, col: Color) -> void :
	var n: = Node2D.new()
	n.position = at
	n.z_index = -1
	world.entities.add_child(n)
	var c: = Polygon2D.new()
	var pts: = PackedVector2Array()
	for i in 22:
		pts.append(Vector2(cos(i * TAU / 22), sin(i * TAU / 22) * 0.55) * r * randf_range(0.85, 1.05))
	c.polygon = pts
	c.color = col
	n.add_child(c)
	hazards.append({"n": n, "r": r, "t": life, "dps": dps, "tick": 0.0})


func _tick_hazards(delta: float, p) -> void :
	for h in hazards.duplicate():
		h["t"] -= delta
		h["tick"] -= delta
		if h["t"] <= 0.0 or not is_instance_valid(h["n"]):
			if is_instance_valid(h["n"]):
				h["n"].queue_free()
			hazards.erase(h)
			continue
		if h["tick"] <= 0.0:
			h["tick"] = 0.5
			for t in Net.targets() if Net.is_host else [world.player]:
				if not t.dead and t.position.distance_to(h["n"].position) < h["r"]:
					t.take_damage(h["dps"] * 0.5, h["n"].position)


func die() -> void :
	for h in hazards:
		if is_instance_valid(h["n"]):
			h["n"].queue_free()
	hazards.clear()
	for m in world.mobs():
		if m.tag == "minion" and m.position.distance_to(position) < 600.0:
			m.take_damage(9999.0, m.position)
	if big == "worm":
		rise = 1.0
		state = "dead"
		queue_redraw()
	if tag.begins_with("lair:"):
		Game.state["flags"]["lair_" + tag.substr(5)] = Game.day()
	world.hud.banner("%s повержен%s!" % [data["n"], "а" if big == "witch" else ""], "Великая победа! Трофеи ваши")
	Game.sfx("levelup.ogg")
	super.die()

func _exit_tree() -> void:
	for hazard in hazards:
		if is_instance_valid(hazard.n):
			hazard.n.queue_free()
