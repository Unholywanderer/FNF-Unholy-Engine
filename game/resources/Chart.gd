class_name Chart; extends Resource;
# makes a chart from a json

enum {
	## Base game (pre 0.3) and most others
	LEGACY,
	## Base game (post 0.3)
	V_SLICE,
	## Psych Engine (post 1.0)
	PSYCH_V1,
	## Technically just LEGACY, but there's a few differences with events and such
	FPS_PLUS,
	## I'm sure you can guess
	CODENAME,
	MARU,
	NMV,
	OSU
}
var format:int = LEGACY

var return_notes:Array[NoteData] = []
func load_chart(data:Dictionary, chart_type:String = 'psych', diff:String = 'normal') -> Array:
	if data == null or data.is_empty(): return []
	return_notes.clear()
	format = get_format(chart_type)

	var le_parse = get_parse(format, diff)
	if le_parse is Osu:
		le_parse.init_data(data.song, diff)

	return le_parse.parse_chart(data)

## For loading a chart that isn't specifically named a difficulty
static func load_named_chart(song:String, chart_name:String, chart_format:String = 'legacy'):
	var path:String = 'res://assets/songs/%s/charts/%s.json' % [Util.format_str(song), chart_name]
	if chart_format == 'v_slice':
		path = 'res://assets/songs/%s/chart%s.json' % [Util.format_str(song), JsonHandler.song_variant]
	var le_parse = get_parse(get_format(chart_format), chart_name)
	print(path)
	if ResourceLoader.exists(path):
		var json:Dictionary = JsonHandler.parse(path)
		if json.get('song') is Dictionary: json = json.song
		return le_parse.parse_chart(json)
	return []

static func get_must_hits(chart_notes:Array, player_hit:bool = true) -> Array:
	return chart_notes.filter(func(n): return n.must_press == player_hit)

var _added_data:Dictionary[int, bool] = {} # dupe note shit
## Adds a note to the [code]return_notes[/code] array as a [code]NoteData[/code] Resource.
## [code][time, direction, is_sustain, sus_length, is_must_hit, type][/code]
func add_note(new_note:Array) -> void:
	 # basic data needed 2 tell if its a dupe, time, direction, and must hit
	var checkables:int = [int(new_note[0]), new_note[1], new_note[4]].hash() # this int() shouldnt break anything
	if new_note.is_empty() or _added_data.has(checkables): return
	return_notes.append(NoteData.new(new_note))
	_added_data[checkables] = true

func get_events(SONG:Dictionary) -> Array[EventData]:
	var path_to_check:String = 'songs/%s/events.json' % Util.format_str(SONG.song)

	var events_found:Array = []
	if SONG.has('events'): # check current song json for any events
		events_found.append_array(SONG.events)

	if format != V_SLICE:
		if Util.file_exists(path_to_check): # then check if there is a event json
			var json:Dictionary = JsonHandler.parse(path_to_check)
			if json.get('song', '') is not String: json = json.song
			if format == FPS_PLUS:
				json = json.events

			if json.get('notes', []).size() > 0: # if events are a -1 note
				for sec in json.notes:
					for note in sec.sectionNotes:
						if note[1] != -1: continue
						events_found.append([note[0], [[note[2], note[3], note[4]]]])

			if json.has('events'): events_found.append_array(json.events)

	var events:Array[EventData] = []
	for event in events_found:
		if ![LEGACY, PSYCH_V1, NMV].has(format):
			events.append(EventData.new(event, format))
		else:
			for i in event[1]:
				events.append(EventData.new([event[0], i]))

	events.sort_custom(func(a, b): return a.strum_time < b.strum_time)
	return events

static func get_format(f:String) -> int:
	var e := LEGACY
	match f.to_lower().strip_edges():
		'v_slice' : e = V_SLICE
		'psych_v1': e = PSYCH_V1
		'codename': e = CODENAME
		'fps_plus': e = FPS_PLUS
		'osu'     : e = OSU
		'maru'    : e = MARU
		'nmv'     : e = NMV
	return e

static func get_parse(f:int, d:String = 'hard') -> Chart:
	match f:
		LEGACY, PSYCH_V1, FPS_PLUS, NMV:
			return Legacy.new(f == PSYCH_V1 or f == NMV)
		V_SLICE : return VSlice.new(d)
		CODENAME: return Codename.new()
		MARU    : return Maru.new()
		OSU     : return Osu.new()
	print_debug('Couldn\'t get chart type')
	return Legacy.new()

static func convert_chart(data:Dictionary, type:int = LEGACY) -> Dictionary:
	var simple_chart:Dictionary = {}
	match type:
		V_SLICE: simple_chart = VSlice.update_format(data, JsonHandler.cur_diff)
		PSYCH_V1, NMV: simple_chart = Legacy.update_format(data, true)
		_: simple_chart = get_parse(type).update_format(data)
	return simple_chart

#static func initialize(data:Dictionary) -> Dictionary:
#	pass
