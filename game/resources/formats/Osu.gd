class_name Osu; extends Chart;
# Stole most if not all of this

var data_loaded:bool = false
## Array that holds all of the osu data, not formatted
var unformatted_osu:Array
## Dictionary that holds the data in keys for easier access
var osu_data:Dictionary = {}
func parse_chart(_data):
	var circ_size:int = osu_data.Difficulty.CircleSize
	#var _bpm_mill = 100#get_time_points()[1]

	for hit:String in osu_data.HitObjects:
		var fixed_hit:Array = []
		var hit_data:PackedStringArray = hit.split(',')
		for i in hit_data.size():
			if hit_data[i].contains(':'):
				hit_data[i] = hit_data[i].get_slice(':', 0)

			fixed_hit.append(int(hit_data[i]))

		var n_time:float = fixed_hit[2]
		var n_data:int = floor(fixed_hit[0] * circ_size / 512.0)
		var n_len:float = (fixed_hit[5] - n_time) if (fixed_hit[5] > 0) else 0
		#var noteSec = int(n_time / (bpm_mill * 4.0))
		add_note([n_time, n_data, n_len > 0, n_len, true, ''])

	return return_notes

func format_info() -> void:
	if !osu_data.is_empty(): return

	var cur_key:String = ''
	for i:int in unformatted_osu.size():
		var cur_data:String = unformatted_osu[i].strip_edges()
		if cur_data.begins_with('[') and cur_data.ends_with(']'): # new section, add it to the dict
			cur_key = cur_data.lstrip('[').rstrip(']')
			if str(unformatted_osu[i + 1]).left(1).is_valid_float(): # make this check for comments later
				osu_data.set(cur_key, [])
			else:
				osu_data.set(cur_key, {})
			continue
		if cur_key.is_empty() or cur_data.is_empty() or cur_data.begins_with('//') or cur_key.contains('Events'): continue

		if osu_data.get(cur_key) is Dictionary:
			var sub_key:Array = cur_data.split(':')

			if sub_key[1].strip_edges().is_valid_float():
				sub_key[1] = float(sub_key[1])
			if str(sub_key[1]).is_empty(): sub_key[1] = null
			if sub_key[1] is String: sub_key[1] = sub_key[1].strip_edges()

			osu_data[cur_key].set(sub_key[0], sub_key[1])
		else:
			#var temp:Array = cur_data.split(',')
			#var new_array:Array[float] = []
			#for thing in temp:
			#	new_array.append(float(thing))
			osu_data[cur_key].append(cur_data)#(new_array)

	print(osu_data.keys())
	var lol:FileAccess = FileAccess.open('res://assets/TESTOSU.txt', FileAccess.WRITE)
	lol.store_string(JSON.stringify(osu_data, '\t', false))
	lol.close()

func get_bpm_changes() -> Array[Conductor.BPMChange]:
	var all_changes:Array[Conductor.BPMChange] = []
	var init_change = Conductor.BPMChange.new()
	init_change.time = 0
	init_change.bpm =  Util.round_d(60000.0 / float(osu_data.TimingPoints[0].get_slice(',', 1)), 1)
	all_changes.append(init_change)
	for i in osu_data.TimingPoints:
		var change = Conductor.BPMChange.new()
		change.time = 0
		change.bpm = float(osu_data.TimingPoints[0].get_slice(',', 1))
		all_changes.append(change)

	return all_changes

func get_data(to_get:String):
	for i:String in unformatted_osu:
		if i.begins_with(to_get):
			var to_return = i.split(to_get +':')[1].strip_edges()
			return to_return.replace('\r', '').replace('\n', '')
	return ''

func get_time_points() -> Array:
	var start_point:int = unformatted_osu.find('[TimingPoints]')
	for i in unformatted_osu.size():
		if unformatted_osu[i].begins_with('[TimingPoints]'):
			var formatted_point:Array = []
			for point in unformatted_osu[i + 1].split(','):
				formatted_point.append(float(point))
			return formatted_point
	return []

func init_data(song:String, diff:String = JsonHandler.cur_diff) -> Dictionary:
	unformatted_osu.clear()
	osu_data.clear()
	song = Util.format_str(song)
	data_loaded = false
	var da_osu:String = FileAccess.get_file_as_string('res://assets/songs/%s/charts/%s.osu' % [song, diff])
	if da_osu.is_empty():
		printerr('No .osu file found! "res://assets/songs/%s/charts/%s.osu"' % [song, diff])
		return {}

	unformatted_osu = da_osu.split('\n')
	format_info()
	data_loaded = true

	var loaded_data:Dictionary = {}

	var le_bpm:float = float(osu_data.TimingPoints[0].get_slice(',', 1))
	#var offset = time_points[0]
	var speed:float = osu_data.Difficulty.get('OverallDifficulty', 5)

	loaded_data.song = osu_data.Metadata.Title
	loaded_data.speed = Util.round_d(speed / 2.5, 1)
	loaded_data.bpm = Util.round_d(60000.0 / le_bpm, 1)

	loaded_data.player1 = 'bf'
	loaded_data.player2 = 'dad'
	loaded_data.gfVersion = 'gf'

	return loaded_data

func get_song_info(song:String) -> Dictionary:
	if osu_data.General.Mode != 3: return {}
	var loaded_data:Dictionary = {}

	var time_points = get_time_points()
	#var offset = time_points[0]
	var speed = float(get_data('OverallDifficulty'))
	#var hit_objs #= parse_chart()

	#var sections:Array = []
	#for i in hit_objs.size():
	#	var newSec
	#	if hit_objs.get(i) != null:
	#		newSec.sectionNotes = hit_objs.get(i)
	#	sections.append(newSec)

	loaded_data.song = get_data('Title')
	loaded_data.speed = Util.round_d(speed / 2.5, 1)
	loaded_data.bpm = Util.round_d(60000.0 / time_points[1], 1)
	#loaded_data.notes = parse_chart(unformatted_osu)
	loaded_data.player1 = 'bf'
	loaded_data.player2 = 'dad'
	loaded_data.gfVersion = 'gf'

	return loaded_data
