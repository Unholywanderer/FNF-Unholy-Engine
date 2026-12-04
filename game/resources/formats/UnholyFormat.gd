class_name UnholyFormat; extends Resource;
## Class that holds the engines custom formats for things

#region Chart Format
## Format for bpm/time changes
const CHANGE_FORMAT = {'time': 0, 'bpm': 100, 'beats': 4, 'steps': 4}

## Format for sections in the chart format (if the converted format has them)
const SECTION_FORMAT = {
	'must_hit': true,
	'gf': false,
	'alt': false,
	'bpm': 100,
	'change_bpm': false,
	'beats': 4
}

## Chart format that most charts will be converted to for use
## Should most likely be converted back to something else once exported or whatever
const CHART = {
	'notes': [], # notes will always be 0-3 for opponent and 4-7 for player
	'events': [],
	'sections': [], # if the song has sections, hold them all here
	'players': ['bf', 'dad', 'gf'],
	'beat_changes': [],
	'speed': 1.0,
	'bpm': 100,
	'song': 'Bopeebo',
	'stage': 'stage',
	'extra_data': {} # things that some chart formats may not share, i dunno if ill use this
}
#endregion

#region Character Json Format
## Default character animation format for the character json.
## [code]flip_x[/code] and [code]flip_y[/code] are optional,
## only added when specified
const CHAR_ANIM = {
	'name': '',
	'prefix': '',
	'offsets': [0, 0],
	'framerate': 24,
	'frames': [],
	'flip_x': false, #optional
	'flip_y': false, #should only be added if it exists
	'loop': false
}

## Default character json format
const CHAR_JSON = {
	'animations': [],
	'path': 'characters/bf/char',
	'death_char': 'bf-dead',
	'icon': 'bf',
	'facing_left': false,
	'antialiasing': true,
	'cam_offset': [0, 0],
	'pos_offset': [0, 0],
	'sing_dur': 4,
	'scale': 1
}
#endregion
