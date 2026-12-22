extends RefCounted
## Angular friction, plus limited rotation while aiming with a moving stick.
## This does not alter projectiles, ray casts, damage or hit volumes.
var tracked

func apply(view,look:Vector2,move:Vector2,dt:float) -> Vector2:
	var g = view.game
	var a = view.actor
	var strength = g.settings.assist*.01
	if view.device<0 or strength<=0 or a.infected or a.hp<=0 or a.sprinting or a.hacking or a.progress>0 or a.slide>0 or a.saving>0 or a.vault>0 or a.switch_time>0 or a.reload_left>0:
		tracked = null
		return look
	var moving = maxf(look.length(),move.length())
	if moving<.015:
		tracked = null
		return look
	var forward = -(a.basis*Basis(Vector3.RIGHT,a.pitch)).z
	var origin = a.eye()
	var best = 1.
	var target
	var aim = Vector3.ZERO
	for t in g.soldiers:
		if t.team==a.team or t.hp<=0 or t.hidden() or t.protect>0: continue
		var point = t.eye()-Vector3.UP*(.16 if t.low else .27)
		var offset = point-origin
		var distance = offset.length()
		if distance<.65 or distance>42.: continue
		var cone = deg_to_rad((3.7 if a.zoom else 5.3)+minf(4.,12./distance))
		var error = forward.angle_to(offset)/cone
		if error>=1. or error>=best or not g.ray_line(origin,point).is_empty(): continue
		best = error*(.82 if t==tracked else 1.)
		target = t
		aim = offset.normalized()
	tracked = target
	if not target: return look
	var weight = strength*(1.-smoothstep(.15,1.,best))*(1.-smoothstep(.63,1.,look.length()))
	if a.zoom:
		var step = minf(1.,moving*3.)*weight*dt
		var yaw = wrapf(atan2(-aim.x,-aim.z)-a.rotation.y,-PI,PI)
		var pitch = asin(clampf(aim.y,-1.,1.))-a.pitch
		# Resist neither a deliberate turn away nor a small manual adjustment to the head.
		a.rotation.y += clampf(yaw*4.8,-.52,.52)*step
		if absf(pitch)>.009:
			a.pitch = clampf(a.pitch+clampf(pitch*2.7,-.31,.31)*step,-1.4,1.4)
	return look*(1.-weight*(.5 if a.zoom else .29))
