extends Node2D

var credits:Array[Array] = [
	['Main Contributors', 'me me me i worked on this hi helelo!!!'],
	['Unholywanderer04', 'unholy', 'Main Programmer', Color.REBECCA_PURPLE, func(): get_tree().quit()],
	['TheConcealedCow', 'cow', 'Artist, Created assets\n(Event Strum/Note, Notif Icons, etc.)', \
		Color('E0E0E0'), func():
			$cow.visible = true
			$cow.play()],
	['Ashley', 'vi', 'Artist, Created assets\n(Note/Hold Splashes, "Epic!!/Miss" sprites, etc.)', \
		Color.CYAN, func(): pass],

	['Mae', 'mae', 'Shaders, made some sounds,\nand other utilities/scripts', \
		Color('FF3B3B'), func(): OS.shell_open('https://bsky.app/profile/mableyea.bsky.social')],

	['People I Stole From', 'i love stealing code'],
	['Shadow Mario', 'shadow', 'Used chunks of code from Psych and used some spritesheets', \
		Color.DIM_GRAY, func(): OS.shell_open('https://github.com/ShadowMario')],
	['Rudyrue', 'rudy', 'Better Conductor Sync and Note Offset PR\nmy cute and talented friend', \
		Color('75471f'), func(): OS.shell_open('https://bsky.app/profile/rudyrue.bsky.social')],

	['Cherry', 'based', 'GDAnimate, xml to .res Converter, and some other code', \
		Color('FF87B1'), func(): OS.shell_open('https://goddess.nekoweb.org/')],

	['Ralty', 'ralt', 'Some funny credit icons', \
		Color('D2D2D2'), func(): OS.shell_open('https://twitter.com/raltyro')],

	['Zyflx', 'zyflx', 'Used their note handling and some other things', \
		Color('3DC74A'), func(): OS.shell_open('https://www.youtube.com/@Zyflx')],

	['Crowplexus', 'crow', 'Used code from their godot project and some ideas', \
		Color.DARK_RED, func(): OS.shell_open('https://github.com/crowplexus')],

	['Maru', 'maru',  'Spritesheets and also code i think', \
		Color('368AC2'), func(): OS.shell_open('https://www.youtube.com/watch?v=BLqqWorGGz0')],

	['EIRTeam', 'github', 'FFmpeg video support addon',
		Color.DIM_GRAY, func(): OS.shell_open('https://github.com/EIRTeam/EIRTeam.FFmpeg')],

	['Swordcube', 'swordcube', 'RGB Strum Spritesheet',
		Color("99C2FC"), fucking_die],

	['Cracsthor', 'face', 'PhantomMuff font, I\'m sure you know that',
		Color.ORANGE_RED, func(): OS.shell_open('https://gamebanana.com/tools/7763')],

	['Random Fuckheads', 'Who in the world'],
	['Daniel', 'daniel', 'who the FUCK',
		Color('383657'), func(): Prefs.daniel = true],
	['Kelsay', 'kelsey', 'Random!!\n(icon by withbolognese)',
		Color('4A6C96'), func(): OS.shell_open('https://youtu.be/ysCO5pHe6GY')],
	['SPG64', 'SPG64', 'my friend :) :3',
		Color('682A80'), func(): OS.shell_open('https://x.com/SPG642')],
	['Doggo', 'doggo', 'random ass guy',
		Color.HOT_PINK, stupid_fucking_credit_thing],
	['Riconuts', 'riconuts', 'what the hell',
		Color.REBECCA_PURPLE, funny],
	['Mily', 'mily', 'what the what',
		Color('FF7BF2'),
		func():
			Constants.set_temp('flaggy', !Constants.get_temp('flaggy'))
			var can_flag:bool = Constants.get_temp('flaggy')

			if can_flag:
				var flag = AnimatedSprite2D.new()
				flag.sprite_frames = load('res://assets/images/flag.res')
				DebugInfo.add_child(flag)
				flag.play()
				Util.center_obj(flag)
				OS.shell_open('https://x.com/0_milyy')
			else:
				for i in DebugInfo.get_children():
					if i is not AnimatedSprite2D: continue
					i.queue_free()
					break
			],

	['drew me fnf bfs', 'yeaha babye!!'],
	['Ashley', 'puta', 'drew a bf i think idk',
		Color.CYAN, func(): Prefs.femboy = !Prefs.femboy],
	['Moonlight', 'moonlight', 'drew a bf i think idk',
		Color.CYAN, func(): pass],
	['Betty', 'betty', 'madly in love with daniel',
		Color.CYAN, func(): pass],
	['Moro', 'empty', 'something about above average weight female dogs??',
		Color.CYAN, func(): pass],

	['this person did nothing', 'planky'],
	['plank', 'plank',  'made 4 commits',
		Color('943DD6'), func(): OS.shell_open('https://en.wikipedia.org/wiki/Homosexuality')],

	['Funkin\' Crew', 'those people, you know them cmon'],
	['NinjaMuffin99', 'empty', 'You know him'],
	['Phantom Arcade', 'empty', 'That art guy with the animation'],
	['Kawai Sprite', 'empty', 'Music indiviudial i think'],
	['EvilSk8r', 'empty', 'holy arts above'],
	['EliteMasterEric', 'empty', 'You know him also'],
	['Like a lot more'],
]

var quotes:Dictionary = {
	'unholywanderer04': ['wee wee whaha yahoo yippee yay!!', 'i am a femboy!1!', 'guh!!!', 'balls', ':AINT_NO_WAY:',
	'Every single bit of programming in this mod has been implemented via soft-coding in my own personal psych
	 engine fork entitled NightmareVision that I have been developing over the past few years alongside Data5.
	 Working on this mod in my own framework has led to insane developments in said engine and I am absolutely
	 astonished with the strides'],
	'shadow mario': ['WikiHow: How to handle fame'],
	'zyflx': ['i still dont know what i want my quote to be, i have no ideas', 'i  love boobies'],
	'rudyrue': ['i make things !!'],
	'crowplexus': ['Venha pequena fruta, venha comigo', 'Press [ Crow ] to crow', 'sans is at my door'],
	'maru': ['oogie boogie please call my phone number'],
	'betty': ['daniel.........:heart;', 'no me den papita frita no tengo autocontrol'],
	'ashley': ['play beatblock 🎉🎉', 'this is so peam', 'what the hell!! give me wuote ideas\nquote'],
	'theconcealedcow': ['who are you why are you in my house'],
	'mae': ['waiter!, waiter! more shaders please!!'],
	'kelsay': ['Death to Azure Temple Zone.'],
	'spg64': ['unholy made me famous...'],
	'cherry': ['meow'],
	'ralty': ['i like gay furries'],
	'doggo': ['✨ The people are watching you'],
	'riconuts': ['is there space for me or am i too fat 🥺'],
	'swordcube': ['think fast  think stupid'],
	'mily': ['Oi eu sou a Mily', 'Have you seen my engine ViroViroIce and Friday Night Larpin\' !!?']
}

var heading_changes:Array = []
var credit_list:Array[Credit] = []
@onready var cred_desc:Label = $CredDesc # my alphabet isnt good enough for this to work good, so
var cur_select:int = 1 # see if its on 0 it just while loops to death

func _ready():
	DiscordRPC.change_presence('In the Menus', 'Credits')
	$cow.animation_finished.connect(func(): $cow.visible = false)
	for i in credits:
		if i.size() != 2: continue
		heading_changes.append([credits.find(i), i])
		#credits.remove_at(credits.find(i))

	var actual_i:int = 0
	for i in credits:
		var creditee := Credit.new(i, i.size() <= 2)

		creditee.is_menu = true
		creditee.screen_offset = 450
		creditee.spacing = Vector2(100, 200)

		creditee.scroll_dir = Alphabet.Scroll.RIGHT_TO_LEFT
		creditee.alignment = Alphabet.CENTER
		add_child(creditee)
		move_child(creditee, 4)
		creditee.target_y = actual_i
		credit_list.append(creditee)
		actual_i += 1

		if creditee.is_header: continue

		var icon = Icon.new()
		icon.change_icon(creditee.icon, false, true)
		creditee.add_child(icon)
		icon.position = Vector2(creditee.width / 2.0, -(icon.texture.get_height() / 2.0))

	update_selection()

func _process(delta:float) -> void:
	for i in credits.size():
		var item:Credit = credit_list[i]
		var alpha:float = (1.0 if i == cur_select else 1.0 - (abs(item.target_y) / 2.0))
		#if item.is_header: alpha -= 0.15
		item.modulate.a = lerp(alpha, item.modulate.a, exp(-delta * 5))

func _unhandled_key_input(_event:InputEvent) -> void:
	if Input.is_action_just_pressed("accept"):
		credit_list[cur_select].on_press.call()
	if Input.is_action_just_pressed("back"):
		Game.switch_scene('menus/main_menu')

	if Input.is_action_just_pressed('menu_up'): update_selection(-1)
	if Input.is_action_just_pressed('menu_down'): update_selection(1)

var col_tween:Tween
func update_selection(amount:int = 0) -> void:
	if amount != 0: Audio.play_sound('scrollMenu')
	cur_select = wrapi(cur_select + amount, 1, credits.size())
	while credits[cur_select].size() <= 2:
		cur_select = wrapi(cur_select + amount, 1, credits.size())

	var cur_cred:Credit = credit_list[cur_select]

	for i in heading_changes.size():
		if cur_select >= heading_changes[i][0]:
			$Heading.text = heading_changes[i][1][0]
			$HeadingDesc.text = heading_changes[i][1][1]

	cred_desc.text = cur_cred.description
	#cred_desc.color = Color.WHITE

	$Quote.text = '"Thank You!"'
	var quote_check:String = cur_cred.creditee.to_lower()
	if quotes.has(quote_check) and !quotes[quote_check].is_empty():
		$Quote.text = '"'+ quotes[quote_check].pick_random() +'"'

	if col_tween: col_tween.kill()
	col_tween = create_tween()
	col_tween.tween_property($BG, 'modulate', cur_cred.bg_color, 0.5)

	for i in credits.size():
		var item = credit_list[i]
		item.target_y = i - cur_select

func stupid_fucking_credit_thing() -> void: # god why must i be like this
	var dawg = Sprite2D.new()
	Audio.play_sound('howl', 1, false, 'mp3')
	Audio.volume = 0.2
	dawg.texture = Util.load_texture('res://assets/images/silly/awoo.jpg')
	add_child(dawg)
	move_child(dawg, $BG2.get_index() + 1)
	dawg.position = Vector2(900, 400)
	dawg.scale = Vector2(0.7, 0.7)
	dawg.modulate.a = 0
	Util.quick_tween(dawg, 'modulate:a', 1, 2).finished.connect(func():
		Audio.volume = 0.7
		Util.quick_tween(dawg, 'modulate:a', 0, 3).finished.connect(dawg.queue_free)
	)

func fucking_die() -> void:
	for i in randi_range(10, 35):
		await get_tree().create_timer(randf_range(0.3, 2.1), false).timeout
		var kaboo = AnimatedSprite2D.new()
		kaboo.sprite_frames = load('res://assets/images/boom.res')
		add_child(kaboo)
		kaboo.position = Vector2(randf_range(0, Game.screen[0]), randf_range(0, Game.screen[1]))
		kaboo.animation_finished.connect(kaboo.queue_free)
		kaboo.play()
		Audio.play_sound('boom')
		if Util.rand_bool(20): # yes this is a terrible idea, no im not changing it
			OS.shell_open('https://github.com/swordcube')

func funny() -> void:
	for i:Credit in credit_list:
		if i.icon == 'riconuts':
			i.get_child(i.get_child_count() - 1).update_scale = false
			i.get_child(i.get_child_count() - 1).scale.x += 0.1

@warning_ignore("missing_tool")
class Credit extends Alphabet:
	var creditee:String = 'nope'
	var icon:String = 'empty'
	var description:String = ''
	var bg_color:Color = Color.WHITE
	var on_press:Callable = func(): pass

	var is_header:bool = false

	func _init(cred_info:Array = ['nope'], header:bool = false):
		is_header = header
		creditee = cred_info[0]
		var da_size:int = cred_info.size()
		for i in da_size: # thats better i think
			match i:
				1: set('description' if header else 'icon', cred_info[1])
				2: description = cred_info[2]
				3: bg_color = cred_info[3]
				4: on_press = cred_info[4]

		super(creditee)
