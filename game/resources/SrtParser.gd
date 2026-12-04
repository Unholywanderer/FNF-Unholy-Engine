class_name SRTParser extends Node

# le format
#1
#00:00:13,180 --> 00:00:14,440
#Guess it's time,
#
#2
#00:00:14,450 --> 00:00:17,680
#you better plug in all your nightlights.

## Convert the "00:12:34,567" to a millisecond format, instead of being in seconds.
@export var time_to_milliseconds:bool = true

func parse(path:String) -> Dictionary:
	var parsed_file:Dictionary = {}
	var le_file = FileAccess.get_file_as_string('res://assets/songs/'+ path +'.srt').split('/n', false)

	for i in le_file.size():
		pass
	return parsed_file


func __parse_srt_timestamp(p_timestamp: String) -> float:
	var ts: String = p_timestamp.strip_edges()

	# Find colon positions for optimized parsing
	var first_colon: int = ts.find(":")
	if first_colon < 0:
		return -1.0

	var second_colon: int = ts.find(":", first_colon + 1)
	if second_colon < 0:
		return -1.0

	# Parse hours and minutes
	var hours: float = ts.substr(0, first_colon).to_float()
	var minutes: float = ts.substr(first_colon + 1, second_colon - first_colon - 1).to_float()

	# Parse seconds and milliseconds (SRT uses comma or dot)
	var seconds_part: String = ts.substr(second_colon + 1)
	var dot_pos: int = seconds_part.find(".")
	if dot_pos < 0:
		dot_pos = seconds_part.find(",")

	var seconds: float = 0.0
	var milliseconds: float = 0.0

	if dot_pos >= 0:
		seconds = seconds_part.substr(0, dot_pos).to_float()
		milliseconds = seconds_part.substr(dot_pos + 1).to_float() * 0.001
	else:
		seconds = seconds_part.to_float()

	return hours * 3600.0 + minutes * 60.0 + seconds + milliseconds
