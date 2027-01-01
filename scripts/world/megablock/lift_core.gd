class_name LiftCore
extends RefCounted
## Where the block's three passenger lifts go, on every floor: straight up from
## the lift hall on the ground floor (LiftHall), where they've stopped. Floor 2
## has the bay in front of them (LiftBay), and other floors should leave SPACE
## clear for theirs. The cargo lift (CargoLift) is a shaft of its own, from the
## hall to Dagbore's bonded store above the ceiling, and goes nowhere else.
##
## In the north side's frame (frame()): +Z leads away from the atrium.

const SIDE := 2
## Shaft centres along X: lift 1 is toward +X, on the left as you face them.
const ACROSS: Array[float] = [4.5, 0.0, -4.5]
## Each shaft with its surround, and the doorway in it.
const WIDTH := 3.2
const DOORWAY := 2.2
const DOOR_HEIGHT := 2.4
## The fronts of the shafts, and how far back they go.
const FRONT_Z := 44.4
const DEPTH := 3.0
## The stencil paint on and round them.
const YELLOW := Color(0.62, 0.47, 0.12)
## The lobby in front of them (x, z).
const LOBBY := Rect2(-6.4, 41.4, 13.0, 3.0)
## Lobby and shafts: nothing else should be built here on any floor.
const SPACE := Rect2(-6.6, 41.4, 13.2, 6.2)


## The north side's frame at the height of a floor.
static func frame(floor_y: float) -> Transform3D:
	return Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, floor_y, 0.0))
