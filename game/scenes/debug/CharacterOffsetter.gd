extends Node2D

@onready var backdrop:Sprite2D = $Backdrop
var character:Character
var shadow:Character
var icon:Icon

var char_json:Dictionary = {}
var atlas_char:bool = false

var anim_list:Array[Label] = []
var symbol_list:PackedStringArray = []
var offsets:Dictionary[String, Array] = {}
var flipped:Dictionary[String, bool] = {}
var cur_cam_offset:Array[int] = [0, 0]
var cur_pos_offset:Array[int] = [0, 0]

var icon_list:PackedStringArray = []

var char_list:PackedStringArray = []
var cur_char:String = ''
var cur_anim:String = ''
var selected_id:int = 0:
	set(new_id):
		if no_anims: return # no reason to update id if no animations
		if new_id < anim_list.size():
			anim_list[selected_id % anim_list.size()].modulate = Color.WHITE
			anim_list[new_id].modulate = Color.YELLOW
			cur_anim = char_json.animations[new_id].name

		selected_id = new_id

		play_anim(character, cur_anim)
		var got:Array = offsets.get(cur_anim, [0, 0])
		if atlas_char:
			character.atlas.offset = Vector2(got[0], got[1])
		else:
			character.offset = Vector2(got[0], got[1])
		character.flip_h = flipped.get(cur_anim, false)

var no_anims:bool:
	get: return char_json.animations.is_empty()

func play_anim(thing:Character, anim:String = '') -> void:
	if anim.is_empty(): anim = thing.get_anim()
	if !thing.has_anim(anim): return print('oops, no ', anim)
	if thing.is_atlas:
		thing.atlas.play_anim(anim, true)
	else:
		thing.play(anim)

@onready var res_path := $UILayer/ResPath
@onready var _ui := $UILayer
@onready var cam := $Cam

var focus_point:Vector2 = Vector2.ZERO
func _ready() -> void:
	var temp_stage:Node2D = load("res://game/scenes/stages/stage.tscn").instantiate()
	add_child(temp_stage)

	var el_shad:ShaderMaterial = ShaderMaterial.new()
	el_shad.shader = load('res://game/resources/shaders/selection.gdshader')
	el_shad.set_shader_parameter('show_ants', false)
	el_shad.set_shader_parameter('flash', false)
	el_shad.set_shader_parameter('dots_scale', 0.15)
	el_shad.set_shader_parameter('brightness', 280)

	var temp_bf:Sprite2D = Util.quick_sprite(Vector2(770, 450), 'static_bf')
	temp_bf.material = el_shad
	temp_bf.hide()
	add_child(temp_bf)

	var temp_dad:Sprite2D = Util.quick_sprite(Vector2(100, 100), 'static_dad')
	temp_dad.material = el_shad
	temp_dad.hide()
	add_child(temp_dad)

	$UILayer/BGOptions.get_popup().id_pressed.connect(
		func(id:int):
			var le_window:PopupMenu = $UILayer/BGOptions.get_popup()
			var item_name:String = le_window.get_item_text(id).to_lower().strip_edges()
			le_window.set_item_checked(id, !le_window.is_item_checked(id))

			match item_name:
				'show stage': temp_stage.visible = le_window.is_item_checked(id)
				'bf silhouette': temp_bf.visible = le_window.is_item_checked(id)
				'dad silhouette': temp_dad.visible = le_window.is_item_checked(id)
				'position as opponent':
					var check:bool = le_window.is_item_checked(id)
					character.position = Vector2(100, 100) if check else Vector2(770, 100)
					character.position += Util.array_to_vec(cur_pos_offset)
					shadow.position = character.position
					$Point.position = character.get_cam_pos()
	)

	Game.mouse_visible = true
	Audio.play_music('artisticExpression')

	icon = %Icon # lol

	shadow = Character.new(Vector2.ZERO, 'bf-dead', true)
	add_child(shadow)
	shadow.modulate = Color(0.3, 0.3, 0.3, 0.6)

	character = Character.new(Vector2.ZERO, 'bf-dead', true) # load a random fuckass character
	character.debug = true
	add_child(character)
	change_char('bf') # then load bf so the position isnt fucked

	MAIN('CharacterSelect').get_popup().connect("id_pressed", func(id:int): change_char(char_list[id]))
	MAIN('IconSelect').get_popup().connect("id_pressed", func(id:int): change_icon(icon_list[id]))
	MAIN('Shadow/AnimSelect').get_popup().connect("id_pressed", shadow_anim_change)

	icon.default_scale = 0.7

	MAIN('FacesLeft').toggled.connect(func(togg:bool):
		character.is_player = togg
		$Point.position = character.get_cam_pos()
	)

	var thing_change = func(_val, thing_name:String): # we dont use the '_val' for this
		var new_vals:Array[int]
		new_vals.assign([MAIN(thing_name +'/X').value, MAIN(thing_name +'/Y').value])
		match thing_name:
			'Cam':
				cur_cam_offset = new_vals
				character.focus_offsets = Util.array_to_vec(new_vals)
			'Pos':
				character.position -= Vector2(cur_pos_offset[0], cur_pos_offset[1])
				cur_pos_offset = new_vals
				character.position += Vector2(cur_pos_offset[0], cur_pos_offset[1])
				shadow.position = character.position
		$Point.position = character.get_cam_pos()


	for i in ['Pos', 'Cam']:
		MAIN(i +'/X').connect('value_changed', thing_change.bind(i))
		MAIN(i +'/Y').connect('value_changed', thing_change.bind(i))

	MAIN('Anti').connect('toggled', func(tog:bool):
		character.antialiasing = tog
		shadow.antialiasing = tog
	)
	$UILayer/Reset.pressed.connect(func():
		var heh = cur_char
		cur_char = ''
		change_char(heh)
		_res_path_updated() # call it manually, so it updates
	)
	cam.position = character.get_cam_pos()
	focus_point = cam.position

	update_char_list()

	for i in ResourceLoader.list_directory('res://assets/images/icons'):
		if !i.ends_with('.png'): continue
		i = i.get_basename()
		if !icon_list.has(i):
			icon_list.append(i)
			MAIN('IconSelect').get_popup().add_item(i)

func _process(delta:float) -> void:
	cam.position = focus_point.lerp(cam.position, exp(-delta * 15))
	if MAIN('Cam/Lock').button_pressed:
		cam.position = $Point.position
	backdrop.scale = Vector2.ONE / cam.zoom
	backdrop.position = cam.position

	var sc:float = MAIN('ScaleBox').value
	character.scale = Vector2(sc, sc)
	shadow.scale = character.scale

	DATA('Anim').text = cur_anim
	DATA('Offset').text = str(offsets.get(cur_anim, '[No Offsets]'))
	DATA('Frame').text = 'Frame\n'+ str(character.cur_frame) +' / '+ str(character.get_frame_count(character.get_anim()) - 1)

#var press_time:float = 0.0
func _unhandled_input(event:InputEvent) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and !event.is_released():
		get_viewport().gui_release_focus()
	if get_viewport().gui_get_focus_owner(): return

	if event is InputEventMouse or event is not InputEventKey or event.is_released(): return

	if event.is_action_pressed('back'):
		Game.switch_scene('menus/Main_Menu')

	var ctrl:bool = Input.is_key_pressed(KEY_CTRL)
	var shift:bool = Input.is_key_pressed(KEY_SHIFT)

	var update_anim:bool = false
	var replay:bool = false
	match event.keycode:
		## CAMERA ZOOM
		KEY_U: cam.zoom -= Vector2(0.01, 0.01)
		KEY_O: cam.zoom += Vector2(0.01, 0.01)
		## CAMERA MOVE
		KEY_J: focus_point.x -= 5 * (5 if shift else 1)
		KEY_L: focus_point.x += 5 * (5 if shift else 1)
		KEY_I: focus_point.y -= 5 * (5 if shift else 1)
		KEY_K: focus_point.y += 5 * (5 if shift else 1)

		KEY_W: selected_id = wrapi(selected_id - 1, 0, anim_list.size())
		KEY_S: selected_id = wrapi(selected_id + 1, 0, anim_list.size())
		KEY_Q, KEY_E:
			var thingy = character
			if atlas_char:
				thingy = character.atlas
			thingy.pause()
			character.cur_frame += 1 if event.keycode == KEY_E else -1

		## CHARACTER OFFSETTING
		KEY_LEFT  when offsets.has(cur_anim): offsets[cur_anim][0] -= (1 if !shift else 10); replay = !ctrl
		KEY_RIGHT when offsets.has(cur_anim): offsets[cur_anim][0] += (1 if !shift else 10); replay = !ctrl
		KEY_UP    when offsets.has(cur_anim): offsets[cur_anim][1] -= (1 if !shift else 10); replay = !ctrl
		KEY_DOWN  when offsets.has(cur_anim): offsets[cur_anim][1] += (1 if !shift else 10); replay = !ctrl
		KEY_SPACE: replay = true

	if offsets.has(cur_anim):
		anim_list[selected_id].text = cur_anim +' '+ str(offsets[cur_anim])
		# future me, this is so the offsets dont get reset if you decide to offset and add a new animation after
		char_json.animations[selected_id].offsets = offsets[cur_anim]
		var new_offset:Vector2 = Vector2(offsets[cur_anim][0], offsets[cur_anim][1])
		if atlas_char:
			character.atlas.offset = new_offset
		else:
			character.offset = new_offset
		if replay:
			character.cur_frame = 0
			play_anim(character)

func change_icon(new_icon:String = 'bf') -> void:
	MAIN('IconSelect/CurIconLabel').text = new_icon

	var group:Node2D = $UILayer/IconGroup
	for i in group.get_children():
		if i is Icon: continue
		i.queue_free()

	var frame_secs:Array[ColorRect] = [] # each seperate icon frame bg
	var temp_count:int = 1

	char_json.icon = new_icon
	icon.change_icon(new_icon.strip_edges())
	icon.centered = false # easier to manage like this, position wise
	icon.default_scale *= 0.7
	icon.position = Vector2(10, 600)
	temp_count = icon.hframes
	icon.hframes = 1

	for i:int in temp_count: # for each frame
		var frame_rect := Util.quick_rect(Vector2.ZERO)
		var rect_color:Color = (Color.GREEN if i == 0 else Color.YELLOW) # normal and losing
		if i > 1: rect_color = Color.CYAN # everything else

		frame_rect.color = Color(rect_color, 0.4)
		frame_rect.size = Vector2(icon.width / temp_count, icon.height)
		frame_rect.position = icon.position + Vector2(frame_rect.size.x * i, 0)
		group.add_child(frame_rect)
		group.move_child(frame_rect, 0) # so icon is always on top
		frame_secs.append(frame_rect)

func change_char(new_char:String = 'bf') -> void:
	var new_json = JsonHandler.parse_char(new_char) # hold it until we verify it exists
	if new_json == null or cur_char == new_char: return
	char_json = new_json
	cur_char = new_char
	MAIN('CharName').text = cur_char

	reload_list(char_json.animations)
	_anim_chosen(0)

	change_icon(char_json.icon)

	# update character
	character.position = (Vector2(770, 100) if char_json.facing_left else Vector2(100, 100)) #get_viewport_rect().size / 2.0 - Vector2(300, 450)
	character.is_player = char_json.facing_left
	MAIN('FacesLeft').button_pressed = char_json.facing_left
	MAIN('ScaleBox').value = char_json.scale
	character.load_char(new_char)
	#character.position += Vector2()

	$Point.position = character.get_cam_pos()

	play_anim(character, cur_anim) # play first loaded anim to fix offsets
	if offsets.has(cur_anim):
		character.offset = Vector2(offsets[cur_anim][0], offsets[cur_anim][1])

	cur_cam_offset.assign(char_json.cam_offset)
	cur_pos_offset.assign(char_json.pos_offset)

	MAIN('Anti').button_pressed = char_json.antialiasing

	MAIN('Pos/X').value = int(char_json.pos_offset[0])
	MAIN('Pos/Y').value = int(char_json.pos_offset[1])

	MAIN('Cam/X').value = int(char_json.cam_offset[0])
	MAIN('Cam/Y').value = int(char_json.cam_offset[1])

	#if !MAIN('Cam/Lock').button_pressed:
		#cam.position = character.position + Vector2(character.width / 2.0, character.height / 2.5)
	focus_point = character.get_cam_pos()

	res_path.text = char_json.path
	_res_path_updated() # call manually to update things
	# then update the shadow
	if atlas_char: return
	shadow.copy(character)
	shadow.antialiasing = !character.antialiasing # uhm??
	shadow.frame = shadow.get_frame_count(cur_anim) - 1
	shadow_anim_change(0)

var _last_id:int = -1
func reload_list(anims:Array) -> void:
	Util.remove_all([anim_list], $UILayer/Animations)
	_last_id = ANIM('AllAnims').selected
	ANIM('AllAnims').clear()
	offsets.clear()
	MAIN('Shadow/AnimSelect').get_popup().clear()

	if anims.is_empty():
		var lab:Label = Util.quick_label("NO ANIMATIONS", 20, 3)
		lab.modulate = Color.RED
		lab.position.x += 15
		lab.position.y = 87
		$UILayer/Animations.add_child(lab)
		anim_list.append(lab)
	else:
		for i in anims.size():
			var anim:Dictionary = anims[i]
			offsets[anim.name] = PackedInt64Array(anim.offsets) # curse you floats
			flipped[anim.name] = anim.get('flip_x', false)

			var lab:Label = Util.quick_label("", 17, 3)
			lab.text = anim.name +' '+ str(offsets[anim.name])

			$UILayer/Animations.add_child(lab)
			MAIN('Shadow/AnimSelect').get_popup().add_item(anim.name)
			ANIM('AllAnims').add_item(anim.name)

			anim_list.append(lab)

		selected_id = 0
		anim_list[0].modulate = Color.YELLOW
		ANIM('AllAnims').selected = _last_id

func update_char_list() -> void:
	char_list.clear()
	MAIN('CharacterSelect').get_popup().clear()

	var grab:PackedStringArray = Constants.char_list + ResourceLoader.list_directory('res://assets/data/characters')
	for i:String in grab:
		i = i.replace('.json', '')
		if char_list.has(i): continue
		char_list.append(i)
		MAIN('CharacterSelect').get_popup().add_item(i)

func MAIN(to_get:String): return _ui.get_node('Main/'+ to_get)
func DATA(to_get:String): return _ui.get_node('CurData/'+ to_get)
func ANIM(to_get:String): return _ui.get_node('Anim/'+ to_get)

func new_pressed() -> void:
	MAIN('Shadow/AnimSelect').get_popup().clear()
	MAIN('CharName').text = '[NEW CHARACTER]'
	cur_anim = ''

	char_json.clear()
	offsets.clear()
	reload_list([])
	char_json = UnholyFormat.CHAR_JSON.duplicate(true)
	character.load_char('bf')
	cur_char = 'new_char'

	shadow.copy(character)
	shadow.antialiasing = !character.antialiasing # uhm??
	shadow.frame = shadow.get_frame_count('idle') - 1

func reset_pressed() -> void:
	var prev = cur_char
	cur_char = ''
	change_char(prev)

func save_pressed() -> void:
	var to_check:String = MAIN('CharName').text.strip_edges() # check the char name box
	if to_check.is_empty(): to_check = cur_char # if its empty, just use stored char name

	var save_json:Dictionary = UnholyFormat.CHAR_JSON.duplicate(true)
	for i in char_json.animations:
		var new_anim:Dictionary = UnholyFormat.CHAR_ANIM.duplicate(true)
		new_anim.offsets = PackedInt64Array(offsets[i.name])
		new_anim.name = i.name
		new_anim.framerate = int(i.framerate)
		new_anim.prefix = i.prefix
		new_anim.frames = PackedInt64Array(i.frames)
		new_anim.loop = i.loop
		if i.get('flip_x', false): new_anim.set('flip_x', true)
		else: new_anim.erase('flip_x')
		if i.get('flip_y', false): new_anim.set('flip_y', true)
		else: new_anim.erase('flip_y')
		save_json.animations.append(new_anim)

	save_json.path = res_path.text # and this
	save_json.icon = char_json.icon
	save_json.antialiasing = MAIN('Anti').button_pressed
	save_json.facing_left = MAIN('FacesLeft').button_pressed
	save_json.cam_offset = cur_cam_offset
	save_json.pos_offset = cur_pos_offset
	save_json.scale = MAIN('ScaleBox').value
	#if old_json.has('speaker'):
	#	save_json.speaker = old_json.speaker

	var file:FileAccess = FileAccess.open("res://assets/data/characters/"+ to_check +".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(save_json, '\t', false))
	file.close()
	$UILayer/Notice.text = 'Successfully saved JSON at "../data/characters/%s.json"' % [to_check]
	$UILayer/Notice.modulate.a = 1.0
	Util.quick_tween($UILayer/Notice, 'modulate:a', 0, 0.75).set_delay(1.7)
	if !char_list.has(to_check): update_char_list()

func _res_path_updated(new_path:String = '') -> void: # it doesnt update when set with code, future me
	var show_warn:bool = true
	if new_path.is_empty(): new_path = $UILayer/ResPath.text
	atlas_char = ResourceLoader.exists('res://assets/images/'+ new_path +'/Animation.json')

	ANIM('Prefix').visible = !atlas_char
	ANIM('Symbol').visible = atlas_char
	character.is_atlas = atlas_char
	shadow.visible = !atlas_char #TODO make shadow work with atlases

	if atlas_char:
		show_warn = false
		character.atlas.add_atlas('images/'+ new_path, true)
		clear_fields()

		var butt:OptionButton = ANIM('Symbol')
		butt.clear()
		symbol_list = character.atlas.get_symbol_list()
		for i:StringName in symbol_list: butt.add_item(i)
		butt.selected = -1

	if ResourceLoader.exists('res://assets/images/'+ new_path +'.res'):
		show_warn = false
		symbol_list.clear()
		clear_fields()
		character.sprite_frames = load('res://assets/images/'+ new_path +'.res') # this
		shadow.sprite_frames = character.sprite_frames
		shadow_frame_change(shadow.get_frame_count(shadow.get_anim()) - 1)

	res_path.get_node('Warn').visible = show_warn

func clear_fields() -> void:
	ANIM('AllAnims').selected = -1
	ANIM('Name').text = ''
	ANIM('Prefix').text = ''
	ANIM('Frames').text = ''

func _anim_chosen(index:int) -> void:
	ANIM('AllAnims').selected = index # just in case

	if no_anims: return Alert.make_alert('NO ANIMATIONS!', Alert.WARN)
	var doop:Dictionary = char_json.animations[index]

	ANIM('Name').text = doop.name
	if atlas_char:
		ANIM('Symbol').selected = symbol_list.find(doop.prefix)
	else:
		ANIM('Prefix').text = doop.prefix
	ANIM('Frames').text = Util.array_to_str(doop.frames, ',').replace('.0', '')
	ANIM('Framerate').value = doop.framerate
	ANIM('Loop').button_pressed = doop.loop
	ANIM('Flip/X').button_pressed = doop.get('flip_x', false)
	ANIM('Flip/Y').button_pressed = doop.get('flip_y', false)

func add_anim() -> void:
	get_viewport().gui_release_focus() # make sure you arent focused on anything

	var anim_name:String = ANIM('Name').text.strip_edges()
	if anim_name.is_empty():
		Alert.make_alert('ADD ANIMATION NAME!', Alert.WARN).max_time = 0.7
		return

	var fixed_frames:Array = []
	if !ANIM('Frames').text.is_empty():
		var temp = ANIM('Frames').text.strip_edges()
		if temp.contains('-'):
			temp = temp.split('-')
			fixed_frames = PackedInt64Array(range(int(temp[0]), int(temp[1]) + 1))
			ANIM('Frames').text = Util.array_to_str(fixed_frames, ',')
		else:
			for i:String in temp.split(','):
				fixed_frames.append(int(i))

	var le_prefix:String = symbol_list[ANIM('Symbol').selected] if atlas_char else ANIM('Prefix').text
	for i:Dictionary in char_json.animations:
		if i.name == anim_name: # Animation exists, just update it with new info
			i.prefix = le_prefix #ANIM('Prefix').text
			i.frames = fixed_frames
			i.loop = ANIM('Loop').button_pressed
			i.framerate = ANIM('Framerate').value
			i.flip_x = ANIM('Flip/X').button_pressed
			i.flip_y = ANIM('Flip/Y').button_pressed

			character.add_anim(i.name, i.prefix, i.frames, i.framerate, i.loop)
			if cur_anim == i.name:
				play_anim(character, i.name)
				character.offset = Vector2(offsets[i.name][0], offsets[i.name][1])
			return

	# Animation doesn't exist, make a new one
	var _data := UnholyFormat.CHAR_ANIM.duplicate(true)
	_data.name = anim_name
	_data.prefix = le_prefix #ANIM('Prefix').text
	_data.frames = fixed_frames

	_data.framerate = ANIM('Framerate').value
	_data.loop = ANIM('Loop').button_pressed

	_data.flip_x = ANIM('Flip/X').button_pressed
	_data.flip_y = ANIM('Flip/Y').button_pressed

	char_json.animations.append(_data)

	character.add_anim(anim_name, _data.prefix, fixed_frames, _data.framerate, _data.loop)
	reload_list(char_json.animations)

func remove_anim() -> void:
	var anim_name:String = ANIM('Name').text.strip_edges()
	if no_anims or anim_name.is_empty(): return
	for i in char_json.animations.size():
		var _anim:String = char_json.animations[i].name
		if _anim != anim_name: continue # Not the animation we need, next!

		char_json.animations.remove_at(i)  # Animation exists, remove the fucker
		if ANIM('AllAnims').selected == i:
			ANIM('AllAnims').selected = -1
		reload_list(char_json.animations)
		return

func shadow_anim_change(id:int) -> void:
	if no_anims: return
	var new_anim:String = char_json.animations[id].name
	var frame_lim:int = shadow.get_frame_count(new_anim) - 1
	MAIN('Shadow/Anim').text = new_anim
	play_anim(shadow, new_anim)
	shadow.frame = frame_lim
	shadow.pause()
	MAIN('Shadow/Frame').max_value = frame_lim
	MAIN('Shadow/Frame').value = frame_lim
	shadow.offset = Vector2(offsets[new_anim][0], offsets[new_anim][1])
	shadow.flip_h = flipped.get(new_anim, false)

func shadow_frame_change(value:int) -> void:
	shadow.frame = value
	MAIN('Shadow/Frame/Txt').text = 'Frame: '+ str(value)

func shadow_color_changed(color:Color) -> void:
	shadow.modulate = color
