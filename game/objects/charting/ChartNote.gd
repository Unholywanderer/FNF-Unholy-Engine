## A very simple note for the chart editor, without all the other shit
class_name ChartNote; extends Node2D;

static var note_textures:Array[Texture2D] = [
	ResourceLoader.load((Note.default_path % ['default']) +'purple.png'),
	ResourceLoader.load((Note.default_path % ['default']) +'blue.png'),
	ResourceLoader.load((Note.default_path % ['default']) +'green.png'),
	ResourceLoader.load((Note.default_path % ['default']) +'red.png'),
	ResourceLoader.load('res://assets/images/ui/event.png')
]
const COLORS:Array[String] = ['purple', 'blue', 'green', 'red']

var skin:SkinLoader# = (Game.scene.skin if Game.scene.get('skin') != null else SkinLoader.new())
var tex_path:String = 'assets/images/skins/%s/notes/'
var raw_data:Variant = null
var antialiasing:bool = true:
	get: return texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
	set(alias):
		antialiasing = alias
		texture_filter = Util.get_alias(alias)

var width:float = 0.0:
	get:
		if is_sustain:
			return sustain.texture.get_width() * abs(scale.x)
		return 155 * scale.x #RenderingServer.texture_2d_get(note).get_width() * abs(scale.x)
var height:float = 0.0:
	get:
		if is_sustain:
			return sustain.texture.get_height() * abs(scale.y)
		return 155 * scale.y #RenderingServer.texture_2d_get(note).get_height() * abs(scale.y)

var spawned:bool = false
var hitsound:bool = true
var strum_time:float = INF

## The direction the note is, in terms of 0-3
var dir:int:
	set(new_dir):
		dir = new_dir
		if spawned:
			if is_sustain:
				sustain.texture = load(tex_path + COLORS[dir] +'_hold.png')
				end.texture = load(tex_path + COLORS[dir] +'_end.png')
			else:
				RenderingServer.canvas_item_add_texture_rect(
					note, Rect2(0, 0, 155, 155), note_textures[dir]
				)
				#note.texture = note_textures[dir] #load(tex_path + COLORS[dir] +'.png')

## The actual direction the note is, in terms of 0-7
var true_dir:int
## Only used for chart editor. The lane the note will be on, player side is 4-7, opponent is 0-3
var lane:int

var was_hit:bool = false: # for normal notes
	get: return strum_time <= Conductor.song_pos
var hitting:bool = false: # for sustains
	get: return is_sustain and was_hit and strum_time + length > Conductor.song_pos

var must_press:bool = false

var is_sustain:bool = false
var length:float = 0.0
var offset_y:float = 0.0

var type:String = "":
	set(new_type):
		if new_type.is_empty(): return
		if new_type[0] == '0' or ('null' in new_type) or new_type == 'normal': return

		match Note.generalize(new_type.to_lower()):
			'Hurt':
				hitsound = !must_press
				type = 'Hurt'
			_: type = new_type

var note:RID
var sustain:TextureRect
var end:TextureRect
var hold_group:Control

var alpha:float = 1:
	get: return modulate.a
	set(alpha): modulate.a = alpha

var label:Label
var text:String:
	get: return label.text if is_instance_valid(label) else ''
	set(txt):
		if !is_instance_valid(label): return
		label.text = txt

func _init(data = null, _sustain:bool = false):
	if data == null: data = []
	if data is Array: data = NoteData.new(data)
	copy_from(data)
	is_sustain = _sustain

func _ready():
	spawned = true
	tex_path = tex_path % ['default'] #[skin.cur_skin]
	antialiasing = true #skin.antialiased
	position = Vector2(INF, -INF) #you can see it spawn in for a frame or two

	if is_sustain:
		alpha = 0.6
		hold_group = Control.new()
		# stole from fnf raven because i didnt know how "Control"s worked
		hold_group.clip_contents = true

		add_child(hold_group)
		move_child(hold_group, 0)

		end = TextureRect.new()
		end.texture = ResourceLoader.load(tex_path + COLORS[dir] +'_end.png')

		end.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		end.grow_vertical = Control.GROW_DIRECTION_BEGIN

		sustain = TextureRect.new()
		sustain.texture = ResourceLoader.load(tex_path + COLORS[dir] +'_hold.png')

		sustain.set_anchors_preset(Control.PRESET_FULL_RECT)
		sustain.set_anchor_and_offset(SIDE_BOTTOM, 1.0, -end.texture.get_height())
		sustain.grow_vertical = Control.GROW_DIRECTION_BOTH

		for rect:TextureRect in [sustain, end]:
			rect.grow_horizontal = Control.GROW_DIRECTION_BOTH
			hold_group.add_child(rect)

	else:
		var render = RenderingServer
		note = render.canvas_item_create() #= Sprite2D.new()
		render.canvas_item_set_parent(note, get_canvas_item())
		render.canvas_item_add_texture_rect(
			note, Rect2(0, 0, 155, 155), note_textures[dir]
		)
		render.canvas_item_set_transform(note, Transform2D(0, Vector2.ZERO))
		render.canvas_item_set_use_parent_material(note, true)
		if !type.is_empty():
			label = Util.quick_label('', 20, 5)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

			label.scale *= 5
			add_child(label)
			text = type
		#note = Sprite2D.new()
		#note.centered = false
		#note.texture = note_textures[dir] #ResourceLoader.load(tex_path + COLORS[dir] +'.png')

		#add_child(note)
		#label.position -= Vector2(label.size.x * (30 * label.get_total_character_count()), -label.size.y * 1.5)

func _exit_tree() -> void:
	if note: RenderingServer.free_rid(note)

func resize_hold(_update_control:bool = false, to_size:float = 0.0) -> void:
	if !spawned: return
	hold_group.size.y = to_size

func copy_from(item) -> void:
	if (item is not ChartNote) and (item is not NoteData): return
	strum_time = item.strum_time
	dir = item.dir
	length = item.length
	must_press = item.must_press
	if item is not NoteData:
		hitsound = item.hitsound
	type = item.type

func reset_data():
	modulate = Color.WHITE
	strum_time = INF
	dir = 0
	length = 0
	must_press = false
	type = ''
