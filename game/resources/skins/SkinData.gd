class_name SkinData; extends Resource;

## Current Skin's name.
@export var skin_name:String = 'default' # just the current skin as a string
## The default StrumSkin this skin will use if not changed elsewhere
@export var default_strum_skin:StrumSkin = StrumSkin.new()
## Rating texture, is grid based
@export var rating_skin:Texture2D = load('res://assets/images/skins/default/ratings.png')
## Combo nums texture, is grid based
@export var combo_skin:Texture2D = load('res://assets/images/skins/default/nums.png')
## Timing notice texture, grid based
@export var timing_skin:Texture2D = load('res://assets/images/skins/default/timings.png')
## Autoplay icon that shows on the health bar
@export var mark_skin:Texture2D = load('res://assets/images/skins/default/auto.png')

@export_group('Scales')
## Scale of the ratings.
@export_range(0.1, 6) var rating_scale:float = 0.7
## Scale of the combo numbers.
@export_range(0.1, 6) var combo_scale:float = 0.5
## Scale of the timing sprites.
@export_range(0.1, 6) var timing_scale:float = 0.7
## Scale of the autoplay icon.
@export_range(0.1, 6) var mark_scale:float = 0.4

@export_group('Extra')
# If the skin has its own countdown sprites and sounds.
#@export var has_countdown:bool = true
## Scale of the countdown sprites.
@export_range(0.5, 6) var countdown_scale:float = 1.0

## If the skin needs anti-aliasing.
@export var antialiased:bool = true
