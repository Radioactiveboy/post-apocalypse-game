class_name NpcInterior
extends Marker3D
## Marks a room off the concourse that townsfolk can walk into, such as a
## shop's lobby. Townsfolk bakes navigation for the box `bounds` and joins it
## to the concourse by a link through the doorway. Add it as a child of the
## shop while it builds, then put spots inside (Townsfolk.add_spot()).

const GROUP := "npc_interior"

## The floor to walk on and the air over it, in the parent's space.
var bounds := AABB()
## Points on the floor either side of the doorway, in the parent's space:
## a good step (a metre or so) clear of the wall.
var outside := Vector3.ZERO
var inside := Vector3.ZERO
## How far the way through keeps off the walls and furniture. Less for a room
## with tight places people do fit through.
var clearance := 0.5


static func add(shop: Node3D, room: AABB, outside_door: Vector3, inside_door: Vector3) -> NpcInterior:
	var interior := NpcInterior.new()
	interior.name = "NpcInterior"
	interior.bounds = room
	interior.outside = outside_door
	interior.inside = inside_door
	interior.add_to_group(GROUP)
	shop.add_child(interior)
	return interior
