extends SubViewportContainer
## Independent world keeps the preview out of player cameras and hit tests.
var stage
var subject
var slot := -1
var clock := 0.

func _ready():
	position=Vector2(798,71)
	size=Vector2(520,656)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	stretch=true
	stage=SubViewport.new()
	stage.size=Vector2i(520,656)
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_2X
	add_child(stage)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,.96,4.)
	camera.set_orthogonal(2.06,.02,10.)
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("f6f6ff")
	camera.environment.ambient_light_energy=.6
	for i in 2:
		var sun=DirectionalLight3D.new()
		stage.add_child(sun)
		sun.rotation_degrees=Vector3(-35.,35.+168.*i,0)
		sun.light_color=Color("ffdbaf") if i==0 else Color("afdcff")
		sun.light_energy=1.55 if i==0 else 2.3

func show_role(game,id,side):
	if slot==id: return
	slot=id
	clock=0.
	if subject: subject.free()
	subject=preload("res://src/actor.gd").new()
	stage.add_child(subject)
	subject.game=game
	subject.setup(id,Vector3.ZERO,game.models,side)
	# Only the display pose runs here.
	subject.rotation.y=PI-.42
	subject.animator.update(subject,0.)

func _process(dt):
	if not subject: return
	clock+=dt
	subject.rotation.y=PI-.42+.17*sin(clock*.95)
	subject.animator.update(subject,dt)

