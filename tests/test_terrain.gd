extends RefCounted
## The painted ground, its shadows, the pond's mirror and the switch for slow machines.


func test_shadows_fall_away_from_the_sun(t: Node) -> void:
	var terrain := Terrain.new(20.0)
	terrain.shade_box(Rect2(0, 0, 4, 4), 3.0)
	terrain.shade_round(Vector2(-10, -10), 0.3, 3.0)
	terrain.finish()
	t.check(terrain.painted(Vector2(5, 3.5)) > 0.9, "the far side of a block should be dark")
	t.check(terrain.painted(Vector2(-1.5, 2)) < 0.05, "the sunny side should stay bright")
	t.check(terrain.painted(Vector2(-10, -10) + Terrain.SUN_FALL * 2.0) > 0.5, "a post should cast a shadow along the sun's direction")
	var edge := terrain.painted(Vector2(6.85, 4))
	t.check(edge > 0.1 and edge < 0.95, "the tip of a shadow should be soft, got %.2f" % edge)
	t.check(terrain.painted(Vector2(-0.2, 2), Terrain.CORNER) > 0.3, "the foot of a wall should be darker")
	terrain.free()


func test_a_broken_thing_loses_its_shadow(t: Node) -> void:
	var terrain := Terrain.new(20.0)
	terrain.shade_box(Rect2(-6, 0, 2, 2), 1.0)
	terrain.seal()
	var hedge := Rect2(4, 0, 2, 2)
	terrain.shade_box(hedge, 1.0)
	terrain.finish()
	var shaded := Vector2(6.4, 1.5)
	t.check(terrain.painted(shaded) > 0.8, "a standing hedge should cast a shadow")
	terrain.set_shaded(hedge, 1.0, false)
	t.check(terrain.painted(shaded) < 0.05, "a cut hedge should not")
	t.check(terrain.painted(Vector2(-3.6, 1.5)) > 0.8, "its neighbour keeps its own")
	terrain.set_shaded(hedge, 1.0, true)
	t.check(terrain.painted(shaded) > 0.8, "a hedge put back should cast one again")
	terrain.free()


func test_the_playing_field_is_flat(t: Node) -> void:
	var terrain := Terrain.new(54.0)
	var most := 0.0
	for i in 400:
		var at := Vector2(i % 20, floori(i / 20.0)) * 5.6 - Vector2.ONE * 53.0
		most = maxf(most, absf(terrain.relief(at)))
	t.check(most == 0.0, "nobody should walk on a slope the game does not know about")
	t.check(terrain.relief(Vector2(0, 75)) == 0.0, "the van's road should be level")
	t.check(terrain.relief(Vector2(-75, -40)) > 0.2, "there should be hills outside the walls")
	terrain.free()


func test_the_mirror_camera(t: Node) -> void:
	var from := Transform3D(Basis.IDENTITY, Vector3(3, 17, 10)).looking_at(Vector3(3, 0, 0))
	var eye := Pond.mirrored(from, 0.5)
	t.check(eye.origin.is_equal_approx(Vector3(3, -16, 10)), "it should sit as far below the water as the camera is above")
	t.check(eye.basis.determinant() > 0.99, "it must be a turn, not a mirror, or every face is inside out")
	# A point and its mirror image land in the same column and in flipped rows.
	var spot := Vector3(4.2, 2.0, 1.0)
	var seen := eye.affine_inverse() * spot
	var image := from.affine_inverse() * Vector3(spot.x, 1.0 - spot.y, spot.z)
	t.check(seen.is_equal_approx(image * Vector3(1, -1, 1)), "the picture should be the reflection, upside down")


func test_slow_machines_lose_the_effects(t: Node) -> void:
	var air := Atmosphere.new(true)
	t.get_tree().root.add_child.call_deferred(air)
	await t.get_tree().process_frame
	air.set_pretty(true)
	t.check(air.world.tonemap_mode == Environment.TONE_MAPPER_ACES and air.world.glow_enabled, "film colours and bloom should be on")
	for i in 60:
		air.watch(60.0, 0.5)
	t.check(Atmosphere.pretty, "a fast machine keeps them")
	air.watch(30.0, 3.0)
	air.watch(60.0, 0.5)
	air.watch(30.0, 3.0)
	t.check(Atmosphere.pretty, "one slow moment is not enough")
	t.check(air.watch(30.0, 3.0) != "" and not Atmosphere.pretty and not air.world.glow_enabled, "a machine that stays slow should lose them")
	var view := t.get_viewport()
	t.check(is_equal_approx(view.scaling_3d_scale, 1.0), "the picture stays sharp at first")
	air.watch(30.0, 5.0)
	t.check(view.scaling_3d_scale < 1.0, "if it is still slow, the picture should get smaller")
	air.watch(60.0, 5.0)
	t.check(Atmosphere.step == 1, "one step that solves it is enough")
	air.watch(30.0, 5.0)
	t.check(Atmosphere.step == 2, "slow again later, one more step")
	air.watch(30.5, 5.0)
	t.check(Atmosphere.step == 1, "a step that brings no speed should be undone")
	var usual := CrowdSize.scaled(62)
	t.check(Atmosphere.thinned == 1 and usual < Settings.crowd, "then drawing was not the problem, so the crowd thins out")
	air.watch(20.0, 50.0)
	t.check(Atmosphere.step == 1 and air.watch(20.0, 50.0) == "" and Atmosphere.thinned == 2, "after that it gives up")
	air.toggle()
	t.check(Atmosphere.pretty and is_equal_approx(view.scaling_3d_scale, 1.0) and CrowdSize.scaled(62) == Settings.crowd, "G should bring everything back")
	air.queue_free()
	await t.get_tree().process_frame


func test_every_shadow_fits(t: Node) -> void:
	t.check(SoftShadows.MOST >= Swarm.MAX + 20, "there should be a shadow for every zombie and everyone else")


func test_the_crowd_is_drawn_once(t: Node) -> void:
	var view := SwarmView.new(4, 10.0)
	var pond := Pond.new(Vector2.ZERO, 3.0)
	t.add_child(pond)
	t.check(view.layers & pond._eye.cull_mask == 0, "the pond's mirror should not draw the crowd again")
	view.free()
	pond.free()


func test_the_plan_turns_corners_into_curves(t: Node) -> void:
	var terrain := Terrain.new(20.0)
	terrain.lay_plan(Color.GREEN, Color.GRAY, Color.WHITE, Color.RED, 0.0, 0.0)
	terrain.plan.pave(Rect2(-8, -8, 16, 16), GroundPlan.Layer.SLABS)
	terrain.plan.pave(Rect2(-3, -20, 6, 40), GroundPlan.Layer.ROAD)
	terrain.plan.pave_round(Vector2(14, 14), 4.0, GroundPlan.Layer.BRICKS)
	t.check(not terrain.plan.paved(Vector2(-8.3, 0), GroundPlan.Layer.SLABS) and terrain.plan.paved(Vector2(-7.7, 0), GroundPlan.Layer.SLABS), "a straight edge should stay where the map puts it")
	t.check(not terrain.plan.paved(Vector2(-7.8, -7.8), GroundPlan.Layer.SLABS), "a corner should be cut round")
	t.check(terrain.plan.paved(Vector2(-7.0, -7.0), GroundPlan.Layer.SLABS), "but only a little")
	t.check(terrain.plan.paved(Vector2(0, 15), GroundPlan.Layer.SLABS), "there should be paving under the road, so no grass shows in the curve")
	t.check(terrain.plan.paved(Vector2(14, 10.5), GroundPlan.Layer.BRICKS) and not terrain.plan.paved(Vector2(11, 11), GroundPlan.Layer.BRICKS), "a round square should be round")
	terrain.free()
