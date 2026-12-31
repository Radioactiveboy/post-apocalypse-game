class_name LiftCore
extends RefCounted
## Where the block's three lifts go, on every floor: straight up from the
## shafts welded shut in the ground floor's north lobby (SealedLifts). There
## are no lifts yet. Floor 2 has the bay in front of them (LiftBay), and
## other floors should leave SPACE clear for theirs.
##
## In the north side's frame (frame()): +Z leads away from the atrium.

const SIDE := 2
## Shaft centres along X, the same as on the ground floor.
const ACROSS: Array[float] = SealedLifts.ACROSS
## Each shaft with its surround, and the doorway in it.
const WIDTH := SealedLifts.WIDTH
const DOORWAY := 2.2
const DOOR_HEIGHT := 2.4
## The fronts of the shafts, and how far back they go.
const FRONT_Z := 44.4
const DEPTH := 3.0
## The lobby in front of them (x, z).
const LOBBY := Rect2(-6.4, 41.4, 13.0, 3.0)
## Lobby and shafts: nothing else should be built here on any floor.
const SPACE := Rect2(-6.6, 41.4, 13.2, 6.2)


## The north side's frame at the height of a floor.
static func frame(floor_y: float) -> Transform3D:
	return Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, floor_y, 0.0))
