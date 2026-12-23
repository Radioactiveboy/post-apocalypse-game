class_name DenHollow
extends Stash
## The hollow behind a loose block in the Midnight's wall (DrugDen). Nobody
## would find it: it can't be reached until Halo has told you where it is.

const FLAG := "den_hollow"


func prompt() -> String:
	return super.prompt() if DialogueState.has_flag(FLAG) else ""


func marker_position() -> Vector3:
	return global_position + Vector3(0.0, 0.95, 0.0)
