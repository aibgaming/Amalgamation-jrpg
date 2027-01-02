extends TestCase
## Every place has its own scenery, and none of it stands among the fighters.


func test_every_place_has_a_set_that_keeps_clear() -> void:
	for id: StringName in Db.ids(&"locations"):
		check(BattleStage.LOOKS.has(id), "%s has its own look" % id)
		var stage := BattleStage.new()
		add_child(stage)
		stage.build(id)
		var triangles := 0
		var nearest := INF
		for mi: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is PlaneMesh:
				continue
			var faces := mi.mesh.get_faces()
			triangles += faces.size() / 3
			for v in faces:
				var p := mi.global_transform * v
				if p.y < 5.0:
					nearest = minf(nearest, Vector2(p.x, p.z).length())
		check(triangles > 500, "%s has scenery" % id)
		check(triangles < 30000, "%s stays light: %d triangles" % [id, triangles])
		check(nearest >= StageSets.CLEAR, "%s keeps the middle clear: %.1f" % [id, nearest])
		stage.free()


func test_a_kind_of_land_stands_for_its_city() -> void:
	for id: StringName in [&"grass", &"nowhere"]:
		var stage := BattleStage.new()
		add_child(stage)
		stage.build(id)
		check(stage.get_child_count() > 3, "%s still gets a set" % id)
		stage.free()
