extends Node3D
@export var imported_model:PackedScene
@export var finish:StandardMaterial3D
@export var model_offset := Transform3D.IDENTITY

func mount():
	if not imported_model: return false
	var visual = imported_model.instantiate()
	$Visual.add_child(visual)
	visual.transform = model_offset
	if finish:
		for mesh in $Visual.find_children("*","MeshInstance3D",true,false):
			mesh.material_override = finish
	return true
