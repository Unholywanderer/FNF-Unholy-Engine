extends Node2D

## Emitted whenever you click on/off the game window, apart from some specific circumstances.
signal focus_change(is_focused)

# main transition scene
const TRANS:PackedScene = preload('res://game/objects/ui/transition.tscn')
var cur_trans:CanvasLayer

#region Play Scene things
# Since they wont persist elsewhere
var scoring:ScoreData = null
var deaths:int = 0
var note_splash:SpriteFrames = null
var song_list:Array[String] = [] # for story mode
var week_int:int = -1
var week_diff:int = -1
#endregion

## Main window where the game takes place.
var main_window:Window
## The current scene you are on.
var scene:Node:
	get: return get_tree().current_scene
## The name of the last scene you were on.
var prev_scene:String = ''

var auto_quit:bool = true:
	get: return get_tree().auto_accept_quit
	set(quit): get_tree().set_auto_accept_quit(quit)

var mouse_visible:bool = false:
	set(vis): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if vis else Input.MOUSE_MODE_HIDDEN
	get: return Input.mouse_mode == Input.MOUSE_MODE_VISIBLE

var screen:Array[float] = [
	ProjectSettings.get_setting("display/window/size/viewport_width"),
	ProjectSettings.get_setting("display/window/size/viewport_height")
]
var fullscreen:bool = false:
	set(f):
		fullscreen = f
		var window_mode = Window.MODE_EXCLUSIVE_FULLSCREEN if f else Window.MODE_WINDOWED
		main_window.mode = window_mode

## The absolute path to the exe file. Starts at [code]'res://'[/code] instead if it's a debug build.
## [br]
## Ends with a [code]'/'[/code]
var exe_path:String:
	get: return 'res://' if OS.is_debug_build() else OS.get_executable_path().get_base_dir() +'/'

func _ready():
	if !OS.is_debug_build():
		if !DirAccess.dir_exists_absolute(exe_path +'mods'):
			DirAccess.make_dir_recursive_absolute(exe_path +'mods/songs')
			#var temp := ZIPReader.new() # ill figure this out later
			#temp.open('res://mod_template.zip') # i dunno if this works exported, so watch out future me
			#for folder in temp.get_files():
			#	if !folder.ends_with('/'): continue
			#	DirAccess.make_dir_recursive_absolute(exe_path +'mods/'+ folder)

	main_window = get_window()
	# this is cool but its funky
	#main_window.focus_entered.connect(_focus_in)
	#main_window.focus_exited.connect(_focus_out)
	mouse_visible = false

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN: _focus_in()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _focus_out()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and !auto_quit:
		pass #get_tree().quit()

var hold_that_reload:bool = false
var just_pressed:bool = false
func _unhandled_input(event:InputEvent) -> void:
	if Input.is_key_pressed(KEY_F4): LuaHandler.reload_scripts()
	if Input.is_key_pressed(KEY_F5):
		hold_that_reload = event.is_released()
		if !hold_that_reload:
			Game.reset_scene()
			DebugInfo.trace('Scene Reset', Alert.CHECK)
			Alert.make_alert('Scene Reset!').max_time = 1

	if Input.is_key_pressed(KEY_CTRL):
		if Input.is_key_pressed(KEY_L): Conductor.rate += 0.05 # le...
		if Input.is_key_pressed(KEY_J): Conductor.rate -= 0.05 # debug...
		if Input.is_key_pressed(KEY_I): Conductor.rate = 1 # remove later...

		if Input.is_key_pressed(KEY_INSERT):
			var le_path:String = exe_path +'screenshots'
			var ex:String = Time.get_datetime_string_from_system(false, true).replace(':', '-')
			if !DirAccess.dir_exists_absolute(le_path):
				DirAccess.make_dir_absolute(le_path)
				if OS.is_debug_build(): FileAccess.open(le_path +'/.gdignore', FileAccess.WRITE)
			var new_screen:Image = get_viewport().get_texture().get_image()
			new_screen.save_png(le_path +'/Funkin-'+ ex +'.png')

	if Input.is_key_pressed(KEY_F6): # i kinda like how janky this is when you hold the key
		just_pressed = event.is_released()
		if !just_pressed: fullscreen = !fullscreen

var is_paused:bool = false:
	set(paus):
		is_paused = paus
		get_tree().paused = is_paused

func _focus_in() -> void:
	if !Prefs.auto_pause: return #or get_viewport().gui_get_focus_owner(): return
	focus_change.emit(true)
	Audio.process_mode = Node.PROCESS_MODE_ALWAYS
	if is_paused: is_paused = false

func _focus_out() -> void:
	if !Prefs.auto_pause: return #or get_viewport().gui_get_focus_owner(): return
	focus_change.emit(false)
	Audio.process_mode = Node.PROCESS_MODE_DISABLED
	if !get_tree().paused: is_paused = true

func reset_scene() -> void:
	LuaHandler.remove_all()
	get_tree().paused = false
	get_tree().reload_current_scene()

func switch_scene(to_scene:Variant, skip_trans:bool = false) -> void:
	if ((to_scene is not String) and (to_scene is not PackedScene)) or to_scene == null:
		printerr('Switch Scene: new scene is invalid')
		return

	LuaHandler.remove_all()
	Audio.sync_conductor = false
	if scene: prev_scene = scene.name

	mouse_visible = false
	if Prefs.skip_transitions: skip_trans = true

	deaths = 0
	if to_scene is String: # scene is a string, make it into a packed scene
		to_scene = to_scene.to_lower()
		if to_scene == 'play_scene' and Prefs.basic_play: to_scene += '_simple'
		if FileAccess.file_exists('res://assets/data/scripts/custom_scenes/'+ to_scene +'.lua'):
			print('we lua-ing')
			to_scene = 'custom_scene'

		if ResourceLoader.exists('res://game/scenes/'+ to_scene +'.tscn'):
			to_scene = load('res://game/scenes/'+ to_scene +'.tscn')
		else:
			Alert.make_alert('Switch Scene: "'+ to_scene +'" doesn\'t exist!\nReloading...')
			return reset_scene()

	var new_scene:PackedScene = to_scene

	if cur_trans and cur_trans.in_progress: # cancel previous trans, if exists
		remove_child(cur_trans)
		cur_trans.cancel()
		get_tree().paused = false

	if skip_trans:
		get_tree().change_scene_to_packed(new_scene)
	else:
		get_tree().paused = true
		cur_trans = TRANS.instantiate()
		add_child(cur_trans)
		await cur_trans.trans_out(0.7)

		get_tree().change_scene_to_packed(new_scene)
		get_tree().paused = is_paused

		cur_trans.on_finish = func():
			remove_child(cur_trans)
			cur_trans.queue_free()
		cur_trans.trans_in(1, true)

## Add an object to the main scene you're on.
func add(obj:Object, index:int = -1) -> void:
	if scene == null or !is_instance_valid(obj): return
	scene.add_child(obj)
	if index > -1:
		scene.move_child(obj, index)

# call function on nodes or somethin
func call_func(to_call:String, args:Array[Variant] = []) -> void:
	if to_call.is_empty() or scene == null: return
	if scene.has_method(to_call):
		scene.callv(to_call, args)

#func change_mouse_shape(to:String = 'default') -> void:
#	Input.set_custom_mouse_cursor(null, Input.CURSOR_BUSY)
