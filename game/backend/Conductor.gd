extends Node2D

signal beat_hit(beat:int)
signal step_hit(step:int)
signal section_hit(section:int)
signal song_end
signal rate_changed(new_rate:float)

var bpm:float = 100.0
# 128 practice
var crochet:float:
	get: return ((60.0 / bpm) * 1000.0)
var step_crochet:float:
	get: return crochet / 4.0

## How long the currently playing song is. (In milliseconds)
var song_length:float = INF
var offset:float = 0.0
var song_pos:float = 0.0:
	set(new_pos):
		song_pos = new_pos
		if song_pos < 0:
			song_started = false
			tracks.stop()

## Changes the song rate. Higher = faster.
var rate:float = 1.0:
	set(new_rate):
		rate = Util.round_d(new_rate, 2)
		tracks.pitch_scale = rate

		for i:Node in Game.scene.get_children(true):
			if !i.get('speed_scale'): continue
			i.speed_scale = rate
		rate_changed.emit(rate)

var cur_beat:float = 0.0
var cur_step:float = 0.0
var cur_section:float = 0.0

## If the song audios files are actually loaded/added.
var song_loaded:bool = false
## If the song has begun/song position is greater than 0.
var song_started:bool = false
## Pauses the Conductor. Stops the tracks and prevents the song position from changing automatically.
var paused:bool = false:
	set(pause):
		paused = pause
		tracks.stream_paused = pause
		tracks.process_mode = Node.PROCESS_MODE_DISABLED if pause else Node.PROCESS_MODE_INHERIT
		set_process(!pause)

var mult_vocals:bool = false
var total_streams:int:
	get: return tracks.stream.stream_count if tracks.stream else 0
	set(total): if tracks.stream: tracks.stream.stream_count = abs(total)

## Player that holds every played track.
var tracks:AudioStreamPlayer
## The instrumental of the song. A helper for [code]tracks.stream.get_sync_stream(0)[\code]
var inst:AudioStream
## The main/player vocals of the song. A helper for [code]tracks.stream.get_sync_stream(1)[\code]
var vocals:AudioStream
## The opponent vocals of the song. A helper for [code]tracks.stream.get_sync_stream(2)[\code]
var vocals_opp:AudioStream
var ex_audio:Array[AudioStream] = []

var _bpm_list:BPMList = BPMList.new()
var bpm_changes:Array[BPMChange] = []
var has_bpm_changes:bool:
	get: return bpm_changes.size() > 1 # there will always be one bpm change

func _ready():
	tracks = AudioStreamPlayer.new()
	add_child(tracks)
	tracks.bus = 'Instrumental'
	tracks.finished.connect(song_end.emit) # need this so it ends the song consistently
	#tracks.stream = AudioStreamSynchronized.new()

	#inst.bus = 'Instrumental'
	#vocals.bus = 'Vocals'
	#vocals_opp.bus = 'Vocals'

func load_song(song:String = '') -> void:
	if song.is_empty(): song = 'tutorial'
	reset_beats()

	song = Util.format_str(song)
	mult_vocals = false
	total_streams = 0
	offset = 0

	var grabbed_audios:Array[AudioStream] = []
	var path:String = 'songs/'+ song +'/audio/%s.ogg' # myehh
	if !JsonHandler.song_variant.is_empty():
		var inf = [JsonHandler.song_root, JsonHandler.song_variant.substr(1)]
		path = 'songs/'+ inf[0] +'/audio/'+ inf[1] +'/%s.ogg'

	var suffix:String = ('-'+ JsonHandler.SONG.variant) if JsonHandler.SONG.has('variant') else ''
	var is_mod:bool = !Util.check_path(path % ['Inst'+ suffix]).begins_with('res://')

	var check_func:Callable = ResourceLoader.exists if !is_mod else FileAccess.file_exists
	var _load:Callable = Util.load_audio
	var aud_path:String = ('res://assets/' if !is_mod else Game.exe_path +'mods/')+ path

	if check_func.call(aud_path % ['Inst'+ suffix]):
		grabbed_audios.append(_load.call(aud_path % ['Inst'+ suffix]))
	if check_func.call(aud_path % ['Voices-player'+ suffix]):
		grabbed_audios.append(_load.call(aud_path % ['Voices-player'+ suffix]))
		grabbed_audios.append(_load.call(aud_path % ['Voices-opponent'+ suffix]))
	elif check_func.call(aud_path % ['Voices'+ suffix]):
		grabbed_audios.append(_load.call(aud_path % ['Voices'+ suffix]))
	mult_vocals = grabbed_audios.size() > 2

	tracks.stream = AudioStreamSynchronized.new()
	total_streams = grabbed_audios.size()
	for i in total_streams:
		tracks.stream.set_sync_stream(i, grabbed_audios[i])
		set(['inst', 'vocals', 'vocals_opp'][i], tracks.stream.get_sync_stream(i))

	if inst: song_length = roundf(inst.get_length() * 1000.0)

	tracks.stream_paused = true
	song_loaded = true
	print('There are (%s) bpm changes!' % (bpm_changes.size() - 1))

var latency:float = AudioServer.get_output_latency()
var _resync_timer:float = 0.0
var _last_time:float = 0.0
func _process(delta:float) -> void:
	if song_loaded:
		if !tracks or !tracks.playing:
			song_pos += delta * 1000 * rate
		else:
			var aud_pos:float = (tracks.get_playback_position() + AudioServer.get_time_since_last_mix()) * 1000.0
			if aud_pos <= _last_time:
				_resync_timer += AudioServer.get_time_to_next_mix() * 1000.0
			else:
				_resync_timer = 0

			_last_time = aud_pos# + offset
			song_pos = (aud_pos + offset) + _resync_timer * rate

	if song_pos > 0:
		if !song_started:
			return start()

		var prev_beat:int = floori(cur_beat)
		var prev_step:int = floori(cur_step)
		var prev_sec:int = floori(cur_section)

		update_beats()

		if floori(cur_step) != prev_step:
			for step:int in range(prev_step + 1, floori(cur_step) + 1):
				step_hit.emit(step)
		if floori(cur_beat) != prev_beat:
			for beat:int in range(prev_beat + 1, floori(cur_beat) + 1):
				beat_hit.emit(beat)
		if floori(cur_section) != prev_sec:
			for sec:int in range(prev_sec + 1, floori(cur_section) + 1):
				section_hit.emit(sec)
		#DebugInfo.trace(str(cur_section).pad_decimals(0) +' | '+ str(song_pos))

## Automatically connect signals from the [Conductor] to the specified scene
func connect_signals(scene:Node = null) -> void:
	var this:Node = scene if scene else Game.scene
	for i in ['beat_hit', 'step_hit', 'section_hit', 'song_end', 'rate_changed']:
		if !this.has_method(i): continue
		get(i).connect(Callable(this, i))

func add_audio(new_id:int = -1, file_name:String = 'Voices', vol:float = 0.7, song_name:String = '') -> void:
	if song_name.is_empty(): song_name = JsonHandler.song_root
	if file_name.is_empty(): file_name = 'Voices'
	if new_id < 0: new_id = total_streams
	if new_id >= total_streams:
		for i in range(total_streams, new_id + 1):
			total_streams += 1
	var path_to_check:String = 'assets/songs/%s/audio/%s.ogg' % [song_name, file_name]
	if !ResourceLoader.exists('res://'+ path_to_check):
		DebugInfo.trace('No audio file at '+ path_to_check, Alert.ERROR)
		return

	var new_aud:AudioStream = load('res://'+ path_to_check)
	tracks.stream.set_sync_stream(new_id, new_aud)
	track_volume(new_id, vol)
	ex_audio.append(new_aud)

func track_volume(id:int, vol:float = 1.0, _can_wrap:bool = true) -> void:
	if !tracks or !tracks.stream: return
	var stream_count:int = total_streams - 1
	#if id > stream_count: printerr('ID '+ str(id) +' doesn\'t exist!')
	if id > stream_count: return
	#id = clampi(id, 0, stream_count)
	tracks.stream.set_sync_stream_volume(id, linear_to_db(vol))

func stop() -> void:
	song_pos = 0
	tracks.stop()
	tracks.stream = null
	reset_beats()

## Start the song and play the audiso tracks at the designated point
func start(at:float = -1) -> void:
	song_started = true # lol
	if at > -1:
		song_pos = at
	tracks.play(max(at, 0)) # seek is actually stupid i hate it grrr
	#tracks.seek(song_pos)

func seek(point:float, auto_pause:bool = true, incriment:bool = false) -> void:
	if incriment: point = song_pos + point
	point = clamp(point, 0, song_length)
	tracks.play(point / 1000.0)
	if auto_pause: paused = true

	_last_time = point
	song_pos = point
	update_beats()
	#should_beat = floori(cur_beat)

func reset() -> void:
	song_started = false
	song_loaded = false
	stop()
	bpm = 100
	bpm_changes.clear()
	_bpm_list.changes.clear()

func reset_beats() -> void:
	cur_beat = 0; cur_step = 0; cur_section = 0;
	paused = false

func add_change(time:float, le_bpm:float = 100, sec_beats:int = 4) -> void:
	var new_change:BPMChange = BPMChange.new()
	new_change.time = time
	new_change.bpm = le_bpm
	new_change.beats_in_sec = sec_beats
	bpm_changes.append(new_change)

func add_bpm_changes(SONG:Dictionary) -> void:
	var _last_bpm:float = SONG.bpm
	var first := BPMChange.new() # staring bpm
	first.bpm = SONG.bpm
	bpm_changes.push_front(first)

	match JsonHandler.parse_type:
		'v_slice':
			for i in JsonHandler.META.timeChanges:
				if _last_bpm == i.bpm: continue
				add_change(i.t, i.bpm)
				_last_bpm = i.bpm
		'codename':
			for i in SONG.events:
				if i.name != 'BPM Change' or _last_bpm == i.params[0]: continue
				add_change(i.time, i.params[0])
				_last_bpm = i.params[0]
		'osu': pass
		_:
			var _time:float = 0.0
			var _last_beats:int = 4
			var le_shit:Array = SONG.sections if (SONG.get('sections', '') is Array) else SONG.notes
			for sec in le_shit:
				var _beats:int = sec.get('sectionBeats', 4) # psych thangs
				if (sec.get('changeBPM', false) and sec.get('bpm', _last_bpm) != _last_bpm) or _last_beats != _beats:
					if sec.get('changeBPM'): _last_bpm = sec.bpm
					if _last_beats != _beats: _last_beats = _beats
					# only update the bpm if needed, since we make a change when the sectionBeats are different too
					add_change(_time, _last_bpm, _last_beats)
				_time += ((60.0 / _last_bpm) * 1000.0) * _beats

	bpm_changes.sort_custom(func(a, b): return a.time < b.time)
	_bpm_list.reset(bpm_changes)

func update_beats() -> void:
	var cur_change:BPMChange = _bpm_list.get_from_time(song_pos)
	cur_beat = _bpm_list.get_beat(song_pos, cur_change)
	cur_step = cur_beat * 4
	cur_section = _bpm_list.get_section(song_pos, cur_change)
	bpm = cur_change.bpm

func get_beat_at(time:float) -> float: return _bpm_list.get_beat(time)
func get_step_at(time:float) -> float: return get_beat_at(time) * 4.0
func get_section_at(time:float) -> float: return _bpm_list.get_section(time)
func get_crochet_at(time:float) -> float: return Util.crochet(_bpm_list.get_from_time(time).bpm)

class BPMChange extends Resource:
	var bpm:float = 100
	var time:float = 0.0
	var crochet:float = ((60.0 / bpm) * 1000.0)
	var beats_in_sec:int = 4

	var beat:float = 0.0
	var section:float = 0

class BPMList:
	var changes:Array[BPMChange] = []

	var length:int:
		get: return changes.size()

	var init_bpm:float:
		get: return changes[0].bpm if length != 0 else Conductor.bpm
	var beats_in_sec:int:
		get: return changes[0].beats_in_sec

	func reset(points:Array[BPMChange] = []):
		if points.is_empty(): points.append(BPMChange.new())

		changes.resize(0)
		changes = points.duplicate()

		init_bpm = changes[0].bpm
		beats_in_sec = changes[0].beats_in_sec

		if length == 1: return

		var beat:float = 0
		var section:float = 0
		var crochet:float = ((60.0 / init_bpm) * 1000.0)
		var beats_sec:int = beats_in_sec
		var prev_time:float = 0
		var prev_beat:float = 0

		for change:BPMChange in changes:
			beat += (change.time - prev_time) / crochet
			section += (beat - prev_beat) / beats_sec

			prev_time = change.time
			prev_beat = beat
			crochet = Util.crochet(change.bpm)
			beats_sec = change.beats_in_sec

			change.beat = beat
			change.section = section

	func get_from_time(pos:float) -> BPMChange:
		if changes.is_empty():
			changes.append(BPMChange.new())
			changes[0].bpm = Conductor.bpm

		var last:BPMChange = changes[0]

		for point in changes:
			if pos >= point.time: last = point
			else: break
		return last

	func bpm_at_time(pos:float) -> float:
		return get_from_time(pos).bpm

	func get_beat(pos:float, point:BPMChange = null) -> float:
		if length <= 1: return pos / Util.crochet(init_bpm)
		point = (get_from_time(pos) if !point else point)

		return point.beat + ((pos - point.time) / Util.crochet(point.bpm))

	func get_section(pos:float, point:BPMChange = null) -> float:
		if length <= 1: return (pos / Util.crochet(init_bpm)) / 4.0
		point = (get_from_time(pos) if !point else point)

		var distance:float = (pos - point.time) / Util.crochet(point.bpm)
		return point.section + (distance / point.beats_in_sec)

	#func getRow(pos:float, point:BPMChange = null) -> int:
	#	var result:float = 0.0
	#	if length <= 1:
	#		result = pos / Util.crochet(cur_bpm)
	#	else: result = get_beat(pos, point if point else get_from_time(pos))

	#	return round(result * Util.rowsPerBeat)
