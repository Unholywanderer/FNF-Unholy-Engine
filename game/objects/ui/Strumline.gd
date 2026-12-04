class_name Strumline; extends Control;
# DO NOT ADD AS AN OBJECT TO SCENE, NEEDS TO BE INSTANTIATED

@onready var strums:Array[Strum] = [$Left, $Down, $Up, $Right]
var INIT_POS:PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var SPARK = preload('res://game/objects/note/holdnote_splash.tscn')

## Current [StrumSkin] this strumline is using.
@export var skin:StrumSkin = StrumSkin.new():
	set(new_skin):
		if !is_instance_valid(new_skin): return
		for i:Strum in strums:
			i.change_skin(new_skin)
			i.toggle_rgb(new_skin.use_rgb)
		spacing = new_skin.spacing
		skin = new_skin

@export var is_cpu:bool = true:
	set(cpu):
		is_cpu = cpu
		for i:Strum in strums: i.is_player = !cpu

@export var spacing:float = 110.0:
	set(new_space):
		spacing = new_space
		for i:Strum in strums:
			i.position.x = spacing * i.dir

var singer:Character = null
var notes:Array[Note] = []

func _ready():
	for i in 4: # i can NOT be bothered to position these mfs manually
		var cur_strum:Strum = strums[i]
		cur_strum.dir = (i % 4)
		cur_strum.downscroll = Prefs.scroll_type == 'down'

		cur_strum.is_player = !is_cpu
		cur_strum.position.x = spacing * i
		INIT_POS[i] = cur_strum.position

func get_strums() -> Array[Strum]: # technically this is useless because of the strums array
	return [$Left, $Down, $Up, $Right]

func add_strum() -> void:
	pass

func note_hit(note:Note) -> void:
	strum_anim(note.dir, !is_cpu, !note.is_sustain)
	if skin.use_rgb:
		strums[note.dir].copy_rgb(note.material)

	if singer and !note.no_anim:
		match note.type:
			'Hey':
				singer.play_anim('hey', true)
				singer.anim_timer = 0.6
			'ugh', 'hehPrettyGood':
				singer.play_anim(note.type, true)
				singer.special_anim = true
			_:
				singer.sing(note.dir, note.alt, !note.is_sustain)

	if note.is_sustain and Prefs.hold_splash != 'disabled' and !Prefs.behind_strums:
		spawn_hold_splash(strums[note.dir], note)

	var pref:String = Prefs.note_splashes
	var can_splash:bool = (note.rating == 'sick' or note.rating == 'epic')
	if !note.is_sustain and ((pref == 'epics' and note.rating == 'epic') or (pref == 'both' and can_splash)):
		spawn_splash(strums[note.dir])

func note_miss(note:Note) -> void:
	if !singer: return
	singer.sing(note.dir, 'miss')
	if note.length > 0:
		singer.anim_timer = 0.5 + (note.length / Conductor.step_crochet * 0.16)

var cur_sparks:Array = [null, null, null, null]
func _process(_delta:float) -> void:
	if is_cpu: return
	for i in cur_sparks.size():
		var is_holding:bool = Input.is_action_pressed('note_'+ ['left', 'down', 'up', 'right'][i])
		var spark = cur_sparks[i]
		if !is_holding and is_instance_valid(spark) and !spark.animation.ends_with('splash'):
			if spark.anim_time <= Note.min_len:
				spark.anim_time = 0
				continue
			spark.queue_free()
			#cur_sparks[i] = null

var total_splash:Array[AnimatedSprite2D] = []
func spawn_splash(strum:Strum) -> void:
	var new_splash:NoteSplash
	if total_splash.size() >= 8: # recycle
		new_splash = total_splash.pop_front()
		new_splash.update_splash(strum)
		move_child(new_splash, 8)
		total_splash.append(new_splash)
		#total_splash[0].animation_finished.emit()
		return

	new_splash = NoteSplash.new(strum)
	new_splash.animation_finished.connect(func():
		total_splash.remove_at(total_splash.find(new_splash))
		remove_child(new_splash)
		new_splash.queue_free()
	)

	add_child(new_splash)
	#move_child(new_splash, 4)
	total_splash.append(new_splash)

func spawn_hold_splash(strum:Strum, note:Note) -> void:
	if cur_sparks[strum.dir] and !cur_sparks[strum.dir].animation.ends_with('splash'):
		return
	var spark:AnimatedSprite2D = SPARK.instantiate()
	spark.strum = strum
	spark.z_index = 1

	spark.player = note.must_press
	spark.anim_time = note.length / 1000.0 #+= get_process_delta_time()
	add_child(spark)
	cur_sparks[strum.dir] = spark

func strum_anim(dir:int = 0, player:bool = false, force:bool = true) -> void:
	var strum:Strum = strums[dir]

	if force or strum.anim_timer <= 0:
		strum.play_anim('confirm', true)
		strum.anim_timer = Conductor.step_crochet / 1000.0

	if !player:
		strum.reset_timer = min(Conductor.step_crochet * 1.25 / 1000.0, 0.15)
