class_name AssetCatalog
extends Resource
## Maps logical asset names to files. To reskin the game, supply another catalog.

@export var strips: Dictionary[StringName, StripAnimation] = {}
@export var sounds: Dictionary[StringName, AudioStream] = {}
