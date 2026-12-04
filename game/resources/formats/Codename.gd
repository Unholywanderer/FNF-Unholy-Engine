class_name Codename; extends Chart;

# notes are {"id": 0, "sLen": 123, "time": 123.456,	"type": 0}
const strumline_format:Dictionary = {
	"notes": [],
	"position": "boyfriend", # this too
	"strumScale": 1.0,
	"visible": true,
	"type": 1, # is changed based things, dad would be 0
	"characters": ["bf"],
	"strumPos": [0, 50],
	"strumLinePos": 0.75, # this would be 0.25 for dad and so on
	"vocalsSuffix": ""
}

const chart_format:Dictionary = {
	'events': [],
	'scrollSpeed': 1,
	'strumlines': [],
	'codenameChart': true,
	'stage': 'stage',
	'noteTypes': []
}

func parse_chart(data:Dictionary) -> Array:
	var possible_types:Array = data.get('noteTypes', [])
	for line in data.strumLines:
		var init_type:String = 'gf' if line.position == 'girlfriend' else ''
		for note in line.notes:
			var time:float = maxf(0.0, note.time)
			var sustain_len:float = maxf(0.0, note.sLen)
			var n_type:String = init_type
			if note.type > 0: n_type = possible_types[int(note.type - 1)]

			add_note([time, int(note.id), sustain_len > 0, sustain_len, line.position == 'boyfriend', n_type])

	return_notes.sort_custom(func(a, b): return a.strum_time < b.strum_time)
	return return_notes

# see this is funny because its not a json
static func fix_json(character:String) -> Dictionary:
	var parsed_data:Dictionary = {'anims': []}
	var le_xml:XMLParser = XMLParser.new()
	le_xml.open('res://assets/data/characters/'+ character +'.xml')

	var other_data:Dictionary = {
		'x': 0, 'y': 0, 'sprite': "bf", 'flipX': true, 'isPlayer': true, 'icon': "bf"
	}
	var xml_anim:Dictionary = {
		'name': "", 'anim': "", 'x': 0, 'y': 0, 'fps': 24, 'loop': false
	}

	var correct_type:Callable = func(dict:Dictionary, item:String):
		match typeof(dict.get(item)):
			TYPE_FLOAT: return item.to_float()
			TYPE_BOOL: return item == 'true'
			_: return item

	while le_xml.read() != ERR_FILE_EOF:
		if le_xml.get_node_type() == XMLParser.NODE_ELEMENT:
			var node_name:String = le_xml.get_node_name()
			match node_name:
				'character':
					for i in other_data.keys():
						var got:String = le_xml.get_named_attribute_value_safe(i)
						if got.is_empty(): continue
						parsed_data[i] = correct_type.call(other_data, got)
				'anim':
					var new_anim:Dictionary = xml_anim.duplicate(true)
					for i in xml_anim.keys():
						var got:String = le_xml.get_named_attribute_value_safe(i)
						if got.is_empty(): continue
						new_anim[i] = correct_type.call(xml_anim, got)
					parsed_data.anims.append(new_anim)

	var file:FileAccess = FileAccess.open("res://assets/GRUHHH.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(parsed_data, '\t', false))
	file.close()

	return parsed_data

# convert a chart to a simplier format, so its easier to mess with
static func update_format(chart:Dictionary) -> Dictionary:
	var simple:Dictionary = UnholyFormat.CHART.duplicate(true)
	simple.events = chart.events
	simple.bpm = chart.bpm
	simple.song = chart.song
	simple.speed = chart.speed
	simple.stage = chart.stage

	var possible_types:Array = chart.get('noteTypes', [])
	var temp:Array = ['boyfriend', 'dad', 'girlfriend']
	for line in chart.strumLines:
		simple.players[temp.find(line.position)] = line.characters[0]
		var init_type:String = 'gf' if line.position == 'girlfriend' else ''
		for note in line.notes:
			var time:float = maxf(0.0, note.time)
			var sustain_len:float = maxf(0.0, note.sLen)
			var n_type:String = init_type
			if note.type > 0: n_type = possible_types[int(note.type - 1)]
			var le_hit:bool = line.position == 'boyfriend'

			simple.notes.append([time, int(note.id) + (4 if le_hit else 0), sustain_len, le_hit, n_type])

	simple.notes.sort_custom(func(a, b): return a[0] < b[0])
	return simple

static func revert_format(simple:Dictionary) -> Dictionary:
	var code_name:Dictionary = chart_format.duplicate(true)
	code_name.events = simple.events
	code_name.bpm = simple.bpm
	code_name.song = simple.song
	code_name.speed = simple.speed
	code_name.stage = simple.stage

	code_name.noteTypes = simple.extra_data.get('noteTypes')
	for note in simple.notes:
		var to_strumline:String = 'boyfriend' if note[4] else 'opponent'
		if note[5] == 'gf': to_strumline = 'girlfriend'
		var new_note:Dictionary = {"id": note[1] % 4, "sLen": note[3], "time": note[0], "type": 0}



	return code_name
