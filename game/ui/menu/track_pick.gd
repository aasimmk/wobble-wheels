class_name TrackPick
## Groups Game.TRACKS by world for the two-step track pick (content plan A7):
## each track's WorldTheme says whether it is a nature world or a city, its
## tile icon and colour, and where its pin sits on the city map. Tracks that
## share a theme are one world (the four grey-box tracks).

static var _themes: Dictionary[String, WorldTheme] = {}


## The WorldTheme a track scene uses (the grey-box theme when it sets none),
## read from the packed scene without building the track.
static func theme_of(track_id: String) -> WorldTheme:
	if _themes.has(track_id):
		return _themes[track_id]
	var theme: WorldTheme = null
	var packed := load("res://game/tracks/%s.tscn" % track_id) as PackedScene
	if packed:
		var state := packed.get_state()
		for i in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"theme":
				theme = state.get_node_property_value(0, i) as WorldTheme
	if theme == null:
		theme = WorldTheme.default_theme()
	_themes[track_id] = theme
	return theme


## Worlds in `group` (WorldTheme.Group), in Game.TRACKS order. Each entry is
## {"theme": WorldTheme, "tracks": Array[String]}.
static func worlds(group: WorldTheme.Group) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var index := {}
	for id in Game.TRACKS:
		var theme := theme_of(id)
		if theme.group != group:
			continue
		var key := theme.resource_path if theme.resource_path != "" else theme.display_name
		if not index.has(key):
			index[key] = out.size()
			var tracks: Array[String] = []
			out.append({"theme": theme, "tracks": tracks})
		(out[index[key]]["tracks"] as Array[String]).append(id)
	return out


## The world entry holding `track_id`, or an empty dictionary.
static func world_of(track_id: String) -> Dictionary:
	var theme := theme_of(track_id)
	for world in worlds(theme.group):
		if track_id in world["tracks"]:
			return world
	return {}
