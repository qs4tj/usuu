extends RefCounted
## Two soldier teams. Seats come first so each local viewport owns a stable actor.
const Actor = preload("res://src/actor.gd")
const R = preload("res://src/roster.gd")
const TEAMS = ["FROST","EMBER"]
const COLORS = [Color("74ddff"),Color("ff9860")]
const LIMIT = 40
const DURATION = 360
var count := 1
var team_size := 8
var roles = [0,1,2,3]
var sides = [0,1,0,1]
const DEFAULT_MAP := 3
var map_id := DEFAULT_MAP
var scores = [0,0]
var recon = [0.,0.]
var feed = []
var spawns = [[],[]]

func minimum_size():
	return maxi(sides.slice(0,count).count(0),sides.slice(0,count).count(1))

func adjust(row,step):
	match row:
		1: count = wrapi(count+step,1,5)
		2: team_size = wrapi(team_size+step,minimum_size(),9)
		3: map_id = wrapi(map_id+step,0,R.MAPS.size())
		_:
			var i = row-4
			if i<0 or i>=count: return
			var option = wrapi(roles[i]+sides[i]*4+step,0,8)
			roles[i] = option%4
			sides[i] = option/4
	team_size = maxi(team_size,minimum_size())

func populate(g,players):
	count = players
	team_size = clampi(team_size,minimum_size(),8)
	scores = [0,0]
	recon = [0.,0.]
	feed.clear()
	spawns = [[],[]]
	var assigned = [0,0]
	for side in 2:
		if map_id==3:
			spawns[side] = g.arena.spawn_points(side)
			continue
		# Place both teams behind office walls or hard cover, away from
		# sightlines through opposing doors. Keep reserve slots for respawns.
		var rows = [0,-8,11,4,-5,15,-15,18,-18,-2]
		if map_id==2: rows = [4,-4,8,-8,6,-6,10,-10]
		for z in rows:
			var cell = g.arena.cell(Vector3(29*(2*side-1),0,z))
			var point = Vector3(cell.x,.035,cell.y)
			if point not in spawns[side]: spawns[side].append(point)
	for i in team_size*2:
		var side = sides[i] if i<count else int(assigned[0]>assigned[1])
		var slot = assigned[side]
		assigned[side] += 1
		var id = roles[i] if i<count else slot%4
		var a = Actor.new()
		g.world.add_child(a)
		a.game = g
		a.setup(id,spawns[side][slot],g.models,side)
		a.tag = R.CALL[id]+"-%02d"%(slot+1+side*team_size)
		a.rotation.y = (side-.5)*PI
		if g.bots_only: a.rng.seed = 109*i+411
		a.think = .015*i
		a.destination = a.position
		a.flank = g.arena.lane_z[slot%3]
		g.soldiers.append(a)

func kill(g,a,t):
	var first = scores[0]+scores[1]==0
	scores[a.team] += 1
	t.bleed = 0.
	t.respawn = 2.8
	t.killer = a.tag
	a.reward = "FIRST BLOOD    +100" if first else "ELIMINATION    +100"
	a.reward_until = g.elapsed+1.3
	feed.push_front([g.elapsed+3.5,a.team,a.tag,t.tag])
	if feed.size()>4: feed.pop_back()
	if scores[a.team]>=LIMIT: end(g)

func end(g):
	var win = scores[1]>scores[0]
	var tied = scores[1]==scores[0]
	g.finish(win,"TIME LIMIT" if g.elapsed>=DURATION else "SCORE LIMIT")
	g.won = not tied and g.views[0].actor.team==int(win)

func tick(g,dt):
	if g.elapsed>=DURATION:
		end(g)
		return
	for a in g.soldiers:
		if a.hp>0: continue
		a.respawn -= dt
		if a.respawn<=0: redeploy(g,a)

func redeploy(g,a):
	a.clear_fall()
	# Prefer empty positions far from enemies, penalizing open lines of sight.
	var rating = -INF
	var selected = spawns[a.team][0]
	for pos in spawns[a.team]:
		var safety = 50.
		for other in g.soldiers:
			if other.hp<=0: continue
			var range_m = pos.distance_to(other.position)
			if range_m<1.6: safety -= 100.
			if other.team==a.team: continue
			if range_m<32 and g.ray_line(pos+Vector3.UP*1.5,other.eye()).is_empty(): range_m -= 15
			safety = minf(safety,range_m)
		if safety>rating:
			rating = safety
			selected = pos
	a.position = selected
	a.destination = selected
	a.velocity = Vector3.ZERO
	a.pitch = 0.
	a.rotation.y = (a.team-.5)*PI
	g.mobility.posture(a,false)
	for v in g.views:
		if v.actor==a: v.apply_role()
	a.hp = R.HP[a.id]
	a.collision_layer = 2<<a.team
	a.head_box.collision_layer = 8<<a.team
	a.body_box.collision_layer = 8<<a.team
	a.protect = 1.35
	a.slot = 0
	a.ammo = R.MAG[a.id]
	a.clips = [a.ammo,R.MAG[8+a.id]]
	a.reserve = [a.ammo*6,a.clips[1]*5]
	a.think = 0.
	a.target = null
	a.recovery = 0.
	a.rush_wait = 0.
	a.respawn = 0.
	a.animator.update(a,0.)
	for v in g.views:
		if v.actor!=a: continue
		v.clear_inputs()
		v.watching = false
		v.spectating = a
		v.hand.show()
		v.update(.016)

func think(g,a):
	a.think = a.rng.randf_range(.18,.29)
	a.target = null
	var nearest = null
	var distance = 47.
	for t in g.soldiers:
		if t.team==a.team or t.hp<=0: continue
		var d = a.position.distance_to(t.position)
		if nearest==null or d<a.position.distance_to(nearest.position): nearest = t
		if d<distance and g.clear(a,t):
			distance = d
			a.target = t
	var dir = 1-2*a.team
	if not a.target:
		if a.ammo<R.MAG[a.weapon_id()]*.45: g.reload_gun(a)
		if a.position.x*dir< -10 and g.elapsed<9:
			if map_id==3 and a.flank!=0:
				return [Vector3(-11*dir,0,a.flank),null]
			return [Vector3(-6*dir,0,a.flank),null]
		return [nearest.position if nearest else Vector3(0,0,a.flank),null]
	if a.cooldown<=0 and (a.id!=2 or a.hp<80): g.skill(a)
	if a.reload_left>0 or a.hp<36:
		var cover = g.arena.cover_point(g,a,a.target.position)
		if cover!=a.position: return [cover,null]
	var closing = distance>[17.,6.,13.,32.][a.id]
	if closing: return [a.target.position,null]
	var delta = (a.target.position-a.position).normalized()
	var move = delta.cross(Vector3.UP)*signf(sin(g.elapsed*1.7+a.flank)) * 2.5
	return [a.position+move,null]
