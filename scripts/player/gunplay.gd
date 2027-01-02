class_name Gunplay
## How the player aims, and what one pull of the trigger does.

## The height aimed at: a zombie's chest.
const CHEST := 0.9
## A stick gives a direction, not a place, so the hero looks this far along it.
const STICK_LOOK := 6.0
## How far a round that bounces looks for its next zombie.
const BOUNCE := 5.0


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


## The gun asked for by this key, D-pad direction or turn of the wheel, or the one already in hand.
static func chosen(event: InputEvent, now: int, amount: int) -> int:
	for i in amount:
		if event.is_action_pressed("weapon_%d" % (i + 1)):
			return i
	if event.is_action_pressed("next_weapon"):
		return (now + 1) % amount
	if event.is_action_pressed("last_weapon"):
		return posmod(now - 1, amount)
	return now


static func fire(player: Player) -> void:
	var stats := player.weapon().stats
	var marksman: Dictionary = player.character.get("marksman", {})
	var half := deg_to_rad(float(stats["spread_degrees"])) * 0.5 * float(marksman.get("spread", 1.0))
	var reach := float(stats["range"]) * float(marksman.get("range", 1.0))
	var ends := PackedVector2Array()
	var damage := float(stats["damage"]) * player.weapon().power
	var crit_damage := float(stats.get("crit_power", Player.CRIT_DAMAGE))
	player.rig().fire()
	player.figure.kick()
	if player.rig().look.has("thrown"):
		player.figure.act("throw")
	if stats.has("blast"):
		player.lobbed.emit(player.muzzle(), player.aim.rotated(player.rng.randf_range(-half, half)), stats.merged({"range": reach}, true))
		player.shot.emit(ends)
		return
	for i in int(stats["pellets"]):
		var direction := player.aim.rotated(player.rng.randf_range(-half, half))
		var amount := player.rolled(damage, float(stats["crit"]), crit_damage)
		var critical := amount > player.boosts.raised(damage, "damage")
		var end := player.swarm.damage_ray(player.flat(), direction, reach, amount * player.gun_power(), float(stats["knockback"]), int(stats["pierce"]),
			Wounds.Kind.HEADSHOT if critical else Wounds.Kind.SHOT)
		ends.append(end)
		if player.swarm.last_hits > 0 and critical:
			player.crit.emit(end, amount)
			if stats.has("refund") and i == 0:
				player.weapon().refund(int(stats["refund"]))
		if stats.has("bounce") and player.swarm.last_hits > 0:
			_bounce(player, end, amount * player.gun_power() * float(stats["bounce"]), stats)
	player.shot.emit(ends)


## On from the last zombie hit to the closest other one.
static func _bounce(player: Player, from: Vector2, amount: float, stats: Dictionary) -> void:
	var nearest := BOUNCE
	var to := Vector2.INF
	for i in player.swarm.query_circle(from, BOUNCE):
		var away := player.swarm.position_of(i).distance_to(from)
		# The one just hit is right here.
		if away > Swarm.BODY * 1.5 and away < nearest:
			nearest = away
			to = player.swarm.position_of(i)
	if to != Vector2.INF:
		var way := (to - from).normalized()
		var start := from + way * Swarm.BODY * 1.5
		player.bounced.emit(from, player.swarm.damage_ray(start, way, nearest, amount, float(stats["knockback"]), 1))


## A grenade lands: everyone near it is hit once.
static func blast(player: Player, at: Vector2, stats: Dictionary) -> int:
	return player.swarm.damage_arc(at, player.aim, 360.0, player.boosts.raised(float(stats["blast"]), "area"),
		player.rolled(float(stats["damage"]), float(stats["crit"])) * player.gun_power(), float(stats["knockback"]), Wounds.Kind.BLAST)


## Puts a gun that is ready made into a slot during a fight, the next empty one or in place of another, and brings it up fully loaded.
static func hand_over(player: Player, slot: int, rig: GunRig) -> void:
	var old: GunRig = player.rigs[slot] if slot < player.rigs.size() else null
	if old == null:
		player.weapons.resize(slot + 1)
		player.rigs.resize(slot + 1)
	player.weapons[slot] = Weapon.new(rig.id, player.boosts)
	player.rigs[slot] = rig
	rig.sounded.connect(player.gun_sounded.emit)
	player.draw_gun(slot)
	if old:
		old.queue_free()
	player.guns_changed.emit()
