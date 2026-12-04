@tool
class_name Atlas extends AnimateSymbol2D

#TODO make loop_frame work again
#TODO fix setting frame_index manually (setting it doesnt update frame, so its kinda useless)

## Emitted whenever the [code]cur_anim[/code] is changed, be it from the [code]play_anim[/code] function
## or by setting it manually.
signal anim_changed(new_anim:String)
signal finished
var _added_anims:Dictionary[String, AnimData] = {}
var cur_data:AnimData = AnimData.new()

var width:float:
	get:
		var le_funny:float = 0.0
		if is_instance_valid(_current_library) and _current_library.has_symbol(cur_data.anim):
			le_funny = _current_library.get_symbol_rect(cur_anim).size.x
		return le_funny

var height:float:
	get:
		var le_funny:float = 0.0
		if is_instance_valid(_current_library) and _current_library.has_symbol(cur_data.anim):
			le_funny = _current_library.get_symbol_rect(cur_anim).size.y
		return le_funny
## If the current animation is empty and there are no other animations playing.
## Once the animation is complete, it automatically returns to this frame to loop.
var loop_frame:int = -1

## The index of an animation's frame array. Use if an animation has a custom frame array, otherwise
## just use [code]frame[/code].
var frame_index:int = -1

## The current animation being played. If the animation specified isn't added, it will not be updated.
var cur_anim:StringName = '':
	set(an):
		if _added_anims.has(an):
			cur_anim = an
			anim_changed.emit(an)

## Load an atlas. [param atlas_path] will start in [code]"res://assets/"[/code] if not specified.
## Set [param clear_prev] to true to automatically remove previously added atlases if needed.
func add_atlas(atlas_path:String = '', clear_prev:bool = false, update_index:bool = true) -> void:
	if !atlas_path.begins_with('res://'): atlas_path = 'res://assets/'+ atlas_path
	if !FileAccess.file_exists(atlas_path +'/Animation.json'):
		return printerr('ATLAS: "%s" is not a valid atlas!' % atlas_path)

	var new_atlas := TextureAtlas.new()
	new_atlas.folder = atlas_path
	if clear_prev: symbol_libraries.clear()
	symbol_libraries.append(new_atlas)

	if update_index:
		symbol_library_index = symbol_libraries.size() - 1
		_process_animation(0.0)# = symbol_libraries[symbol_library_index]

## Add an animation with frames. Useful for if you are using the entire animation timeline.
func add_anim_by_frames(alias:String, frames:Array = [], fps:float = 24.0, looped:bool = false) -> void:
	_add_anim(alias, frames, fps, looped)

## Add an animation with a symbol, with frames optionally.
func add_anim_by_symbol(alias:String, symb:String, frames:Array = [], fps:float = 24.0, looped:bool = false) -> void:
	_add_anim(alias, frames, fps, looped, symb)

func _add_anim(a:String, f:Array, fps:float, l:bool, s:String = '') -> void:
	if symbol_libraries.is_empty(): return printerr('No Atlas Dummy!')
	var new_anim := AnimData.new()
	if f.size() == 2 and abs(f[0] - f[1]) > 1:
		f = range(f[0], f[1])

	if !s.is_empty(): new_anim.anim = s
	new_anim.frames = f
	new_anim.framerate = fps
	new_anim.loop = l
	#print('added %s (%s), with %s custom frames at %s fps' % [
	#	a, ('None' if s.is_empty() else s), f.size(), fps
	#])
	_added_anims.set(a, new_anim)

func get_frame_count(anim:String) -> int:
	var count:int = 0
	if _added_anims.has(anim):
		var _anim := _added_anims[anim]
		if _anim.anim.is_empty() or !_anim.frames.is_empty():
			count = _anim.frames.size()
		else:
			count = get_symbol_length(_anim.anim)

	return count

func play_anim(anim:String, force:bool = false) -> void:
	if !_added_anims.has(anim): return
	var da_anim:AnimData = _added_anims[anim]
	var el_use:int = frame_index if da_anim.has_frames else frame
	if !force and cur_anim == anim and el_use < get_frame_count(anim) - 1: return
	playing = true

	if !da_anim.anim.is_empty() and symbol != da_anim.anim:
		symbol = da_anim.anim

	frame_index = 0
	frame = da_anim.frames[0] if da_anim.has_frames else 0
	#frame_timer = 0
	cur_anim = anim
	cur_data = da_anim

func pause() -> void: playing = false

func _process_animation(delta:float) -> void:
	# no reason to use this custom _process, so just go back to the normal one
	if cur_anim.is_empty(): return super(delta)

	if symbol_libraries.is_empty():
		symbol_library_index = 0
		_current_library = null
		_frame_progress = 0.0
		return

	if symbol_library_index > symbol_libraries.size() - 1:
		symbol_library_index = symbol_libraries.size() - 1

	_current_library = symbol_libraries[symbol_library_index]

	if (not is_instance_valid(_current_library)) or not playing:
		_frame_progress = 0.0
		return

	#var _anim:AnimData = _added_anims[cur_anim]
	_frame_progress += delta * speed_scale
	if _frame_progress >= 1.0 / cur_data.framerate:
		var _total_frames:int = max(cur_data.frames.size() - 1, 0)
		var _diff:int = floori(_frame_progress * cur_data.framerate)
		_frame_progress = wrapf(_frame_progress, 0.0, 1.0 / cur_data.framerate)

		if !symbol.is_empty() and _total_frames == 0 and frame < get_symbol_length() - 1:
			frame += _diff
			return
		if _total_frames > frame_index:
			frame_index += _diff
			frame = cur_data.frames[min(frame_index, cur_data.frames.size() - 1)]
		else:
			if cur_data.loop:
				if _total_frames > 0:
					frame_index = 0
					frame = cur_data.frames[0]
				else:
					frame = 0
				playing = true
				return

			playing = false
			finished.emit()
			frame = cur_data.frames[-1] if cur_data.has_frames else get_symbol_length() - 1

#func validate_frame(value: int, length: int = -1) -> int:
#	if loop_frame < 0 or value < length:
#		return super(value, length)
#	return wrapi(value, loop_frame, length - 1)

## Returns an array with every symbol name, sorted alphabetically by the first letter.
func get_symbol_list() -> PackedStringArray:
	var _symbols:Array = Array(_current_library.get_symbol_list())
	_symbols.sort_custom(func(a, b): return a.left(1) < b.left(1)) # make it alphabetical before returning
	return PackedStringArray(_symbols)

func get_dimension(le_symbol:String) -> Vector2:
	var returned := Vector2.ZERO
	var _temp := symbol_libraries[symbol_library_index]
	if is_instance_valid(_temp):
		returned = Vector2(
			_temp.get_symbol_rect(le_symbol).size.x,
			_temp.get_symbol_rect(le_symbol).size.y
		)
	return returned

## Clear atlases and reset some variables.
func clear() -> void:
	symbol_libraries.clear()
	_added_anims.clear()
	frame = 0
	loop_frame = -1
	frame_index = -1

class AnimData extends Resource:
	var anim:String = ''
	var framerate:float = 24.0
	var frames:Array = []
	var has_frames:bool:
		get: return !frames.is_empty()
	var loop:bool = false
