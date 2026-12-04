class_name Character; extends AnimatedSprite2D;

var _char_cache:Dictionary = {}
var sing_anims:PackedStringArray = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT']

var json:Dictionary
var atlas:Atlas
var chart:Array = []
var offsets:Dictionary = {}
var flipped:Dictionary = {}
var speaker_data:Dictionary = {}
var focus_offsets:Vector2 = Vector2.ZERO # cam offset type shit

var cur_char:String = ''
var icon:String = 'bf'
var death_char:String = 'bf-dead'

var debug:bool = false
var is_player:bool = false
var is_atlas:bool = false:
	set(atl):
		if atl == is_atlas: return
		is_atlas = atl
		if is_atlas: sprite_frames = null # remove the frames so the atlas is on its own

var idle_suffix:String = ''
var forced_suffix:String = '' # if set, every anim will use it
var can_dance:bool = true
var ignore_anims:bool = false
var looping:bool = false

var dance_idle:bool = false
var danced:bool = false
var dance_beat:int = 2 # dance every %dance_beat%

var hold_timer:float = 0.0
var sing_duration:float = 4.0
var sing_timer:float = 0.0 # for anim looping with sustains

var last_anim:StringName = ''
var special_anim:bool = false: set = set_special_anim
func set_special_anim(spec): # like this so i can override it
	if spec: last_anim = get_anim()
	special_anim = spec

var anim_timer:float = -1.0: # play an anim for a certain amount of time
	set(time):
		anim_timer = time
		if !special_anim and time > 0:
			special_anim = true

var on_anim_finished:Callable = func():
	special_anim = false
	can_dance = true
	ignore_anims = false
	#dance()
	if is_atlas:
		atlas.finished.disconnect(on_anim_finished)
	else:
		animation_finished.disconnect(on_anim_finished)

var anim_finished:bool:
	get: return cur_frame == get_frame_count(get_anim()) - 1

## Basically [AnimatedSprite2D]'s frame property, but it works with atlases.
## [br]You don't have to use this property as you can still set
## [code]frame[/code], [code]atlas.frame[/code], and [code]atlas.frame_index[/code] manually if needed.
var cur_frame:int:
	get:
		if !is_atlas or !atlas: return frame
		return atlas.frame if !atlas.cur_data.has_frames else atlas.frame_index
	set(val):
		if !is_atlas or !atlas: frame = val
		else:
			atlas.set('frame' if !atlas.cur_data.has_frames else 'frame_index', val)
			atlas._queue_redraw()

var width:float:
	get: return width * abs(scale.x)
var height:float:
	get: return height * abs(scale.y)

var antialiasing:bool = true:
	get: return texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
	set(anti): texture_filter = Util.get_alias(anti)

func _init(pos:Vector2 = Vector2.ZERO, Char:String = 'bf', player:bool = false):
	centered = false
	atlas = Atlas.new()
	atlas.centered = false
	add_child(atlas)

	var finish_func = func():
		if debug: return
		var anim := get_anim()
		if has_anim(anim +'-loop') and offsets.has(anim +'-loop'):
			looping = true
			play_anim(anim +'-loop')

	animation_finished.connect(finish_func)
	atlas.animation_finished.connect(finish_func)

	is_player = player
	position = pos

	load_char(Char)

#func _notification(what:int) -> void: # exit_tree is goofy
#	if what == NOTIFICATION_PREDELETE and atlas:
#		atlas.queue_free() # go my orphan nodes

func load_char(new_char:String = 'bf') -> void:
	if new_char == cur_char or new_char.is_empty():
		if new_char.is_empty(): return print('empty string, skipping character')
		return print(new_char +' already loaded')

	cur_char = new_char
	if !ResourceLoader.exists('res://assets/data/characters/%s.json' % cur_char):
		var replace_char:String = get_closest(cur_char)
		print_rich('[color=orange]No JSON found[/color] for: '+ cur_char, ' | [color=red]'+ cur_char +'[color=yellow] -> [color=green]'+ replace_char)
		cur_char = replace_char

	json = JsonHandler.parse_char(cur_char) # get offsets and anim names...

	var path:String = json.path +'.res'
	is_atlas = ResourceLoader.exists('res://assets/images/'+ path.get_basename() +'/Animation.json')
	atlas.visible = is_atlas
	if is_atlas:
		path = path.get_basename()
		if !_char_cache.has(cur_char):
			atlas.add_atlas('images/'+ path)
			_char_cache[cur_char] = atlas.symbol_library_index
		atlas.symbol_library_index = _char_cache[cur_char]
		sprite_frames = null
	else:
		if !ResourceLoader.exists('res://assets/images/'+ path): # json exists, but theres no res file
			printerr('No .res file found: '+ path)
			path = 'characters/bf/char.res'

		if !_char_cache.has(cur_char):
			_char_cache[cur_char] = ResourceLoader.load('res://assets/images/'+ path)#.duplicate(true)
		sprite_frames = _char_cache[cur_char]

	offsets.clear()
	for anim in json.animations:
		add_anim(anim.name, anim.prefix, anim.frames, anim.framerate, anim.loop)
		offsets[anim.name] = anim.offsets
		flipped[anim.name] = anim.get('flip_x', false)

	icon = json.icon
	scale = Vector2(json.scale, json.scale)
	antialiasing = json.antialiasing
	position += Util.array_to_vec(json.pos_offset)
	focus_offsets = Util.array_to_vec(json.cam_offset)
	death_char = json.get('death_char', 'bf-dead')
	sing_duration = json.get('sing_dur', 4)

	speaker_data = json.get('speaker', {})

	dance_idle = offsets.has('danceLeft') and offsets.has('danceRight')
	sing_anims = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT']

	match(cur_char):
		'emi': dance_idle = false
		'senpai', 'bf-freak-killer': dance_beat = 2
		'senpai-angry': forced_suffix = '-alt'
		'pico-speaker', 'otis-speaker':
			can_dance = false
			if cur_char == 'otis-speaker':
				animation_changed.connect(func(): can_dance = get_anim() == 'idle')
				animation_finished.connect(func(): if get_anim() != 'idle': play_anim('idle'))
				can_dance = true
			sing_anims = ['shootLeft', 'shootLeft', 'shootRight', 'shootRight']
			play_anim('idle', true)
		_:
			dance_beat = 1 if dance_idle else 2
			# [-220 325]  abo [-250 325] neo gf boombo

	dance()
	set_stuff()
	if is_player != json.facing_left:
		flip_char()

func _process(delta:float):
	if debug: return
	if special_anim:
		if anim_timer < 0:
			var le_signal:Signal = atlas.finished if is_atlas else animation_finished
			if !le_signal.is_connected(on_anim_finished):
				le_signal.connect(on_anim_finished)
		else:
			anim_timer = max(anim_timer - delta, 0)
			if anim_timer <= 0.0:
				special_anim = false
				if get_anim() == last_anim:
					dance()
	elif get_anim().begins_with('sing'):
		hold_timer += delta
		sing_timer += delta

		var holding:bool = Input.is_action_pressed('note_left') or Input.is_action_pressed('note_down')\
			or Input.is_action_pressed('note_up') or Input.is_action_pressed('note_right')

		var boogie:bool = (!is_player or (is_player and !holding)) and can_dance
		if hold_timer >= Conductor.step_crochet * (0.0011 * sing_duration) and boogie:
			dance()

	if !chart.is_empty():
		for i in chart: # [0] = strum time, [1] = direction, [2] = is sustain, [3] = length
			var is_hold:bool = i.length > 0
			if i.strum_time <= Conductor.song_pos:
				var suff = str(randi_range(1, 2)) if cur_char.ends_with('-speaker') else ''
				if !is_hold or i.strum_time + i.length > Conductor.song_pos:
					sing(i.dir, suff, (true if !is_hold else !get_anim().contains('sing')))
				if !is_hold or i.strum_time + i.length < Conductor.song_pos: #if not sustain or sustain is finished
					chart.remove_at(chart.find(i))

func dance(forced:bool = false) -> void:
	if (special_anim and !forced) or !can_dance: return
	if looping: forced = true
	var idle:String = 'idle'
	if cur_char.ends_with('-dead'):
		idle = 'deathLoop'
		forced = true

	if dance_idle:
		danced = !danced
		idle = 'dance'+ ('Right' if danced else 'Left')

	play_anim(idle + idle_suffix, forced)
	hold_timer = 0
	sing_timer = 0

func sing(dir:int = 0, suffix:String = '', reset:bool = true) -> void:
	hold_timer = 0
	var to_sing:String = sing_anims[dir] + suffix
	if !has_anim(to_sing):
		if suffix == 'miss': return
		to_sing = sing_anims[dir]

	var can_reset:bool = reset or (!get_anim().begins_with('sing') and !special_anim)
	if (sing_timer >= Conductor.step_crochet / 1000.0 or can_reset):
		sing_timer = 0.0
		play_anim(to_sing, true)

func flip_char() -> void:
	scale.x *= -1
	position.x += width
	focus_offsets.x -= width / (1.15 if !is_player else 0.85)
	swap_sing('singLEFT', 'singRIGHT')

func get_cam_pos() -> Vector2:
	var midpoint := Vector2(global_position.x + width / 2.0, global_position.y + height / 2.0)
	var pos := Vector2(midpoint.x + (-100 if is_player else 150), midpoint.y - 100)
	return (pos + focus_offsets)

func set_stuff() -> void:
	var anim:String = 'danceLeft' if dance_idle else 'idle'
	if has_anim('deathStart') and !has_anim(anim): anim = 'deathStart' # if its a death char
	if is_atlas: # good enough
		var le_symbo:String = atlas.symbol
		if has_anim(anim): le_symbo = atlas._added_anims[anim].anim
		var shits = atlas.get_dimension(le_symbo)
		width = shits.x
		height = shits.y
		return
	if has_anim(anim) and sprite_frames.get_frame_count(anim) != 0:
		width = sprite_frames.get_frame_texture(anim, 0).get_width()
		height = sprite_frames.get_frame_texture(anim, 0).get_height()

func swap_sing(anim1:String, anim2:String) -> void:
	if !sing_anims.has(anim1) or !sing_anims.has(anim2): return
	var index1 = sing_anims.find(anim1)
	var index2 = sing_anims.find(anim2)
	sing_anims[index1] = anim2
	sing_anims[index2] = anim1

func play_anim(anim:String, forced:bool = false, reversed:bool = false) -> void:
	if ignore_anims or cur_char.is_empty(): return
	if !forced_suffix.is_empty(): anim += forced_suffix
	if !has_anim(anim): return print_rich('[color=orange]'+ anim +' doesnt exist on '+ cur_char)

	looping = false
	special_anim = false
	anim_timer = -1.0

	var anim_offset:Vector2 = Util.array_to_vec(offsets.get(anim, [0, 0]))

	if is_atlas:
		atlas.play_anim(anim, forced)
		atlas.offset = anim_offset
	else:
		play(anim)
		if reversed: play_backwards(anim)
		if forced:
			frame = sprite_frames.get_frame_count(anim) - 1 if reversed else 0
		offset = anim_offset

	flip_h = flipped.get(anim, false)

func get_anim() -> StringName:
	return atlas.cur_anim if is_atlas else animation

func has_anim(anim:String) -> bool:
	if is_atlas: return atlas._added_anims.has(anim)
	return sprite_frames.has_animation(anim) if sprite_frames else false

func add_anim(anim_name:String, prefix:String = '', frames:Array = [], fps:int = 24, loop:bool = false) -> void:
	if is_atlas:
		if prefix.is_empty(): return atlas.add_anim_by_frames(anim_name, frames, fps, loop)
		return atlas.add_anim_by_symbol(anim_name, prefix, frames, fps, loop)

	var _spr := sprite_frames
	var closest_prefix:String = Util.get_closest_anim(_spr, prefix) # get the prefix from the sprite frames
	var prefix_anim:String = closest_prefix if !closest_prefix.is_empty() else anim_name
	#if closest_prefix.is_empty(): closest_prefix = anim_name # if it cant, just use the animation name

	if !has_anim(anim_name):
		if closest_prefix.is_empty(): return #print('No Prefix (%s) Found!' % anim_name) # maybe change this to add_animation
		_spr.duplicate_animation(closest_prefix, anim_name)

	_spr.set_animation_speed(anim_name, fps)
	_spr.set_animation_loop(anim_name, loop)
	if !frames.is_empty():
		var anim_textures:Array[Texture2D] = []
		for i:int in _spr.get_frame_count(prefix_anim):
			anim_textures.append(_spr.get_frame_texture(prefix_anim, i))
		_spr.clear(anim_name)
		for frm in frames:
			if anim_textures.size() > frm:
				sprite_frames.add_frame(anim_name, anim_textures[int(frm)])
		anim_textures.clear()

## Get a character closest to the [param char_name]. Returns [code]"bf"[/code] if nothing can match.
static func get_closest(char_name:String = 'bf') -> String:
	var char_list:PackedStringArray = DirAccess.get_files_at('res://assets/data/characters')
	if char_list.has(char_name): return char_name # no need to go through, just give it back

	for file:String in char_list:
		file = file.get_basename().to_lower()
		if char_name.to_lower().contains(file): return file # i might be stupid
	return 'bf'

func get_frame_count(anim:String) -> int:
	if !has_anim(anim): return 0
	return sprite_frames.get_frame_count(anim) if !is_atlas else atlas.get_frame_count(anim)

## Adds a character to the cache to prevent lagging when switched. Doesn't work with atlases.
func cache_char(to_cache:String) -> void:
	if !ResourceLoader.exists('res://assets/data/characters/%s.json' % to_cache):
		to_cache = get_closest(to_cache)
	if _char_cache.has(to_cache): return

	var path:String = JsonHandler.parse_char(to_cache).path
	if ResourceLoader.exists('res://assets/images/'+ path +'.res'): # is a .res
		_char_cache[to_cache] = ResourceLoader.load('res://assets/images/'+ path +'.res')
		DebugInfo.trace('cached res')
	elif DirAccess.dir_exists_absolute('res://assets/images/'+ path +'/Animation.json'):
		atlas.add_atlas('images/'+ path, false, false)
		_char_cache[to_cache] = atlas.symbol_libraries.size()
		DebugInfo.trace('cached atlas')

func copy(from:Character) -> void:
	for i in from.get_script().get_script_property_list():
		if i.name in self: set(i.name, from.get(i.name))
	sprite_frames = from.sprite_frames
	position = from.position
	scale = from.scale
	antialiasing = from.antialiasing
