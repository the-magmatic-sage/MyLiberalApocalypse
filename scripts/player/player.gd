class_name Player
extends CharacterBody3D
## The player: move, aim, shoot, dodge and heavy swing.

signal died
signal hurt
signal shot(ends: PackedVector2Array)
## A grenade left the gun: from, direction, and the gun's numbers.
signal lobbed(from: Vector2, direction: Vector2, stats: Dictionary)
## The gun in hand made a sound of its own, such as a magazine going in.
signal gun_sounded(what: String)
signal dry_fired
## The rigs are new, so whoever listens to them must do it again.
signal guns_changed
signal winding_up
signal swung(hits: int)
signal dodged
signal healed
signal crit(at: Vector2, amount: float)
signal companion_fired(from: Vector2, to: Vector2)
signal skill_shown(radius: float)

const CRIT_DAMAGE := 2.0
## Heroes with a real model. The others are box figures until theirs is made.
const SCULPTED: Array[String] = ["chad"]

var swarm: Swarm
var boosts := Boosts.new()
var character: Dictionary = {}
var companions: Array[Companion] = []
var skill: Skill
var health := 100.0
var aim := Vector2(0, 1)
var invincible := false
var weapon_index := 0
var weapons: Array[Weapon] = []
## What each weapon looks like in the hands, in the same order.
var rigs: Array[GunRig] = []
var dodge_wait := 0.0

## The sculpted hero, or null while this hero is still a box figure.
var body: HeroBody
var _stats: Dictionary = Db.table("player")
var _stick_aim := false
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _safe_for := 0.0
var _dodge_pulse := 0.0
var _figure: Figure
var _swing_windup := 0.0
var _swing_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	become("chad")


## The gun on the hero's back is in no tree, so nobody else would free it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for stowed in rigs:
			if is_instance_valid(stowed) and stowed.get_parent() == null:
				stowed.free()


func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)


## Starts over as this character, without any Gains.
func become(id: String) -> void:
	character = Db.row("characters", id)
	boosts.clear()
	for stat: String in character["bonuses"]:
		boosts.add(stat, float(character["bonuses"][stat]))
	health = max_health()
	if _figure != null:
		_figure.queue_free()
	for old in companions:
		old.queue_free()
	body = HeroBody.new() if id in SCULPTED else null
	_figure = body if body else BoxBody.new(id)
	_figure.add_child(Shapes.ring(Color(character["colour"] as String)))
	add_child(_figure)
	take_guns()
	companions.clear()
	var row: Dictionary = character.get("companions", {})
	for i in int(row.get("count", 0)):
		var companion := Companion.new(row, TAU * i / float(row["count"]))
		companion.swarm = swarm
		companion.boosts = boosts
		companion.fired.connect(companion_fired.emit)
		companions.append(companion)
		add_child(companion)
	skill = Skill.new(self)


## Fetches the guns chosen at the weapon bench, full and ready.
func take_guns(index := 0) -> void:
	if Armoury.carried.is_empty():
		Armoury.load_saved()
	for old in rigs:
		old.queue_free()
	rigs.clear()
	weapons.clear()
	for id in Armoury.carried:
		weapons.append(Weapon.new(id, boosts))
		var rig := GunRig.new(id)
		rig.sounded.connect(gun_sounded.emit)
		rigs.append(rig)
	draw_gun(index)
	guns_changed.emit()


## Brings this gun up. A half-finished reload starts again when its gun comes back.
func draw_gun(index: int) -> void:
	weapon().cancel_reload()
	weapon_index = index
	_figure.hold(rig())


func rig() -> GunRig:
	return rigs[weapon_index]


func weapon() -> Weapon:
	return weapons[weapon_index]


func max_health() -> float:
	return boosts.raised(float(_stats["health"]), "max_health")


func pickup_radius() -> float:
	return boosts.raised(float(_stats["pickup_radius"]), "pickup_radius")


func protect(seconds: float) -> void:
	_safe_for = maxf(_safe_for, seconds)


func heal(amount: float) -> void:
	if amount > 0.0 and health < max_health():
		healed.emit()
	health = minf(max_health(), health + amount)


func flat() -> Vector2:
	return Vector2(global_position.x, global_position.z)


## Where shots leave the gun, seen from above.
func muzzle() -> Vector2:
	var at := _figure.muzzle()
	return Vector2(at.x, at.z)


func _physics_process(delta: float) -> void:
	for item in weapons:
		item.tick(delta, item == weapon())
	dodge_wait = maxf(0.0, dodge_wait - delta)
	_safe_for = maxf(0.0, _safe_for - delta)
	_swing_wait = maxf(0.0, _swing_wait - delta)
	_update_aim()
	_update_move(delta)
	_update_swing(delta)
	skill.tick(delta)
	if Input.is_action_just_pressed("skill"):
		skill.use()
	for companion in companions:
		companion.step(delta, flat())
	if Input.is_action_just_pressed("swap_weapon"):
		draw_gun((weapon_index + 1) % weapons.size())
	if Input.is_action_just_pressed("reload"):
		weapon().reload()
	if Input.is_action_pressed("shoot") and _swing_windup <= 0.0 and _dodge_left <= 0.0:
		if weapon().try_fire():
			_fire()
		elif Input.is_action_just_pressed("shoot") and weapon().has_magazine() and weapon().rounds == 0:
			dry_fired.emit()


## Stops with the player on menus. The weapon bench moves the gun itself.
func _process(delta: float) -> void:
	rig().step(delta, weapon())


## For the weapon bench, where the player itself stands still.
func practise(delta: float, firing: bool) -> void:
	aim = Vector2(sin(rotation.y), cos(rotation.y))
	weapon().tick(delta)
	if firing and weapon().try_fire():
		_fire()
	rig().step(delta, weapon())


## A grenade lands: everyone near it is hit once.
func blast(at: Vector2, stats: Dictionary) -> int:
	return swarm.damage_arc(at, aim, 360.0, boosts.raised(float(stats["blast"]), "area"),
		_rolled(float(stats["damage"]), float(stats["crit"])), float(stats["knockback"]))


func take_damage(amount: float) -> void:
	if invincible or _safe_for > 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - boosts.lowered(amount, "armour"))
	_safe_for = float(_stats["hurt_invulnerable"])
	_figure.flinch(-aim * 2.4)
	hurt.emit()
	if health <= 0.0:
		_figure.fall(-aim * 5.0)
		died.emit()


func start_dodge(direction: Vector2) -> bool:
	if dodge_wait > 0.0 or _swing_windup > 0.0:
		return false
	var dodge: Dictionary = _stats["dodge"]
	_dodge_dir = direction.normalized()
	_dodge_left = float(dodge["time"])
	_dodge_pulse = 0.0
	_figure.dodge()
	dodge_wait = boosts.lowered(float(dodge["recovery"]), "dodge_recovery")
	_safe_for = maxf(_safe_for, float(dodge["invulnerable"]))
	dodged.emit()
	return true


func _update_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dodge"):
		start_dodge(input if input.length() > 0.1 else aim)
	var carry := float(weapon().stats.get("carry", 1.0))
	var flat_velocity := input * boosts.raised(float(_stats["move_speed"]), "move_speed") * carry
	if _dodge_left > 0.0:
		var dodge: Dictionary = _stats["dodge"]
		# The last step is shortened so the distance never depends on frame rate.
		var share := minf(1.0, _dodge_left / delta)
		flat_velocity = _dodge_dir * float(dodge["distance"]) / float(dodge["time"]) * share
		_dodge_left -= delta
		_hit_while_dodging(delta)
	elif _swing_windup > 0.0:
		flat_velocity *= 0.35
	velocity = Vector3(flat_velocity.x, 0.0, flat_velocity.y)
	move_and_slide()
	global_position.y = Ground.height(flat())
	_figure.velocity = flat_velocity
	rotation.y = atan2(aim.x, aim.y)


func _hit_while_dodging(delta: float) -> void:
	if not character.has("dodge_hit"):
		return
	_dodge_pulse -= delta
	if _dodge_pulse > 0.0:
		return
	var row: Dictionary = character["dodge_hit"]
	_dodge_pulse = float(_stats["dodge"]["time"]) / float(row["pulses"])
	swarm.damage_arc(flat(), _dodge_dir, 360.0, boosts.raised(float(row["radius"]), "area"),
		_rolled(float(row["damage"])), float(row["knockback"]))


## Damage after boosts, doubled on a critical hit.
func _rolled(base: float, extra_crit := 0.0) -> float:
	var amount := boosts.raised(base, "damage")
	return amount * CRIT_DAMAGE if _rng.randf() < boosts.bonus("crit", extra_crit) else amount


func _update_aim() -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.3:
		_stick_aim = true
		aim = stick.normalized()
	elif Input.get_last_mouse_velocity() != Vector2.ZERO:
		_stick_aim = false
	var camera := get_viewport().get_camera_3d()
	if _stick_aim or camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var hit: Variant = Plane(Vector3.UP, 0.9).intersects_ray(origin, camera.project_ray_normal(mouse))
	if hit is Vector3:
		var offset := Vector2(hit.x, hit.z) - flat()
		if offset.length() > 0.2:
			aim = offset.normalized()


func _update_swing(delta: float) -> void:
	var swing: Dictionary = _stats["swing"]
	if _swing_windup > 0.0:
		_swing_windup -= delta
		if _swing_windup <= 0.0:
			_swing_wait = float(swing["recovery"])
			_figure.swing()
			swung.emit(swarm.damage_arc(flat(), aim, float(swing["arc_degrees"]),
				boosts.raised(float(swing["range"]), "area"), _rolled(float(swing["damage"]) * float(character.get("swing", 1.0))), float(swing["knockback"])))
	elif Input.is_action_just_pressed("swing") and _swing_wait <= 0.0:
		_swing_windup = float(swing["windup"])
		winding_up.emit()
		_figure.wind_up(_swing_windup)


func _fire() -> void:
	var stats := weapon().stats
	var marksman: Dictionary = character.get("marksman", {})
	var half := deg_to_rad(float(stats["spread_degrees"])) * 0.5 * float(marksman.get("spread", 1.0))
	var reach := float(stats["range"]) * float(marksman.get("range", 1.0))
	var ends := PackedVector2Array()
	rig().fire()
	_figure.kick()
	if stats.has("blast"):
		lobbed.emit(muzzle(), aim.rotated(_rng.randf_range(-half, half)), stats.merged({"range": reach}, true))
		shot.emit(ends)
		return
	for i in int(stats["pellets"]):
		var direction := aim.rotated(_rng.randf_range(-half, half))
		var amount := _rolled(float(stats["damage"]), float(stats["crit"]))
		var end := swarm.damage_ray(flat(), direction, reach,
			amount, float(stats["knockback"]), int(stats["pierce"]))
		ends.append(end)
		if swarm.last_hits > 0 and amount > boosts.raised(float(stats["damage"]), "damage"):
			crit.emit(end, amount)
	shot.emit(ends)
