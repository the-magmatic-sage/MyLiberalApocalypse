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
## Shoot was pressed while both hands were full.
signal threw(from: Vector2, direction: Vector2)

const CRIT_DAMAGE := 2.0
## Heroes with a real model. Any other would be a box figure.
const SCULPTED: Array[String] = ["chad", "dot", "mark", "roxy", "aleika", "red"]

var swarm: Swarm
var boosts := Boosts.new()
var hero := ""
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
## At the weapon bench, where the gun works but the hero stands still.
var practising := false
## Carrying something heavy: shooting throws it, and walking is slower.
var hands_full := false
var burden := 1.0
## The gun a Fact Checker disputes, or -1. It does `disputed_power` of its harm.
var disputed := -1
var disputed_power := 1.0

## The sculpted hero, or null while this hero is still a box figure.
var body: HeroBody
var _stats: Dictionary = Db.table("player")
var _stick_aim := false
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _safe_for := 0.0
var _since_hurt := 0.0
var _dodge_pulse := 0.0
var figure: Figure
var dresser: Dresser
var _shoved := Vector2.ZERO
var _swing_windup := 0.0
var _swing_wait := 0.0
var rng := RandomNumberGenerator.new()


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
	hero = id
	character = Db.row("characters", id)
	boosts.clear()
	for stat: String in character["bonuses"]:
		boosts.add(stat, float(character["bonuses"][stat]))
	health = max_health()
	if figure != null:
		figure.queue_free()
	for old in companions:
		old.queue_free()
	body = HeroBody.new() if id in SCULPTED else null
	if body:
		body.model = "res://assets/models/%s.glb" % id
	figure = body if body else BoxBody.new(id)
	figure.add_child(Shapes.ring(Color(character["colour"] as String)))
	take_guns()
	figure.arm(Melee.new(Armoury.melee(id)))
	add_child(figure)
	dresser = Dresser.new()
	figure.add_child(dresser)
	dresser.dress(Wardrobe.outfit(id))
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
func take_guns(index := 0, ids := Armoury.carried) -> void:
	if Armoury.carried.is_empty():
		Armoury.load_saved()
		ids = Armoury.carried
	for old in rigs:
		old.queue_free()
	rigs.clear()
	weapons.clear()
	for id in ids:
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
	figure.hold(rig())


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


func heal(amount: float, quietly := false) -> void:
	if amount > 0.0 and health < max_health() and not quietly:
		healed.emit()
	health = minf(max_health(), health + amount)


func flat() -> Vector2:
	return Vector2(global_position.x, global_position.z)


## Where shots leave the gun, seen from above.
func muzzle() -> Vector2:
	var at := figure.muzzle()
	return Vector2(at.x, at.z)


func _physics_process(delta: float) -> void:
	for item in weapons:
		item.tick(delta, item == weapon())
	dodge_wait = maxf(0.0, dodge_wait - delta)
	_safe_for = maxf(0.0, _safe_for - delta)
	_swing_wait = maxf(0.0, _swing_wait - delta)
	_since_hurt += delta
	if _since_hurt > float(_stats["regen"]["delay"]):
		heal(float(_stats["regen"]["per_second"]) * delta, true)
	_stick_aim = Gunplay.aim(self, _stick_aim)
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
	figure.carrying = hands_full
	if hands_full:
		if Input.is_action_just_pressed("shoot"):
			threw.emit(flat(), aim)
	elif Input.is_action_pressed("shoot") and _swing_windup <= 0.0 and _dodge_left <= 0.0:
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
		rolled(float(stats["damage"]), float(stats["crit"])) * gun_power(), float(stats["knockback"]), Wounds.Kind.BLAST)


func gun_power() -> float:
	return disputed_power if weapon_index == disputed else 1.0


## Something big pushes the hero this way, in metres per second. It wears off fast.
func shove(push: Vector2) -> void:
	if _safe_for <= 0.0 or _dodge_left <= 0.0:
		_shoved = push
		figure.flinch(push * 0.3)


func take_damage(amount: float) -> void:
	if invincible or _safe_for > 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - boosts.lowered(amount, "armour"))
	_safe_for = float(_stats["hurt_invulnerable"])
	figure.flinch(-aim * 2.4)
	_since_hurt = 0.0
	hurt.emit()
	if health <= 0.0:
		figure.fall(-aim * 5.0)
		died.emit()


func start_dodge(direction: Vector2) -> bool:
	if dodge_wait > 0.0 or _swing_windup > 0.0:
		return false
	var dodge: Dictionary = _stats["dodge"]
	_dodge_dir = direction.normalized()
	_dodge_left = float(dodge["time"])
	_dodge_pulse = 0.0
	figure.dodge()
	dodge_wait = boosts.lowered(float(dodge["recovery"]), "dodge_recovery")
	_safe_for = maxf(_safe_for, float(dodge["invulnerable"]))
	dodged.emit()
	return true


func _update_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dodge"):
		start_dodge(input if input.length() > 0.1 else aim)
	var carry := burden if hands_full else float(weapon().stats.get("carry", 1.0))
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
	flat_velocity += _shoved
	_shoved = _shoved.lerp(Vector2.ZERO, minf(1.0, 7.0 * delta)) if _shoved.length() > 0.3 else Vector2.ZERO
	velocity = Vector3(flat_velocity.x, 0.0, flat_velocity.y)
	move_and_slide()
	global_position.y = Ground.height(flat())
	figure.velocity = flat_velocity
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
		rolled(float(row["damage"])), float(row["knockback"]))


## Damage after boosts, doubled on a critical hit.
func rolled(base: float, extra_crit := 0.0) -> float:
	var amount := boosts.raised(base, "damage")
	return amount * CRIT_DAMAGE if rng.randf() < boosts.bonus("crit", extra_crit) else amount


func _update_swing(delta: float) -> void:
	var swing: Dictionary = _stats["swing"]
	if _swing_windup > 0.0:
		_swing_windup -= delta
		if _swing_windup <= 0.0:
			_swing_wait = float(swing["recovery"])
			figure.swing()
			swung.emit(swarm.damage_arc(flat(), aim, float(swing["arc_degrees"]),
				boosts.raised(float(swing["range"]), "area"), rolled(float(swing["damage"]) * float(character.get("swing", 1.0))), float(swing["knockback"]),
				Wounds.Kind.BLADE if figure.melee and figure.melee.cuts() else Wounds.Kind.BLUNT))
	elif Input.is_action_just_pressed("swing") and _swing_wait <= 0.0:
		_swing_windup = float(swing["windup"])
		winding_up.emit()
		figure.wind_up(_swing_windup)


func _fire() -> void:
	Gunplay.fire(self)
