extends Node

enum Type {
	EMPTY,
	WALL,
	SOURCE,
	TARGET,
	EXPLORED,
	FRONTIER,
	PATH
}

enum Result {
	FOUND,
	NOT_FOUND,
	PROCESSING
}

class Cell:
	var pos: Vector2i = Vector2i.ZERO
	var type: Type = Type.EMPTY
	var parent: int = -1
	
	func _init(position: Vector2i) -> void:
		self.pos = position
