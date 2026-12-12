class_name SoundBank
extends Resource
## Every sound effect by id (audio and settings plan, A1). Built by
## tools/make_sound_bank.gd from assets/audio/manifest.json.

@export var sounds: Array[SoundDef] = []


func find(id: StringName) -> SoundDef:
	for s in sounds:
		if s.id == id:
			return s
	return null
