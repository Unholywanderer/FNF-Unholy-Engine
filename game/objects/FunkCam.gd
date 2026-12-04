class_name FunkCam; extends Camera2D;

var _fade_fx:ColorRect
var _flash_fx:ColorRect

func fade(duration:float, fade_in:bool = false, color:Color = Color.BLACK):
	if _fade_fx == null:
		_fade_fx = Util.quick_rect(Vector2.ZERO)
		_fade_fx.size = Vector2(Game.screen[0], Game.screen[1])
	_fade_fx.color = color


func flash(duration:float = 0.2, color:Color = Color.WHITE) -> void:
	if _flash_fx == null:
		_flash_fx = Util.quick_rect(Vector2.ZERO)
		_flash_fx.size = Vector2(Game.screen[0], Game.screen[1])
		add_child(_flash_fx)
	_flash_fx.color = color



func shake(): pass

func snap_to(pos:Vector2 = Vector2.INF) -> void:
	if !position_smoothing_enabled or position_smoothing_speed < 1: return
	var snap_pos:Vector2 = pos
	if snap_pos == Vector2.INF: snap_pos = position
	position_smoothing_enabled = false
	position = snap_pos
	await RenderingServer.frame_post_draw
	position_smoothing_enabled = true

class CamShaker extends Node: # Util shaker but for cameras
	signal finished
	var focused_cam:Camera2D
	var last_offset:Vector2 = Vector2.ZERO
	var cur_shake:float = 0.0:
		set(shake):
			if cur_shake == shake: return
			if shake <= 0:
				focused_cam.offset = last_offset
				finished.emit()
				queue_free()
			cur_shake = shake

	var axis:String = 'xy'

	var intensity:float = 5.0
	var duration:float = 1.0

	func shake(i:Camera2D = null, inten:float = 5.0, dur:float = 1.0, ax:String = 'xy') -> void:
		if i == null: i = get_viewport().get_camera_2d()
		if i == null: return
		focused_cam = i
		last_offset = focused_cam.offset
		intensity = inten
		duration = dur
		axis = ax.to_lower().strip_edges()
		cur_shake = intensity

	func _process(delta:float) -> void:
		cur_shake -= intensity * delta / duration
		var shook:Vector2 = Vector2(randf_range(-cur_shake, cur_shake), randf_range(-cur_shake, cur_shake))
		match axis:
			'x': focused_cam.offset.x = last_offset.x + shook.x
			'y': focused_cam.offset.y = last_offset.y + shook.y
			_: focused_cam.offset = last_offset + shook
