extends Node
## Autoload. The active asset catalog; the only place that names a catalog file.

const CATALOG: AssetCatalog = preload("res://assets/generated/catalog.tres")


func strip(asset_name: StringName) -> StripAnimation:
	assert(CATALOG.strips.has(asset_name), "Unknown strip: %s" % asset_name)
	return CATALOG.strips[asset_name]


func sound(asset_name: StringName) -> AudioStream:
	assert(CATALOG.sounds.has(asset_name), "Unknown sound: %s" % asset_name)
	return CATALOG.sounds[asset_name]
