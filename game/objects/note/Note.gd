class_name Note; extends Node2D;

const COLORS:PackedStringArray = ['purple', 'blue', 'green', 'red']
const default_path:String = 'assets/images/skins/%s/notes/'

var skin:StrumSkin = StrumSkin.new()
var tex_path:String = default_path
var antialiasing:bool = true:
	get: return texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
	set(alias): texture_filter = Util.get_alias(alias)

var width:float = 0.0:
	get: return (hold_group.size if is_sustain else Util.get_tex_size(skin.note_sprites[dir])).x * abs(scale.x)
var height:float = 0.0:
	get: return (hold_group.size if is_sustain else Util.get_tex_size(skin.note_sprites[dir])).y * abs(scale.y)

var spawned:bool = false
var strum_time:float:
	get: return raw_time + Prefs.offset

var raw_time:float
var dir:int = 0

var hit_mod:Dictionary = {early = 1.0, late = 1.0}
var must_press:bool = false
var speed:float = 1.0:
	set(new_speed):
		speed = new_speed
		if is_sustain: resize_hold()
var velocity:float = 1.0

var alt:String = ""
var gf:bool = false
var no_anim:bool = false
var unknown:bool = false
var type:String = "":
	set(new_type):
		if new_type.is_empty(): return
		if new_type[0] == '0' or ('null' in new_type) or new_type == 'normal': return

		type = generalize(new_type)
		if type.begins_with('weekend-1'): return
		match type:
			'Hey': pass
			'Alt': alt = '-alt'
			'Censor': alt = '-censor'
			'No Anim': no_anim = true
			'GF': gf = true
			'Hurt':
				should_hit = false
				hit_mod.early = 0.3
				hit_mod.late = 0.3
				if is_sustain:
					modulate = Color.BLACK
				else:
					tex_path = default_path + 'hurt/note'
			'ugh', 'hehPrettyGood': pass
			_: unknown = true

## If the note should actually be hit. Used for hurt notes
var should_hit:bool = true
var can_hit:bool:
	get:
		if !must_press: return false
		if is_sustain: return strum_time <= Conductor.song_pos and !dropped
		return (strum_time > Conductor.song_pos - (Prefs.safe_zone * hit_mod.late) and \
		 strum_time < Conductor.song_pos + (Prefs.safe_zone * hit_mod.early))

var rating:String = ''
var was_good_hit:bool = false:
	get: return is_sustain and roundi(visual_len) <= min_len

## Get if the note is above the time limit. Used for note deletion.
var should_die:bool:
	get: return strum_time + (length if is_sustain else 0.0) < (Conductor.song_pos - (300.0 / speed))

var parent:Note = null
var is_sustain:bool = false
var length:float = 0.0 # the full length of the note, will not change
var visual_len:float = 0.0 # the length of the note, decreases when held

static var min_len:float = 25.0 # before a sustain is counted as "hit"
var holding:bool = false
var drop_time:float = 0.0
var dropped:bool = false:
	set(drop):
		if drop == dropped: return
		dropped = drop
		modulate = Color.DIM_GRAY if drop else Color.WHITE
		alpha = 0.6 if drop else 1.0

var note
var sustain:TextureRect
var end:TextureRect
var hold_group:Control
var shader:ShaderMaterial:
	get: return material #hold_group.material if is_sustain else RenderingServer.material note.material

var alpha:float = 1.0:
	get: return modulate.a
	set(alpha): modulate.a = alpha

func _init(data = null, sustain_note:bool = false) -> void:
	if data == null: data = NoteData.new()
	is_sustain = (sustain_note and data is Note)
	copy_from(data)
	if is_sustain:
		visual_len = length

var _rgb:ShaderMaterial
func _ready() -> void:
	spawned = true
	var can_quant:bool = false# (tex_path == default_path) and skin.use_rgb
	#if Prefs.quants and can_quant: tex_path += '/quant/'
	tex_path = tex_path % [skin.skin_name]
	antialiasing = skin.antialiased
	position = Vector2(INF, -INF) #you can see it spawn in for a frame or two
	scale = skin.scale

	if is_sustain:
		alpha = 0.6
		#scale.y = 0.7
		# stole from fnf raven because i didnt know how "Control"s worked
		hold_group = Control.new()
		hold_group.clip_contents = true
		hold_group.use_parent_material = true
		#hold_group.scale = Vector2.ONE / scale

		add_child(hold_group)
		move_child(hold_group, 0)
		var hold_path:String = tex_path + COLORS[dir] +'_'
		if ResourceLoader.exists(tex_path +'hold.png'): # only a 'hold.png' instead of 4
			hold_path = tex_path

		end = TextureRect.new()
		end.texture = load(hold_path +'end.png')
		end.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)

		sustain = TextureRect.new()
		sustain.texture = load(hold_path +'hold.png')
		sustain.set_anchors_preset(Control.PRESET_FULL_RECT)
		sustain.set_anchor_and_offset(SIDE_BOTTOM, 1.0, -end.texture.get_height() + 1.0)

		for rect:TextureRect in [sustain, end]:
			rect.stretch_mode = TextureRect.STRETCH_TILE
			rect.grow_horizontal = Control.GROW_DIRECTION_BOTH
			rect.grow_vertical = Control.GROW_DIRECTION_BEGIN
			rect.use_parent_material = true
			hold_group.add_child(rect)

		resize_hold(true)
		if Prefs.behind_strums: hold_group.z_index = -1
	else:
		if ResourceLoader.exists(tex_path +'.res'):
			note = AnimatedSprite2D.new()
			note.sprite_frames = ResourceLoader.load(tex_path +'.res') #skin.cached_note_types['hurt']
			if note.sprite_frames.has_animation(COLORS[dir]):
				note.animation = COLORS[dir]
			note.play(note.animation)
			add_child(note)
		else:
			var t_size := Util.get_tex_size(skin.note_sprites[dir])
			var render = RenderingServer
			note = render.canvas_item_create()
			render.canvas_item_set_parent(note, get_canvas_item())

			render.canvas_item_add_texture_rect(
				note, Rect2(-(t_size.x / 2.0), -(t_size.y / 2.0), t_size.x, t_size.y), skin.note_sprites[dir]
			)
			render.canvas_item_set_transform(note, Transform2D(0, Vector2.ZERO))
			render.canvas_item_set_default_texture_filter(note, Util.get_rid_alias(antialiasing))
			render.canvas_item_set_use_parent_material(note, true)

		if unknown:
			modulate = Color.GRAY
			var lol := Sprite2D.new()
			lol.texture = load("res://assets/images/ui/question.png")
			lol.scale = Vector2(0.7, 0.7)
			if scale.x > 0.7:
				lol.scale /= scale
			add_child(lol)
			lol.z_index = 3

	if can_quant or skin.use_rgb:
		_rgb = ShaderMaterial.new()
		_rgb.shader = Constants.rgb_shader
		var colors:Array = Util.get_strum_color(dir)
		if can_quant: colors = Util.get_quant_color(Conductor.get_beat_at(strum_time))
		_rgb.set_shader_parameter('red', colors[0])
		_rgb.set_shader_parameter('green', colors[1])
		_rgb.set_shader_parameter('blue', colors[2])
		_rgb.set_shader_parameter('mult', 1.0)
		material = _rgb
		#if !is_sustain:
		#	note.rotation_degrees = [0, -90, 90, 180][dir]
		#	note.material = _quant
		#else:
		#	hold_group.material = _quant

func _exit_tree() -> void:
	if note is RID: RenderingServer.free_rid(note)

func _process(delta:float) -> void:
	if is_sustain and strum_time <= Conductor.song_pos:
		if !holding: drop_time += delta

		if (holding or (!must_press and should_hit)): #end piece kinda fucks off a bit every now and then
			drop_time = 0
			holding = true
			visual_len = max((strum_time + length) - Conductor.song_pos, 0)
			resize_hold()

func follow_song_pos(strum:Strum) -> void:
	var pos:float = -(0.45 * ((Conductor.song_pos - strum_time) * velocity) * speed)
	position.x = strum.position.x + (pos * cos(strum.scroll * PI / 180.0))
	position.y = strum.position.y + (pos * sin(strum.scroll * PI / 180.0))
	rotation = (deg_to_rad(strum.scroll - 90.0) if sustain else 0.0) + strum.rotation
	if is_sustain and holding:
		position = strum.position

func load_skin(new_skin:StrumSkin) -> void:
	if !is_instance_valid(new_skin): return
	skin = new_skin
	tex_path = tex_path % [skin.skin_name]
	antialiasing = skin.antialiased
	scale = skin.scale
	if !spawned: return
	# update the sprites then
	if is_sustain:
		var hold_path:String = tex_path + COLORS[dir] +'_'
		if ResourceLoader.exists(tex_path +'hold.png'): # only a 'hold.png' instead of 4
			hold_path = tex_path
		end.texture = load(hold_path +'end.png')
		sustain.texture = load(hold_path +'hold.png')
	else:
		var t_size := Util.get_tex_size(skin.note_sprites[dir])
		RenderingServer.canvas_item_add_texture_rect(
			note, Rect2(-(t_size.x / 2.0), -(t_size.y / 2.0), t_size.x, t_size.y), skin.note_sprites[dir]
		)


func resize_hold(update_control:bool = false) -> void:
	if !spawned or !is_sustain: return
	hold_group.size.y = ((visual_len * 0.63) * speed)
	var rounded_scale:float = Util.round_d(skin.scale.y, 1)
	if rounded_scale > 0.7:
		hold_group.size.y /= (rounded_scale + (rounded_scale / 2.0))

	if update_control:
		sustain.set_anchor_and_offset(SIDE_BOTTOM, 1.0, -end.texture.get_height() + 1.0)
		hold_group.size.x = maxf(end.texture.get_width(), sustain.texture.get_width())
		var x_off:float = (hold_group.size.x / 1.2)
		if skin.scale.x > 0.7: # i dunno i hate pixel sustains
			x_off = (hold_group.size.x * 3.5)
			hold_group.offset_transform_enabled = true
			hold_group.offset_transform_position.x = -0.5
		hold_group.position.x = (width / 2.0) - x_off

func copy_from(item) -> void:
	if (item is not Note) and (item is not NoteData): return
	if (item is Note):
		raw_time = item.raw_time
		if is_sustain: parent = item
	else:
		raw_time = item.strum_time

	dir = item.dir
	length = item.length
	must_press = item.must_press
	type = item.type

static func generalize(t:String) -> String:
	match t.to_lower().strip_edges():
		'alt animation', 'true', 'mom': return 'Alt'
		'censor': return 'Censor'
		'no animation', 'noanim': return 'No Anim'
		'gf sing': return 'GF'
		'hurt note', '3.0': return 'Hurt'
		'hey!', 'hey': return 'Hey'
	return t
