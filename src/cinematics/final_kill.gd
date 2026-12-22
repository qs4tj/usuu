extends RefCounted
## A short rolling history of poses, independent of resolution and seat count.
## Only the last confirmed elimination survives. Never rewind live combat objects.
const RATE = 24.
const WINDOW = 1.65
const IMPACT = 1.92
const DURATION = 3.26
var history = []
var next := 0.
var clip = []
var attacker := -1
var target := -1
var names := ""
var weapon := 0
var ghosts = {}
var camera
var flash
var tracer
var played := false
var stage
var gate_height := 0.
var fall_samples = []

func nodes(r):
	return [r[0],r[1],r[2],r[7],r[3][0],r[3][1],r[4][0],r[4][1],r[5][0],r[5][1],r[6][0],r[6][1]]

func sample(g,force=false):
	if not force and g.elapsed<next: return
	next = g.elapsed+1./RATE
	var frame = []
	for a in g.soldiers:
		var transforms = [a.transform]
		for joint in nodes(a.rig): transforms.append(joint.transform)
		frame.append([a.id,a.weapon_id(),a.hp>0 and not a.hidden(),a.eye(),transforms,a.rig[7].visible])
	if history and history.back()[0]==g.elapsed: history.pop_back()
	history.append([g.elapsed,frame])
	while history.size()>1 and g.elapsed-history.front()[0]>WINDOW: history.pop_front()

func mark(g,killer,victim):
	attacker = g.soldiers.find(killer)
	target = g.soldiers.find(victim)
	if attacker<0 or target<0: return
	sample(g,true)
	clip = history.duplicate()
	fall_samples=[]
	weapon = killer.weapon_id()
	names = killer.tag+"    /    "+g.R.KIT[weapon]+"    >    "+victim.tag
	if not g.versus: gate_height = g.arena.gate.position.y

func create(g):
	for a in g.soldiers: a.hide()
	for v in g.views: v.hand.hide()
	if g.strike: g.strike.hide()
	for f in g.fx:
		if is_instance_valid(f[0]): f[0].hide()
	g.panels.hide()
	for viewport in g.get_tree().get_nodes_in_group("player_screen"):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not g.versus: g.arena.gate.position.y = gate_height
	stage = Node3D.new()
	g.world.add_child(stage)
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.near = .023
	camera.cull_mask = 31
	camera.make_current()
	var last = clip.back()[1]
	for i in last.size():
		var entry = last[i]
		if i!=attacker and i!=target and not entry[2]: continue
		var root = g.models.pivot(stage)
		g.models.team_style = g.soldiers[i].team if g.versus else -1
		var rig = g.models.body(root,entry[0])
		if entry[1]>=8:
			for child in rig[7].get_children(): child.free()
			g.models.weapon(rig[7],entry[1]).scale *= .77
			rig[3][1].get_node("Holstered").hide()
		g.models.team_style = -1
		ghosts[i] = [root]+nodes(rig)
	flash = OmniLight3D.new()
	stage.add_child(flash)
	flash.light_color = Color("ffac51")
	flash.omni_range = 4.
	flash.light_energy = 0.
	if weapon not in [4,5,6,7]:
		var muzzle = ghosts[attacker][4].get_child(0).get_node("Muzzle")
		flash.reparent(muzzle,false)
		flash.position = Vector3.ZERO
		# Place the tracer only after evaluating the recorded impact pose.
		apply_frame(last,last,0.)
		var point = last[target][3]-Vector3.UP*.2
		if point.distance_to(flash.global_position)>.05:
			tracer = g.models.rod(stage,flash.global_position,point,.011,"ffbd5b:lit")
			tracer.hide()

func apply_frame(left,right,blend):
	for i in ghosts:
		var joints = ghosts[i]
		var first = left[i]
		var second = right[i]
		joints[0].visible = i==target or i==attacker or first[2]
		joints[4].visible = first[5] if blend<.5 else second[5]
		for j in joints.size():
			joints[j].transform = first[4][j].interpolate_with(second[4][j],blend)

func replay_fall(body,seconds):
	var right_index=0
	while right_index+1<fall_samples.size() and fall_samples[right_index][0]<seconds:
		right_index+=1
	var first=fall_samples[maxi(0,right_index-1)]
	var last=fall_samples[right_index]
	var amount=clampf((seconds-first[0])/maxf(.001,last[0]-first[0]),0.,1.)
	body.physics_pose=true
	for i in body.skeleton.get_bone_count():
		body.skeleton.set_bone_pose(i,first[1][i].interpolate_with(last[1][i],amount))
	return first[2].lerp(last[2],amount)

func advance(g,time):
	var seek = lerpf(clip.front()[0],clip.back()[0],clampf(time/IMPACT,0.,1.))
	var idx = 0
	while idx+1<clip.size() and clip[idx+1][0]<seek: idx += 1
	var before = clip[idx]
	var after = clip[mini(idx+1,clip.size()-1)]
	var f = clampf((seek-before[0])/maxf(.00001,after[0]-before[0]),0.,1.)
	apply_frame(before[1],after[1],f)
	var seconds = time-IMPACT
	var fall = smoothstep(0.,.94,seconds)
	var victim = ghosts[target]
	var hit = victim[1]
	var src = before[1][attacker][3].lerp(after[1][attacker][3],f)
	var dst = before[1][target][3].lerp(after[1][target][3],f)
	var back = dst.direction_to(src)
	if back.length_squared()<.01: back = Vector3.BACK
	var right = Vector3.UP.cross(back).normalized()
	var melee = weapon in [4,5,6,7]
	var focus = dst-Vector3.UP*(.41+.66*fall)
	if seconds>=0.:
		if not played:
			played = true
			g.audio("claw" if melee else "shot"+str(weapon),null,-7)
			g.audio("hit",null,-8)
		if fall_samples and hit.skeleton:
			focus=replay_fall(hit,seconds)
			victim[4].hide()
			var holster=victim[6].get_node_or_null("Holstered")
			if holster: holster.hide()
		else:
			var pivot = hit.position+hit.basis.y*.926
			hit.rotation.z += fall*1.49
			hit.position = pivot.lerp(Vector3(.19,.247,0),fall)-hit.basis.y*.926
			victim[4].visible = victim[4].visible and fall<.4
			victim[2].rotation.x -= .38*sin(fall*PI)
			victim[6].rotation.x += .64*fall
			victim[8].rotation.x -= .8*fall
		ghosts[attacker][4].rotation.x += .17*exp(-seconds*8.)
		if melee: ghosts[attacker][7].rotation.x += 1.13*sin(PI*clampf(.42+seconds*1.6,0.,1.))
	flash.light_energy = 5. if not melee and seconds>=0 and seconds<.092 else 0.
	if tracer: tracer.visible = seconds>=0. and seconds<.094
	# Progress from the firing shoulder to a closer view of the impact.
	var push = smoothstep(.3,IMPACT+.19,time)
	var distance = src.distance_to(dst)
	var shoulder = src+back*1.44+right*.88+Vector3.UP*.42
	var close = dst+back*minf(4.1,distance*.68)+right*(2.44 if melee else 1.09)+Vector3.UP*.32
	var eye = shoulder.lerp(close,push)
	var wall = g.ray_line(dst,eye)
	if wall: eye = wall.position.lerp(dst,.08)
	if eye.distance_to(focus)<.21: eye = dst+back*.36
	camera.look_at_from_position(eye,focus)
	camera.fov = lerpf(55.,46. if not melee else 59.,push)
	if seconds>=0.: camera.rotate_object_local(Vector3.BACK,.023*g.settings.shake*sin(seconds*62.)*exp(-seconds*8.))
