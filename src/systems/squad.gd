extends RefCounted
## One sighting and one rescue assignment per team. No knowledge through walls.
var last = [null,null]
var expires = [-1.,-1.]
var medic = [null,null]

func rescue_target(g,a,distance):
	if g.versus: return null
	if a.hp<=0: return null
	var best = null
	for b in g.soldiers:
		if b.infected!=a.infected or b.hp>0 or b.bleed<=0. or (b.aided() and b.rescuer!=a): continue
		var d = a.position.distance_to(b.position)
		if d<distance and g.ray_line(a.eye(),b.position+Vector3.UP*.47).is_empty():
			best = b
			distance = d
	return best

func rescue(g,a,dt):
	var b = a.patient
	if not b or (b.aided() and b.rescuer!=a) or b.hp>0 or b.bleed<=0 or a.hp<=0 or a.position.distance_to(b.position)>2.35 or a.hit>.18 or not g.ray_line(a.eye(),b.position+Vector3.UP*.47).is_empty() or (a.human and not a.hold):
		a.saving = 0.
		return false
	a.saving += dt
	b.rescuer = a
	a.zoom = false
	a.reload_left = 0.
	a.rush = 0.
	a.hacking = false
	a.sprinting = false
	a.progress = 0.
	if a.saving<a.rescue_duration(): return true
	for v in g.views:
		if v.actor==b: v.apply_role()
	b.clear_fall()
	b.rescuer = null
	b.rise = .56
	g.mobility.posture(b,false)
	b.hp = ceil(g.R.HP[b.id]*.45)
	b.bleed = 0.
	b.revived = true
	b.protect = 1.1
	b.hold = false
	b.hit = 0.
	b.collision_layer = 4 if b.infected else 2
	b.head_box.collision_layer = 16 if b.infected else 8
	b.body_box.collision_layer = b.head_box.collision_layer
	b.animator.update(b,0.)
	for v in g.views:
		if v.actor==b:
			v.watching = false
			v.spectating = b
			v.clear_inputs()
	g.audio("mend")
	g.radio("save")
	g.notify(g.R.CALL[b.id]+"   /   BACK IN ACTION")
	a.saves += 1
	a.saving = 0.
	a.patient = null
	a.hold = false
	return true

func think(g,a,goal):
	var team = int(a.infected)
	if a.plan_time<0:
		a.plan_time = a.rng.randf_range(3.55,7.2)
		a.flank = a.rng.randf_range(3.6,6.1)
	a.think = .15+a.rng.randf_range(.0,.058)
	a.target = null
	var distance = 25. if a.infected else 32.
	for b in g.soldiers:
		if b.hp<=0 or b.infected==a.infected or (b.hidden() and g.scan<=0): continue
		var d = b.position.distance_to(a.position)
		if d<distance and g.clear(a,b):
			a.target = b
			distance = d
	if a.target:
		last[team] = a.target.position
		expires[team] = g.elapsed+2.
		if a.id!=2 or a.hp<90: g.skill_direction(a,distance)
	var role = a.id%4
	var aim = goal
	var dir = -1 if a.infected else 1
	if not g.door_open and role>=2 and g.elapsed<a.plan_time:
		aim = Vector3(dir*3,0,3. if role==2 else 18.)
	if a.target and (role!=1 or distance<4.2) and not g.near_goal(a):
		aim = a.target.position
		if role==3 and distance>7.:
			var tangent = (a.position-aim).cross(Vector3.UP).normalized()
			aim += tangent*a.flank
		if not a.infected and distance<17. and (a.reload_left>0 or a.hp<60):
			aim = g.arena.cover_point(g,a,aim)
		elif not a.infected and distance<12. and role==3:
			aim = a.position+(a.position-aim).normalized()*3.
	elif expires[team]>g.elapsed and role==0 and not g.near_goal(a):
		aim = last[team]
	if role!=1 and distance>4.:
		var down = rescue_target(g,a,12. if role==2 else 7.)
		if down and (not medic[team] or medic[team]==a or medic[team].hp<=0 or not medic[team].patient):
			medic[team] = a
			aim = down.position
			return [aim,down]
	return [aim,null]
