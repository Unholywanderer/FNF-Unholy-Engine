extends StageBase

func post_ready() -> void:
	var rands:Array = Util.only_get('images/logos', 'png') + Util.only_get('images/logos', 'jpg')
	$Logo/Sprite.texture = load('res://assets/images/logos/'+ rands.pick_random())

	$BG/Color.color = Color.BLACK
	var lol = ShaderMaterial.new()
	lol.shader = load('res://game/resources/shaders/invert.gdshader')
	$Logo/Sprite.material = lol
