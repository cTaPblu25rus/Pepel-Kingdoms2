extends RefCounted

# Loads the actual exported PixelFX atlas, if present.
static func play(parent: Node2D, id: String, position: Vector2, visual_scale: float = 2.0) -> bool:
	var base := "res://assets/fx/" + id
	if not ResourceLoader.exists(base + ".png") or not FileAccess.file_exists(base + ".json"):
		return false
	var texture := load(base + ".png") as Texture2D
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if texture == null or not data is Dictionary:
		return false
	var entries: Array = data.get("frames", [])
	if entries.is_empty():
		return false
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", false)
	frames.set_animation_speed("default", 1000.0 / maxf(1.0, float(entries[0].get("duration", 83))))
	for entry in entries:
		var rect: Dictionary = entry["frame"]
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(rect["x"], rect["y"], rect["w"], rect["h"])
		frames.add_frame("default", atlas, float(entry.get("duration", 83)) / float(entries[0].get("duration", 83)))
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = position
	sprite.scale = Vector2.ONE * visual_scale
	sprite.z_index = 5
	var pivot: Variant = data.get("meta", {}).get("pixelfx", {}).get("pivot", null)
	if pivot is Array and pivot.size() >= 2:
		var size := frames.get_frame_texture("default", 0).get_size()
		sprite.offset = size * 0.5 - Vector2(float(pivot[0]), float(pivot[1]))
	parent.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play("default")
	return true
