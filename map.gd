extends Node2D
class_name Map

@export var cell_size: int = 16
@export var anim_speed :float = 500
@export var mov_dir: Array[Vector2]

@onready var h_split_container: HSplitContainer = $"../.."
@onready var grid_size_slider: HSlider = $"../../PanelContainer2/MarginContainer/VBoxContainer/grid_size_hbox/MarginContainer2/grid_size_slider"
@onready var bfs: BFS = $BFS
@onready var play: Button = $"../../PanelContainer2/MarginContainer/VBoxContainer/HBoxContainer2/Play"
@onready var pause: Button = $"../../PanelContainer2/MarginContainer/VBoxContainer/HBoxContainer2/Pause"
@onready var restart: Button = $"../../PanelContainer2/MarginContainer/VBoxContainer/HBoxContainer2/Restart"
@onready var start_button: Button = $"../../PanelContainer2/MarginContainer/VBoxContainer/HBoxContainer/Start_Button"
@onready var stop_button: Button = $"../../PanelContainer2/MarginContainer/VBoxContainer/HBoxContainer/Stop_Button"

enum Mode {
	NONE,
	DRAWING,
	MOVING_SOURCE,
	MOVING_TARGET,
	DRAGGING,
	SEARCHING
}

enum Secondary_Mode {
	NONE,
	PAUSED,
	SEARCH_FINISHED
}

var map_image: Image
var map_texture: ImageTexture
var paint_batch: Array[int]

var map: Array[Globals.Cell] = []
var window_size : Vector2i
var start_pos : Vector2
var world_size: Vector2i
var num_of_cells: Vector2i

var hovered_cell: Vector2
var initial_cell: int
var target_cell: int

var map_tr_pos: Vector2
var map_br_pos: Vector2
var map_bl_pos: Vector2

var mode: Mode = Mode.NONE
var secondary_mode: Secondary_Mode = Secondary_Mode.NONE
var is_redraw: bool = false
var last_mouse_pos: Vector2
var last_hovered_cell = Vector2.INF

func _ready() -> void:
	mov_dir = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	
	h_split_container.clamp_split_offset()
	initialize()
	grid_size_slider.value = cell_size

func initialize() -> void:
	map.clear()
	paint_batch.clear()
	
	window_size = Vector2i(h_split_container.split_offset ,get_window().size.y)
	start_pos = Vector2(20, 20)
	world_size = window_size - Vector2i(40, 40)
	num_of_cells = round(world_size / float(cell_size))
	world_size = num_of_cells * cell_size
	
	map_image = Image.create_empty(world_size.x, world_size.y, false, Image.FORMAT_RGBA8)
	map_image.fill(Color.WHITE)
	map_texture = ImageTexture.create_from_image(map_image)
	
	map_tr_pos = Vector2(world_size.x + start_pos.x, start_pos.y)
	map_br_pos = Vector2(world_size) + start_pos
	map_bl_pos = Vector2(start_pos.x, world_size.y + start_pos.y)
	
	for y in range(num_of_cells.y):
		for x in range(num_of_cells.x):
			map.append(Globals.Cell.new(Vector2i(x, y)))
			set_cell(Vector2i(x, y), Globals.Type.EMPTY)
	
	initial_cell = set_cell((num_of_cells / 2) - Vector2i(1, 1), Globals.Type.SOURCE)
	target_cell = set_cell((num_of_cells / 2) + Vector2i(1, 1), Globals.Type.TARGET)
	
	last_mouse_pos = get_global_mouse_position()

func paint_cell(cell_pos: Vector2i, color: Color) -> void:
	var px = int(cell_pos.x * cell_size)
	var py = int(cell_pos.y * cell_size)
	map_image.fill_rect(Rect2i(px + 1, py + 1, cell_size - 2, cell_size -2), color)

func redraw() -> void:
	is_redraw = true

func adjacent_cells(cell_pos: Vector2) -> Array[int]:
	var adj_cells: Array[int] = []
	for dir in mov_dir:
		var new_cell = cell_pos + dir
		
		if new_cell.x < 0 || new_cell.y < 0 || new_cell.x >= num_of_cells.x || new_cell.y >= num_of_cells.y:
			continue
		
		var id: int = new_cell.x + (new_cell.y * num_of_cells.x)
		if map[id].type == Globals.Type.WALL:
			continue
		adj_cells.push_back(id)
	return adj_cells

func get_mouse_cell() -> Vector2:
	var mouse_position = get_global_mouse_position()
	var cell = floor((mouse_position - start_pos) / cell_size)
	if cell.x >= 0 && cell.y >= 0 && cell.x < num_of_cells.x && cell.y < num_of_cells.y:
		return cell
	return Vector2.INF

func get_cell_color(type: Globals.Type) -> Color:
	var color: Color
	match type:
		Globals.Type.EMPTY:
			color = Color('#c8c7b3')
		Globals.Type.WALL:
			color = Color('#47474b')
		Globals.Type.SOURCE:
			color = Color('#25cb24')
		Globals.Type.TARGET:
			color = Color('#fb4226')
		Globals.Type.EXPLORED:
			color = Color('#a09f90')
		Globals.Type.FRONTIER:
			color = Color('#bfd7ee')
		Globals.Type.PATH:
			color = Color.PURPLE
	return color

func cell_to_id(cell: Vector2i) -> int:
	return cell.x + (cell.y * num_of_cells.x)

func set_cell(param, type: Globals.Type, only_empty: bool = false) -> int:
	var id: int
	if param is Vector2 || param is Vector2i:
		id = cell_to_id(param)
	else:
		id = param
	
	if only_empty:
		if map[id].type == Globals.Type.EMPTY:
			map[id].type = type
			paint_batch.append(id)
	else: 
		map[id].type = type
		paint_batch.append(id)
	return id

func bresenham_line(start: Vector2, end: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var x0 = int(start.x)
	var y0 = int(start.y)
	var x1 = int(end.x)
	var y1 = int(end.y)
	
	var dx = abs(x1 - x0)
	var dy = abs(y1 - y0)
	var sx = 1 if x0 < x1 else -1
	var sy = 1 if y0 < y1 else -1
	var err = dx - dy
	
	while true:
		points.append(Vector2(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2 = 2 * err
		if e2 > -dy:
			err -= dy
			x0 += sx
		if e2 < dx:
			err += dx
			y0 += sy
	return points

func clear() -> void:
	for i in range(map.size()):
			if map[i].type in [Globals.Type.EXPLORED, Globals.Type.FRONTIER, Globals.Type.PATH]:
				set_cell(i, Globals.Type.EMPTY)

func start_search() -> void:
	if initial_cell != null && target_cell != null && map != null:
		clear()
		bfs.initialize(initial_cell, target_cell, map)
		mode = Mode.SEARCHING
		
		play.disabled = true
		start_button.disabled = true

func pause_search() -> void:
	if mode == Mode.SEARCHING:
		secondary_mode = Secondary_Mode.PAUSED
		mode = Mode.NONE
	elif secondary_mode == Secondary_Mode.PAUSED:
		mode = Mode.SEARCHING
		secondary_mode = Secondary_Mode.NONE

func stop_search() -> void:
	mode = Mode.NONE
	secondary_mode = Secondary_Mode.SEARCH_FINISHED
	
	play.disabled = false
	start_button.disabled = false

func form_path() -> void:
	var cell_id: int = map[target_cell].parent
	while (cell_id != initial_cell):
		set_cell(cell_id, Globals.Type.PATH)
		cell_id = map[cell_id].parent

func _input(event: InputEvent) -> void:
	match mode:
		Mode.DRAGGING:
			hovered_cell = Vector2.INF
			initial_cell = -1
			target_cell = -1
			return
		Mode.SEARCHING:
			hovered_cell = Vector2.INF
			return
	
	if event is InputEventMouseMotion:
		var cell = get_mouse_cell()
		if cell != Vector2.INF:
			hovered_cell = cell
			
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mode = Mode.DRAWING
			else:
				mode = Mode.NONE
	elif event is InputEventKey:
		if event.is_action("initial_cell"):
			if event.pressed:
				mode = Mode.MOVING_SOURCE
			else:
				mode = Mode.NONE
		elif event.is_action("target_cell"):
			if event.pressed:
				mode = Mode.MOVING_TARGET
			else:
				mode = Mode.NONE

func _process(_delta: float) -> void:
	#print(Engine.get_frames_per_second())
	
	if mode == Mode.SEARCHING:
		var result = bfs.iterate()
		if result == Globals.Result.FOUND:
			form_path()
			stop_search()
		elif result == Globals.Result.NOT_FOUND:
			stop_search()
	elif mode in [Mode.MOVING_SOURCE, Mode.MOVING_TARGET]:
		var mouse_cell = get_mouse_cell()
		if mouse_cell != Vector2.INF:
			var cell = cell_to_id(mouse_cell)
			if map[cell].type == Globals.Type.EMPTY:
				if mode == Mode.MOVING_SOURCE:
					set_cell(initial_cell, Globals.Type.EMPTY)
					initial_cell = set_cell(mouse_cell, Globals.Type.SOURCE)
				else:
					set_cell(target_cell, Globals.Type.EMPTY)
					target_cell = set_cell(mouse_cell, Globals.Type.TARGET)
	elif mode == Mode.DRAWING:
		var start_cell = ((last_mouse_pos - start_pos) / cell_size).floor()
		var end_cell = ((get_global_mouse_position() - start_pos) / cell_size).floor()
		
		for cell in bresenham_line(start_cell, end_cell):
			if cell.x >= 0 && cell.y >= 0 && cell.x <= num_of_cells.x - 1 && cell.y <= num_of_cells.y - 1:
				set_cell(cell, Globals.Type.WALL, true)
	
	if mode in [Mode.DRAWING, Mode.MOVING_SOURCE, Mode.MOVING_TARGET]:
		if secondary_mode == Secondary_Mode.SEARCH_FINISHED:
			clear()
			secondary_mode = Secondary_Mode.NONE
	
	if paint_batch.size() > 0:
		for id in paint_batch:
			paint_cell(map[id].pos, get_cell_color(map[id].type))
		paint_batch.clear()
		redraw()
	
	if is_redraw:
		map_texture.update(map_image)
		is_redraw = false
		
	last_mouse_pos = get_global_mouse_position()
	
	if hovered_cell != Vector2.INF:
		if hovered_cell != last_hovered_cell:
			last_hovered_cell = hovered_cell
			queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, window_size), Color('#dcdcdc'))
	draw_texture_rect(map_texture, Rect2(start_pos, world_size), false)
	
	draw_line(start_pos, map_tr_pos, Color.WHITE, 2)
	draw_line(map_tr_pos, map_br_pos, Color.WHITE, 2)
	draw_line(map_br_pos, map_bl_pos,Color.WHITE, 2)
	draw_line(map_bl_pos, start_pos,Color.WHITE, 2)

	var rect = Rect2(start_pos + hovered_cell * cell_size + Vector2(1, 1),
					 Vector2(cell_size - 2, cell_size - 2))
	draw_rect(rect, Color(1, 1, 1, 0.25))

func _on_h_split_container_drag_ended() -> void:
	initialize()
	redraw()
	mode = Mode.NONE


func _on_h_split_container_drag_started() -> void:
	mode = Mode.DRAGGING


func _on_grid_size_slider_value_changed(value: float) -> void:
	cell_size = int(value)
	initialize()
	redraw()


func _on_start_button_pressed() -> void:
	start_search()


func _on_stop_button_pressed() -> void:
	stop_search()


func _on_play_pressed() -> void:
	start_search()


func _on_pause_pressed() -> void:
	pause_search()


func _on_restart_pressed() -> void:
	start_search()
