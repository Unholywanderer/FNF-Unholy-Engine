extends Node2D

const PLAYER_ORDER:Array[String] = ['Player1', 'Player2', 'GF']
const GRID_SIZE:int = 40

var SONG:Dictionary = {}
var META:Dictionary = {}

var chart_type:int = Chart.LEGACY
var cur_format:Chart
var cur_diff:String = JsonHandler.cur_diff

var cur_section:int = 0
var total_sections:int = 1
## Section that you actually clicked on, as compared to the current section
var clicked_section:int = 0

## Array that holds all the section times, updates when you first load in,
## and when bpm changes are added/removed
var section_times:Array[float] = [0]

var strums:Array[Strum] = []

## The Grids on screen.
## [br][br]
## [0, 1, 2] is every note grid, [3, 4, 5] is every event grid.
var grids:Array[ChartGrid] = []
## The Event Grids. Same as grids
#var event_grids:Array[ChartGrid] = []

# Quant/Snap stuff
var note_snap:int = 16
var cur_quant:int = 3:
	set(new_quant):
		cur_quant = wrap(new_quant, 0, quant_list.size())
		note_snap = quant_list[cur_quant]
		$ChartLine/Line/QuantMark.modulate = quant_colors[cur_quant]
		update_text()

var quant_list:Array[int] = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 128]
var quant_colors:Array[Color] = [
	Color("ff0000"), Color("0000ff"), Color("662b8f"), # 4, 8, 12
	Color("ffff00"), Color("ffffff"), Color("ff00ff"), # 16, 20, 24
	Color("f5941c"), Color("00ffff"), Color("00c400"), # 32, 48, 64
	Color("ff9999"), Color("9999ff") # 96, 128
]

var highlight:ColorRect
var selected_notes:Array = []
var highlight_shader:ShaderMaterial = ShaderMaterial.new()

var copied_notes:Array = []

var note_list:Dictionary[int, Array] = {}
var loaded_notes:Array[ChartNote] = []
var events:Array[EventData] = []

var funky_boys:Array[Character] = []

var section_based:bool = true:
	set(sec_bas):
		$ChartUI/Tabs.set_tab_hidden(3, !sec_bas)
		section_based = sec_bas

var char_list:Array = []
var stage_list:Array = []

# Node Vars
@onready var cam:Camera2D = $Cam
@onready var note_group:Node2D = $Notes
@onready var _BG:Sprite2D = $BG
@onready var file_dia:FileDialog = $FileDialog
@onready var confirm:Panel = $ChartUI/Confirm

@onready var chart_line:Node2D = $ChartLine
@onready var icons:Array[Icon] = [$ChartLine/IconL, $ChartLine/IconR]
@onready var line:ColorRect = $ChartLine/Line
@onready var prog_bar:HSlider = $ChartUI/SongProgress

# labels n junk
@onready var song_pos:Label = $ChartLine/TimeTxt
@onready var bpm_text:Label = $ChartLine/BPMTxt
@onready var info_text:Label = $ChartUI/SongProgress/Info
@onready var cur_time:Label = $ChartUI/SongProgress/Time


enum waveform_side {LEFT = 0,MIDDLE = 2,RIGHT = 4}

signal waveform_option_selected(option:String)
var waveform:WaveformRenderer = WaveformRenderer.new(AudioStreamOggEXT.new())
var waveform_toggle_options:PackedStringArray = ['None']
var waveform_cache = {}


#TODO add way to change difficulties and variants mayhaps
#TODO figure out chart conversion shit
#TODO add and finish popup window for confirmation prompts and shit
#TODO stacked event support maybe
#TODO chart and event json saving shit
#TODO other file button shit

func _ready():
	DebugInfo.fps_text.position.y = 50
	DebugInfo.extra_text.position.y = 70
	file_dia.dir_selected.connect(save_song)
	file_dia.file_selected.connect(func(): pass)

	highlight_shader.shader = load('res://game/resources/shaders/selection.gdshader')
	highlight_shader.set_shader_parameter('ant_speed', 20)

	Game.mouse_visible = true
	Audio.stop_music() # just in case
	Conductor.reset()
	if JsonHandler.SONG.is_empty():
		JsonHandler.parse_song('bopeebo', 'hard')

	chart_type = Chart.get_format(JsonHandler.parse_type)
	SONG = Chart.convert_chart(JsonHandler.SONG, chart_type)
	events = JsonHandler.song_events.duplicate(true)

	#cur_format = Chart.get_parse(chart_type, JsonHandler.cur_diff)
	
	
	
	if chart_type == Chart.V_SLICE or chart_type == Chart.CODENAME:
		section_based = false

	DiscordRPC.change_presence('Charting '+ SONG.song.capitalize(), 'One must imagine a charter happy')

	Conductor.add_bpm_changes(SONG)
	Conductor.load_song(SONG.song)
	Conductor.connect_signals()

	update_section_times()
	update_note_times()

	Conductor.bpm = SONG.bpm
	Conductor.paused = true

	Conductor.section_hit.connect(load_section)

	Game.focus_change.connect(focus_changed)
	

	
	setup_waveform()
	
	var def_boys:PackedStringArray = ['bf', 'bf-pixel', 'gf']
	var pos:Array[Array] = [[185, 575], [145, 555], [120, 530]]
	if JsonHandler.song_variant == '-pico':
		def_boys = ['pico', 'pico-pixel', 'nene']
		pos = [[250, 550], [220, 527], [150, 493]]

	for i in def_boys.size():
		var peep:String = def_boys[i]
		var new_boy:Character = Character.new(Vector2.ZERO, peep)
		new_boy.scale *= 0.3
		if peep.ends_with('-pixel'):
			new_boy.scale += Vector2(-0.2, 0.2)

		$ChartUI/Funkers.add_child(new_boy)
		$ChartUI/Funkers.move_child(new_boy, 1)
		funky_boys.append(new_boy)
		if i == 0: new_boy.flip_char()
		new_boy.position = Vector2(pos[i][0], pos[i][1])

	var lil_box:ColorRect = Util.quick_rect(Vector2(-20, 300), '2f2248')
	lil_box.custom_minimum_size = Vector2(350, 200)
	funky_boys[2].add_child(lil_box)
	lil_box.show_behind_parent = true

	var voices:Array = [Conductor.vocals, Conductor.mult_vocals, 'Voices', 'VoicesOpp']
	for i in 2:
		if voices[i]: continue
		tab('Chart', voices[i + 2]).button_pressed = false
		tab('Chart', voices[i + 2]).disabled = true
		tab('Chart', voices[i + 2]).modulate = Color.DIM_GRAY
		tab('Chart', voices[i + 2] +'/Vol').editable = false

	tab('Song', 'BPM').value = SONG.bpm
	tab('Song', 'Song').text = SONG.song
	tab('Song', 'Speed').value = SONG.speed

	tab('Song', 'BPM').value_changed.connect(
		func(val:float):
			if !Conductor.has_bpm_changes:
				Conductor.bpm = val
			SONG.bpm = val
			Conductor.bpm_changes[0].bpm = val
			update_section_times(0)
			# only update the section times automatically, doing the notes alongside could be very chunky
			update_note_times()
			regen_notes()
	)

	tab('Song', 'Song').text_changed.connect(
		func(text:String):
			var temp_text:String = Util.format_str(text)
			if !ResourceLoader.exists('res://assets/songs/'+ temp_text +'/audio/Inst.ogg'): return
			var last_pause:bool = Conductor.paused
			Conductor.load_song(temp_text)
			Conductor.seek(Conductor.song_pos)
			Conductor.paused = last_pause

			$ChartUI/SongProgress/Length.text = Util.to_time(Conductor.song_length, true, true)
	)
	strums = ($ChartLine/Left.strums + $ChartLine/Right.strums)

	var list:Array = Constants.char_list + Util.only_get('data/characters', 'json')
	for i:String in list:
		var peep:String = i.get_basename()
		if peep.ends_with('-dead'): continue
		if !char_list.has(peep):
			char_list.append(peep)
			tab('Song', 'Player1').get_popup().add_item(peep)
			tab('Song', 'Player2').get_popup().add_item(peep)
			tab('Song', 'GF').get_popup().add_item(peep)

	list = Constants.stage_list + Util.only_get('scenes/stages', 'tscn', 'res://game/')
	for stage:String in list:
		var ex:bool = !stage.get_extension().is_empty()
		if stage_list.has(stage.get_basename()) or (ex and stage.get_extension() != 'tscn'): continue
		stage = stage.get_basename()
		stage_list.append(stage)
		tab('Song', 'Stage').get_popup().add_item(stage)

	# love you maru..

	for i in SONG.players:
		if char_list.has(i): continue
		char_list.append(i)

	var update:Callable = func(id:int, Char:String = 'Player1', index:int = 0):
		SONG.players[index] = char_list[id]
		on_char_change(Char)

	for i in 3:
		var caps:String = PLAYER_ORDER[i]
		tab('Song', caps).get_popup().connect("id_pressed", update.bind(caps, i))
		on_char_change(caps) # update the text and icons if needed

	tab('Song', 'Stage').text = SONG.get('stage', '---')
	tab('Song', 'Stage').get_popup().connect("id_pressed", func(id):
		tab('Song', 'Stage').text = stage_list[id]
	)

	prog_bar.value_changed.connect(func(val:float):
		cur_time.text = Util.to_time((val / 100.0) * Conductor.song_length, true, true)
	)

	tab('Section', 'MustHit').toggled.connect(func(togg:bool):
		pass
		#print('not yet')
		#SONG.notes[cur_section].mustHitSection = togg
		#regen_notes()
	)

	tab('Section', 'CopySec').pressed.connect(func():
		copied_notes = note_list[cur_section].duplicate()
	)
	tab('Section', 'PasteSec').pressed.connect(func():
		if copied_notes.is_empty(): return
		for i in copied_notes:
			i[0] += get_section_time()
		note_list[cur_section] = copied_notes.duplicate(true)
		regen_notes()
	)

	tab('Section', 'ClearSec').pressed.connect(func():
		note_list[cur_section].clear()
		regen_notes()
	)

	$ChartUI/SongProgress/Length.text = Util.to_time(Conductor.song_length, true, true)

	var vec_size := Vector2(GRID_SIZE, GRID_SIZE)
	grids.resize(6)

	for i in 3:
		grids[i] = ChartGrid.new(vec_size, Vector2(GRID_SIZE * 8, GRID_SIZE * 16))
		if i != 1:
			grids[i].position.y += grids[i].height * (-1 if i == 0 else 1)
		add_child(grids[i])
		move_child(grids[i], note_group.get_index())

		grids[i + 3] = ChartGrid.new(vec_size, Vector2(GRID_SIZE, GRID_SIZE * 16), true)
		grids[i + 3].position.x -= grids[i + 3].width * 1.25
		grids[i + 3].position.y = grids[i].position.y
		add_child(grids[i + 3])
		move_child(grids[i + 3], note_group.get_index())

	highlight = ColorRect.new()
	highlight.custom_minimum_size = vec_size
	note_group.add_child(highlight)
	note_group.move_child(highlight, 0)

	$ChartLine/Line/QuantMark.modulate = quant_colors[cur_quant]
	update_text()
	regen_notes()

	var update_and_get := func(window:PopupMenu, id:int) -> String: # to format item names
		if window.is_item_checkable(id): # toggle it if its a checkable
			window.set_item_checked(id, !window.is_item_checked(id))
		var new_name:String = window.get_item_text(id).to_lower().strip_edges()
		if new_name.ends_with('...'): new_name = new_name.left(-3)
		return new_name.replace(' ', '_')

	$ChartUI/FileButtons/File.get_popup().id_pressed.connect(
		func(id:int):
			var le_window:PopupMenu = $ChartUI/FileButtons/File.get_popup()
			var item_name:String = update_and_get.call(le_window, id)

			match item_name:
				'new_chart':
					confirm.text = 'Make a new chart?\nThis will clear all unsaved data.'
					confirm.add_event(func():
						new_chart()
						toggle_confirm()
					, toggle_confirm)
					toggle_confirm()
				'save_chart':
					#TODO add confirmation alert
					print('yo')
					file_dia.popup_type('Save Chart in folder', 'dir')
				'save_events':
					#TODO add confirmation alert
					print('yo but events')
					file_dia.popup_type('Save Events in folder', 'dir')
				'refresh_chart':
					confirm.text = 'Refresh the chart?\nThis will revert everything to the last saved version.'
					confirm.add_event(func():
						SONG = JsonHandler.SONG.duplicate(true)
						regen_notes()
						update_text()
						toggle_confirm()
					, toggle_confirm)
					toggle_confirm()
				'open_chart':
					file_dia.popup_type('Open a Chart', 'file')
	)

	$ChartUI/FileButtons/Data.get_popup().id_pressed.connect(
		func(id:int):
			var le_window:PopupMenu = $ChartUI/FileButtons/Data.get_popup()
			var item_name:String = update_and_get.call(le_window, id)

			match item_name:
				'convert_to': pass
				'clear_notes': #TODO change this later once i do the thing
					confirm.text = 'Clear all notes?'
					confirm.add_event(func():
						clear_things.call('notes')
						regen_notes()
						toggle_confirm()
					, toggle_confirm)
					toggle_confirm()

				'clear_events':
					if !SONG.has('events'):
						return Alert.make_alert('No events in json!', Alert.WARN)
					confirm.text = 'Clear all events?'
					confirm.add_event(func():
						clear_things.call('events')
						regen_notes()
						toggle_confirm()
					, toggle_confirm)
					toggle_confirm()
				'clear_all':
					confirm.text = 'Clear all notes and events?'
					confirm.add_event(func():
						clear_things.call('notes & events')
						regen_notes()
						toggle_confirm()
					, toggle_confirm)
					toggle_confirm()
				'update_notes':
					update_note_times()
					regen_notes()
				_: print(item_name +' isnt added to the code')
	)

	$ChartUI/FileButtons/View.get_popup().id_pressed.connect(
		func(id:int):
			var le_window:PopupMenu = $ChartUI/FileButtons/View.get_popup()
			var item_name:String = update_and_get.call(le_window, id)
			
			match item_name:
				'funky_boys': 
					$ChartUI/Funkers.visible = le_window.is_item_checked(id)
				'toggle_chart_grid': 
					_toggle_grid(le_window.is_item_checked(id))
				'waveform':
					var popup_menu = PopupMenu.new()
					add_child(popup_menu)
					popup_menu.popup()
					popup_menu.position = get_viewport().get_mouse_position()
					
					for track in waveform_toggle_options:
						popup_menu.add_item(track)
					
					popup_menu.id_pressed.connect(func(idx:int):
						var item_id = popup_menu.get_item_text(idx)
						waveform_option_selected.emit(item_id)
					)
					
					popup_menu.popup_hide.connect(func():
						popup_menu.queue_free()
					)
	)
	_process(0)

func _exit_tree() -> void:
	DebugInfo.fps_text.position.y = 10
	DebugInfo.extra_text.position.y = 30

var being_dragged:bool = false
var holding_shift:bool = false:
	get: return Input.is_key_pressed(KEY_SHIFT)
var holding_ctrl:bool = false:
	get: return Input.is_key_pressed(KEY_CTRL)

var time_pressed:float = 0.0
var just_pressed:bool = false

var mouse_pos:Vector2 = Vector2.ZERO:
	get: return get_viewport().get_mouse_position() + \
	  cam.get_screen_center_position() - (get_viewport_rect().size / 2.0)

var over_events:bool:
	get: return overlapping_grid(true)
var over_grid:bool:
	get: return overlapping_grid()

var time_lerped:float = 0.0
var time_idle:float = 0.0
var bg_colors:Array[Color] = [Color.MIDNIGHT_BLUE, Color.REBECCA_PURPLE]

var z:float = 1 #DEBUG, remove later


func setup_waveform() -> void:
	var track_map = { #only way i could think of doing this 2 make it flexable
	'Inst':['inst',waveform_side.MIDDLE],
	'Voices':['vocals',waveform_side.MIDDLE],
	'Voices-Opponent':['vocals_opp',waveform_side.LEFT],
	'Voices-Player':['vocals',waveform_side.RIGHT],
	}
	var omit = ['Voices'] if Conductor.mult_vocals else ['Voices-Opponent','Voices-Player']
	
	for track_name in track_map.keys():
		if track_name in omit: continue
		waveform_toggle_options.append(track_name)
	
	waveform.name = 'waveform'
	waveform.bg_color = Color.TRANSPARENT
	waveform.wave_color = Color.LIGHT_CYAN
	waveform.size.y = (GRID_SIZE * 16)
	waveform.size.x = (GRID_SIZE * 4)
	note_group.add_child(waveform)
	update_waveform_position() 
	waveform.hide()
	
	waveform_option_selected.connect(func(target_track):
		var waveform_enabled = target_track != 'None'
		waveform.visible = waveform_enabled
		
		if !waveform_enabled: return
		
		var target_stream = track_map.get(target_track,track_map.Inst)
		var stream = Conductor[target_stream[0]]
		var waveform_pos = target_stream[1]
		var buffer = waveform_cache.get(target_track)
		var buffer_valid = buffer != null
		
		waveform.position.x = (GRID_SIZE * waveform_pos)
		
		if !buffer_valid:  waveform.ext.load_from_existing(stream)
		else: waveform.ext.assign_from_buffer(waveform_cache[target_track])
		
		waveform.render_data()
		if !buffer_valid: waveform_cache[target_track] = waveform.ext.get_as_buffer()
	)


func _process(delta:float):
	time_lerped += delta / 2.0
	if time_lerped >= 2.0:
		time_lerped = 0
		bg_colors.reverse()
		bg_colors[1] = Color(randf(), randf(), randf())
	_BG.modulate = bg_colors[0].lerp(bg_colors[1], time_lerped / 2.0)

	song_pos.text = str(floori(Conductor.song_pos))

	chart_line.position.x = (grids[1].position.x - 70)
	chart_line.position.y = round(get_y_from_time(fmod(Conductor.song_pos - get_section_time(), Conductor.step_crochet * 16.0)))

	#cam.position = chart_line.position + Vector2(line.size.x / 1.75, 50) # grid_1.position + Vector2(grid_1.width, grid_1.height / 2)
	cam.position.x = grids[1].size.x / 2.0
	cam.position.y = chart_line.position.y + 50

	_BG.position = cam.position

	if !being_dragged:
		#Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		cur_time.text = Util.to_time(Conductor.song_pos, true, true)
		prog_bar.value = abs(Conductor.song_pos / Conductor.song_length) * 100.0

	#TODO REMOVE
	if Input.is_key_pressed(KEY_F): z -= 0.1 * delta
	if Input.is_key_pressed(KEY_H): z += 0.1 * delta
	cam.zoom = Vector2(z, z)
	#TODO DEBUG

	var audios:Array[String] = ['Inst', 'Voices', 'VoicesOpp']
	for i in audios.size():
		var aud:String = audios[i]
		var can_set:bool = tab('Chart', aud).button_pressed
		if !tab('Chart', aud).disabled:
			Conductor.track_volume(i, tab('Chart', aud +'/Vol').value if can_set else 0)

	highlight.visible = over_grid or over_events
	if mouse_pos.y < grids[1].position.y and cur_section == 0: highlight.hide()

	if highlight.visible:
		highlight.position.x = grids[3].position.x if over_events else floor(mouse_pos.x / GRID_SIZE) * GRID_SIZE
		var y_pos:float = mouse_pos.y
		if !holding_shift:
			var snap:float = GRID_SIZE / (note_snap / 16.0)
			y_pos = floor(mouse_pos.y / snap) * snap

		highlight.position.y = y_pos

	if !Conductor.paused:
		for note:ChartNote in loaded_notes:
			if note.was_hit and note.modulate != Color.GRAY:
				if !note.hitsound: note.modulate = Color.GRAY; continue
				if note.is_sustain and note.hitting: play_strum(note)
				elif !note.is_sustain:
					note.modulate = Color.GRAY
					play_strum(note)
					if note is EventNote:
						event_hit(note)
						continue

					if (tab('Chart', 'HitsoundsL').button_pressed and !note.must_press):
						Audio.play_sound('hitsounds/snap', tab('Chart', 'HitsoundsL/Vol').value)

					if (tab('Chart', 'HitsoundsR').button_pressed and note.must_press):
						Audio.play_sound('hitsounds/normal', tab('Chart', 'HitsoundsR/Vol').value)

	if !selected_notes.is_empty():
		for i:ChartNote in loaded_notes:
			if !i.spawned: continue
			if (i.raw_data in selected_notes) and !i.material:
				i.material = highlight_shader
	update_text()




func event_hit(event:EventNote) -> void:
	var le_values = event.raw_data.values
	match event.ev_name:
		'FocusCamera', 'Camera Movement':
			var ev_val = le_values[0]
			if ev_val is Dictionary:
				ev_val = ev_val.char
			var char_int:int = int(ev_val)
			$ChartLine/Highlight.position = icons[int(char_int == 0)].position - Vector2(37.5, 37.5)

func play_strum(note:ChartNote) -> void:
	var is_event:bool = note is EventNote
	var dir:int = wrapi(note.lane, 0, 8)
	var da_strum:Strum = $ChartLine/EventStrum if is_event else strums[dir]
	da_strum.play_anim('confirm', true)
	da_strum.reset_timer = 0.15
	if !is_event:
		var funk:Character = funky_boys[0 + int(dir <= 3)]
		if note.type == 'GF': funk = funky_boys[2]
		funk.sing(note.dir, '', !note.is_sustain)

func on_char_change(c:String) -> void:
	var le_index:int = PLAYER_ORDER.find(c)
	var new_char = SONG.players[le_index]
	tab('Song', c).text = new_char if new_char else '---'
	if c.begins_with('Player'):
		var icon_int:int = abs(int(c[-1]) - 2) # Player[1], Player[2]
		var new_json = JsonHandler.parse_char(new_char)
		icons[icon_int].change_icon(
			new_json.get('icon', 'face') if new_json else 'face', c == 'Player1'
		)
		icons[icon_int].default_scale *= 0.5

var bg_tween:Tween
func beat_hit(beat:int) -> void:
	for i:Icon in icons: i.bump()

	for i:Character in funky_boys:
		if !i.animation.begins_with('sing') and beat % i.dance_beat == 0:
			i.dance()

func section_hit(_sec:int): pass
func step_hit(step:int) -> void:
	if tab('Chart', 'Metronome').button_pressed and step % int(tab('Chart', 'Metronome/Beat').value) == 0:
		Audio.play_sound('tick', 0.8)
		if bg_tween: bg_tween.kill()
		bg_tween = create_tween()
		bg_tween.tween_property(_BG, 'scale', Vector2.ONE, Conductor.crochet / 3500.0).from(Vector2(1.02, 1.02))

func song_end():
	Conductor.reset_beats()
	Conductor.start(0)
	#Conductor.paused = true
	#Conductor.song_pos = Conductor.song_length
	load_section(0, true)

func tab(da_tab:String, node:String) -> Node:
	return get_node('ChartUI/Tabs/'+ da_tab +'/'+ node)

var last_updated_sec:int = -1
func load_section(section:int = 0, force_time:bool = false) -> void:
	#if section_based:
	if SONG.sections.size() - 1 <= section:
		SONG.sections.append(new_section())

	cur_section = clamp(section, 0, total_sections - 1)
	var remake_notes:bool = abs(last_updated_sec - cur_section) != 0
	

	if section_based:
		var sec:Dictionary = SONG.sections[cur_section]
		tab('Section', 'MustHit').button_pressed = sec.mustHitSection
		tab('Section', 'AltAnim').button_pressed = sec.get('altAnim', false)
		tab('Section', 'ChangeBPM').button_pressed = sec.get('changeBPM', false)
		var sec_bpm = sec.get('bpm', Conductor.bpm)
		tab('Section', 'NewBPM').value = sec_bpm if sec_bpm != null else 0
		#else:
		#	tab('Section', 'ChangeBPM').button_pressed = false
		#	tab('Section', 'NewBPM').value = 0

	if force_time:
		Conductor.paused = true
		Conductor.seek(get_section_time(section))
		update_text()
	
	if waveform.visible:
		update_waveform_position()
	
	last_updated_sec = cur_section
	regen_notes(!remake_notes)

func update_waveform_position(section:int = cur_section):
	if !waveform.visible: return
	var this_section = get_section_time(section) / 1000
	var next_section = get_section_time(section + 1) / 1000
	waveform.update_waveform(this_section ,abs(this_section - next_section))


#func get_step_time(sec:int) -> float:
	#return step_times[clamp(sec, 0, step_times.size())]

func _input(event:InputEvent): # this is better | no you fucking idiot
	var update_song_pos:Callable = func(diff:float):
		Conductor.seek(diff, true, true)
		regen_notes(true)
		if cur_section != Conductor.cur_section:
			load_section(Conductor.cur_section)

	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var diff:float = get_process_delta_time() * 2500.0
				if holding_shift: diff *= 4.0
				if event.button_index == MOUSE_BUTTON_WHEEL_UP: diff *= -1
				update_song_pos.call(diff)

			MOUSE_BUTTON_LEFT when event.is_pressed():
				get_viewport().gui_release_focus()
				print('clicked at '+ str(mouse_pos))
				check_note()
			MOUSE_BUTTON_RIGHT when event.is_pressed():
				if holding_ctrl:
					Audio.play_sound('charter/ui_misc_2')
					selected_notes.clear()

	if get_viewport().gui_get_focus_owner() != null: return
	if event is InputEventKey:
		match event.keycode:
			KEY_ENTER:
				Conductor.reset() #TODO redo all this later

				JsonHandler.SONG.player1 = SONG.players[0]
				JsonHandler.SONG.player2 = SONG.players[1]
				JsonHandler.SONG.gfVersion = SONG.players[2]
				JsonHandler.SONG.stage = tab('Song', 'Stage').text
				JsonHandler.generate_chart(JsonHandler.SONG)

				Game.switch_scene('play_scene', true)

				return
				#Conductor.reset_beats()
				#Conductor.paused = true
				#var c = [null, null, null]
				#var order = ['Player1', 'Player2', 'GF']
				#for i in 3:
				#	c[i] = tab('Song', order[i]).text

				#if SONG.has('players'):
				#	SONG.players = c
				#else:
				#	SONG.player1 = c[0]
				#	SONG.player2 = c[1]
				#	SONG.gfVersion = c[2]

				#SONG.bpm = tab('Song', 'BPM').value
				#SONG.speed = tab('Song', 'Speed').value
				#SONG.stage = tab('Song', 'Stage').text
				#JsonHandler.generate_chart(SONG)
				#JsonHandler.SONG = SONG
				#Conductor.tracks.volume_db = linear_to_db(1)
				#Game.switch_scene('Play_Scene')

		if Input.is_key_pressed(KEY_SPACE):
			Conductor.paused = !Conductor.paused

		if Input.is_action_just_pressed("back"):
			Conductor.reset()
			Game.switch_scene('menus/freeplay_classic', true)

		if !selected_notes.is_empty():
			if Input.is_key_pressed(KEY_DELETE): # delete all selected notes
				selected_notes.sort_custom(func(a, b): return a[0] > b[0])
				var max_time:float = selected_notes[-1][0]
				for i in total_sections:
					if section_times[i] > max_time: break

			if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E): # change sustain length
				var decrease:bool = Input.is_key_pressed(KEY_Q)
				for note in selected_notes:
					note[2] += Conductor.step_crochet * (-1 if decrease else 1)
					note[2] = max(note[2], 0)
				regen_notes()

		if Input.is_key_pressed(KEY_R):
			if holding_shift:
				cur_section = 0
				Conductor.reset_beats()
			load_section(cur_section, true)

		if Input.is_key_pressed(KEY_A): load_section(cur_section - (3 if holding_shift else 1), true)
		if Input.is_key_pressed(KEY_D): load_section(cur_section + (3 if holding_shift else 1), true)

		if Input.is_key_pressed(KEY_W):
			update_song_pos.call((-5000 if holding_shift else -3000) * get_process_delta_time())
		if Input.is_key_pressed(KEY_S):
			update_song_pos.call((5000 if holding_shift else 3000) * get_process_delta_time())
		if Input.is_key_pressed(KEY_LEFT): cur_quant -= 1
		if Input.is_key_pressed(KEY_RIGHT): cur_quant += 1

## Update the loaded notes on the screen.
func regen_notes(skip_remake:bool = false, _only_current:bool = false) -> void:
	if section_based:
		$ChartLine/Highlight.position = icons[int(SONG.sections[cur_section].get('mustHitSection', false))].position - Vector2(37.5, 37.5)

	grids[0].visible = cur_section > 0
	grids[3].visible = grids[0].visible

	grids[0].section = cur_section - 1
	grids[1].section = cur_section
	grids[2].section = cur_section + 1

	if skip_remake: # only update the colors of the notes
		for note:ChartNote in loaded_notes:
			if note.is_sustain: continue
			note.modulate = Color.WHITE
			if floor(note.strum_time) < floor(Conductor.song_pos) - 15: note.modulate = Color.GRAY
		return

	Util.remove_all([loaded_notes], note_group)

	var new_notes:Array = [note_list[cur_section]]
	if cur_section != 0: new_notes.push_front(note_list[cur_section - 1])
	if cur_section < total_sections - 1: new_notes.push_back(note_list[cur_section + 1])

	for i:int in new_notes.size():
		for note:Array in new_notes[i]:
			make_note(note)

	if !events.is_empty():
		var min_time:int = roundi(get_section_time(cur_section - 1))
		var max_time:int = roundi(get_section_time(cur_section + 2))
		for evn in events:
			if evn.strum_time >= min_time and evn.strum_time < max_time:
				var new_event := EventNote.new(evn)
				note_group.add_child(new_event)
				new_event.strum_time = evn.strum_time
				loaded_notes.append(new_event)
				position_note(new_event)

				# slight offset so the first note of a section can always get hit
				if floor(new_event.strum_time) < floor(Conductor.song_pos) - 10:
					new_event.modulate = Color.GRAY

#region NOTE FUNCTIONS
func position_note(note:ChartNote, dir:int = 0) -> void:
	note.scale = Vector2(0.26, 0.26)
	if note is not EventNote:
		note.lane = dir

	if !note.is_sustain:
		var x_diff:float = -1.25 if note is EventNote else float(dir)
		note.position.x = GRID_SIZE * (x_diff)

		note.position.y = get_y_from_time(
			fmod(floor(note.strum_time) - get_section_time(), Conductor.step_crochet * 48)
		)

# [time, direction, sus_length, is_must_hit, type]
func make_note(info:Array):
	if info.is_empty(): return # technically this shouldnt happen because of the conversion
	if info[1] == -1: return # nor should this, but error checks never hurt

	var new_note:ChartNote = ChartNote.new([info[0], info[1], info[2] > 0, info[2], info[3], info[4]], false)
	new_note.raw_data = info #[info[0], info[1], info[2], info[3], info[4]]
	var sus_len:float = info[2]
	var must_press:bool = info[3]

	#var type:String = (str(info[3]) if info.size() > 3 else '')
	new_note.true_dir = info[1]
	#match chart_type:

	note_group.add_child(new_note)
	var lane_to_use:int = new_note.dir + (4 if new_note.must_press else 0)
	position_note(new_note, lane_to_use)

	# slight offset so the first note of a section can always get hit
	if floor(new_note.strum_time) < floor(Conductor.song_pos) - 15:
		new_note.modulate = Color.GRAY
	loaded_notes.append(new_note)

	if sus_len > 0:
		var sustain:ChartNote = ChartNote.new(new_note, true)
		note_group.add_child(sustain)
		note_group.move_child(sustain, 2)
		position_note(sustain, new_note.lane)

		sustain.hold_group.size.x = 50 # close enough for now
		sustain.hold_group.size.y = remap(sus_len, 0, Conductor.step_crochet * 16.0, 0, GRID_SIZE * 16) / sustain.scale.y

		sustain.position = new_note.position + Vector2(GRID_SIZE / 2.0, GRID_SIZE)
		sustain.position.x -= 6
		sustain.alpha = 0.6

		loaded_notes.append(sustain)

func check_note() -> void:
	var clicked_note:bool = false
	clicked_section = cur_section
	if floor(mouse_pos.y) < grids[1].position.y: clicked_section -= 1
	if floor(mouse_pos.y) >= grids[2].position.y: clicked_section += 1
	print(clicked_section, ' | ', cur_section)

	for note:ChartNote in loaded_notes:
		if note.is_sustain: continue
		var note_pos:Vector2 = note.position # so you can click notes that are somehow off the grid, but not add more
		if mouse_pos.x >= note_pos.x and mouse_pos.x <= note_pos.x + GRID_SIZE \
		  and mouse_pos.y >= note_pos.y and mouse_pos.y <= note_pos.y + GRID_SIZE:
			clicked_note = true
			print('we over a note babe')
			if holding_ctrl or holding_shift:
				select_note(note)
			else:
				remove_note(note)
			break

	if !clicked_note and (over_grid or over_events):
		add_note(over_events)

func add_note(event:bool = false) -> void:
	#if !section_based: return
	Audio.play_sound('charter/ui_note_place')

	var time:float = get_time_from_y(highlight.position.y) + get_section_time()
	if event:
		print('Added Event ('+ str('Nothin') +' ['+ str(time) +'])')
		var new_event:EventData = EventData.new([time, ['Nothin!', '', '']])
		events.append(new_event)
		events.sort_custom(func(a, b): return a.strum_time < b.strum_time)
		regen_notes()
		return

	var direct:int = abs(int(mouse_pos.x / GRID_SIZE)) % 8 # no need to go above 7

	print('Added Note ('+ str(direct) +' ['+ str(time) +'])')
	var note_sec:Array = note_list[clicked_section] #ESONG.sections[cur_section].sectionNotes
	# [time, direction, sus_length, is_must_hit, type]
	var note_format:Array = [time, direct, int(0), direct >= 4, '']
	note_sec.append(note_format)
	note_sec.sort_custom(func(a, b): return a[0] < b[0])
	selected_notes = [note_sec[note_sec.find(note_format)]]
	regen_notes()

func select_note(note:ChartNote) -> void:
	for i:Array in note_list[clicked_section]:
		if int(i[0]) == int(note.strum_time) and i[1] == note.true_dir:
			if holding_ctrl:
				if selected_notes.has(i): return
				print('Added note to selection')
				Audio.play_sound('charter/ui_misc_1')
				selected_notes.append(i)
			else:
				print('Selected Note')
				selected_notes = [i]
			return

func remove_note(note:ChartNote) -> void:
	Audio.play_sound('charter/ui_note_undo')

	if note is EventNote:
		var event_pos:int = events.find(note.raw_data)
		if event_pos == -1: return print('No event? (%s: %s)' % [note.ev_name, note.strum_time])
		events.remove_at(event_pos)
		if SONG.has('events'):
			SONG.events.remove_at(event_pos)
		print('Removed Event')
		regen_notes()
		return

	var le_notes:Array = note_list[clicked_section] #SONG.notes[clicked_section].sectionNotes
	for i:Array in le_notes:
		#print(int(i[0]), ' | ', int(note.strum_time))
		if int(i[0]) == int(note.strum_time) and i[1] == note.true_dir:
			selected_notes = [] # clear() wouldnt always clear it ironically
			le_notes.remove_at(le_notes.find(i))
			print('Removed Note')
			break
	regen_notes()

func kinda(arr:Array, note:ChartNote) -> bool:
	return int(arr[0]) == int(note.strum_time) and arr[1] == note.true_dir

# go through the section times and update where the notes go accordingly
func update_note_times(from:int = 0) -> void:
	var last_index:int = max(from, 0)
	for i in range(last_index, total_sections):
		var time:float = section_times[min(i + 1, total_sections - 1)]
		note_list.set(i, [])
		for j in range(last_index, SONG.notes.size()):
			var le_note:Array = SONG.notes[j]
			if floor(le_note[0] + 1) < time: # if anything ever goes wrong, blame this
				note_list[i].append(le_note)
				last_index += 1
			else:
				#print(le_note[0], ' is greater than ', time)
				#note_list[i].sort_custom(func(a, b): return a[0] < b[0])
				break
#endregion

func clear_things(to_clear:String) -> void: # helper to clear notes and/or events
	if 'notes' in to_clear:
		print('clearing notes')
		note_list.clear()
		SONG.notes.clear()
	if 'events' in to_clear:
		print('clearing events')
		events.clear()
		SONG.events.clear()

func update_text() -> void:
	bpm_text.text = str(Conductor.bpm) +' BPM'
	info_text.text = \
		"Beat: "+ str(Conductor.cur_beat).pad_decimals(2) +"\n"+ \
		"Step: "+ str(Conductor.cur_step).pad_decimals(2) #+"\n"+ \
		#"Sect: "+ str(cur_section) +"\n\n"+ \
		#"Snap: "+ str(note_snap) +"th"

func _toggle_grid(toggled:bool) -> void:
	for grid:ChartGrid in grids:
		if !is_instance_valid(grid): continue
		grid.grid.visible = toggled
		grid.step_markers.visible = !toggled

func toggle_confirm() -> void:
	Conductor.paused = true
	confirm.toggle()
	$ChartUI/ConfirmFade.visible = !$ChartUI/ConfirmFade.visible
	Util.quick_tween($ChartUI/ConfirmFade, 'color:a', 0.47, 0.25, 'circ').from(0)

func progress_drag_start() -> void:
	being_dragged = true
	Conductor.paused = true

func progress_dragged(value_changed:bool) -> void:
	being_dragged = false
	if !value_changed: return
	var new_time:float = ($ChartUI/SongProgress.value / 100.0) * Conductor.song_length
	Conductor.seek(new_time)
	load_section(Conductor.cur_section)

func focus_changed(is_focused:bool) -> void:
	if is_focused and Conductor.paused:
		Conductor.paused = true

func new_chart() -> void:
	clear_things('notes events')
	Conductor.seek(0)
	load_section(0)
	SONG = Legacy.chart_format.duplicate(true)
	note_list.clear()
	tab('Song', 'BPM').value = 100
	tab('Song', 'Song').text = 'Test'
	tab('Song', 'Speed').value = 1
	regen_notes()
	update_text()

func save_song(path:String = ''):
	print(path)
	return
	var _is_file:bool = path.ends_with('.json')
	#print($ChartUI/SaveWindow.current_dir)
	#return
	var save_son = Legacy.chart_format.duplicate()
	for i in SONG.keys():
		if save_son.has(i):
			save_son[i] = SONG[i]

	#var save_path = path if path.length() > 0 else 'assets/data/'+ $ChartUI/SaveWindow.current_dir +'/'
	var fil = FileAccess.open('res://assets/tests/Test.json', FileAccess.WRITE)
	fil.store_string(JSON.stringify(save_son, '\t'))
	fil.close()
	#pass

func overlapping_grid(event_grid:bool = false) -> bool:
	if confirm.visible: return false # if the pop up window exists, dont worry about it then
	var grid_index:int = 3 if event_grid else 0
	var check:Array = [grids[grid_index], grids[grid_index + 2]]
	if !check[0].visible: check[0] = grids[grid_index + 1]
	if !check[1].visible: check[1] = grids[grid_index + 1]

	return (
		mouse_pos.x > check[0].position.x and mouse_pos.x < check[0].position.x + check[0].width and
		mouse_pos.y > check[0].position.y and mouse_pos.y < check[1].position.y + check[1].height
	)

func get_y_from_time(strum_time:float) -> float:
	#var crochet_at:float = Conductor.get_crochet_at(strum_time) / 4.0
	return remap(strum_time, 0, 16 * Conductor.step_crochet, grids[1].position.y, grids[1].position.y + grids[1].height)

func get_time_from_y(y_pos:float) -> float:
	return remap(y_pos, grids[1].position.y, grids[1].position.y + grids[1].height, 0, 16 * Conductor.step_crochet)

## Returns the specified section time.
func get_section_time(this_sec:int = -1) -> float:
	if this_sec < 0: this_sec = cur_section
	return section_times[min(this_sec, section_times.size() - 1)]

## Returns a new section dictionary.
func new_section() -> Dictionary:
	return {
		'sectionNotes': [], 'mustHitSection': false,
		'bpm': 0, 'changeBPM': false, 'altAnim': false
	}

## Update the [code]section_times[/code] array
## Should call when bpms are changed
func update_section_times(from:int = -1) -> void:
	if from < 0: from = cur_section
	if section_based:
		from = min(from, SONG.sections.size() - 1)
	section_times.resize(from + 1)
	#step_times.resize(from + 1)

	var pos:float = 0.0
	var step_pos:float = 0.0
	var bpm:float = SONG.bpm

	var i:int = max(from, 0)
	var base_size:int = SONG.sections.size() if section_based else INF
	while true:
		if section_based and i <= base_size:
			SONG.sections.append(new_section())

		var da_sec:Dictionary = SONG.sections[i] if section_based else {}
		var le_beat:int = da_sec.get('sectionBeats', 4)
		var le_crochet:float = (60.0 / bpm) * 1000.0

		if Conductor.has_bpm_changes:
			for change in Conductor.bpm_changes:
				if change.time > pos: break
				bpm = change.bpm
				le_crochet = (60.0 / bpm) * 1000.0

		pos += le_crochet * le_beat
		step_pos += (le_crochet / 4.0) * (le_beat * 4)
		if pos > Conductor.song_length: break
		section_times.append(pos)
		i += 1
	total_sections = section_times.size()
	print('updated %s section times' % str((total_sections - 1) - from))

class ChartAction extends RefCounted:
	enum Action{UNDO, REDO, CUT, COPY, PASTE}
	var action:Action

class EventNote extends ChartNote:
	var ev_name:String = 'Nothing!'
	var ev_extra:String = ''
	func _ready(): spawned = true # just to override the ChartNote's default _ready()

	func _init(event:EventData):
		is_sustain = false # just in case
		label = Util.quick_label('', 60)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size = Vector2(Game.screen[0], 48)
		add_child(label)

		label.position.x -= Game.screen[0] + 5
		label.position.y += 10

		var render = RenderingServer
		note = render.canvas_item_create() #= Sprite2D.new()
		render.canvas_item_set_parent(note, get_canvas_item())
		render.canvas_item_add_texture_rect(
			note, Rect2(0, 0, 155, 155), note_textures[-1]
		)
		render.canvas_item_set_transform(note, Transform2D(0, Vector2.ZERO))
		#note = Sprite2D.new()
		#note.centered = false
		#note.texture = ResourceLoader.load('res://assets/images/ui/event.png')
		#add_child(note)
		if event:
			raw_data = event
			ev_name = event.event
			ev_extra = str(event.values)
			if ev_extra.length() >= 45:
				ev_extra = str(
					event.values[0].keys().size() if event.values[0] is Dictionary else event.values.size()
				) +' Values'
		label.text = ev_name +'\n'+ ev_extra
