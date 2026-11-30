extends Node2D


var world
var spr: Sprite2D
var color: = "brown"
var t: = 0.0
var dir: = 2
var walk_to: = Vector2.INF


func _ready() -> void :
	add_to_group("myhorse")
	spr = Sprite2D.new()
	spr.texture = Game.res("res://assets/mount/horse_%s.png" % color)
	spr.hframes = 4
	spr.vframes = 13
	spr.scale = Vector2(0.8, 0.8)
	add_child(spr)
	dir = randi() % 4


func _draw() -> void :
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var nm: String = str(Game.state.get("horse", {}).get("name", ""))
	if nm != "":
		draw_string(Game.font, Vector2(-30, -82), nm, HORIZONTAL_ALIGNMENT_CENTER, 60, 9, Color(1, 0.95, 0.8))


const FEET: = [108.0, 94.0, 98.0, 94.0]


func _process(delta: float) -> void :
	t += delta
	spr.offset.y = - (FEET[dir] - 64.0)
	if walk_to != Vector2.INF:
		var v: = walk_to - position
		if v.length() < 6.0:
			walk_to = Vector2.INF
		else:
			var step: = v.normalized() * 150.0 * delta
			position += step if step.length() < v.length() else v
			if abs(v.x) > abs(v.y):
				dir = 3 if v.x > 0 else 1
			else:
				dir = 2 if v.y > 0 else 0
			spr.frame = dir * 4 + int(t * 10.0) % 4
			return

	if int(t / 5.0) % 2 == 1:
		spr.frame = (9 + dir) * 4 + int(t * 6.0) % 4
	else:
		spr.frame = (4 + dir) * 4


func come_to(p: Vector2) -> void :
	if position.distance_to(p) > 700.0:
		position = p + Vector2(-260, 40)
	walk_to = p + Vector2(46, 10)
	Game.state["horse"]["x"] = walk_to.x
	Game.state["horse"]["y"] = walk_to.y
