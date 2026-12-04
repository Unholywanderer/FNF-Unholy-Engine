class_name Maru; extends Chart;

var last_must:bool = false
func parse_chart(data) -> Array:
	for sec in data.notes:
		last_must = sec.get('mustHitSection', true)
		if !sec.has('sectionNotes'): continue
		for note in sec.sectionNotes:
			if note[1] < 0: continue
			var time:float = maxf(0, note[0])

			if note[2] is String: continue
			var sustain_len:float = maxf(0, note[2])
			var is_sustain:bool = sustain_len > 0

			var n_data:int = int(note[1])
			var must_hit:bool = last_must if note[1] <= 3 else !last_must

			var n_type:String = str(note[3]) if note.size() > 3 else ''
			if n_type == 'true': n_type = 'Alt'

			add_note([time, n_data, is_sustain, sustain_len, must_hit, n_type])

	return_notes.sort_custom(func(a, b): return a.strum_time < b.strum_time)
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
