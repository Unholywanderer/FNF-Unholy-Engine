class_name Legacy; extends Chart

const sec_format = {
	'lengthInSteps': 16,
	'changeBPM': false,
	'bpm': 0,
	'sectionNotes': [], # notes are usually [time, direction, length, note_type]
	'mustHitSection': false,
	'altAnim': false,
	'gfSection': false
	# gf section is more of a psych thing
}
const chart_format = {
	'song': 'Test',
	'events': [],
	'notes': [],
	'bpm': 100,
	'speed': 1.0,
	'player1': 'bf',
	'player2': 'dad',
	'gfVersion': 'gf'
}

var p_v1:bool = false
func _init(s:bool = false): p_v1 = s

func parse_chart(data:Dictionary) -> Array: #very simple very demure
	if !data.get('events'): data.set('events', [])

	for step in data.get('notes', []):
		var must_hit:bool = step.get('mustHitSection',false)

		for note in step.get('sectionNotes', []):
			var time:float = note[0]
			var direction:int = note[1]
			if direction == -1:
				var event:Array = [time, [[note[2], note[3], note[4]]]]
				if !data.events.has(event): data.events.append(event)
				continue

			if note[2] is String: continue
			var sus_length:float = note[2]
			var type:String = str(note[3]) if note.size() > 3 else ''
			var is_sustain:bool = sus_length > 0.0
			var is_must_hit:bool = must_hit if direction <= 3 else not must_hit
			if p_v1: is_must_hit = direction < 4
			if type == 'true': type = 'Alt'
			if type == 'false': type = ''

			add_note([time, direction, is_sustain, sus_length, is_must_hit, type])

	return_notes.sort_custom(func(a, b): return a.strum_time < b.strum_time) ; _added_data.clear()
	return return_notes

static func update_format(chart:Dictionary, psych_v1:bool = false) -> Dictionary:
	var unhol:Dictionary = UnholyFormat.CHART.duplicate(true)
	unhol.events = chart.events
	unhol.bpm = chart.bpm
	unhol.song = chart.song
	unhol.speed = chart.speed
	unhol.stage = chart.get('stage', '---')
	unhol.players = [chart.player1, chart.player2, chart.get('gfVersion', chart.get('player3', 'gf'))]

	for sec:Dictionary in chart.get('notes', []):
		var le_sec:Dictionary = sec.duplicate(true)
		var must_hit:bool = sec.get('mustHitSection',false)

		for note:Array in sec.get('sectionNotes', []):
			var time:float = note[0]
			var direction:int = note[1]
			if direction == -1:
				#var event:Array = [time, [[note[2], note[3], note[4]]]]
				# i think ill have to convert this to an EventData for the events array
				continue

			if note[2] is String: continue
			var sus_length:float = note[2]
			var type:String = str(note[3]) if note.size() > 3 else ''
			var is_must_hit:bool = must_hit if direction <= 3 else not must_hit
			if psych_v1: is_must_hit = direction < 4
			direction = (direction % 4) + (4 if is_must_hit else 0) # fix up the direction after must hits
			if type == 'true': type = 'Alt'
			if type == 'false': type = ''

			unhol.notes.append([time, direction, sus_length, is_must_hit, type])

		le_sec.erase('sectionNotes')
		unhol.sections.append(le_sec)

	unhol.notes.sort_custom(func(a, b): return a[0] < b[0])
	return unhol

static func revert_format(_data:Dictionary, _psych_v1:bool = false) -> Dictionary:
	return {}

static func initialize(data:Dictionary) -> Dictionary:
	var psych_v1:bool = data.get('format', '').contains('psych_v1')
	var init:Dictionary = UnholyFormat.CHART.duplicate(true)
	init.song = data.song
	init.speed = data.speed
	init.stage = data.get('stage', 'stage')
	init.players = [data.player1, data.player2, data.get('gfVersion', data.get('player3', 'gf'))]
	init.bpm = data.bpm

	var _time:float = 0.0
	var _last_bpm:float = init.bpm
	var _last_beats:int = 4
	for sec:Dictionary in data.get('notes', []): # convert notes and bpm changes blah
		#region BPM/TIME CHANGES
		var _beats:int = sec.get('sectionBeats', 4) # psych thangs
		if (sec.get('changeBPM', false) and sec.get('bpm', _last_bpm) != _last_bpm) or _last_beats != _beats:
			if sec.get('changeBPM'): _last_bpm = sec.bpm
			if _last_beats != _beats: _last_beats = _beats
			init.beat_changes.append({'time': _time, 'bpm': _last_bpm, 'beats': _beats, 'steps': 4})
			# only update the bpm if needed, since we make a change when the sectionBeats are different too
		_time += ((60.0 / _last_bpm) * 1000.0) * _beats
		#endregion

		var must_hit:bool = sec.get('mustHitSection', false)
		for note:Array in sec.get('sectionNotes', []):
			var time:float = note[0]
			var direction:int = note[1]
			if direction == -1: # le event note
				var event:Array = [time, [[note[2], note[3], note[4]]]]
				if !init.events.has(event): init.events.append(event)
				continue

			if note[2] is String: continue

			var sus_length:float = note[2]
			var type:String = str(note[3]) if note.size() > 3 else ''
			#var is_sustain:bool = sus_length > 0.0
			var is_must_hit:bool = must_hit if direction <= 3 else not must_hit
			if psych_v1: is_must_hit = direction < 4

			direction = (direction % 4) + (0 if is_must_hit else 4)

			if type == 'true' or type == '1': type = 'Alt'
			if type == 'false' or type == '0': type = ''
			var note_format:Array = [int(time), direction, sus_length]
			if !type.is_empty(): note_format.append(type)

			init.notes.append(note_format)

		var temp_sec := UnholyFormat.SECTION_FORMAT.duplicate(true)
		temp_sec.alt = sec.get('altAnim', false)
		temp_sec.beats = _last_beats
		temp_sec.must_hit = sec.mustHitSection
		temp_sec.gf = sec.get('gfSection', false)
		temp_sec.change_bpm = sec.get('changeBPM', false)
		temp_sec.bpm = sec.get('bpm', _last_bpm)
		init.sections.append(temp_sec)

	init.notes.sort_custom(func(a, b): return a[0] < b[0])
	return init

static func revert(data:Dictionary) -> Dictionary:
	return {}

static func fix_json(data:Dictionary) -> Dictionary:
	# make psych char json mine grrr
	var psych_anim:Dictionary = {
		"loop": "loop",
		"offsets": "offsets",
		"anim": "name",
		"fps": "framerate",
		"name": "prefix",
		"indices": "frames"
	}
	var psych_data:Dictionary = {
		"no_antialiasing": "antialiasing",
		"image": "path",
		"position": "pos_offset",
		"healthicon": "icon",
		"flip_x": "facing_left",
		"camera_position": "cam_offset",
		"sing_duration": "sing_dur",
		"scale": "scale",
		"speaker": "speaker"
	}

	var new_json:Dictionary = UnholyFormat.CHAR_JSON.duplicate(true)
	for anim:Dictionary in data.animations:
		var anis:Dictionary = UnholyFormat.CHAR_ANIM.duplicate()
		for key in psych_anim:
			if key == 'offsets':
				var off:Array[int] = [-anim[key][0], -anim[key][1]]
				if off[0] == -0: off[0] = 0
				if off[1] == -0: off[1] = 0
				anis[psych_anim[key]] = off
			else:
				anis[psych_anim[key]] = anim.get(key, UnholyFormat.CHAR_ANIM[psych_anim[key]])
		new_json.animations.append(anis)

	for i in data.keys():
		if i == 'animations' or !psych_data.has(i): continue
		new_json[psych_data[i]] = data[i] if i != 'no_antialiasing' else !data[i]

	new_json['cam_offset'][0] *= -1 # the x goes in the opposite direction

	return new_json
