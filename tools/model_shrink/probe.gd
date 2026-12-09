extends SceneTree
## Prints the front-most z (and back-most) of mesh vertices near each (x, y).
## Usage: probe.gd -- in.glb x,y x,y ...
func _initialize():
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st)
	var mesh: ImporterMesh = (st.meshes[0] as GLTFMesh).mesh
	var pos: PackedVector3Array = mesh.get_surface_arrays(0)[Mesh.ARRAY_VERTEX]
	print("verts ", pos.size())
	for i in range(1, a.size()):
		var xy := a[i].split(",")
		var x := float(xy[0]); var y := float(xy[1])
		var zmax := -9.0; var zmin := 9.0
		for p in pos:
			if absf(p.x - x) < 0.008 and absf(p.y - y) < 0.008:
				zmax = maxf(zmax, p.z); zmin = minf(zmin, p.z)
		print(a[i], " zfront ", snappedf(zmax, 0.001), " zback ", snappedf(zmin, 0.001))
	quit()
