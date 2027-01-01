class_name Barrel
extends Hazard
## Displays a rolling barrel; BarrelMotion decides where it goes.

## Emitted on every step while a burning barrel is ready to become a fireball.
signal burnt_out(barrel: Barrel)
signal dented

const NAMES: Dictionary[BarrelKind.Type, String] = {
	BarrelKind.Type.WOOD: "barrel",
	BarrelKind.Type.BOUNCY: "bouncy",
	BarrelKind.Type.BURNING: "burning",
	BarrelKind.Type.STEEL: "steel",
}
## A steel barrel stands still and harmless after the first hit, long enough for another swing.
const STUN_SECONDS := 0.7
## The part of that during which the same swing cannot hit it again.
const RECOIL_SECONDS := 0.2
const WARNING_SECONDS := 1.2

var motion: BarrelMotion
var _is_dented := false
var _stun := 0.0

@onready var _sprite: StripSprite = $Sprite


func _ready() -> void:
	position = motion.position
	_show_state()


func _physics_process(delta: float) -> void:
	if _stun > 0.0:
		_stun -= delta
		return
	motion.step(delta)
	position = motion.shown_position()
	_show_state()
	if motion.is_gone():
		queue_free()
	elif motion.is_burnt_out():
		burnt_out.emit(self)


func is_harmless() -> bool:
	return _stun > 0.0


func points() -> int:
	return ScoreKeeper.STEEL_POINTS if _is_steel() else ScoreKeeper.SMASH_POINTS


func debris_colors() -> Array[Color]:
	match motion.kind:
		BarrelKind.Type.BOUNCY:
			return [Color("1f9e8f"), Color("14695f"), Color("ffd23f")]
		BarrelKind.Type.BURNING:
			return [Color("d83a3a"), Color("f08a24"), Color("ffd23f")]
		BarrelKind.Type.STEEL:
			return [Color("9aa5b8"), Color("5b6580"), Color("f4f4f0")]
		_:
			return [Color("b87034"), Color("703e1e"), Color("9aa5b8")]


## The first hit only dents a steel barrel.
func smash() -> void:
	if _stun > STUN_SECONDS - RECOIL_SECONDS:
		return
	if _is_steel() and not _is_dented:
		_is_dented = true
		_stun = STUN_SECONDS
		_show_state()
		dented.emit()
		return
	super()


func _is_steel() -> bool:
	return motion.kind == BarrelKind.Type.STEEL


func _show_state() -> void:
	var is_on_ladder := motion.mode == BarrelMotion.Mode.LADDER
	var barrel_name := "dented" if _is_dented else NAMES[motion.kind]
	_sprite.play(StringName(barrel_name + ("_drop" if is_on_ladder else "_roll")))
	_sprite.flip_h = motion.direction < 0
	if motion.kind == BarrelKind.Type.BURNING and motion.fuse < WARNING_SECONDS:
		var is_bright := int(motion.fuse * 12.0) % 2 == 0
		_sprite.modulate = Color(1.0, 0.85, 0.4) if is_bright else Color.WHITE
