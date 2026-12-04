## Class that only holds constant and static variables
## No need to .new() anything
@abstract class_name Constants; extends Resource;

## Default order for character dropdowns
const char_list:PackedStringArray = [
	#Boyfriend variants
	'bf', 'bf-dark', 'bf-car', 'bf-christmas', 'bf-pixel', 'bf-holding-gf', 'bf-pixel-opponent',
	# GF variants
	'gf', 'gf-dark', 'gf-car', 'gf-christmas', 'gf-pixel', 'gf-tankmen',
	# Pico variants
	'pico', 'pico-dark', 'pico-christmas', 'pico-pixel',
	# Nene variants
	'nene', 'nene-dark', 'nene-christmas', 'nene-pixel',
	# Assorted Opponents
	'dad', 'spooky', 'monster', 'mom', 'mom-car',
	'parents-christmas', 'monster-christmas',
	'senpai', 'senpai-angry', 'spirit', 'tankman', 'darnell'
]

## Base week order
const week_list:PackedStringArray = [
	'test',
	'tutorial', 'week1', 'week2', 'week3', 'week4', 'week5', 'week6', 'week7',
	'weekend1', 'week-spag'
]

## Base stage order
const stage_list:PackedStringArray = [
	# Regular
	'stage', 'spooky', 'philly', 'limo', 'mall', 'mall-evil', 'school', 'school-evil', 'tank',
	# Weekend
	'philly-streets', 'philly-blazin',
	# Erect/Pico Mixes
	'stage-erect', 'spooky-erect', 'philly-erect', 'limo-erect', 'mall-erect', 'school-erect', 'tank-erect',
	'philly-streets-erect'
]

## Default note/strum color order
const colors:Array[String] = ['purple', 'blue', 'green', 'red']
## Default note/strum direction order
const directions:Array[String] = ['left', 'down', 'up', 'right']
## RGB shader for notes. I do it like this so i dont have to make multiple
const rgb_shader:Shader = preload('res://game/resources/shaders/RGB.gdshader')

## Default strum rgb colors
static var normal_colors:Array[Array] = [
	[Color('C24B99'), Color('FFFFFF'), Color('3C1F56')],
	[Color('00FFFF'), Color('FFFFFF'), Color('1542B7')],
	[Color('12FA05'), Color('FFFFFF'), Color('0A4447')],
	[Color('F9393F'), Color('FFFFFF'), Color('651038')]
]

## Note quant rgb colors.
static var quant_colors:Dictionary[int, Array] = { # this is static so it can be changed since thats funny
	4  : [Color('ff0000'), Color.WHITE, Color('7f0000')],
	8  : [Color('0000ff'), Color.WHITE, Color("000080")],
	12 : [Color("800080"), Color.WHITE, Color("400040")],
	16 : [Color('00ff00'), Color.WHITE, Color("008000")],
	20 : [Color("e60062"), Color.WHITE, Color("a90046")],
	24 : [Color("ffbfc9"), Color.WHITE, Color("805e80")],
	32 : [Color('ffff00'), Color.WHITE, Color("808000")],
	48 : [Color('00ffff'), Color.WHITE, Color("008080")],
	64 : [Color("00c400"), Color.WHITE, Color("006100")],
	192: [Color("bc7cf3"), Color.WHITE, Color("8959b3")],
}

static var _temp_flags:Dictionary[String, Variant] = {}

## Add/set a temporary constant that won't reset until you close the game.
static func set_temp(var_name:String, val:Variant = null) -> void:
	_temp_flags.set(var_name, val)

## Returns an added constant's variable. Returns [code]false[/code] by default.
static func get_temp(var_name:String) -> Variant:
	return _temp_flags.get(var_name, false)
