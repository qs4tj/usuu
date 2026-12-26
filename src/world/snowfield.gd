extends RefCounted
## The playable plateau and its box collider share y=0. No overlapping physics
## terrain, no moving collision target when cameras split or spectate.
const SIDES = 128
const TILES = ["snow_03","forest_ground_04"]

static func tile(key):
	var img = load("res://art/field/"+key+".jpg" if not key.ends_with("_nr") else "res://art/field/"+key+".png").get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func build(parent):
	if not ClassDB.class_exists("Terrain3D"): return null
	var field = ClassDB.instantiate("Terrain3D")
	field.name = "VillageSnowfield"
	field.mesh_lods = 3
	field.mesh_size = 32
	field.vertex_spacing = 1.
	field.free_editor_textures = false
	parent.add_child(field)
	field.set_clipmap_target(parent)
	field.change_region_size(64)
	field.collision_mode = 0
	field.material.world_background = 0
	field.material.auto_shader_enabled = false
	field.material.macro_variation_enabled = true
	field.material.projection_enabled = true
	for i in TILES.size():
		var layer = ClassDB.instantiate("Terrain3DTextureAsset")
		layer.name = TILES[i]
		layer.albedo_texture = tile(TILES[i])
		layer.normal_texture = tile(TILES[i]+"_nr")
		layer.albedo_color = Color("dde6ef") if i==0 else Color("bbc9d6")
		layer.uv_scale = .18 if i==0 else .24
		layer.normal_depth = .57
		layer.detiling_rotation = .18
		layer.ao_strength = 0.
		field.assets.set_texture_asset(i,layer)
	var heights = Image.create(SIDES,SIDES,false,Image.FORMAT_RF)
	var control = PackedByteArray()
	control.resize(SIDES*SIDES*4)
	for j in SIDES:
		var z = j-64
		for i in SIDES:
			var x = i-64
			var edge = maxf(absf(x)-35.,absf(z)-25.)
			var bank = smoothstep(1.,20.,edge)*(3.8+sin(x*.145)+cos(z*.18))
			heights.set_pixel(i,j,Color(bank,0,0))
			# Narrow wind-scoured paths and darker soil beneath the tree line.
			var worn = exp(-pow((absf(z)-11.+sin(x*.35))/1.95,2.))
			var soil = smoothstep(-9.,9.,edge)*.46+.16*worn
			# Terrain3D 1.1 control format: overlay 1, blend byte, manual paint.
			control.encode_u32((j*SIDES+i)*4,(1<<22)|(roundi(soil*255)<<14))
	var splat = Image.create_from_data(SIDES,SIDES,false,Image.FORMAT_RF,control)
	var maps:Array[Image] = [heights,splat,null]
	field.data.import_images(maps,Vector3(-64,0,-64))
	if field.data.get_region_count()!=4:
		field.free()
		return null
	return field
