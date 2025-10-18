extends Node2D
class_name BFS

@onready var map_node: Map = $".."

var start: int
var end: int
var map: Array[Globals.Cell]

var frontier_queue: Array[int]

func initialize(start_cell: int, end_cell: int, grid: Array[Globals.Cell]) -> void:
	frontier_queue.clear()
	
	start = start_cell
	end = end_cell
	map = grid
	
	frontier_queue.push_back(start)
	

func iterate(steps: int = 1) -> Globals.Result:
	for i in range(steps):
		if frontier_queue.size() > 0:
			var cell_id = frontier_queue.pop_front()
			var cell: Globals.Cell = map[cell_id]
			
			if cell_id == end:
				return Globals.Result.FOUND
			
			if map[cell_id].type != Globals.Type.SOURCE:
				map_node.set_cell(cell_id, Globals.Type.EXPLORED)
			
			for adj_cell_id in map_node.adjacent_cells(cell.pos):
				if map[adj_cell_id].type in [Globals.Type.EMPTY, Globals.Type.TARGET]:
					if map[adj_cell_id].type != Globals.Type.TARGET:
						map_node.set_cell(adj_cell_id, Globals.Type.FRONTIER)
					map[adj_cell_id].parent = cell_id
					frontier_queue.push_back(adj_cell_id)
		else:
			return Globals.Result.NOT_FOUND
	return Globals.Result.PROCESSING
