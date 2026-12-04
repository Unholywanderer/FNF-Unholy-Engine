extends CanvasLayer

@onready var fps_text:Label = $FPS
@onready var extra_text:Label = $Other
@onready var _trace_txt:RichTextLabel = $TraceGroup/Text

var _time_existed:float = 0.0
var vol_visible:bool = false
var _vol_tween:Tween # volume moves up and out
var _max_tween:Tween # last bar flashes red
var pressed_key:bool = false
var volume:int = 10:
	set(vol):
		vol = clamp(vol, 0, 10)
		vol_visible = true
		if pressed_key:
			pressed_key = false
			if vol != 10 or volume != vol:
				Audio.play_sound('vol/'+ ('up' if vol > volume else 'down'))
				Prefs.saved_volume = vol
				Prefs.save_prefs()
			else:
				$Volume/BarsBG/VolBar10.modulate = Color.RED
				if _max_tween: _max_tween.kill()
				_max_tween = create_tween()
				_max_tween.tween_property($Volume/BarsBG/VolBar10, 'modulate', Color.WHITE, 0.3)
				Audio.play_sound('vol/max')
			$Volume.position.y = 0
			_time_existed = 0
		AudioServer.set_bus_volume_db(0, linear_to_db(vol / 10.0))
		volume = vol

var debug_data:bool = false
var trace_box:bool = false:
	set(box_v):
		if box_v == trace_box: return
		trace_box = box_v
		Util.quick_tween($TraceGroup, 'position:x', 0 if box_v else -$TraceGroup.size.x, 0.25, 'quad')\
		 .from(-$TraceGroup.size.x if box_v else 0)

func _ready():
	_trace_txt.text = ''
	Util.center_obj($Volume, 'x')
	volume = Prefs.saved_volume
	extra_text.visible = OS.is_debug_build()

func _process(delta:float):
	if vol_visible:
		if _vol_tween: _vol_tween.kill()

		$Volume/Percent.text = str(roundi(volume * 10)) +'%'
		for i:int in 10:
			var bar = get_node('Volume/BarsBG/VolBar'+ str(i + 1))
			bar.scale.y = clampf(lerp(0.0 if round(volume) <= i else 1.0, bar.scale.y, exp(-delta * 15)), 0, 1)

		_time_existed += delta
		vol_visible = _time_existed < 1
		if _time_existed >= 1.0:
			_vol_tween = create_tween()
			_vol_tween.tween_property($Volume, 'position:y', -100, 0.22)

	fps_text.text = 'FPS: '+ str(int(Engine.get_frames_per_second()))
	if OS.is_debug_build():
		var mem:String = String.humanize_size(OS.get_static_memory_usage())
		var mem_peak:String = String.humanize_size(OS.get_static_memory_peak_usage())

		var txt_add:String = '(Press "%s" for more)' % Util.get_action_key('debug_2')
		extra_text.text = 'Mem: %s / %s\n' % [mem, mem_peak]
		if debug_data:
			var per = Performance
			var ex_data:Dictionary = {
				'VMem': String.humanize_size(int(per.get_monitor(per.RENDER_VIDEO_MEM_USED))),
				'TMem': String.humanize_size(int(per.get_monitor(per.RENDER_TEXTURE_MEM_USED))),
				'Scene Name': get_tree().current_scene.name if get_tree().current_scene else &'???',
				'Total Nodes': get_tree().get_node_count(),
				'Orphans': int(per.get_monitor(per.OBJECT_ORPHAN_NODE_COUNT)),
				'All Objects': int(per.get_monitor(per.OBJECT_COUNT)),
				'Draw Calls': int(per.get_monitor(per.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			}
			txt_add = ''
			for i:String in ex_data.keys(): txt_add += i +': '+ str(ex_data[i]) +'\n'

		extra_text.text += txt_add.strip_edges()

	#$ConductorInfo.text = "
	#	Current Time: %s
	#	Current BPM: %s
	#	Current Beat: %s
	#	Current Step: %s
	#	Current Section: %s
	#" % [
	#	int(Conductor.song_pos),
	#	Conductor.bpm,
	#	str(Conductor.cur_beat).pad_decimals(2),
	#	str(Conductor.cur_step).pad_decimals(2),
	#	str(Conductor.cur_section).pad_decimals(2)
	#]

func _unhandled_key_input(event:InputEvent):
	if get_viewport().gui_get_focus_owner() == null:
		if Input.is_key_pressed(KEY_F1) and !event.is_released(): trace_box = !trace_box
		if Input.is_action_just_pressed('debug_2'): debug_data = !debug_data
		if event.is_action_pressed('vol_up') or event.is_action_pressed('vol_down'):
			pressed_key = true
			volume = min(volume + (1 * Input.get_axis('vol_down', 'vol_up')), 10)

func trace(text:Variant = '', trace_type:int = Alert.INFO) -> void:
	text = str(text)
	if text.is_empty(): return
	var col_use:String = 'yellow'
	var tag:String = '+'
	match trace_type:
		Alert.CHECK: col_use = 'green'; tag = '✓'
		Alert.ERROR: col_use = 'red'; tag = '×'
		Alert.WARN : col_use = 'orange'; tag = '!'

	_trace_txt.text += (('[color=%s][%s] '+ text +'[/color]') % [col_use, tag])
	if _trace_txt.get_line_count() > 30:
		var txt_indx:int = _trace_txt.text.find('\n')
		_trace_txt.text = _trace_txt.text.substr(txt_indx + 1).strip_edges(true, false)
	_trace_txt.text += '\n'
	print(text) # shh

func clear_traces() -> void: _trace_txt.text = ''
