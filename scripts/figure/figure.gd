class_name Figure
extends Node3D
## What the player script may ask of any hero on screen. HeroBody is the sculpted kind, BoxBody the
## placeholder kind. Both carry their weight the same way, through BodyWeight.

const EYES := 1.72
## Furthest the head turns sideways, and down.
const MOST_GAZE := Vector2(1.0, 0.75)
const GAZE_SPEED := 16.0

## Ground speed in metres per second, in world space.
var velocity := Vector2.ZERO
var weight := BodyWeight.new()
var fallen := false
## Both hands hold something overhead instead of the gun.
var carrying := false
var melee: Melee
## How high this hero's eyes are.
var eyes := EYES
## The place the hero looks at, in world space. Infinite: straight ahead.
var looking := Vector3.INF

var _gaze := Vector2.ZERO


## Where shots leave the gun, in world space.
func muzzle() -> Vector3:
	return global_position


## Puts this gun in the hero's hands, in place of the last one.
func hold(_rig: GunRig) -> void:
	pass


## What the right hand swings on a heavy swing, in place of the last one.
func arm(with: Melee) -> void:
	if melee:
		melee.queue_free()
	melee = with
	melee.set_meta("hero", self)


func kick() -> void:
	pass


## The head's own turn towards what the hero looks at: sideways, then down. It follows a little behind,
## as a head does, and gives up while the eyes are busy with a reload or a swing.
func gaze(delta: float, free: bool) -> Basis:
	var wanted := Vector2.ZERO
	if free and looking.is_finite():
		var to := to_local(looking) - Vector3(0, eyes, 0)
		wanted = Vector2(atan2(to.x, to.z), atan2(-to.y, Vector2(to.x, to.z).length())).clamp(-MOST_GAZE, MOST_GAZE)
	_gaze = _gaze.lerp(wanted, 1.0 - exp(-GAZE_SPEED * delta))
	return Basis(Vector3.UP, _gaze.x) * Basis(Vector3.RIGHT, _gaze.y)


func wind_up(seconds: float) -> void:
	if melee:
		melee.wind_up(seconds)


func swing() -> void:
	if melee:
		melee.swing()


func dodge() -> void:
	weight.jump()


## A whole-body move by name, see Act. Looks only.
func act(_move: String) -> void:
	pass


func flinch(push: Vector2) -> void:
	weight.shove(push)


## Knocked out. The player script is switched off at the same moment, so the figure runs on alone.
func fall(_push: Vector2) -> void:
	fallen = true
	process_mode = Node.PROCESS_MODE_ALWAYS


## World directions as the figure sees them.
func _local(flat: Vector2) -> Vector2:
	return flat.rotated(global_rotation.y)


static func lean_basis(lean: Vector2) -> Basis:
	var angle := lean.length()
	return Basis.IDENTITY if angle < 0.001 else Basis(Vector3(lean.y, 0, -lean.x) / angle, angle)
