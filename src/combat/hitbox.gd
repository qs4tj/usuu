extends Area3D
class_name UnitHitbox

var unit: CharacterBody3D
var is_head := false

func bind(actor:CharacterBody3D,head:bool):
	unit = actor
	is_head = head
	name = "head_hitbox" if head else "body_hitbox"
	collision_layer = 8<<actor.team
	collision_mask = 0
	monitoring = false
	var shape = CollisionShape3D.new()
	if head:
		shape.shape = SphereShape3D.new()
		shape.shape.radius = .154
		position = Vector3(0,-.004,-.018)
	else:
		shape.shape = CapsuleShape3D.new()
		shape.shape.height = 1.49
		shape.shape.radius = .321
		position = Vector3.UP*.745
	add_child(shape)
