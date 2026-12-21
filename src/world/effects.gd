extends RefCounted
var prints = []
var cursor = 0
var g
var flakes

func setup(game):
	g = game
	if g.active_map()==0:
		for i in 80:
			var n = g.models.part(g.world,Vector3.ZERO,Vector3(.128,.006,.287),"526578:snow","s")
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.hide()
			prints.append(n)

func step(a):
	if prints.is_empty() or not a.is_on_floor() or a.position.y>.09 or a.velocity.length()<1.3: return
	if absf(a.position.x)>16. and absf(a.position.x)<24. and absf(a.position.z+4)<4: return
	if a.position.z< -14 and absf(a.position.x)<7.: return
	if a.footprint>0: return
	a.footprint = .23
	var p = prints[cursor]
	p.position = a.position+a.basis.x*(.12 if sin(a.walk)>0 else -.12)
	p.position.y = .014
	p.rotation.y = a.rotation.y+.11*sin(a.walk)
	p.show()
	cursor = (cursor+1)%prints.size()

func spray(p,axis,hot=false):
	if g.fx.size()>70: return
	var f = CPUParticles3D.new()
	g.world.add_child(f)
	f.position = p
	f.direction = axis
	f.gravity = Vector3.DOWN*(6. if hot else .36)
	f.lifetime = .34 if hot else .5
	f.spread = 53.
	f.amount = 11 if hot else 7
	f.explosiveness = 1.
	f.one_shot = true
	f.initial_velocity_min = 1.7 if hot else .27
	f.initial_velocity_max = 4.7 if hot else 1.14
	f.mesh = g.models.shapes["o"]
	f.material_override = g.models.mat("ff981c:lit" if hot else "897f71")
	f.scale_amount_min = .01 if hot else .027
	f.scale_amount_max = .041 if hot else .089
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.emitting = true
	g.fx.append([f,.55])
