extends SceneTree

var fails: Array = []

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	if ps == null:
		fails.append("MAIN_LOAD_FAILED")
		_finish({})
		return
	var main := ps.instantiate()
	get_root().add_child(main)
	for i in range(12):
		await process_frame
	var city := main.get_node_or_null("City")
	if city == null:
		fails.append("CITY_MISSING")
		_finish({})
		return
	var meshes: Array = []
	_collect(city, meshes)
	var tris := 0
	var boxes := 0
	var shader_meshes := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.mesh is BoxMesh:
			boxes += 1
		if mi.material_override is ShaderMaterial:
			shader_meshes += 1
		for s in range(mi.mesh.get_surface_count()):
			var a: Array = mi.mesh.surface_get_arrays(s)
			var idx: Array = a[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3 if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as Array).size() / 3
	if boxes > 0:
		fails.append("BOX_BUILDINGS=" + str(boxes))
	if tris < 100000:
		fails.append("TRIS_LOW=" + str(tris))
	if shader_meshes < 50:
		fails.append("SHADER_MESHES_LOW=" + str(shader_meshes))

	# Spawn raycast at (0, 2, 14) must hit the flat floor at Y = 0.
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(0, 2, 14), Vector3(0, -2, 14), 1)
	var hit: Dictionary = space.intersect_ray(q)
	var hit_y := float(hit["position"].y) if not hit.is_empty() else 999.0
	if hit.is_empty() or absf(hit_y) > 0.02:
		fails.append("SPAWN_RAYCAST=" + str(hit_y))

	# Zero solid obstacles within 5m of spawn (ground excluded by starting 0.1m up).
	var shape := SphereShape3D.new()
	shape.radius = 4.5
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 14))
	params.collision_mask = 1
	var overlaps: Array = space.intersect_shape(params, 64)
	if overlaps.size() > 0:
		var names: Array = []
		for o in overlaps:
			names.append(str(o.get("collider").name))
		fails.append("SPAWN_OBSTACLES=" + str(names))
	_finish({"city_meshes": meshes.size(), "triangles": tris, "box_buildings": boxes,
		"shader_meshes": shader_meshes, "spawn_hit_y": hit_y, "spawn_overlaps": overlaps.size()})

func _collect(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect(c, arr)

func _finish(d: Dictionary) -> void:
	d["status"] = "PASS" if fails.is_empty() else "FAIL"
	d["failures"] = fails
	print("=== STAGE4_AUDIT_START ===")
	print(JSON.stringify(d, "  "))
	print("=== STAGE4_AUDIT_END ===")
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
