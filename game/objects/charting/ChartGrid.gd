## Class that makes a Grid, with marks and resizing, for the chart editor.
class_name ChartGrid; extends Grid;

## The actual grid sprite.
var grid:Sprite2D
var _text:Label
## The center mark on the grid. Will not be added if the grid is too small.
var center:ColorRect
## A node containing every beat marker.
var beat_markers:Node2D
## A node containing every step marker. Is not visible by default.
var step_markers:Node2D
## The section number that shows on the right side of the grid.
var section:int = 0:
	set(sec):
		section = sec
		_text.text = str(sec)

func _init(cell_size:Vector2, grid_size:Vector2, events:bool = false, colors:Array[Color] = []):
	if colors.is_empty():
		colors = [Color(0.30, 0.30, 0.30), Color(0.20, 0.20, 0.20)]
		if events: colors.reverse()

	grid = Sprite2D.new()
	grid.centered = false
	grid.texture = create(cell_size, grid_size, true, colors[0], colors[1])
	add_child(grid)

	step_markers = Node2D.new()
	add_child(step_markers)
	step_markers.hide()

	beat_markers = Node2D.new()
	add_child(beat_markers)

	if !events:
		_text = Util.quick_label('0', 25)
		_text.modulate = Color.LIGHT_GRAY
		add_child(_text)
		_text.position.x = grid_size.x + 10

	if cell_size.x < grid_size.x: # if the grid is 1 cell wide, no need for the center mark
		center = ColorRect.new()
		center.custom_minimum_size = Vector2(1, height)
		center.modulate = Color.BLACK
		center.position = position
		center.position.x += (width / 2.0) #- 1
		add_child(center)

	for i in 2:
		var le_side:ColorRect = ColorRect.new()
		le_side.color = Color.GHOST_WHITE
		le_side.custom_minimum_size = Vector2(1, height)
		add_child(le_side)
		if i == 1: le_side.position.x += width

	update_beat_lines()

## Change the size of the grid. Doesn't update anything else besides the size.
func resize(cell_size:Vector2, grid_size:Vector2) -> void:
	grid.texture = create(cell_size, grid_size, true, color_1, color_2)

## Update the positioning of each beat and step marker according to the parameters.
func update_beat_lines(top:int = 4, bottom:int = 4) -> void:
	Util.remove_all([beat_markers.get_children(), step_markers.get_children()], self)

	for i:int in top * bottom: # ill probably need to change this later
		var new_mark:ColorRect = ColorRect.new()
		new_mark.position = position
		new_mark.custom_minimum_size = Vector2(width, 2)

		if i % top == 0: # beat mark
			new_mark.modulate = Color.RED if i > 0 else Color.AQUA
			new_mark.position.y += int(height / float(top)) * (i / float(top))
			beat_markers.add_child(new_mark)
			continue

		new_mark.custom_minimum_size.x = width - (width / 4.0)
		new_mark.modulate = Color.SKY_BLUE
		new_mark.modulate.a = 0.8
		new_mark.position.x += int(width / 8.0)
		new_mark.position.y += int(height / 16.0) * i
		step_markers.add_child(new_mark)
