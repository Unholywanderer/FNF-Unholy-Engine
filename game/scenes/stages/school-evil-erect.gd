extends StageBase

func post_ready() -> void:
	var dropper := ShaderMaterial.new()
	dropper.shader = load("res://game/resources/shaders/dropshadow.gdshader")

	dropper.set_shader_parameter('hue', -28)
	dropper.set_shader_parameter('saturation', 31) # these are
	dropper.set_shader_parameter('contrast', -20) # swapped because ha
	dropper.set_shader_parameter('brightness', -66)

	dropper.set_shader_parameter('ang', 120)
	dropper.set_shader_parameter('dist', 4)
	dropper.set_shader_parameter('pixelPerfectFix', true)
	dropper.set_shader_parameter('dropColor', Color(0.33, 0.11, 0.29))

	# speed, freq, amplitude

	"""
	wiggleBack = new WiggleEffectRuntime(2 * 0.8, 4 * 0.4, 0.011, WiggleEffectType.DREAMY);
    wiggleSchool = new WiggleEffectRuntime(2, 4, 0.017, WiggleEffectType.DREAMY);
    wiggleSpike = new WiggleEffectRuntime(2, 4, 0.01, WiggleEffectType.DREAMY);
    wiggleGround = new WiggleEffectRuntime(2, 4, 0.007, WiggleEffectType.DREAMY);

    getNamedProp('school').shader = wiggleSchool;
    getNamedProp('evilstreet').shader = wiggleGround;
    getNamedProp('backspikes').shader = wiggleBack;
    getNamedProp('backspike').shader = wiggleSpike;
	"""
	for i in Main.characters:
		i.material = dropper

	"""
	dropShadow.hue.value = [-28];
	dropShadow.saturation.value = [-20];
	dropShadow.contrast.value = [31];
	dropShadow.brightness.value = [-66];
	dropShadow.ang.value = [120];
	dropShadow.dist.value = [4];
	dropShadow.AA_STAGES.value = [0];
	dropShadow.dropColor.value = [82 / 255, 29 / 255, 75 / 255];
	if (char == gf) {
		dropShadow.hue.value = [-28];
		dropShadow.saturation.value = [-20];
		dropShadow.contrast.value = [11];
		dropShadow.brightness.value = [-42];
		dropShadow.ang.value = [90];
	} else if(char == dad) {
		dropShadow.ang.value = [105];
		dropShadow.str.value = [0.34];
		dropShadow.dist.value = [3];
	}
	"""
