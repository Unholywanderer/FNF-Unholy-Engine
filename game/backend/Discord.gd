extends Node2D

const INFO = [
	{id = 1225971084998737952, l_img = 'deedee_phantonm', l_txt = 'out here unholy-ing baby'},
	{id = 1227081103932657664, l_img = 'daniel', l_txt = 'I LOVE DANIEL'}
]

var _last_activity:DiscordActivity
var current_data:Dictionary
var client := DiscordClient.new()
var assets := DiscordActivityAssets.new()
var global_time:int:
	get: return int(Time.get_unix_time_from_system() * 1000.0)

var initalized:bool = false
var discord_exists:bool:
	get: return client.get_status() == DiscordClientStatus.READY

var can_rpc:bool:
	get: return Prefs.allow_rpc #and discord_exists

var last_presence:Array[String] = ['Nutthin', 'Check it'] # hold the actual presence text, so it can swap
func init_discord() -> void:
	if initalized or !can_rpc: return
	print('Initializing Discord...')

	current_data = INFO[int(Prefs.daniel)]
	client.set_application_id(current_data.id)

	var activity := DiscordActivity.new()
	activity.set_type(DiscordActivityTypes.PLAYING)

	var timestamps := DiscordActivityTimestamps.new() # resets every change, mmm
	timestamps.set_start(global_time)
	activity.set_timestamps(timestamps)

	assets.set_large_image(current_data.l_img)
	assets.set_large_text(current_data.l_txt)
	assets.set_large_url("https://github.com/Unholywanderer/FNF-Unholy-Engine")
	#assets.set_small_image("happy-face")
	#assets.set_small_text("Happy face")
	#assets.set_invite_cover_image("thumbnail")
	activity.set_assets(assets)

	client.update_rich_presence(activity, _on_presence_update)

	_last_activity = activity
	initalized = true
	print('Discord Initialized')

var _retry_timer:Timer
var _times_retried:float = 0
var _did_it_once:bool = false
func _on_presence_update(result:DiscordClientResult) -> void:
	if result.successful() or !can_rpc or _times_retried >= 10:
		if _times_retried >= 10 and _times_retried != INF:
			print('Alright fuck it')
			_times_retried = INF # fuck yes bro
		if _retry_timer: _retry_timer.queue_free()
		return

	print('Oops, no discord!')
	_did_it_once = true

	if !_retry_timer:
		_retry_timer = Timer.new()
		add_child(_retry_timer)
		_retry_timer.timeout.connect(func():
			print('Trying again...')
			_times_retried += 1
			_did_it_once = false
			change_presence(last_presence[0], last_presence[1])
		)

	_retry_timer.start(2) # discord isnt open so lets just retry in a bit


func clear() -> void:
	pass
	#if !discord_exists: return
	#initalized = false
	#DiscordRPC.clear(true) # it takes a bit for it to actually stop showing

func update(update_id:bool = false, disable:bool = false) -> void:
	if disable:
		print('Turning off RPC')
		client.clear_rich_presence()
		initalized = false
		return

	if update_id:
		if !initalized: return init_discord()
		current_data = INFO[int(Prefs.daniel)]

	client.set_application_id(current_data.id)

	var activity := DiscordActivity.new()
	activity.set_type(DiscordActivityTypes.PLAYING)
	activity.set_details(last_presence[0])
	activity.set_state(last_presence[1])

	var timestamps := DiscordActivityTimestamps.new() # resets every change, mmm
	timestamps.start()
	activity.set_timestamps(timestamps)
	assets.set_large_image(current_data.l_img)
	assets.set_large_text(current_data.l_txt)
	activity.set_assets(assets)

	client.update_rich_presence(activity, _on_presence_update)
	_last_activity = activity
	print('Updated RPC')

func _process(_delta):
	Discord.run_callbacks()

func change_presence(main:String = 'Nutthin', sub:String = 'Check it') -> void:
	last_presence = [main, sub]
	if !can_rpc: return

	_last_activity.set_details(main)
	_last_activity.set_state(sub)
	#var timestamps := DiscordActivityTimestamps.new()
	#timestamps.set_start(global_time)
	#_last_activity.set_timestamps(timestamps)
	client.update_rich_presence(_last_activity, _on_presence_update)
	#DiscordRPC.details = 'I LOVE DANIEL' if Prefs.daniel else main
	#DiscordRPC.state = 'I LOVE DANIEL' if Prefs.daniel else sub
	#if can_rpc: DiscordRPC.refresh()

func update_timestamp(decrease:bool = false, time:int = 0) -> void:
	var timestamps := DiscordActivityTimestamps.new()
	timestamps.start()
	if decrease:
		timestamps.set_end(time)
	else:
		timestamps.set_start(time)
	_last_activity.set_timestamps(timestamps)
	client.update_rich_presence(_last_activity, _on_presence_update)
