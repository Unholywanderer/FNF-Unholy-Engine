class_name NoteData; extends Resource;

var raw_data:Array = []
var strum_time:float = 0.0
var must_press:bool = false
var dir:int = 0

var speed:float = 1.0
var type:String = ""

var length:float = 0.0

## The order for the array is [code][strum_time, direction, null, length, must_press, type][/code]
func _init(data:Array = []):
	if data.is_empty(): data = [0, 0, null, 0.0, true, ""]
	raw_data = data
	strum_time = data[0]
	dir = int(data[1]) % 4
	if data[3] is not float: data[3] = 0.0
	length = data[3]
	must_press = data[4]
	type = data[5]
