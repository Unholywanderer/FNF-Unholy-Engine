extends Node2D

const EFFECTS:String = '[tornado freq=-5, radius=5]' # effects for the "variant" text
@onready var confirm := $SongInfo/Confirm
@onready var music_player = $MusicPlayer

var last_loaded:Dictionary = {song = '', diff = '', variant = ''}
var songs_in_folder:Array = DirAccess.get_directories_at('res://assets/songs')

var added_songs:Array[String] = [] # all songs added, from week jsons and the song folder
var added_weeks:Array[String] = [] # all week jsons added

var diff_list:Array = JsonHandler.base_diffs
var diff_int:int = 1
var diff_str:String = 'normal'

# need a week json in order to use these
var variant_list:Array = []
var vari_int:int = 0
var variant_str:String = ''

var save_data:Array = [] # score, accuracy, misses, FC, last combo is the save data array order
var cur_song:int = 0
var songs:Array[FreeplaySong] = [] # every succesfully made FreeplaySong
var playlist:Array[FreeplaySong] = [] # the accessible FreeplaySongs

#var icons:Array[Icon] = []
func _ready():
	Game.mouse_visible = true
	Game.song_list = []
	if !Audio.playing_music:
		Audio.play_music('freakyMenu', true, 0.7)
	DiscordRPC.change_presence('In the Menus', 'Freeplay')

	added_weeks.append_array(Constants.week_list) # base stuff first~
	var other_weeks = []
	for i in DirAccess.get_files_at('res://assets/data/weeks'): # then go through the weeks folder for any others
		if !i.ends_with('.json') or added_weeks.has(i.replace('.json', '')): continue
		other_weeks.append(i.replace('.json', ''))

	if !OS.is_debug_build():
		for i in DirAccess.get_files_at(Game.exe_path +'mods/data/weeks'):
			if !i.ends_with('.json') or other_weeks.has(i.replace('.json', '')): continue
			other_weeks.append('mod_'+ i.replace('.json', ''))

		songs_in_folder.append_array(DirAccess.get_directories_at(Game.exe_path + 'mods/songs'))

	added_weeks.append_array(other_weeks)

	for file in added_weeks:
		var week_file := JsonHandler.parse_week(file)
		if week_file.is_empty(): continue
		var d_list = week_file.get('difficulties', [])
		if d_list is String: d_list = d_list.split(',')
		for song in week_file.songs:
			add_song(FreeplaySong.new(song, d_list, check_variants(song[0])))

	for song in songs_in_folder: # then add any other fuckass songs without a json
		add_song(FreeplaySong.new([song, 'bf', [100, 100, 100]], [], check_variants(song)))
	playlist = songs

	if !JsonHandler.song_root.is_empty():
		last_loaded.song = JsonHandler.song_root
		last_loaded.variant = JsonHandler.song_variant
		last_loaded.diff = JsonHandler.cur_diff
		cur_song = added_songs.find(last_loaded.song)
		diff_int = songs[cur_song].diff_list.find(last_loaded.diff)
		if last_loaded.variant != '':
			vari_int = songs[cur_song].variants.keys().find(last_loaded.variant.right(-1))

	update_list()

func add_song(song:FreeplaySong) -> void:
	var song_name:String = Util.format_str(song.song)
	if added_songs.has(song_name):
		song.queue_free()
		return

	song.screen_offset = 50
	song.spacing = Vector2(0, 120)

	song.scroll_dir = Alphabet.Scroll.CENTER
	song.alignment = Alphabet.LEFT
	#if song.width > Game.screen[0] - 50:
	song.scale.x = min(1, (980 / song.width))
	added_songs.append(song_name)
	add_child(song)
	songs.append(song)

	var icon := Icon.new()
	song.add_child(icon)
	icon.change_icon(song.icon)
	icon.is_menu = true
	icon.position = Vector2(song.width + (icon.width / 2.0), icon.height / 5.0)
	#icon.follow_spr = song
	#icons.append(icon)

	# check both the unformatted and formatted song names i guess
	if !songs_in_folder.has(song.song) and !songs_in_folder.has(song_name):
		song.modulate = Color.RED
		icon.hframes = 1
		icon.texture = load('res://assets/images/ui/noti_cross.png')
		icon.scale = Vector2(1.1, 1.1)

var lerp_score:int = 0
var actual_score:int = 2384397

var in_time:float = 0.0

@onready var score:Label = %Score
@onready var score_bg:Panel = $SongInfo/ScoreBG
 # score, accuracy, misses, FC, last combo is the save data array order
func _process(delta:float):
	in_time += delta
	lerp_score = floori(lerp(actual_score, lerp_score, exp(-delta * 24)))
	if abs(lerp_score - actual_score) <= 10:
		lerp_score = actual_score

	score.text = str(lerp_score) if actual_score > 0 else 'N/A'
	%Combo.text = str(save_data[4])
	#var stars = '★★★'
	var valid:bool = save_data[0] > 0
	if !valid:
		%RankInfo.text = '? - (Unplayed)'
		%RankInfo.text += '\nMisses: --'
	else:
		%RankInfo.text = '%s - (%s)' % [str(save_data[1]).pad_decimals(2) +'%', save_data[3]]
		%RankInfo.text += '\nMisses: %s' % [save_data[2] if save_data[2] > 0 else 'FC']

func _search_change(new_text:String) -> void:
	var is_searching:bool = !new_text.strip_edges().is_empty()
	var query:String = new_text.to_lower()

	if is_searching:
		for i:FreeplaySong in playlist: i.hide() # well, we'll see
		playlist = songs.filter(func(song:FreeplaySong): return song.song.to_lower().contains(query))
	else:
		playlist = songs
		get_viewport().gui_release_focus() # unfocus it if you clear when its empty

	update_list()

func _add_playlist_pressed() -> void:
	out_of_focus = true
	Audio.stop_music(false)
	music_player.show()
	music_player.add_to_playlist(playlist[cur_song].text, variant_str)
	if !music_player.playing:
		music_player.play_song(playlist[cur_song].text)
	#print(music_player.playlist)

func toggle_confirm() -> void:
	can_input = !can_input
	#Game.mouse_visible = !$SongInfo/Fade.visible
	confirm.toggle()
	$SongInfo/Fade.visible = !$SongInfo/Fade.visible
	Util.quick_tween($SongInfo/Fade, 'color:a', 0.47, 0.25, 'circ').from(0)

var col_tween:Tween
func update_list(amount:int = 0) -> void:
	if amount != 0: Audio.play_sound('scrollMenu')

	if playlist.is_empty(): return
	$SongInfo/Search.release_focus()

	cur_song = wrapi(cur_song + amount, 0, playlist.size())

	if col_tween: col_tween.kill()
	col_tween = create_tween()
	col_tween.tween_property($MenuBG, 'modulate', playlist[cur_song].bg_color, 0.3)

	diff_list = playlist[cur_song].diff_list
	variant_list = playlist[cur_song].variants.keys()
	change_variant()
	#change_diff()

	for i:int in playlist.size():
		var item := playlist[i]
		item.target_y = i - cur_song
		if amount == 0: item.snap()
		item.visible = !(abs(item.target_y) > 5) # hide if not visible onscreen, might help fps
		if item.visible:
			item.modulate.a = (1.0 if i == cur_song else 0.6)

func change_diff(amount:int = 0) -> void:
	var this_song:FreeplaySong = playlist[cur_song]
	var use_list:Array = this_song.variants[variant_str] if this_song.has_variants else diff_list

	diff_int = wrapi(diff_int + amount, 0, use_list.size())
	diff_str = use_list[diff_int]
	%Arrows.visible = use_list.size() > 1
	%Difficulty.text = diff_str.to_upper()

	var score_to_get:String = Util.format_str(this_song.song) + ('-'+ variant_str if variant_str != 'normal' else '')
	save_data = HighScore.get_data(score_to_get, diff_str)
	actual_score = HighScore.get_score(score_to_get, diff_str)

func change_variant(amount:int = 0) -> void:
	var has_variants:bool = variant_list.size() > 1
	if !has_variants: vari_int = 0 # just in case

	%VariantTxt.modulate = Color.WHITE if has_variants else Color.DIM_GRAY
	%VariantTxt/Notice.visible = has_variants

	vari_int = wrapi(vari_int + amount, 0, variant_list.size())
	variant_str = variant_list[vari_int]
	%VariantTxt.text = '[center]'+ EFFECTS + variant_str.to_upper()
	if !has_variants: %VariantTxt.text = %VariantTxt.text.replace(EFFECTS, '')
	change_diff()

var can_input:bool = true
var out_of_focus:bool = false
var hold_time:float = 0.0
func _unhandled_input(event:InputEvent) -> void:
	if event is not InputEventKey or !can_input: return

	var shifty:bool = Input.is_key_pressed(KEY_SHIFT)
	var diff:int = 4 if shifty else 1
	var just_pressed:Callable = func(action:String): return Input.is_action_just_pressed(action)
	var is_held:Callable = func(action:String): return Input.is_action_pressed(action) and !just_pressed.call(action)
	var key_pressed:Callable = func(key:Key): return Input.is_key_pressed(key) and !event.is_echo()

	if Input.is_key_pressed(KEY_R):
		var to_erase:String = playlist[cur_song].text + ('' if variant_str == 'normal' else '-'+ variant_str)
		confirm.text = "Clear %sscore data for %s?" % ['ALL ' if shifty else '', to_erase]
		confirm.add_event(func():
			HighScore.clear_score(to_erase, diff_str, shifty)
			update_list()
			toggle_confirm()
		, toggle_confirm)
		toggle_confirm()

	if just_pressed.call('menu_down'): update_list(diff)
	if just_pressed.call('menu_up')  : update_list(-diff)

	if is_held.call('menu_down') or is_held.call('menu_up'):
		hold_time += get_process_delta_time()
		if hold_time >= (1.5 * get_process_delta_time()):
			hold_time = 0
			update_list(diff * int(Input.get_axis('menu_up', 'menu_down')))

	if !out_of_focus:
		if just_pressed.call('menu_left') : change_diff(-1)
		if just_pressed.call('menu_right'): change_diff(1)
		if key_pressed.call(KEY_CTRL) : change_variant(1)
	if key_pressed.call(KEY_SPACE): _add_playlist_pressed()

	if in_time >= 0.15:
		if key_pressed.call(KEY_ESCAPE):
			if get_viewport().gui_get_focus_owner():
				get_viewport().gui_release_focus()
				return
			if out_of_focus: out_of_focus = false; return
			Audio.play_sound('cancelMenu')
			Game.switch_scene('menus/main_menu')

		if Input.is_key_pressed(KEY_ENTER):
			if get_viewport().gui_get_focus_owner():
				$SongInfo/Search.release_focus()
				return

			Audio.stop_music()
			Conductor.reset()

			JsonHandler.parse_song(playlist[cur_song].text, diff_str, variant_str)
			JsonHandler.song_diffs = playlist[cur_song].diff_list
			Game.switch_scene('Play_Scene')

func check_variants(song:String) -> Dictionary:
	var path:String = 'songs/'+ Util.format_str(song) +'/metadata'
	var got_variants:Dictionary = {}

	for i in ResourceLoader.list_directory('res://assets/songs/'+ Util.format_str(song)):
		if !i.begins_with('metadata-'): continue
		i = i.get_basename().right(-9) # remove the "metadata-"
		var var_meta = JsonHandler.parse(path +'-'+ i).get('playData', {})
		got_variants.set(i, var_meta.get('difficulties', JsonHandler.base_diffs))
	return got_variants

@warning_ignore("missing_tool")
class FreeplaySong extends Alphabet:
	var song:String = 'Tutorial'
	var diff_list:Array = JsonHandler.base_diffs
	var variants:Dictionary = {'normal': diff_list}
	var has_variants:bool:
		get: return variants.size() > 1
	var bg_color:Color = Color.WHITE
	var icon:String = 'face'
	var mod_folder:bool = false

	func _init(info, diffs:Array = [], vars:Dictionary = {}):
		if !diffs.is_empty(): diff_list = diffs
		if !vars.is_empty():
			for i:String in vars.keys():
				var var_diffs:Array = vars[i]
				variants[i] = var_diffs if !var_diffs.is_empty() else diff_list

		self.song = info[0]
		self.icon = info[1]
		self.bg_color = Color(info[2][0] / 255.0, info[2][1] / 255.0, info[2][2] / 255.0)

		is_menu = true
		super(song, true)
