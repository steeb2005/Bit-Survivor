class_name Fx
## One-shot animated effects (strips from the FX folder + weapon visuals).


## Play any strip meta (from DB.FX_SHEETS or DB.PROJ_SHEETS) once, then free.
## meta = [file, cell_w, cell_h, frames, fps]
## `pivot_offset` shifts the sprite's local origin (AnimatedSprite2D.offset) so a
## sheet whose handle/pivot is not the cell centre can be anchored correctly.
static func play_strip(parent: Node, pos: Vector2, meta: Array, fx_scale := 1.0, flip := false, rot := 0.0, alpha := 1.0, pivot_offset := Vector2.ZERO) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var s := AnimatedSprite2D.new()
	var key: String = meta[0]
	s.sprite_frames = SpriteLib.strip_frames(key, meta[0], meta[1], meta[2], meta[3], meta[4], false)
	s.position = pos
	s.scale = Vector2.ONE * fx_scale
	s.offset = pivot_offset
	s.flip_h = flip
	s.rotation = rot
	s.modulate = Color(1, 1, 1, alpha)
	s.z_index = 8
	parent.add_child(s)
	s.play("fx")
	s.animation_finished.connect(s.queue_free)


static func spawn(parent: Node, pos: Vector2, fx_name: String, fx_scale := 1.0, flip := false, rot := 0.0) -> void:
	play_strip(parent, pos, DB.FX_SHEETS[fx_name], fx_scale, flip, rot)


static func explosion(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "explosion", fx_scale)


static func poof(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "poof", fx_scale)


static func sparkle(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "sparkle", fx_scale)
