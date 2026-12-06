class_name Fx
## One-shot animated effects (strips from the FX folder + weapon visuals).


## Play any strip meta (from DB.FX_SHEETS or DB.PROJ_SHEETS) once, then free.
## meta = [file, cell_w, cell_h, frames, fps]
## `pivot_offset` shifts the sprite's local origin (AnimatedSprite2D.offset) so a
## sheet whose handle/pivot is not the cell centre can be anchored correctly.
static func play_strip(parent: Node, pos: Vector2, meta: Array, fx_scale := 1.0, flip := false, rot := 0.0, alpha := 1.0, pivot_offset := Vector2.ZERO, tint := Color.WHITE, flip_v := false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var s := AnimatedSprite2D.new()
	var key: String = meta[0]
	s.sprite_frames = SpriteLib.strip_frames(key, meta[0], meta[1], meta[2], meta[3], meta[4], false)
	s.position = pos
	s.scale = Vector2.ONE * fx_scale
	s.offset = pivot_offset
	s.flip_h = flip
	s.flip_v = flip_v
	s.rotation = rot
	s.modulate = Color(tint.r, tint.g, tint.b, tint.a * alpha)
	s.z_index = 8
	parent.add_child(s)
	s.play("fx")
	s.animation_finished.connect(s.queue_free)


const FX_BASE_SCALE := {
	"big_explosion": 0.75,
	"time_stop": 0.70,
	"vacuum_pull": 0.65,
}

const FX_OFFSET := {
	"big_explosion": Vector2(0, -49),
	"time_stop": Vector2(0, 4),
	"vacuum_pull": Vector2(0, -4),
}


static func spawn(parent: Node, pos: Vector2, fx_name: String, fx_scale := 1.0, flip := false, rot := 0.0) -> void:
	var base_s := float(FX_BASE_SCALE.get(fx_name, 1.0))
	var off: Vector2 = FX_OFFSET.get(fx_name, Vector2.ZERO)
	play_strip(parent, pos, DB.FX_SHEETS[fx_name], fx_scale * base_s, flip, rot, 1.0, off)


static func explosion(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "explosion", fx_scale)


static func poof(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "poof", fx_scale)


static func sparkle(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "sparkle", fx_scale)


## Expanding runic-circle shockwave for level-up knockback.
static func shockwave(parent: Node, pos: Vector2, max_radius := 100.0, color := Color(1.0, 1.0, 1.0), duration := 0.36) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var meta: Array = DB.FX_SHEETS["level_up_wave"]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SpriteLib.strip_frames("level_up_wave", meta[0], meta[1], meta[2], meta[3], meta[4], true)
	s.position = pos
	s.z_index = 7
	s.scale = Vector2.ONE * 0.35
	s.modulate = Color(color.r, color.g, color.b, 0.95)
	parent.add_child(s)
	s.play("fx")
	var target_scale := max_radius * 2.0 / float(meta[1])
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * target_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "rotation", 0.55, duration)
	tw.tween_property(s, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)
