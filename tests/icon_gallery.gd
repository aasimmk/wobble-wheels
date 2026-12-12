extends Control
## Lays out every Icon kind plus sample BigButtons.
##   godot --path . res://tests/icon_gallery.tscn [-- --out=/abs/path.png]
## With --out it waits three frames, saves the viewport to that path and quits.

const COLUMNS := 12
const BACKGROUND := Color("12284a")


func _ready() -> void:
	var out_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	if out_path != "":
		var window := get_window()
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		window.size = Vector2i(1280, 960)

	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = BACKGROUND
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for kind in Icon.KINDS:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var icon := Icon.make(kind, 72.0, Color.WHITE)
		cell.add_child(icon)
		var label := Label.new()
		label.text = String(kind)
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_constant_override("outline_size", 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		grid.add_child(cell)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	column.add_child(buttons)
	var plain := BigButton.new()
	plain.icon_kind = &"play"
	buttons.add_child(plain)
	var selected := BigButton.new()
	selected.icon_kind = &"car"
	selected.icon_color = UiTheme.PLAYER_COLORS[0]
	selected.selected = true
	buttons.add_child(selected)
	var tinted := BigButton.new()
	tinted.icon_kind = &"trophy"
	tinted.icon_color = UiTheme.ACCENT
	tinted.tile_color = UiTheme.GOOD
	buttons.add_child(tinted)
	var captioned := BigButton.new()
	captioned.icon_kind = &"gear"
	captioned.caption = "Settings"
	buttons.add_child(captioned)
	var focused := BigButton.new()
	focused.icon_kind = &"flag"
	buttons.add_child(focused)
	focused.grab_focus.call_deferred()

	if out_path != "":
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_path)
		get_tree().quit()
