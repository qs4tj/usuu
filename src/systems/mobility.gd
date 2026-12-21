extends RefCounted
## Keep the visual rig, eye height and both collision volumes in sync.
func posture(a,lower):
	if a.low==lower: return
	if not lower and a.test_move(a.global_transform,Vector3.UP*.59): return
	a.low = lower
	a.hull.shape.height = 1.31 if lower else 1.9
	a.hull.position.y = a.hull.shape.height*.5
	var body = a.body_box.get_child(0)
	body.shape.height = .99 if lower else 1.49
	a.body_box.position.y = body.shape.height*.5

func duck(a):
	if not a.is_on_floor() or a.vault>0 or a.slide>0 or a.hacking: return
	if a.sprinting and a.velocity.length()>4. and a.slide_wait<=0:
		a.slide = .68
		a.slide_wait = 1.65
		a.glide = Vector3(a.velocity.x,0,a.velocity.z).normalized()
		a.sprinting = false
		a.game.audio("gravel",a.eye(),-10)
		posture(a,true)
	else:
		posture(a,not a.low)
		a.sprinting = false

func jump(a):
	if not a.is_on_floor() or a.vault>0 or a.hacking: return
	a.slide = 0.
	posture(a,false)
	if a.low: return
	var front = -a.basis.z
	var start = a.position
	var low = a.game.ray_line(start+Vector3.UP*.68,start+Vector3.UP*.68+front*1.14)
	if low:
		var ledge = low.position+front*.49
		var lip = a.game.ray_line(Vector3(ledge.x,start.y+1.56,ledge.z),ledge)
		if lip and lip.normal.y>.9:
			var dest = lip.position+Vector3.UP*.035
			var lift = Vector3.UP*(dest.y-start.y+.18)
			var top = a.global_transform.translated(lift)
			if not a.test_move(a.global_transform,lift) and not a.test_move(top,dest-start-Vector3.UP*(dest.y-start.y)):
				a.vault = .46
				a.from = start
				a.to = dest
				a.velocity = Vector3.ZERO
				return
	a.velocity.y = 5.6

func move(a,dt):
	a.slide_wait = maxf(0,a.slide_wait-dt)
	if a.vault>0:
		a.vault = maxf(0,a.vault-dt)
		var p = 1.-a.vault/.46
		a.position = a.from.lerp(a.to,smoothstep(.44,1.,p))
		a.position.y = lerpf(a.from.y,a.to.y,smoothstep(0.,.48,p))+.18*sin(PI*p)
		return true
	if a.slide>0:
		a.slide = maxf(0,a.slide-dt)
		if a.slide==0: posture(a,false)
	return false
