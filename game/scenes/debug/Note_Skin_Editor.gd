extends Control

signal file_selected(file:Variant)
@onready var cur_focus:Control = $Intro
@onready var cool_grid:Sprite2D = $CoolAwesomeGrid

func _ready() -> void:
	Game.mouse_visible = true
	Audio.play_music('artisticExpression', true, 0.7)

func _input(event:InputEvent) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and !event.is_released():
		get_viewport().gui_release_focus()

	if get_viewport().gui_get_focus_owner() == null and event.is_action_pressed(&"back"):
		if cur_focus:
			cur_focus.hide()
			$Intro.show()
			cur_focus = null
		else:
			Game.switch_scene('menus/main_menu')

func _process(delta:float) -> void:
	cool_grid.region_rect.position.x -= 10 * delta
	cool_grid.region_rect.position.y -= 10 * delta

func _to_strum_pressed() -> void:
	$Intro.hide()
	$StrumSkinEditor.show()
	cur_focus = $StrumSkinEditor

func _to_ui_pressed() -> void:
	$Intro.hide()
	$SkinEditor.show()
	cur_focus = $SkinEditor

var _last_file_action:String = ''
func open_dialogue(get_mode:String = 'file', filter:String = '.res') -> void:
	if !OS.is_debug_build(): $Menu.access = $Menu.Access.ACCESS_FILESYSTEM

	var le_mode := FileDialog.FileMode.FILE_MODE_OPEN_FILE
	match get_mode.to_lower().strip_edges():
		'save': le_mode = FileDialog.FileMode.FILE_MODE_SAVE_FILE
		'files': le_mode = FileDialog.FileMode.FILE_MODE_OPEN_FILES

	_last_file_action = get_mode.to_lower().strip_edges()
	$Menu.filters = ['*'+ filter]
	$Menu.file_mode = le_mode
	$Menu.popup()

func _dialogue_file_selected(path: String) -> void:
	#cur_focus.dialogue_files(path)
	file_selected.emit(path)
	_last_file_action = ''

func _dialogue_files_selected(paths: PackedStringArray) -> void:
	#cur_focus.dialogue_files(paths)
	file_selected.emit(paths)
	_last_file_action = ''
