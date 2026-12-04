class_name VSlice; extends Chart;

const meta_format:Dictionary = {
	"version": "2.2.4",
	"songName": "",
	"artist": "",
	"charter": "",
	"offsets": {},
	"playData": {
		"songVariations": [],
		"difficulties": ["easy", "normal", "hard"],
		"characters": {
			"player": "bf",
			"girlfriend": "gf",
			"opponent": "dad",
			"altInstrumentals": [],
			"opponentVocals": ["dad"],
			"playerVocals": ["bf"]
		},
		"stage": "mainStage",
		"noteStyle": "funkin",
		"ratings": { "easy": 1, "normal": 1, "hard": 1 },
		"album": "volume1"
	},
	"generatedBy": "Unholy Engine v0.1",
	"timeChanges": [{ "t": 0, "b": 0, "bpm": 100, "bt": [4, 4, 4, 4] }]
}
const chart_format:Dictionary = {
  "version": "2.0.0",
  "scrollSpeed": { "easy": 1, "normal": 1, "hard": 1 },
  "events": [],
  "notes": { # takes the difficulties specified in the meta
	"easy": [],
	"normal": [],
	"hard": []
  },
  "generatedBy": "Unholy Engine v0.1"
}

var diff:String = 'hard'
func _init(d:String): diff = d

func parse_chart(data:Dictionary) -> Array:
	if !data.notes.has(diff):
		Alert.make_alert('No "%s" difficulty for this chart!' % diff, Alert.ERROR)
	else:
		for note in data.notes[diff]:
			var time:float = maxf(0, note.t)
			var sustain_len:float = maxf(0.0, note.get('l', 0.0))
			var n_type:String = str(note.get('k', ''))
			if n_type == 'true': n_type = 'alt'

			add_note([time, int(note.d), sustain_len > 0, sustain_len, note.d <= 3, n_type])

		return_notes.sort_custom(func(a, b): return a.strum_time < b.strum_time)
	return return_notes

static func update_format(chart:Dictionary, d:String = 'normal') -> Dictionary:
	var unhol:Dictionary = UnholyFormat.CHART.duplicate(true)
	unhol.events = chart.events
	unhol.song = chart.song
	unhol.bpm = chart.bpm
	unhol.speed = chart.speed
	unhol.stage = chart.stage
	unhol.players = [chart.get('player1', 'bf'), chart.get('player2', 'dad'), chart.get('gfVersion', 'gf')]

	for note in chart.notes[d]:
		var time:float = maxf(0.0, note.t)
		var sustain_len:float = max(0, note.get('l', 0))
		var n_type:String = str(note.get('k', ''))

		unhol.notes.append([time, int(note.d), sustain_len, note.d <= 3, n_type])

	unhol.notes.sort_custom(func(a, b): return a[0] < b[0])
	return unhol

static func revert_format(data:Dictionary) -> Dictionary:
	return data

static func initialize(data:Dictionary, song:String = '') -> Dictionary:
	var init:Dictionary = UnholyFormat.CHART.duplicate(true)
	var meta_path:String = 'songs/'+ song +'/%s.json'
	var _meta = JsonHandler.parse(Util.check_path(meta_path % ['metadata'+ JsonHandler.song_variant]))
	#init.speed = data.scrollSpeed.get(diff, data.scrollSpeed.get('default', 1))
	init.players[0] = _meta.playData['characters'].get('player', '')
	init.players[1] = _meta.playData['characters'].get('opponent', '')
	init.players[2] = _meta.playData['characters'].get('girlfriend', '')
	init.stage = stage_to(_meta.playData.stage)
	var song_name:String = _meta.songName
	if FileAccess.file_exists('res://assets/'+ meta_path % 'manifest'):
		song_name = JsonHandler.parse(meta_path % 'manifest').songId
	init.song = song_name
	init.bpm = _meta.timeChanges[0].bpm
	_meta.timeChanges.remove_at(0)
	for change in _meta.timeChanges:
		init.events.append()
	Conductor.offset = _meta.get('offsets', {}).get('instrumental', 0)

	return init

static func fix_json(data:Dictionary) -> Dictionary:
	# make vslice char json mine grrr
	var vslice_anim:Dictionary = {
		"looped": "loop",
		"flipX": "flip_x",
		"flipY": "flip_y",
		"offsets": "offsets",
		"name": "name",
		"frameRate": "framerate",
		"prefix": "prefix",
		"frameIndices": "frames"
	}
	var vslice_data:Dictionary = {
		"is_pixel": "antialiasing",
		"assetPath": "path",
		"offsets": "pos_offset",
		"healthIcon": "icon",
		"flipX": "facing_left",
		"cameraOffsets": "cam_offset",
		"singTime": "sing_dur",
		"scale": "scale",
		"speaker": "speaker"
	}

	var new_json:Dictionary = UnholyFormat.CHAR_JSON.duplicate(true)
	for anim:Dictionary in data.animations:
		var anis:Dictionary = UnholyFormat.CHAR_ANIM.duplicate(true)
		for key:String in vslice_anim:
			if !anim.has(key): continue
			if key == 'offsets':
				var off:Array[int] = [-anim[key][0], -anim[key][1]]
				if off[0] == -0: off[0] = 0
				if off[1] == -0: off[1] = 0
				anis[vslice_anim[key]] = off
			else:
				anis[vslice_anim[key]] = anim.get(key, UnholyFormat.CHAR_ANIM[vslice_anim[key]])
		new_json.animations.append(anis)

	for i in data.keys():
		if i == 'animations' or !vslice_data.has(i): continue
		if i == 'healthIcon':
			new_json[vslice_data[i]] = data[i].get('id', 'face')
			continue

		new_json[vslice_data[i]] = data[i] if i != 'is_pixel' else !data[i]
	new_json.path = new_json.path.replace('shared:', '') # bah
	#new_json['cam_offset'][0] *= -1 # the x goes in the opposite direction
	return new_json

## Convert the V-Slice stage names
static func stage_to(stage:String) -> String:
	var le_stage:String = stage
	match stage.replace('Erect', '').replace('Pico', ''):
		'mainStage'    : le_stage = 'stage'
		'spookyMansion': le_stage = 'spooky'
		'limoRide'     : le_stage = 'limo'
		'phillyTrain'  : le_stage = 'philly'
		'phillyStreets': le_stage = 'philly-streets'
		'phillyBlazin' : le_stage = 'philly-blazin'
		'mallXmas'     : le_stage = 'mall'
		'mallEvil'     : le_stage = 'mall-evil'
		'school'       : le_stage = 'school'
		'schoolEvil'   : le_stage = 'school-evil'
		'tankmanBattlefield': le_stage = 'tank'
	if stage.ends_with('Erect') or stage.ends_with('Pico'):
		le_stage += '-erect'
	return le_stage
