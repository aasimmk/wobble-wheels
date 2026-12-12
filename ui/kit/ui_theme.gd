class_name UiTheme
## The game's one Theme, built in code and shared by every screen: chunky
## rounded buttons, a thick yellow focus ring a child can follow with a
## gamepad, and big outlined text. Assign `UiTheme.get_theme()` to the top
## Control of a screen; children inherit it.
##
## The display font is Baloo 2 (SIL OFL, assets/fonts/), a rounded display
## face set to its ExtraBold weight, drawn with a thick ink outline and a soft
## shadow so numbers read over sky, grass or road.

const INK := Color("1d3557")
const PAPER := Color("f1faee")
const SKY := Color("a8dadc")
const ACCENT := Color("ffd23f")
const GOOD := Color("2a9d8f")
const BUTTON := Color("457b9d")
const BUTTON_HOVER := Color("5a93b8")
const BUTTON_PRESSED := Color("35607d")
const PANEL := Color(0.11, 0.21, 0.34, 0.86)
const SHADE := Color(0.0, 0.0, 0.0, 0.45)
## Player colours: red for player 1, blue for player 2 (see the palette rules
## in docs/VISUAL_POLISH_PLAN.md). Scenery never uses these near the road.
const PLAYER_COLORS: Array[Color] = [Color("e63946"), Color("2f6fde")]
## AI paints, chosen to stay clear of the two player colours.
const AI_COLORS: Array[Color] = [Color("2bb673"), Color("ff9f1c"), Color("9b5de5"), Color("f15bb5"), Color("d9dde3")]
## Medal colours for 1st to 3rd.
const MEDALS: Array[Color] = [Color("ffd23f"), Color("c9d1d9"), Color("d4874e")]

const FONT_SIZE := 34
const BIG_FONT_SIZE := 64
const HUGE_FONT_SIZE := 200

const FONT_FILE := preload("res://assets/fonts/Baloo2.ttf")
## Baloo 2 is a variable font; 800 is its ExtraBold.
const FONT_WEIGHT := 800
## Outline widths, in pixels at the theme's base size.
const LABEL_OUTLINE := 12
const BUTTON_OUTLINE := 10

static var _theme: Theme
static var _font: FontVariation


## The chunky display font every Label and Button uses. Also for Label3D.
static func display_font() -> FontVariation:
	if _font:
		return _font
	var f := FontVariation.new()
	f.base_font = FONT_FILE
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): FONT_WEIGHT}
	f.spacing_glyph = 1
	_font = f
	return f


## A soft rounded panel with a drop shadow, in `tint` (HUD boxes, pause,
## results). `margin` is the inner padding.
static func panel_style(tint: Color = PANEL, radius: int = 28, margin: int = 24) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = tint
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(margin)
	box.set_border_width_all(3)
	box.border_width_bottom = 6
	box.border_color = Color(tint.lightened(0.35), 0.55)
	box.border_blend = true
	box.shadow_color = SHADE
	box.shadow_size = 12
	box.shadow_offset = Vector2(0, 6)
	box.anti_aliasing = true
	return box


## Panel colour for player `slot` (0 or 1): their colour, deep enough for
## white numbers on top. -1 gives the plain ink panel.
static func player_panel_color(slot: int) -> Color:
	if slot < 0 or slot >= PLAYER_COLORS.size():
		return PANEL
	return Color(PLAYER_COLORS[slot].darkened(0.3), 0.9)


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = display_font()
	t.default_font_size = FONT_SIZE

	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", LABEL_OUTLINE)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.35))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 4)
	t.set_constant("shadow_outline_size", "Label", LABEL_OUTLINE)

	var normal := _box(BUTTON, 22)
	var hover := _box(BUTTON_HOVER, 22)
	var pressed := _box(BUTTON_PRESSED, 22)
	var disabled := _box(Color(0.4, 0.45, 0.5, 0.7), 22)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(26)
	focus.set_border_width_all(7)
	focus.border_color = ACCENT
	focus.expand_margin_left = 5
	focus.expand_margin_right = 5
	focus.expand_margin_top = 5
	focus.expand_margin_bottom = 5
	for type in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("hover_pressed", type, pressed)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, Color.WHITE)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, Color.WHITE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_outline_color", type, INK)
		t.set_constant("outline_size", type, BUTTON_OUTLINE)

	var panel := panel_style()
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	# Sliders: a fat track and a big round grabber.
	var track := _box(Color(1, 1, 1, 0.25), 14)
	track.content_margin_top = 14
	track.content_margin_bottom = 14
	var fill := _box(ACCENT, 14)
	fill.content_margin_top = 14
	fill.content_margin_bottom = 14
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var grabber := _circle_texture(44, Color.WHITE, INK)
	t.set_icon("grabber", "HSlider", grabber)
	t.set_icon("grabber_highlight", "HSlider", _circle_texture(48, ACCENT, INK))
	t.set_stylebox("focus", "HSlider", focus)
	_theme = t
	return t


static func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(16)
	box.border_color = color.darkened(0.3)
	box.border_width_bottom = 6
	box.anti_aliasing = true
	return box


static func _circle_texture(size: int, fill: Color, edge: Color) -> ImageTexture:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length()
			if d <= c - 4.0:
				image.set_pixel(x, y, fill)
			elif d <= c:
				image.set_pixel(x, y, edge)
	return ImageTexture.create_from_image(image)
