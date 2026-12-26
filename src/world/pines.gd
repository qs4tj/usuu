extends RefCounted
## One shared mesh for each of three branching patterns. Two triangular fans
## per bough, a dark drooping underside and an irregular cap of snow.
static func create(variant,distant=false):
	var tree = SurfaceTool.new()
	tree.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip = Color("dce5eb")
	var shade = Color("233e38")
	for j in range(0,12,2 if distant else 1):
		var h = .175+j*.066
		var length = (.225-.014*j)
		var count = 7 if distant else 13-j/2
		for i in count:
			var angle = (i*TAU/count)+j*2.48+variant*.79
			var axis = Vector3(cos(angle),0,sin(angle))
			var side = axis.cross(Vector3.UP)
			var b = Vector3.UP*h
			var r = length*(.92+.16*sin(i*12.24+j*17.65+variant))
			var slope = (.4-j*.051+.13*sin(i*2.74))*r
			var end = b+axis*r-Vector3.UP*slope
			for k in 2:
				var tint = shade.lightened(.04*(i%3)) if k==0 else tip.darkened(.09*(i%4))
				var up = Vector3.UP*k*.014
				var top = b.lerp(end,.58)+Vector3.UP*r*.24
				var width = r*(.65 if distant else .43-k*.071)
				var left = b.lerp(end,.57)-side*width
				var right = b.lerp(end,.67)+side*width
				for p in [b,left,top,left,end,top,end,right,top,right,b,top]:
					tree.set_color(tint)
					tree.add_vertex(p+up if k==0 else p.lerp(top,.15)+up)
	tree.generate_normals()
	var mesh = tree.commit()
	if not distant: mesh.set_meta("lod",create(variant,true))
	return mesh
