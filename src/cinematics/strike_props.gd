extends Node3D
## Temporary geometry lives in the same world as the match.
const IRON = "686765:steel"
const DARK = "282c32:steel"
const GOLD = "e79a1f:steel"
const RED = "f42708:lit"
var button
var glove
var leaves = []
var bomb
var beacon
var trail = []

func build(g,id):
	var m = g.models
	var base = m.pivot(self,Vector3(0,1.21,-20.35))
	m.part(base,Vector3(0,0,-.13),Vector3(.77,.365,.28),DARK,"r")
	m.part(base,Vector3.ZERO,Vector3(.73,.33,.026),IRON,"r")
	for s in [-1,1]:
		for j in [-1,1]:
			m.part(base,Vector3(s*.327,j*.129,.019),Vector3(.022,.012,.022),DARK,"c",Vector3(90,0,0))
		for i in 3:
			m.part(base,Vector3((.181+i*.047)*s,0,.014),Vector3(.024,.175,.009),GOLD,"b",Vector3(0,0,-23))
	m.part(base,Vector3(0,0,.023),Vector3(.267,.062,.267),DARK,"c",Vector3(90,0,0))
	m.part(base,Vector3(0,0,.044),Vector3(.22,.053,.22),GOLD,"c",Vector3(90,0,0))
	button = m.pivot(base)
	m.part(button,Vector3.ZERO,Vector3(.168,.068,.168),RED,"c",Vector3(90,0,0))
	m.part(button,Vector3(0,0,.032),Vector3(.16,.025,.16),RED,"o")
	glove = m.pivot(base)
	var hand = m.kit(glove,"TriggerGlove",id)
	hand.rotation.x = -PI*.5
	hand.position = Vector3(-.028,-.072,.022)
	m.kit(glove,"Fore",id).position.y = .263
	m.kit(glove,"Cuff",id).rotation.x = -PI*.5
	beacon = g.lamp(Vector3(.49,1.88,-19.42),"ff2911",1.3,3.)
	for s in [-1,1]:
		var leaf = m.pivot(self,Vector3(0,1.5,-15.17))
		leaves.append(leaf)
		m.part(leaf,Vector3.ZERO,Vector3(1.52,3.03,.24),IRON,"r")
		m.part(leaf,Vector3(0,0,-.12),Vector3(1.31,2.78,.074),DARK,"r")
		for row in 3:
			m.part(leaf,Vector3(.01,row*.84-.84,-.155),Vector3(1.09,.74,.052),"454b50:steel","r")
		for j in 12:
			m.part(leaf,Vector3(-s*.642,j*.217-1.19,-.174),Vector3(.172,.123,.02),GOLD,"b",Vector3(0,0,21*s))
		m.part(leaf,Vector3(-s*.445,0,-.19),Vector3(.06,1.8,.032),RED)
		m.batch(leaf)
		g.lamp(Vector3(s*1.63,2.56,-16.16),"ff3c1b",2.4,4.)
		g.lamp(Vector3(s*1.47,2.58,-13.3),"ff4f19",1.3,3.)
	bomb = m.pivot(self)
	m.part(bomb,Vector3.ZERO,Vector3(1.52,3.6,1.52),DARK,"c")
	m.part(bomb,Vector3(0,-1.74,0),Vector3(1.52,2.09,1.52),"323738:steel","o")
	m.part(bomb,Vector3(0,2.,0),Vector3(1.51,1.23,1.51),IRON,"t")
	for y in [-1.76,-1.49,1.31,1.59]:
		m.part(bomb,Vector3(0,y,0),Vector3(1.566,.157,1.566),GOLD,"c")
	for j in 4:
		var axis = m.pivot(bomb,Vector3.ZERO,Vector3(0,j*90,0))
		m.part(axis,Vector3(.82,1.92,0),Vector3(1.48,1.27,.088),DARK,"r",Vector3(0,0,33))
		m.part(axis,Vector3(.74,-.27,0),Vector3(.09,.87,.16),RED)
		m.part(axis,Vector3(1.24,2.27,0),Vector3(.13,1.2,.13),IRON)
	m.part(bomb,Vector3(0,2.73,0),Vector3(1.17,.2,1.17),"ffb431:lit","c")
	for i in 26:
		var n = m.part(bomb,Vector3.ZERO,Vector3.ONE,IRON,"o")
		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(.28,.265,.25,.75*(1.-float(i)/26.))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override = mat
		trail.append(n)

func close_gate(g,t):
	var slide = smoothstep(3.33,4.,t)
	g.arena.gate.position.y = lerpf(4.6,1.5,slide)
	for i in 2: leaves[i].position.x = (i*2-1)*lerpf(2.42,.75,slide)
	beacon.light_energy = 1.4+1.2*sin(13.*t) if t<4.3 else .2
	var press = smoothstep(.12,.54,t)
	button.position.z = .132-.055*press
	glove.quaternion = Quaternion(Vector3.UP,Vector3(.59,-.33,.735).normalized())
	glove.position = Vector3(.315-.234*press,-.214+.169*press,.456-.234*press)
	glove.visible = t<.96

func fall(t,impact):
	bomb.visible = t>=5.38 and t<impact
	if not bomb.visible: return
	var u = clampf((t-5.38)/(impact-5.38),0.,1.)
	var distance = 1.-.51*u-.49*u*u
	bomb.position = Vector3(8.*distance,2.12+44.*distance,-6.9+6.*distance)
	bomb.quaternion = Quaternion(Vector3.UP,Vector3(8,44,6).normalized())*Quaternion(Vector3.UP,t*1.75)
	for i in trail.size():
		var q = fposmod(i+t*13.,26.)
		var n = trail[i]
		n.position = Vector3(.27*sin(i*7.),3.1+q*.81,.28*cos(i*3.))
		n.scale = Vector3.ONE*(.84+q*.074+.12*sin(i*53.))
		n.material_override.albedo_color.a = .67*(1.-q/26.)
