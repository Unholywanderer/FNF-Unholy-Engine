extends Node
## Node with specific utilities that may or may not be used. It depends.

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS # heh

## Attempts to center an object to the screen based on its size.
func center_obj(obj:CanvasItem, axis:String = 'xy') -> void:
	if !is_instance_valid(obj): return
	var obj_size:Vector2 = (obj.size * obj.scale) if obj.get('size') else Vector2.ONE
	match axis:
		'x': obj.position.x = (Game.screen[0] / 2.0) - (obj_size.x / 2.0)
		'y': obj.position.y = (Game.screen[1] / 2.0) - (obj_size.y / 2.0)
		_: obj.position = Vector2(Game.screen[0] / 2.0, Game.screen[1] / 2.0) - (obj_size / 2.0)

func format_str(string:String = '') -> String:
	const change:String = ' ~&;:<>#' # replace with dashes
	const clear:String = '.,\'"%?' # remove completely

	string = string.replace_chars(change, '-'.unicode_at(0))
	for i in clear.split(): string = string.replace(i, '')
	return string.to_lower().strip_edges()

func array_to_str(arr:Array, connecter:String = ', ') -> String:
	if !arr or arr.is_empty() or connecter.join(arr).strip_edges() == connecter.strip_edges(): return ''
	return connecter.join(arr).strip_edges()

func dict_to_str(dict:Dictionary) -> String:
	return str(dict).strip_edges().remove_chars('{}"')

func array_to_vec(arr:Array) -> Vector2:
	return Vector2(arr[0], arr[1])

## Round a float to a specific decimal position.
func round_d(num:float, digit:int) -> float:
	return round(num * pow(10.0, digit)) / pow(10.0, digit)

## Returns a random bool, based on the [param chance] provided.
func rand_bool(chance:float = 50.0) -> bool:
	return (randi() % 100) < chance

## Returns a percentage (between 0-100) based on the [param value] and [param total].
func get_percent(value:float, total:float) -> float:
	return round_d(abs(value / total) * 100.0, 2)

## Returns a letter grade from the specified [param acc].
func get_grade(acc:float) -> String:
	if acc >= 100.0: return 'S+' # accuracy should technically never get above 100% but lol
	if acc >= 99.0 : return 'SA' # sexual assault
	if acc >= 90.0 : return 'A'
	if acc >= 85.0 : return 'AB'
	if acc >= 80.0 : return 'B'
	if acc >= 75.0 : return 'BC'
	if acc >= 70.0 : return 'C'
	if acc >= 60.0 : return 'CD'
	if acc >= 50.0 : return 'D'
	return 'F'

func remove_all(array:Array[Array], node:Node = null) -> void:
	if !is_instance_valid(node): node = Game.scene
	for sub:Array in array:
		for i:Node in sub:
			i.queue_free()
		sub.clear()

func get_key(keycode:int) -> String:
	var key:String = OS.get_keycode_string(keycode)
	match key.to_lower():
		'space': key = ' '
		'period': key = '.'
		'bracketleft': key = '['
		'bracketright': key = ']'
		'colon': key = ':'
		'comma': key = ','
		'minus': key = '-'
		'parenleft': key = '('
		'parenright': key = ')'
		'slash': key = '/'
		'quote': key = '\''
		'quotedbl': key = '"'
	return key

func get_action_key(key:Variant) -> String:
	var str_key:String = ''
	if key is int: str_key = get_key(key)
	else: str_key = InputMap.action_get_events(StringName(key))[0].as_text().get_slice('-', 0)
	return str_key

func set_dropdown(dropdown:OptionButton, to_val:String = '') -> void:
	if dropdown == null: return print_debug('No dropdown to set!')
	var items:Array[String] = []
	for i in dropdown.item_count:
		items.append(dropdown.get_item_text(i))

	if items.has(to_val):
		dropdown.select(items.find(to_val))
	else:
		dropdown.modulate = Color.RED
		dropdown.add_item(to_val)
		dropdown.select(items.size())

func quick_tween(obj:Object, prop:String, to:Variant, dur:float, trans = 0, ease_type = 0) -> PropertyTweener:
	if trans is String: trans = trans_from_string(trans)
	if ease_type is String: ease_type = ease_from_string(ease_type)
	# bind the tween to the current scene, so if it gets paused, the tweens will pause too
	var parent:Node = obj.get_parent() if ('get_parent' in obj) else Game.scene
	return create_tween().bind_node(parent).tween_property(obj, prop, to, dur)\
	 .set_trans(trans).set_ease(ease_type)

func quick_label(t:String = '', s:int = 15, ol_s:int = int(s / 3.0), f:String = 'vcr.ttf') -> Label:
	var new_label:Label = Label.new()
	new_label.text = t
	new_label.add_theme_font_override('font', ResourceLoader.load('res://assets/fonts/'+ f))
	new_label.add_theme_font_size_override('font_size', s)
	new_label.add_theme_constant_override('outline_size', ol_s)
	return new_label

func quick_sprite(pos:Vector2, text:String = '', cen:bool = false) -> Sprite2D:
	var new_spr:Sprite2D = Sprite2D.new()
	if !text.is_empty():
		if text.get_extension().is_empty(): text = text +'.png'
		new_spr.texture = load('res://assets/images/'+ text)
	new_spr.centered = cen
	new_spr.position = pos
	return new_spr

func quick_rect(pos:Vector2, color:String = 'ffffff') -> ColorRect:
	var new_rect:ColorRect = ColorRect.new()
	new_rect.color = Color(color)
	new_rect.position = pos
	new_rect.custom_minimum_size = Vector2(50, 50)
	return new_rect

# Welcome back Psych Engine
## Get a [code]Tween.EaseType[/code] from a string. Defaults to [code]EASE_IN_OUT[/code].
func ease_from_string(ease_type:StringName = &'linear') -> Tween.EaseType:
	match ease_type.to_lower().strip_edges().replace(' ', ''):
		&'in'   : return Tween.EASE_IN
		&'out'  : return Tween.EASE_OUT
		&'outin': return Tween.EASE_OUT_IN
		_: return Tween.EASE_IN_OUT

## Get a [code]Tween.TransitionType[/code] from a string. Defaults to [code]TRANS_LINEAR[/code].
func trans_from_string(trans:StringName = &'linear') -> Tween.TransitionType:
	match trans.to_lower().strip_edges().replace(' ', ''):
		&'back'    : return Tween.TRANS_BACK
		&'bounce'  : return Tween.TRANS_BOUNCE
		&'circ'    : return Tween.TRANS_CIRC
		&'cubic'   : return Tween.TRANS_CUBIC
		&'elastic' : return Tween.TRANS_ELASTIC
		&'expo'    : return Tween.TRANS_EXPO
		&'quad'    : return Tween.TRANS_QUAD
		&'quart'   : return Tween.TRANS_QUART
		&'quint'   : return Tween.TRANS_QUINT
		&'sine'    : return Tween.TRANS_SINE
		&'smoother': return Tween.TRANS_SPRING
		_: return Tween.TRANS_LINEAR

func shake_cam(cam:Camera2D, _power:float = 0.05, _axis:String = 'xy', _length:float = 0.5) -> void:
	cam = get_viewport().get_camera_2d() if cam == null else cam
	if cam == null: return printerr('No Camera to shake!')

func flash_screen(flash_color:Color = Color.WHITE, duration:float = 1.0) -> void:
	var flash := ColorRect.new() # i unno ill figure it out later
	flash.color = flash_color
	flash.size = Vector2(Game.screen[0], Game.screen[1])

	if get_viewport().get_camera_2d():
		get_viewport().get_camera_2d().add_child(flash)
	else:
		Game.add(flash)
	quick_tween(flash, 'modulate:a', 0, duration).finished.connect(flash.queue_free)

func flicker_obj(obj:Node, speed:float = 0.05, dur:float = 1.0, colors:Array[Color] = []) -> Flicker:
	if !is_instance_valid(obj): return
	var flick := Flicker.new()
	flick.start_flicker(obj, speed, dur, colors)
	add_child(flick)
	return flick

func shake_obj(obj:Node, intensity:float = 5.0, dur:float = 1.0, axis:String = 'xy') -> void:
	if !is_instance_valid(obj) or (!obj.get('position') or !obj.get('offset')): return
	var shake := Shaker.new()
	shake.shake(obj, intensity, dur, axis)
	add_child(shake)

func crochet(le_bpm:float) -> float: return ((60.0 / le_bpm) * 1000.0)

## Gets a quant from a specified beat. Used for note colors.
func get_quant_color(beat:float) -> Array:
	var fixed_beat:int = roundi(beat * 48)
	for i:int in Constants.quant_colors.keys():
		@warning_ignore("integer_division") # curse you
		if fixed_beat % (192 / i) == 0:
			return Constants.quant_colors[i]
	return [Color(), Color.WHITE, Color()]

func get_strum_color(dir:int) -> Array:
	return Constants.normal_colors[dir]

## Helper for returning TextureFilters.
func get_alias(antialiased:bool = true) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR if antialiased else CanvasItem.TEXTURE_FILTER_NEAREST

## Helper for returning [RID] TextureFilters. Since they need to be all special and different and shit
func get_rid_alias(antialiased:bool = true) -> RenderingServer.CanvasItemTextureFilter:
	return (RenderingServer.CanvasItemTextureFilter.CANVAS_ITEM_TEXTURE_FILTER_LINEAR if antialiased
	   else RenderingServer.CanvasItemTextureFilter.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)

func check_path(path:String, is_dir:bool = false) -> String:
	var new_path:String = path.trim_prefix('res://' if path.begins_with('res:') else Game.exe_path)

	if new_path.get_extension().is_empty() or is_dir:
		return ''#return DirAccess.dir_exists_absolute(new_path)

	if FileAccess.file_exists(Game.exe_path +'mods/'+ new_path):
		return Game.exe_path +'mods/'+ new_path

	if ResourceLoader.exists('res://assets/'+ new_path):
		return 'res://assets/'+ new_path
	return path

func is_external(path:String) -> bool:
	var new_path:String = path.replace('res://assets/', '').replace(Game.exe_path, '')
	return FileAccess.file_exists(Game.exe_path +'mods/'+ new_path)

func get_file(path:String) -> Variant:
	if is_external(path):
		return
	return ResourceLoader.load(path)

func dir_exists(path:String) -> bool:
	path = path.replace('res://', '').replace(Game.exe_path, '')
	return DirAccess.dir_exists_absolute('res://'+ path) or \
	  DirAccess.dir_exists_absolute(Game.exe_path + path)

## Returns a Vector with the size of a texture, if it's valid
func get_tex_size(tex:Texture2D) -> Vector2:
	if !is_instance_valid(tex): return Vector2.ZERO
	return Vector2(tex.get_width(), tex.get_height())


## Like [code]DirAccess.get_files_at()[/code], but it only returns
## the files that match the specified file extension.[br][br]
## Use [param root] to get files outside of the "res://" folder.
func only_get(path:String, ext:String, root:String = 'res://assets/') -> PackedStringArray:
	if !DirAccess.dir_exists_absolute(root + path): return []
	var found_files:PackedStringArray = []
	for i in DirAccess.get_files_at(root + path):
		if i.get_extension() != ext: continue
		found_files.append(i)
	return found_files

func file_exists(path:String) -> bool:
	path = path.replace('res://assets/', '').replace(Game.exe_path, '')
	return FileAccess.file_exists(Game.exe_path +'mods/'+ path) or \
	  ResourceLoader.exists('res://assets/'+ path)

func load_shader(shader:String) -> ShaderMaterial:
	var new_shader := ShaderMaterial.new()
	if ResourceLoader.exists('res://game/resources/shaders/'+ shader +'.gdshader'):
		new_shader.shader = load('res://game/resources/shaders/'+ shader +'.gdshader')
	return new_shader

## Load an .ogg audio file from a path, without it needing to be imported.
## Will return a dummy [AudioStream] if it can't be found.
func load_audio(path:String) -> AudioStreamOggVorbis:
	#if !file_exists(path.get_slice('assets/', 1)) or !path.ends_with('.ogg'): return AudioStream.new()
	if path.begins_with('res://'): return ResourceLoader.load(path)
	return AudioStreamOggVorbis.load_from_file(path)

## Load a texture from a path, without it needing to be imported.
func load_texture(path:String) -> ImageTexture:
	var img := Image.load_from_file(path)
	return ImageTexture.create_from_image(img)

## This (hopefully) goes through each animation in a [SpriteFrames], and returns
## [br] the one that matches closest.
func get_closest_anim(frames:SpriteFrames, anim:String) -> String:
	if anim.is_empty() or frames == null: return ''
	if anim[-1].is_valid_int(): anim = anim.left(-1)

	var matches:Array = Array(frames.get_animation_names()).filter(func(i): return i.contains(anim))
	var match_total:int = matches.size()

	if match_total < 2:
		if match_total == 1: return matches[0] # if there's only one, just return that
		return ''

	var try1 = matches.filter(func(i): return i == anim)
	if try1.size() == 1: return try1[0]
	var try2 = matches.filter(func(i): return anim.begins_with(i))
	if try2.size() == 1: return try2[0]

	#for i in match_total * 2:
	#	var le_anim:String = matches[i % match_total]
	#	if i < match_total: # check exact matching
	#		if le_anim == anim: return le_anim
	#	else: # now get a little looser
	#		if anim.begins_with(le_anim): return le_anim
	return ''

## Convert seconds/milliseconds into a normal time format.
func to_time(secs:float, is_milli:bool = true, show_ms:bool = false) -> String:
	if is_milli: secs = secs / 1000.0
	secs = abs(secs) # hmm, i dont think theres much of a reason for negative times
	var time_part1:String = str(int(secs / 60)) + ":"
	var time_part2:int = int(secs) % 60
	if time_part2 < 10:
		time_part1 += "0"

	time_part1 += str(time_part2)
	if show_ms:
		time_part1 += "."
		time_part2 = int((secs - int(secs)) * 100);
		if time_part2 < 10:
			time_part1 += "0"

		time_part1 += str(time_part2)

	return time_part1

class Flicker extends Node2D:
	signal finished
	var _can_flicker:bool = false
	var obj:Node = null

	var use_color:bool = false
	var flick_speed:float = 0.05
	var flick_time:float = 1.0
	var flick_colors:Array[Color] = [Color.WHITE, Color.DIM_GRAY]

	var _total_time:float = 0.0:
		set(time):
			if time >= flick_time:
				queue_free()
				if use_color:
					obj.modulate = Color.WHITE # not quite, should make it return to the previous color
				else: obj.visible = true
				finished.emit()

			_total_time = time

	var _flc:float = 0.0
	func _process(delta:float) -> void:
		if !obj or !_can_flicker: return
		_flc += delta
		_total_time += delta
		if _flc >= flick_speed:
			_flc = 0.0
			if use_color:
				flick_colors.reverse()
				obj.modulate = flick_colors[0]
			else:
				obj.visible = !obj.visible

	func start_flicker(i:Node, spd:float = 0.05, duration:float = 1.0, colors:Array[Color] = []) -> void:
		obj = i
		_can_flicker = true
		flick_speed = spd
		flick_time = duration
		_total_time = 0.0
		if colors.size() == 2:
			flick_colors = colors

class Shaker extends Node2D:
	signal finished
	var obj:Node = null
	var default_pos:Vector2 = Vector2.ZERO
	var cur_shake:float = 0.0:
		set(shake):
			if cur_shake == shake: return
			if shake <= 0:
				obj.position = default_pos
				finished.emit()
				queue_free()
			cur_shake = shake

	var axis:String = 'xy'

	var intensity:float = 5.0
	var duration:float = 1.0

	func shake(i:Node, inten:float = 5.0, dur:float = 1.0, ax:String = 'xy') -> void:
		obj = i
		#if obj.get('offset'):

		#else:
		default_pos = obj.position
		intensity = inten
		duration = dur
		axis = ax.to_lower().strip_edges()
		cur_shake = intensity

	func _process(delta:float) -> void:
		cur_shake -= intensity * delta / duration
		var shook:Vector2 = Vector2(randf_range(-cur_shake, cur_shake), randf_range(-cur_shake, cur_shake))
		match axis:
			'x': obj.position.x = default_pos.x + shook.x
			'y': obj.position.y = default_pos.y + shook.y
			_: obj.position = default_pos + shook
