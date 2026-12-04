@tool
## A [Sprite2D] that has helpers to allow for easier tiling and scrolling for backdrops
class_name BackdropSprite extends Sprite2D
enum TYPE {NORMAL, MIRRORED}

## If the sprite should scroll and such.
@export var enabled:bool = true

@export var width:float = 0.0:
	set(w):
		if texture == null: return
		var size_use:float = w if abs(w) > 0 else texture.get_size().x
		region_rect.size.x = size_use
		width = w

@export var height:float = 0.0:
	set(h):
		if texture == null: return
		var size_use:float = h if abs(h) > 0 else texture.get_size().y
		region_rect.size.y = size_use
		height = h

## Directions the sprite will scroll on.
@export var scroll_direction:Vector2 = Vector2.ZERO

func _enter_tree() -> void:
	region_enabled = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _process(delta:float) -> void:
	if enabled:
		var scroll_diff:Vector2 = scroll_direction * delta
		# prevent the numbers from getting infinitely high for no reason
		region_rect.position.x = wrapf(region_rect.position.x + scroll_diff.x, 0, region_rect.size.x)
		region_rect.position.y = wrapf(region_rect.position.y + scroll_diff.y, 0, region_rect.size.y)
