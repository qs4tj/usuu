extends Node3D
## All effects share the movie clock, including the motion of the cloud surface.
const FIRE = preload("res://src/cinematics/plume.gdshader")
const NOISE = preload("res://art/turbulence.png")
var lobes = []
var materials = []
var rings = []
var fragments = []
var sphere = SphereMesh.new()
var flare

func puff(group:int):
	var n = MeshInstance3D.new()
	n.mesh = sphere
	n.material_override = materials[group]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 6.
	add_child(n)
	lobes.append(n)

func build(forge):
	hide()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 48
	sphere.rings = 28
	for i in 4:
		var m = ShaderMaterial.new()
		m.shader = FIRE
		m.set_shader_parameter("eddies",NOISE)
		m.set_shader_parameter("churn",[1.,.88,.7,.4][i])
		materials.append(m)
	# Central fireball, rolling crown, ascending stem and ground surge.
	puff(0)
	for i in 17: puff(1)
	for i in 10: puff(2)
	for i in 31: puff(3)
	for i in 2:
		var n = MeshInstance3D.new()
		n.mesh = TorusMesh.new()
		n.mesh.inner_radius = .962 if i==0 else .986
		n.mesh.outer_radius = 1.
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		rings.append(n)
	for i in 80:
		var n = forge.part(self,Vector3.ZERO,Vector3.ONE,"ffb630:lit" if i%3 else "ff460d:lit","t")
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fragments.append(n)
	flare = OmniLight3D.new()
	add_child(flare)
	flare.omni_range = 73.
	flare.light_color = Color("ff8b28")
	flare.position.y = 8.

func pose(t:float):
	visible = t>=0.
	if not visible: return
	var growth = 1.-exp(-1.65*t)
	var radius = 1.+growth*10.+t*1.38
	var y = 1.+growth*5.+6.5*t
	var heat = [1.3-.21*t,1.05-.177*t,.94-.151*t,.40-.24*t]
	for i in materials.size():
		materials[i].set_shader_parameter("seconds",t)
		materials[i].set_shader_parameter("heat",heat[i])
	flare.light_energy = 2.+12.*exp(-t*.75)+.3*sin(t*15.)
	lobes[0].position.y = y
	lobes[0].scale = radius*Vector3(1.,.84-.1*growth,1.)
	for i in 17:
		var a = i*TAU/17.+t*.064
		var r = radius*(.75+.1*sin(i*25.))
		var u = t*1.3+i*8.6
		var n = lobes[i+1]
		n.position = Vector3(r*cos(a),y+radius*(.12+.26*sin(u)),r*sin(a))
		n.scale = Vector3(1.,.94,1.)*radius*(.39+.13*sin(i*17.)+.078*cos(u))
		n.rotation = Vector3(0,-a,t*.65)
	for i in 10:
		var h = (i+1)*.09
		var n = lobes[i+18]
		n.position = Vector3(1.2*sin(i*1.7+t),y*h,1.4*cos(i*1.7+t))
		n.scale = Vector3(1.,1.33,1.)*radius*(.3+.13*cos(i+3.*t))
		n.rotation.y = i+t*.32
	var outer = 1.+33.*(1.-exp(-1.4*t))
	for i in 31:
		var a = i*TAU/31.
		var r = outer*(.66+.115*sin(i*16.))
		var n = lobes[i+28]
		n.position = Vector3(r*cos(a),1.+.6*sin(7.*i),r*sin(a))
		n.scale = Vector3(1.,.64,1.)*outer*(.21+.065*cos(i*3.8))
		n.rotation = Vector3(0,-a,-t*.59)
	for i in 2:
		var r = 1.+(38.-6.*i)*t
		rings[i].scale = Vector3(r,38.,r)
		rings[i].position.y = 1.4+1.8*i
		rings[i].material_override.albedo_color = Color(1.,.81,.59,.9*(1.-smoothstep(.65,1.75,t)))
	for i in fragments.size():
		var a = i*2.39996
		var n = fragments[i]
		var velocity = Vector3(sin(a),0,cos(a))*(10.+11.*absf(sin(3.4*i)))+Vector3.UP*(9.+18.*absf(sin(i*12.)))
		n.position = velocity*t+Vector3.DOWN*7.9*t*t
		n.visible = n.position.y>0. and t<2.63
		n.quaternion = Quaternion(Vector3.UP,(velocity+Vector3.DOWN*15.8*t).normalized())
		n.scale = Vector3(.095,.45+absf(sin(14.*i))*2.6,.095)
