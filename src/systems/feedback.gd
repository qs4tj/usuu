extends RefCounted
## Optional single-pad trigger bridge. The companion is launched separately.
var settings
var last_update := 0
var active := false

func pulse(device,force,duration):
	if device<0 or not settings.rumble or not Input.is_joy_known(device): return
	Input.start_joy_vibration(device,minf(.84,force*.69),minf(.98,force),duration)

func update(views,playing):
	if not settings.triggers and not active: return
	var now = Time.get_ticks_msec()
	if now-last_update<180: return
	last_update = now
	var data = [-1,0]
	if settings.triggers and playing and views.size()==1 and views[0].device>=0 and Input.get_connected_joypads().size()==1:
		var a = views[0].actor
		if a.hp>0 and not a.infected and not a.hacking and a.reload_left<=0:
			data = [a.weapon_id(),int(a.zoom)]
	if data[0]==-1 and not active: return
	active = data[0]!=-1
	var f = FileAccess.open("user://triggers.txt",FileAccess.WRITE)
	if f: f.store_line("%d %d"%data)
