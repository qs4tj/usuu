extends RefCounted

func decide(p,dt):
	var game=p.match_node
	var level=game.map
	var result={move=Vector2.ZERO,fire=false,aim=false,run=true,swap=false,reload=false,skill=false,use=false,jump=false,crouch=false}
	p.decision-=dt
	p.aim_delay=maxf(0,p.aim_delay-dt)
	if p.target and p.target.life!=0:p.target=null
	if p.buddy and p.buddy.life!=1:p.buddy=null
	if p.decision<=0:
		p.decision=.21+.016*(p.idx%5)
		var prev=p.target
		p.target=null
		p.buddy=null
		var threat=43.
		var rescue=11.
		for u in game.units:
			var d=p.position.distance_to(u.position)
			if u.team==p.team:
				if u.life==1 and d<rescue and u.bleed>1.3 and level.clear_line(p.eyes(),u.position+Vector3.UP*.54):
					p.buddy=u
					rescue=d
			elif u.life==0 and d<threat and level.clear_line(p.eyes(),u.eyes()):
				threat=d
				p.target=u
		if prev!=p.target:p.aim_delay=.19+.05*(p.idx%5)
		if threat<4.2:p.buddy=null
		var wave=(p.idx%8)%3-1
		var dir=1 if p.team==0 else -1
		var goal=Vector3(-dir*2.7,0,wave*1.2)
		if game.mode==1:
			var first=INF
			for enemy in game.units:
				var dist=p.position.distance_to(enemy.position)
				if enemy.team!=p.team and enemy.life==0 and dist<first:
					first=dist
					goal=enemy.position
		elif game.elapsed<7 and wave!=0 and abs(p.position.x)>9:
			goal=Vector3(0,0,wave*16)
		elif game.mode==0 and game.breached:goal=Vector3(dir*2.7,0,wave)
		elif game.mode==2 and p.position.length()<5.5:
			var theta=game.elapsed*.73+float(p.idx%8)*1.57
			goal=Vector3(sin(theta)*3.25,0,cos(theta)*3.25)
		if p.target:
			if p.zombie:goal=p.target.position
			elif p.hp<p.health*.33 and threat<16:
				goal=Vector3(roundf(p.position.x/13)*13-3.8*dir,0,-dir*2.0)
			elif threat<9:goal=p.position-(p.target.position-p.position).normalized()*3
		if p.buddy:goal=p.buddy.position
		p.path=level.route(p.position,goal)
		if p.path.size()>1:p.path.pop_front()
		p.waypoint=goal
		p.stuck=p.stuck+p.decision if p.last_pos.distance_to(p.position)<.3 else 0
		p.last_pos=p.position
	var next=p.waypoint
	while not p.path.is_empty():
		next=Vector3(p.path[0].x,0,p.path[0].y)
		if Vector2(p.position.x-next.x,p.position.z-next.z).length()>.57:break
		p.path.pop_front()
	var delta=next-p.position
	delta.y=0
	var face=delta
	if p.target:
		face=p.target.eyes()-p.eyes()
		var range_m=face.length()
		result.fire=range_m<(2.52 if p.zombie else 38.) and p.aim_delay<=0
		result.skill=p.cooldown<=0 and range_m<([20.,27.,30.,17.,10.,15.,7.,19.][p.role])
		if not p.zombie:
			if range_m<20 and game.mode==1 and p.hp>40:delta=p.basis.x*sin(p.clock*2.3+p.idx)
			result.run=false
			result.aim=true
	else:result.reload=p.rounds[p.weapon]<p.CAPACITY[p.gun()]*.3
	if p.buddy and p.position.distance_to(p.buddy.position)<2.28:
		result.use=true
		result.fire=false
		delta=Vector3.ZERO
	elif game.mode==0 and (not p.target or p.idx%4==1) and p.position.distance_to(game.console if game.breached else Vector3.ZERO)<4.:
		result.use=true
		result.fire=false
		delta=Vector3.ZERO
	if face.length()>.05:
		p.rotation.y=lerp_angle(p.rotation.y,atan2(-face.x,-face.z),1.-exp(-dt*12.))
		p.pitch=asin(clampf(face.normalized().y,-1,1))
	if delta.length()>.19:
		var local=p.basis.inverse()*delta.normalized()
		result.move=Vector2(local.x,local.z)
		result.jump=p.stuck>.82 and p.is_on_wall()
	return result
