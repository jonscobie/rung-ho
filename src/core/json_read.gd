class_name JsonRead
extends RefCounted
## Type-checked access to decoded JSON, which is always untrusted.
## Godot decodes every JSON number as a float.

const MAX_INT := 1_000_000_000.0


static func is_number(value: Variant) -> bool:
	if value is int:
		return true
	if not value is float:
		return false
	var number: float = value
	return is_finite(number)


static func is_int(value: Variant) -> bool:
	if not is_number(value):
		return false
	var number := to_float(value)
	return absf(number) <= MAX_INT and number == floorf(number)


static func has_int(row: Dictionary, key: String) -> bool:
	return is_int(row.get(key))


static func to_float(value: Variant) -> float:
	if value is int:
		var whole: int = value
		return float(whole)
	var number: float = value
	return number


static func to_int(value: Variant) -> int:
	return int(to_float(value))
