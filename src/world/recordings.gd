extends "res://src/forge.gd"
## All markers use the same world coordinates as the arena. No collision layer or input is consumed.
var markers := {}
var trophies
var retry_at := 0.0

func setup(parent, map_index, ledger):
	trophies = ledger
	for id in trophies.LOGS:
		var entry = trophies.LOGS[id]
		if entry[0] != map_index or trophies.earned.has(id): continue
		var base = pivot(parent,entry[1])
		base.name = id
		var video = entry[3]=="VIDEO"
		var glow = "ffb220:lit" if video else "2beacf:lit"
		var ring = TorusMesh.new()
		ring.inner_radius = .51
		ring.outer_radius = .56
		var halo = MeshInstance3D.new()
		halo.mesh = ring
		halo.material_override = mat(glow)
		base.add_child(halo)
		halo.position.y = .08
		var tape = pivot(base,Vector3.UP)
		part(tape,Vector3.ZERO,Vector3(.66,.41,.14),"111726:steel","r")
		for side in [-1,1]:
			var face = pivot(tape,Vector3(0,0,.074*side),Vector3(0,90-90*side,0))
			part(face,Vector3.ZERO,Vector3(.57,.31,.02),glow,"r")
			part(face,Vector3(0,-.015,.016),Vector3(.49,.18,.02),"141924","r")
			if video:
				for j in range(-2,3):
					part(face,Vector3(.11*j,.115,.017),Vector3(.054,.034,.01),"141924")
				for j in 4:
					part(face,Vector3(j*.025-.04,-.015,.03),Vector3(.026,.14-j*.035,.014),glow)
			else:
				for j in [-1,1]:
					part(face,Vector3(.137*j,-.015,.03),Vector3(.13,.012,.13),glow,"c",Vector3(90,0,0))
					part(face,Vector3(.137*j,-.015,.04),Vector3(.062,.015,.062),"121319","c",Vector3(90,0,0))
		var label = Label3D.new()
		label.font = preload("res://art/Rajdhani-Bold.ttf")
		label.position.y = 1.72
		label.text = "DR. SAMI   /   "+id.right(2)+"\n"+entry[3]
		label.font_size = 46
		label.outline_size = 11
		label.pixel_size = .004
		label.modulate = Color(glow.left(6))
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end = 19
		base.add_child(label)
		markers[id] = [base,tape]

func update(elapsed, views):
	for id in markers.keys():
		var base = markers[id][0]
		var tape = markers[id][1]
		tape.position.y = 1.07 + .09*sin(3*elapsed+base.position.x)
		tape.rotation.y = 1.7*elapsed
		if elapsed < retry_at: continue
		for view in views:
			var actor = view.actor
			if not actor.human or actor.hp<=0: continue
			var offset = actor.global_position-base.global_position
			if absf(offset.y)>.85 or Vector2(offset.x,offset.z).length_squared()>1.45*1.45: continue
			var ray = PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,tape.global_position,1)
			if not actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
			if trophies.award(id,actor):
				markers.erase(id)
				base.hide()
				base.queue_free()
			else: retry_at = elapsed+2.0
			break
