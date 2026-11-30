extends Area2D


var world
var vel: = Vector2.ZERO
var dmg: = 10.0
var team: = "player"
var kind: = "fire"
var life: = 1.3
var done: = false
var target = null
var turn: = 9.0


func _ready() -> void :
	z_index = 3
	collision_layer = 0
	collision_mask = ((4 | 16) if target != null else (1 | 4 | 16)) if team == "player" else (2 | 16)
	monitorable = false
	var cs: = CollisionShape2D.new()
	var sh: = CircleShape2D.new()
	sh.radius = 9.0 if team == "player" else 6.0
	cs.shape = sh
	add_child(cs)
	if kind == "arrow":
		var line: = Line2D.new()
		line.width = 2.0
		line.default_color = Color(0.75, 0.6, 0.4)
		line.add_point(Vector2(-14, 0))
		line.add_point(Vector2(4, 0))
		line.rotation = vel.angle()
		add_child(line)
		var tip: = Polygon2D.new()
		tip.polygon = PackedVector2Array([Vector2(4, -3), Vector2(9, 0), Vector2(4, 3)])
		tip.color = Color(0.8, 0.8, 0.85)
		tip.rotation = vel.angle()
		add_child(tip)
		life = 1.0
	else:
		var a: = AnimatedSprite2D.new()
		var path: = "res://assets/fx/fireball.png" if kind == "fire" else "res://assets/fx/darkbolt.png"
		a.sprite_frames = Game.fx_frames(path, 64, 64, 8, 16.0, true)
		a.rotation = vel.angle()
		a.scale = Vector2(0.65, 0.65)
		a.offset = Vector2(-14, 0)
		add_child(a)
		a.play("default")
		var tints: = {"poison": Color(0.5, 1, 0.35), "leaf": Color(0.45, 0.85, 0.3), "acid": Color(1, 0.85, 0.35)}
		if tints.has(kind):
			a.modulate = tints[kind]
		var l: = PointLight2D.new()
		l.texture = Game.light_texture(64)
		l.texture_scale = 1.5
		l.color = Color(1, 0.6, 0.2) if kind == "fire" else (Color(0.4, 1, 0.3) if kind in ["poison", "leaf"] else (Color(1, 0.8, 0.3) if kind == "acid" else Color(0.7, 0.2, 1)))
		l.energy = 0.8
		add_child(l)
		if kind in ["dark", "poison", "leaf", "acid"]:
			life = 3.0
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void :
	if done:
		return
	if target != null and is_instance_valid(target) and not target.dead:
		var tp: Vector2 = target.position + Vector2(0, -14)
		var want: = (tp - global_position).normalized() * vel.length()
		vel = vel.lerp(want, clamp(turn * delta, 0.0, 1.0)).normalized() * vel.length()
		for c in get_children():
			if c is Line2D or c is Polygon2D or c is AnimatedSprite2D:
				c.rotation = vel.angle()
		if global_position.distance_to(tp) < 14.0:
			target.take_damage(dmg, global_position - vel.normalized() * 12.0)
			_end(true)
			return
	var np: = position + vel * delta
	var q: = PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 20), global_position + vel * delta + Vector2(0, 20), 16)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		_end(false)
		return
	position = np
	life -= delta
	if life <= 0.0:
		_end(false)


func _on_body(b) -> void :
	if done:
		return
	if team == "player" and b.is_in_group("mob"):
		if b.tamed:
			return
		b.take_damage(dmg, global_position - vel.normalized() * 12.0)
		_end(true)
	elif team == "enemy" and b.is_in_group("player"):
		b.take_damage(dmg, global_position - vel.normalized() * 12.0)
		_end(true)
	elif b is StaticBody2D:
		_end(false)


func _end(hit: bool) -> void :
	done = true
	if kind == "arrow" and hit:
		world.visual_impact(global_position, Color(0.95, 0.83, 0.58))
	if kind == "fire":
		world.fx(global_position + Vector2(0, 6), "res://assets/fx/explosion.png", 256, 128, 12, 30.0, Vector2(0.22, 0.22))
		if hit:
			Game.sfx("boom.ogg", -12.0, 0.2)
	elif kind in ["dark", "poison", "leaf", "acid"]:
		var tc: Color = {"dark": Color(0.7, 0.3, 1), "poison": Color(0.4, 1, 0.3), "leaf": Color(0.4, 0.8, 0.3), "acid": Color(1, 0.8, 0.3)}[kind]
		world.fx(global_position, "res://assets/fx/smoke.png", 50, 47, 19, 30.0, Vector2(0.7, 0.7), tc)
	queue_free()
