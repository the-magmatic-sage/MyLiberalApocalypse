class_name Gunplay
## How the player aims, and what one pull of the trigger does.

## The height aimed at: a zombie's chest.
const CHEST := 0.9
## A stick gives a direction, not a place, so the hero looks this far along it.
const STICK_LOOK := 6.0


## Turns the hero to the stick or the mouse. Returns whether the stick is in charge from now on.
static func aim(player: Player, by_stick: bool) -> bool:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.3:
		player.aim = stick.normalized()
		player.figure.looking = player.global_position + Vector3(player.aim.x, 0, player.aim.y) * STICK_LOOK + Vector3.UP * CHEST
		return true
	if Input.get_last_mouse_velocity() != Vector2.ZERO:
		by_stick = false
	var camera := player.get_viewport().get_camera_3d()
	if by_stick or camera == null:
		return by_stick
	var mouse := player.get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var hit: Variant = Plane(Vector3.UP, CHEST).intersects_ray(origin, camera.project_ray_normal(mouse))
	if hit is Vector3:
		var offset := Vector2(hit.x, hit.z) - player.flat()
		if offset.length() > 0.2:
			player.aim = offset.normalized()
			player.figure.looking = hit
	return false


static func fire(player: Player) -> void:
	var stats := player.weapon().stats
	var marksman: Dictionary = player.character.get("marksman", {})
	var half := deg_to_rad(float(stats["spread_degrees"])) * 0.5 * float(marksman.get("spread", 1.0))
	var reach := float(stats["range"]) * float(marksman.get("range", 1.0))
	var ends := PackedVector2Array()
	player.rig().fire()
	player.figure.kick()
	if stats.has("blast"):
		player.lobbed.emit(player.muzzle(), player.aim.rotated(player.rng.randf_range(-half, half)), stats.merged({"range": reach}, true))
		player.shot.emit(ends)
		return
	for i in int(stats["pellets"]):
		var direction := player.aim.rotated(player.rng.randf_range(-half, half))
		var amount := player.rolled(float(stats["damage"]), float(stats["crit"]))
		var critical := amount > player.boosts.raised(float(stats["damage"]), "damage")
		var end := player.swarm.damage_ray(player.flat(), direction, reach, amount * player.gun_power(), float(stats["knockback"]), int(stats["pierce"]),
			Wounds.Kind.HEADSHOT if critical else Wounds.Kind.SHOT)
		ends.append(end)
		if player.swarm.last_hits > 0 and critical:
			player.crit.emit(end, amount)
	player.shot.emit(ends)


## Puts a gun that is ready made into one of the two slots during a fight, and brings it up, fully loaded.
static func hand_over(player: Player, slot: int, rig: GunRig) -> void:
	var old := player.rigs[slot]
	player.weapons[slot] = Weapon.new(rig.id, player.boosts)
	player.rigs[slot] = rig
	rig.sounded.connect(player.gun_sounded.emit)
	player.draw_gun(slot)
	old.queue_free()
	player.guns_changed.emit()
