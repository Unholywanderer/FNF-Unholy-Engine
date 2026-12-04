extends StageBase
# this shit a lil eyeballed i cant lie

# the order for these is [yunjin, dad, chaewon, eunchae, bf, gf]
var visibles:Array[bool] = [true, false, false, false, false]#, false]
var singables:Array[bool] = [false, false, false, false, false, false]
var sing_peeps:Array[Character] = []

var yunjin:Character
var chaewon:Character
var eunchae:Character

@onready var cutscene_bf:Atlas = $CutsceneBF
@onready var cutscene_gf:Atlas = $CutsceneGF

func post_ready() -> void:
	yunjin = Character.new(Vector2(-695, 150), 'sserafim-yunjin')
	add_child(yunjin)
	Main.characters.append(yunjin)
	yunjin.can_dance = false
	yunjin.play_anim('doorclosed')

	chaewon = Character.new(Vector2(420, -220), 'sserafim-chaewon')
	add_child(chaewon)
	Main.characters.append(chaewon)

	eunchae = Character.new(Vector2(550, 500), 'sserafim-eunchae')
	add_child(eunchae)
	Main.characters.append(eunchae)

	for i in [boyfriend, gf, dad, chaewon, eunchae]:
		i.hide()

	sing_peeps = [yunjin, dad, chaewon, eunchae, boyfriend, gf]
	#Conductor.total_streams = 1
	#Main.events.clear()
	#Main.chart_notes.clear()
	#Main.kill_all_notes()
	#Main.zoom_beat = 0
	#UI.hp = 0.01
	UI.icon_p2.hide()

func countdown_start() -> void:
	cutscene_bf.play()
	cutscene_gf.play()

func song_start() -> void:
	Main.move_cam(true)

func beat_hit(beat:int) -> void:
	pass #UI.icon_p1.scale = Vector2.ONE

func note_added(note:Note) -> void:
	note.unknown = false # fuck you!
	note.no_anim = true

func note_miss(note:Note) -> void:
	for i in singables.size():
		if singables[i]: sing_peeps[i].sing(note.dir, 'miss')

func good_note_hit(note:Note) -> void:
	if note.type.begins_with('sakura'):
		note.alt = note.type.replace('sakura', '')

	for i in singables.size():
		if !singables[i]: continue
		sing_peeps[i].sing(note.dir, (note.alt if i > 3 else ''), !note.is_sustain)

func event_hit(event:EventData) -> void:
	match event.event:
		'sserafimKick':
			if event.values[0].get('final'):
				yunjin.play_anim('kick2', true)
				yunjin.special_anim = true
				Audio.play_sound('sserafim/doorKick2')
				yunjin.can_dance = true
				UI.icon_p2.show()

				#boyfriend.show()
				gf.show()
				cutscene_bf.hide()
				cutscene_gf.hide()
				yunjin.atlas.frame_changed.connect(func():
					if yunjin.cur_frame == 23: $Door.show()
				)
				#yunjin.animation.onFrameChange.add(function(animName:String, frameNumber:Int, index:Int) {
				#  if (frameNumber == 23) getNamedProp('truckDoor').visible = true;
				# });
				#// start the dust clearing
				# startClear();
			else:
				yunjin.play_anim('kick1', true)
				Audio.play_sound('sserafim/doorKick1', 0.3)

		'sserafimSing': singables.assign(event.values[0].get('singing', singables))
		'sserafimShow': visibles.assign(event.values[0].get('visible', visibles)); visibilty_update()

func visibilty_update() -> void:
	for i in visibles.size():
		sing_peeps[i].visible = visibles[i]
