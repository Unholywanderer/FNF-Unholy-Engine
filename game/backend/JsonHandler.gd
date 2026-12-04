extends Node2D;

const base_diffs:PackedStringArray = ['easy', 'normal', 'hard']
var song_diffs:PackedStringArray = []
var cur_diff:String = 'hard'

var SONG:Dictionary = {} # change name of this to like SONG_DATA or something
var META:Dictionary = {}
var song_variant:String = '' # (erect, pico mix and whatnot)
var song_root:String = ''

var chart_notes:Array = [] # keep loaded chart and events for restarting songs
var song_events:Array[EventData] = []

var parse_type:String = ''
func parse_song(song:String, diff:String, variant:String = '', auto_create:bool = true) -> void:
	SONG.clear()
	META.clear()
	song_root = ''
	song_variant = ''
	parse_type = 'legacy'

	if !variant.is_empty():
		if variant != 'normal' and !variant.begins_with('-'):
			variant = '-'+ variant
		else:
			variant = ''

	# TODO figure out a better way to get chart types, this a lil dookie
	song = Util.format_str(song)
	song_variant = variant
	song_root = song

	if Util.file_exists('songs/'+ song +'/chart'+ song_variant +'.json'):
		parse_type = 'v_slice'

	if FileAccess.file_exists('res://assets/songs/'+ song +'/charts/'+ diff +'.osu'):
		parse_type = 'osu'

	#var SONG:Dictionary
	#var META:Dictionary
	cur_diff = diff.to_lower()
	if parse_type == 'osu':
		var grossu:Osu = Osu.new()
		SONG = grossu.init_data(song, diff)
	else:
		SONG = get_song_data(song)

	if SONG.is_empty(): return

	if SONG.has('scrollSpeed'): parse_type = 'v_slice'
	if SONG.has('codenameChart'): parse_type = 'codename'
	#if SONG.has('gf'): parse_type = 'fps_plus'
	if SONG.has('players'): parse_type = 'maru'
	if SONG.get('format', '') == 'nmv2': parse_type = 'nmv'
	#Legacy.initialize(SONG)

	var meta_path:String = 'songs/'+ song +'/%s.json'
	match parse_type:
		'v_slice':
			META = parse(Util.check_path(meta_path % ['metadata'+ song_variant]))
			SONG.speed = SONG.scrollSpeed.get(diff, SONG.scrollSpeed.get('default', 1))
			SONG.player1 = META.playData['characters'].player
			SONG.gfVersion = META.playData['characters'].get('girlfriend')
			SONG.player2 = META.playData['characters'].opponent
			SONG.stage = VSlice.stage_to(META.playData.stage)
			var song_name:String = META.songName
			if FileAccess.file_exists('res://assets/'+ meta_path % 'manifest'):
				song_name = parse(meta_path % 'manifest').songId
			SONG.song = song_name
			SONG.bpm = META.timeChanges[0].bpm
			META.timeChanges.remove_at(0)
			Conductor.offset = META.get('offsets', {}).get('instrumental', 0)
		'maru':
			SONG.player1 = SONG.players[0]
			SONG.player2 = SONG.players[1]
			SONG.gfVersion = SONG.players[2]
		'codename':
			var meta = parse(meta_path % ['meta'])
			SONG.speed = SONG.scrollSpeed
			SONG.song = meta.get('name', meta.get('displayName'))
			SONG.bpm = meta.bpm
			for i in SONG.strumLines:
				match i.position:
					'boyfriend': SONG.player1 = i.characters[0]
					'girlfriend': SONG.gfVersion = i.characters[0]
					'dad': SONG.player2 = i.characters[0]
			if !SONG.has('player2') and SONG.has('gfVersion'):
				SONG.player2 = SONG.gfVersion

	#SONG #= SONG
	#META #= META
	print_rich('[color=orange]Got "'+ parse_type +'" Chart')
	if auto_create:
		generate_chart(SONG)

func get_song_data(song:String) -> Dictionary:
	var parsed:Dictionary = parse_chart(song)
	if parsed.is_empty():
		parsed = {song = song_root, bpm = 100, speed = 1, notes = [], player1 = 'bf', player2 = 'dad'}

	if parsed.has('song'):
		if parsed.has('format') and parsed.format.contains('psych_v1'):
			parse_type = 'psych_v1'
		if parsed.song is Dictionary:
			parsed = parsed.song # i dont want to have to do no SONG.song.bpm or something

	return parsed

func generate_chart(data:Dictionary, keep_loaded:bool = true) -> Array:
	var chart := Chart.new()
	var notes := chart.load_chart(data, parse_type, cur_diff) # get diff here only matters for base game as of now
	song_events = chart.get_events(data) # load events whenever chart is made
	if keep_loaded:
		chart_notes = notes.duplicate(true)

	return notes

## Parse a chart json in a song folder.
func parse_chart(song:String, diff:String = cur_diff) -> Dictionary:
	var path:String = 'res://assets/songs/%s/charts/' % song
	var returned:String = path + diff +'.json'

	match parse_type:
		'v_slice': returned = path.replace('charts/', '') +'chart'+ song_variant +'.json'

	var le_chart:Dictionary = parse(returned)
	if le_chart.is_empty():
		#var err_path = returned.replace('res://assets/songs/', '../')
		Alert.make_alert('No %s difficulty for:\n"%s"' % [diff, song], Alert.ERROR)
		print_rich('[color=yellow]Missed json: '+ returned)
	else:
		print('Got json: '+ returned)

	return le_chart

## Parse a character json. Returns [code]null[/code] if
## [br]character does not exist or can't be found.
func parse_char(char_name:String = 'bf', auto_convert:bool = true) -> Variant:
	var json_path:String = 'res://assets/data/characters/%s.json' % char_name
	var parsed_json:Dictionary = parse(json_path)
	if parsed_json.is_empty():
		printerr('JSON: get_character | [%s.json] COULD NOT BE FOUND' % char_name);
		return null

	if auto_convert:
		if parsed_json.has('no_antialiasing'): parsed_json = Legacy.fix_json(parsed_json)
		if parsed_json.has('assetPath'): parsed_json = VSlice.fix_json(parsed_json)

	return parsed_json

func parse_week(week:String = 'week1') -> Dictionary: # in week folder
	var week_json:Dictionary = parse('data/weeks/'+ week.strip_edges())
	if !week_json.is_empty():
		week_json.file_name = week
	return week_json

## Parse and return a [Dictionary] with parsed json elements.
## [br][br]
## Checks both internally and externally.
func parse(path:String) -> Dictionary:
	path = path.strip_edges()
	if !path.ends_with('.json'): path += '.json'

	var file:String = FileAccess.get_file_as_string(Util.check_path(path))
	if file.is_empty(): return {}
	var le_json:Variant = JSON.parse_string(file)
	if le_json == null: le_json = {}
	return le_json
