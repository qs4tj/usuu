extends Node3D
## Art-only shell. Leave collision and gameplay markers in the arena controller.
@export var imported_environment: PackedScene
@export var surface_override: StandardMaterial3D

func mount(generated):
	if not imported_environment: return
	var art = imported_environment.instantiate()
	$Art.add_child(art)
	if surface_override:
		for m in $Art.find_children("*","MeshInstance3D",true,false):
			m.material_override = surface_override
	for n in generated.get_children():
		if n is StaticBody3D: continue
		if n is Node3D: n.hide()
