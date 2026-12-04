extends StageBase

var lightning_beat:int = 0
var lighting_offset:int = 8
func song_start():
	lightning_beat = 0

func beat_hit(beat):
	if Util.rand_bool(10) and beat > lightning_beat + lighting_offset:
		strike()

func strike() -> void:
	lightning_beat = cur_beat
	lighting_offset = randi_range(8, 24)

	Audio.play_sound('thunder_'+ str(randi_range(1, 2)))
	$BG.play('strike')
	$BG.frame = 0
	if boyfriend.has_anim('scared'):
		boyfriend.play_anim('scared', true)
		boyfriend.anim_timer = 0.3
	if gf.has_anim('scared'):
		gf.play_anim('scared', true)
		gf.anim_timer = 0.3
	LuaHandler.call_func('stage_event', ['thunder'])
