class_name Inventory
extends RefCounted
## A simple stack-per-item inventory: item id -> count.

signal changed

var _counts := {}


func add(id: String, amount: int = 1) -> void:
	_counts[id] = count(id) + amount
	changed.emit()


func remove(id: String, amount: int = 1) -> bool:
	if count(id) < amount:
		return false
	_counts[id] = count(id) - amount
	if _counts[id] == 0:
		_counts.erase(id)
	changed.emit()
	return true


func count(id: String) -> int:
	return _counts.get(id, 0)


func ids() -> Array:
	return _counts.keys()


func clear() -> void:
	_counts.clear()
	changed.emit()
