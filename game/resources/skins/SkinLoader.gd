class_name SkinLoader; extends Resource;

var skin_name:String = 'default' # just the current skin as a string
var default_strum_skin:StrumSkin = StrumSkin.new()
var rating_skin:Texture2D = load('res://assets/images/skins/default/ratings.png')
var combo_skin:Texture2D = load('res://assets/images/skins/default/nums.png')
var timing_skin:Texture2D = load('res://assets/images/skins/default/timings.png')
var mark_skin:Texture2D = load('res://assets/images/skins/default/auto.png')

var rating_scale:Vector2 = Vector2(0.7, 0.7)
var combo_scale:Vector2 = Vector2(0.5, 0.5)
var timing_scale:Vector2 = Vector2(0.7, 0.7)
var mark_scale:Vector2 = Vector2(0.4, 0.4)

var cached_note_types:Dictionary = {
	'hurt': preload('res://assets/images/skins/default/notes/hurt/note.res')
}

#var has_countdown:bool = true # it technically checks this automatically, so eh
var countdown_scale:Vector2 = Vector2(1, 1)

var antialiased:bool = true

func _init(to_load:String = '') -> void:
	load_skin(to_load)

func load_skin(new_skin:String = 'default') -> void:
	if new_skin == skin_name: return print('SKIN: "'+ new_skin +'" already loaded!')
	if new_skin.is_empty(): return print('SKIN: No skin to load!')

	var skin_to_check:String = 'assets/data/skins/%s.tres' % [new_skin.strip_edges()]
	if !ResourceLoader.exists('res://'+ skin_to_check):
		printerr('SKIN: "'+ new_skin +'" does not exist!')
		return load_skin(skin_name)

	skin_name = new_skin
	var new_data:SkinData = ResourceLoader.load('res://'+ skin_to_check)
	for field:Dictionary in get_property_list():
		var item:String = field.name
		var got_data:Variant = new_data.get(item)
		if !get(item) or item.contains('script'): continue
		if item.ends_with('_scale'): # the scales are floats, so make them a vector
			got_data = Vector2(got_data, got_data)
		if get(item) == got_data: continue
		set(item, got_data)
