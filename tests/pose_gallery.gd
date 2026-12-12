extends Control
## Victory poses side by side, for stills (racers plan, phase 3): one stand
## per racer below, each striking its kind's VictoryPose on start, as on the
## finish screen. Not a test; look at it.
##   godot --path . res://tests/pose_gallery.tscn -- --screenshot=/abs/poses.png --wait=0.9
## --wait=0.9 catches the poses mid-move, --wait=3 the held cheer. --calm
## plays the Calm screen version; --outfit=1 dresses the characters in their
## alternate suits.

const RACERS: Array[String] = ["pip", "boulder", "kite_kid", "wren", "whirly", "jet_juno", "zip_zola", "dot_dash"]
const COLUMNS := 4


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.1, 0.2)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grid)
	var calm := DevTools.args.has("calm")
	var tables: Array[CarTurntable] = []
	for i in RACERS.size():
		var def := Game.car_def(RACERS[i])
		var table := CarTurntable.new()
		table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.size_flags_vertical = Control.SIZE_EXPAND_FILL
		table.paint = def.default_color
		table.skin = CharacterModel.SKIN_TONES[i % CharacterModel.SKIN_TONES.size()]
		table.outfit = Game.outfit(0)
		table.def = def
		grid.add_child(table)
		tables.append(table)
	await get_tree().process_frame
	for table in tables:
		table.celebrate(calm)
