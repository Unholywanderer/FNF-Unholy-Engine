extends CanvasLayer;

signal countdown_start
signal countdown_tick(tick:int) # 0 = 'three', 1 = 'two', 2 = 'one', 3 = 'go', 4 = song start
signal song_start # technically countdown tick 4 is song start but why would you use that smh

@onready var score_txt:Label = $Score_Txt

@onready var time_circ:Control = $TimeCirc
@onready var rate_txt:Label = $TimeCirc/RateBG/Label

@onready var health_bar:HealthBar = $HealthBar
@onready var icon_p1:Icon = $HealthBar/IconP1
@onready var icon_p2:Icon = $HealthBar/IconP2
@onready var mark:Sprite2D = $HealthBar/Mark
@onready var mark_bg:Sprite2D = $HealthBar/MarkBG
@onready var back:Node2D = $Back

@onready var strum_groups:Dictionary[String, Strumline] = {
	'player': $Strum_Group/Player,
	'opponent': $Strum_Group/Opponent
}

@onready var player_strums:Array[Strum] = strum_groups.player.strums
@onready var opponent_strums:Array[Strum] = strum_groups.opponent.strums
var strums:Array[Strum] = []

var SKIN:SkinLoader = SkinLoader.new()
var cur_skin:String = 'default':
	set(new_style):
		if new_style != cur_skin:
			cur_skin = new_style
			change_skin(new_style)

var total_hit:float = 0.0
var note_percent:float = 0.0
var accuracy:float = -1.0
var hit_count:Dictionary = {'epic': 0, 'sick': 0, 'good': 0, 'bad': 0, 'shit': 0, 'miss': 0}
var grade:String = 'N/A'

var mark_scale:Vector2 = Vector2(0.7, 0.7)
var zoom:float = 1.0:
	set(new_zoom):
		zoom = new_zoom
		scale = Vector2(zoom, zoom)

func _ready():
	strums = opponent_strums + player_strums
	#if Prefs.quants:
	#	for i:Strum in strums: i.toggle_rgb(true)

	var downscroll:bool = Prefs.scroll_type == 'down'

	var player:Strumline = get_group('player')
	var opponent:Strumline = get_group('opponent')
	# i am stupid they are a group i dont have to set the strums position manually just the group y pos
	player.position.y = 560 if downscroll else 55
	opponent.position.y = 560 if downscroll else 55

	player.position.x = (Game.screen[0] / 2.0 + (player.spacing * 2)) - 15
	opponent.position.x = 50 + (opponent.spacing / 2.0)

	var can_center:bool = Prefs.center_strums
	match Prefs.scroll_type:
		'middle':
			can_center = true
			var lol = [180, 90, 270, 0]
			for i in player_strums.size():
				player_strums[i].scroll = lol[i]
		'left', 'right':
			can_center = false
			var scr:Array[int] = [0, 180]
			var x_pos:Array = [Game.screen[0] / 2.0, Game.screen[0] / 2.0]
			if Prefs.scroll_type == 'right':
				scr.reverse()
				x_pos = [Game.screen[0] - 120, 120]
				opponent.modulate = Color(0.2, 0.2, 0.2, 0.4)

			player.position = Vector2(x_pos[0] + 60, 200)
			opponent.position = Vector2(x_pos[1] - 60, 200)

			for i in strums.size():
				strums[i].position = Vector2(0, 110 * strums[i].dir)
				strums[i].scroll = scr[(0 if i > 3 else 1)]

		'split':
			#health_bar.scale.x = 0.8
			for i in strums.size():
				if (strums[i].dir > 1 and i > 3) or (i <= 3 and strums[i].dir < 2):
					strums[i].scroll = -strums[i].scroll
					strums[i].position.y = 560
		'one_line':
			can_center = false
			opponent.hide()

			player.position = Vector2(Game.screen[0] - 60, 200)
			get_parent().spawn_time *= 10
			for i in player.get_strums():
				i.position = Vector2.ZERO #Vector2(0, 110 * i.dir)
				i.scroll = 180

	if can_center:
		time_circ.position.x = 215
		player.position.x = (Game.screen[0] / 2) - 180
		if Prefs.scroll_type == 'middle':
			player.position.y = (Game.screen[1] / 2) - 55

		opponent.modulate.a = 0.4
		opponent.scale = Vector2(0.7, 0.7)
		opponent.z_index = -1
		opponent.position = Vector2(60, 400 if downscroll else 300)

	health_bar.position.x = (Game.screen[0] / 2.0) - health_bar.width / 2.0 # 340
	health_bar.position.y = 85 if downscroll else 630
	health_bar.z_index = -2

	time_circ.visible = Prefs.time_circle
	time_circ.modulate.a = 0
	time_circ.position.y = 570 if downscroll else 55

	score_txt.position.x = (Game.screen[0] / 2) - (score_txt.size[0] / 2)
	if downscroll:
		score_txt.position.y = 130

	mark.texture = SKIN.mark_skin
	mark.scale = SKIN.mark_scale
	mark_bg.scale = mark.scale
	$TimeCirc/Song.text = JsonHandler.SONG.get('song', 'Oops!')

	update_score_txt()

var update_time:bool = false
func _process(delta:float):
	if update_time:
		var time:float = Conductor.song_pos
		var leng:float = Conductor.song_length
		time_circ.value = Util.get_percent(time, leng)
		$TimeCirc/Pos.text = Util.to_time(floor(time)) +' / '+ Util.to_time(leng)

	rate_txt.text = str(Conductor.rate).pad_decimals(2) +'x'
	health_bar.value = lerpf(get_parent().health, health_bar.value, exp(-delta * 8))

	mark.scale = lerp(SKIN.mark_scale, mark.scale, exp(-delta * 10))
	mark_bg.visible = mark.visible
	mark_bg.rotation = mark.rotation

	offset.x = (scale.x - 1.0) * -(Game.screen[0] * 0.5)
	offset.y = (scale.y - 1.0) * -(Game.screen[1] * 0.5)
	await RenderingServer.frame_pre_draw
	mark.position.x = max(613, ((icon_p1 if !health_bar.flipped else icon_p2).position.x) + 100)

func update_score_txt() -> void:
	var data:Array = [roundi(get_parent().get('score')), get_acc(), get_parent().get('misses')]
	var format:String = 'Score: %s / Accuracy: [%s] \\ Misses: %s'
	if data[2] == 0: # no misses
		data = [data[0], data[1]]
		format = 'Score: %s | Accuracy: [%s]'
	score_txt.text = format % data

func get_acc() -> String:
	var new_acc:float = clampf(note_percent / total_hit, 0, 1)
	if is_nan(new_acc): return '?'
	accuracy = Util.round_d(new_acc * 100, 2)
	grade = Util.get_grade(accuracy)
	return str(accuracy).pad_decimals(2) +'% - '+ grade

func get_fc() -> String:
	if hit_count['miss'] == 0: # dumb
		var da_fc:String = 'FC'
		if hit_count['bad'] + hit_count['shit'] == 0:
			if hit_count['epic'] > 0: da_fc = 'EFC'
			if hit_count['sick'] > 0: da_fc = 'SFC'
			if hit_count['good'] > 0: da_fc = 'GFC'
		return da_fc
	if hit_count['miss'] in range(1, 10):
		return 'SDCB'
	return 'Clear'

func reset_stats() -> void:
	grade = 'N/A'
	total_hit = 0
	note_percent = 0
	accuracy = -1
	for i in hit_count.keys():
		hit_count[i] = 0

	update_score_txt()

func add_group(group_name:String, singer:Character = null) -> Strumline: # add a strum group to the ui
	var new_group:Strumline = load('res://game/objects/ui/strumline.tscn').instantiate()
	if singer: new_group.singer = singer
	strum_groups[group_name.to_lower().strip_edges()] = new_group
	$Strum_Group.add_child(new_group)
	return new_group

# get an existing strum group
func get_group(group_name:String) -> Strumline:
	var group = strum_groups.get(group_name.to_lower().strip_edges())
	if group == null:
		print('no group named '+ group_name)
		group = strum_groups.player
	return group

func add_to_strum_group(item:Variant, group:String = 'player') -> void:
	if !is_instance_valid(item): return
	get_group(group).add_child(item)

func add_behind(item) -> void:
	back.add_child(item)
	item.z_index = -1
	#move_child(item, 0) #layering would get fucked

func change_skin(new_skin:String = 'default') -> void: # change style of whole hud, instead of one by one
	SKIN.load_skin(new_skin)

	for i in strum_groups.keys():
		strum_groups[i].skin = SKIN.default_strum_skin

	for note:Note in Game.scene.notes:
		note.load_skin(SKIN.default_strum_skin)

	mark.texture = SKIN.mark_skin
	mark.texture_filter = Util.get_alias(SKIN.antialiased)
	mark_scale = SKIN.mark_scale
	mark.scale = mark_scale

func toggle_objects(vis:bool = true, tween:bool = false, twn_len:float = 0.5) -> void:
	for i in [health_bar, $Strum_Group, $Score_Txt, time_circ]:
		if tween: Util.quick_tween(i, 'modulate:a', 1 if vis else 0, twn_len)
		else: i.visible = vis

@onready var countdown_timer:Timer = $CountdownTimer
var countdown_spr:Array[String] = ['', 'ready', 'set', 'go']
var countdown_snd:Array[String] = ['intro3', 'intro2', 'intro1', 'introGo']

var finished_countdown:bool = false
var skip_countdown:bool = false
var pause_countdown:bool = false

var times_looped:int = -1

func start_countdown(from_beginning:bool = false) -> void:
	if from_beginning:
		countdown_start.emit()
		finished_countdown = false
		Conductor.paused = false
		Conductor.song_pos = -(Conductor.crochet * 5.0)

	if pause_countdown or skip_countdown:
		Conductor.paused = pause_countdown or !skip_countdown
		if skip_countdown: Conductor.song_pos = 0
		return stop_countdown()

	times_looped = -1
	var spr_path:String = 'res://assets/images/skins/'+ cur_skin +'/'
	var tick_time:float = (Conductor.crochet / 1000.0) / Conductor.rate

	countdown_timer.start(tick_time)
	countdown_timer.timeout.connect(func():
		await RenderingServer.frame_post_draw # this is to make sure the icons bop properly
		times_looped += 1
		countdown_tick.emit(times_looped)
		if times_looped >= 4:
			stop_countdown()
			song_start.emit()
			return

		Audio.play_sound(countdown_snd[times_looped], 1, true)
		if !countdown_spr[times_looped].is_empty():
			var spr:Sprite2D = Sprite2D.new()
			spr.texture = load(spr_path + countdown_spr[times_looped] +'.png')
			add_child(spr)
			spr.scale = SKIN.countdown_scale
			spr.texture_filter = Util.get_alias(SKIN.antialiased)
			Util.center_obj(spr)
			if times_looped < 3:
				Util.quick_tween(spr, 'modulate:a', 0, tick_time).finished.connect(spr.queue_free)
			else:
				spr.scale *= Vector2(1.4, 1.4)
				Util.quick_tween(spr, 'scale', SKIN.countdown_scale, tick_time, 'back', 'in')

				Util.quick_tween(spr, 'modulate:a', 0, tick_time * 0.5).set_delay(tick_time).finished.connect(spr.queue_free)
				Util.quick_tween(spr, 'scale', Vector2.ZERO, tick_time * 0.5).set_delay(tick_time)
				Util.quick_tween(spr, 'rotation_degrees', 360, tick_time * 2).set_delay(tick_time)
	)

func stop_countdown() -> void:
	pause_countdown = false
	skip_countdown = false
	finished_countdown = true
	countdown_timer.stop()
