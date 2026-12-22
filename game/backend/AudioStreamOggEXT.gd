class_name AudioStreamOggEXT ; extends AudioStreamOggVorbis

const bits = 16

var pcm:PackedVector2Array

var sample_rate:float:
	get():
		return packet_sequence.sampling_rate

var mix_rate:float:
	get():
		return AudioServer.get_mix_rate()

var length:float:
	get():
		return get_length()

var channel_size:int:
	get():
		return 1 if is_monophonic() else 2

func _init(p_path:String = '') -> void:
	if p_path.is_empty(): return
	load_ogg_file(p_path)

func get_pcm():
	pcm.clear()
	var playback := instantiate_playback()
	if playback == null: return
	
	playback.start()
	while true:
		var chunk := playback.mix_audio(1,int(sample_rate)) 
		#its worth noting im pretty sure this second value doesnt matter in this case, 
		#since its just gathering frames until it notices the chunk is empty
		if chunk.is_empty(): break
		pcm.append_array(chunk)
	playback.stop()



func time_to_index(p_time: float) -> int:
	return clampi(int(p_time * mix_rate),0,pcm.size())

func load_ogg_file(p_path:String): 
	var buff = load_from_file(p_path)
	if buff == null: return
	packet_sequence = buff.packet_sequence
	get_pcm()

func load_from_existing(p_stream:AudioStreamOggVorbis):
	if p_stream == null: return
	packet_sequence = p_stream.packet_sequence
	get_pcm()

func assign_from_buffer(p_buffer:Dictionary) -> void:
	packet_sequence = p_buffer.packet ; pcm = p_buffer.pcm

func get_as_buffer() -> Dictionary:
	return {'packet':packet_sequence.duplicate(),'pcm':pcm.duplicate()}
