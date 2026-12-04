class_name StrumSkin; extends Resource;

## The name of the current skin.
@export var skin_name:String = 'default'
var _skin_path:String = 'assets/images/skins/%s/':
	get: return _skin_path % skin_name

## The loaded [SpriteFrames] the strums will use.
@export var strum_frames:SpriteFrames = load('res://'+ _skin_path +'strums.res')

## An array of the loaded note textures (excluding sustains).
@export var note_sprites:Array = [ # notes have to be loaded like this so it works with the rendering
	load('res://'+ _skin_path +'notes/purple.png'),
	load('res://'+ _skin_path +'notes/blue.png'),
	load('res://'+ _skin_path +'notes/green.png'),
	load('res://'+ _skin_path +'notes/red.png'),
]

## How spaced apart the strums will be.
@export var spacing:float = 110.0
## The default scale of the strums and notes.
@export var scale:Vector2 = Vector2(0.7, 0.7)
## If this skin has antialiasing.
@export var antialiased:bool = true
## If this skin uses an RGB shader to be colored.
@export var use_rgb:bool = false

## Load new note sprites that are located in the [param to] skin folder.
func update_note_sprites(to:String = 'default') -> void:
	var load_path:String = 'assets/images/skins/%s/notes/' % to
	if !DirAccess.dir_exists_absolute('res://'+ load_path):
		return print('no le notes at le '+ load_path)
	note_sprites.clear()
	for i in Note.COLORS.size():
		note_sprites.append(load('res://'+ load_path + Note.COLORS[i] +'.png'))

## Returns a new loaded StrumSkin.
static func load_skin(to_load:String) -> StrumSkin:
	return ResourceLoader.load('res://assets/data/skins/strums/%s.tres' % [to_load])

#load('res://'+ _skin_path +'notes/purple_hold.png'), load('res://'+ _skin_path +'notes/purple_end.png')
#load('res://'+ _skin_path +'notes/blue_hold.png'), load('res://'+ _skin_path +'notes/blue_end.png')
#load('res://'+ _skin_path +'notes/green_hold.png'), load('res://'+ _skin_path +'notes/green_end.png')
#load('res://'+ _skin_path +'notes/red_hold.png'), load('res://'+ _skin_path +'notes/red_end.png')
