extends SceneTree
## Vary weapon spread seeds and distribute bot sessions over both arenas.
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func run():
	g.bots_only = true
	var failed = false
	for index in 8:
		g.map_index = index%2
		g.start(1)
		for a in g.soldiers: a.rng.seed = 97*a.id+211+index*47
		for i in 3600:
			await physics_frame
			if g.state in ["ending","strike","end"]: break
		print(index, " ",g.R.MAPS[g.map_index]," ",g.cause," ",roundf(g.elapsed*10.)*.1,"s ",g.counts()," winner=","zombies" if g.winner else "soldiers")
		if g.state=="play": failed = true
	quit(1 if failed else 0)
