class_name WeatherSign
extends Control
## A raindrop or a snowflake on a dark disc in the bottom-right corner of a
## world tile, track tile or city pin, so a child sees before picking that it
## rains or snows there (weather and laps plan, A7 and W3). It shows the
## weather the world has now (WeatherDef.for_theme(): its own weather under
## Always, this visit's roll under Surprise) and follows the Weather setting
## as it changes. Opposite corner to the TrophyBadge, the same
## size. Arena posters carry their own weather picture and don't use this.

## Sign side as a share of the tile's shorter side, and its limits: the same
## as TrophyBadge, so the two corners match.
const SHARE := TrophyBadge.SHARE
const MIN_SIDE := TrophyBadge.MIN_SIDE
const MAX_SIDE := TrophyBadge.MAX_SIDE
const INSET := TrophyBadge.INSET

var theme_def: WorldTheme
var _icon: Icon


## Put the weather sign for `theme` in the bottom-right corner of `tile` and
## return it. Added for every tile, so turning the setting on later shows it.
static func attach(tile: Control, theme: WorldTheme) -> WeatherSign:
	var sign_node := WeatherSign.new()
	sign_node.name = "WeatherSign"
	sign_node.theme_def = theme
	var side := clampf(minf(tile.custom_minimum_size.x, tile.custom_minimum_size.y) * SHARE, MIN_SIDE, MAX_SIDE)
	var inset := side * INSET
	sign_node.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sign_node.offset_left = -side - inset
	sign_node.offset_right = -inset
	sign_node.offset_top = -side - inset
	sign_node.offset_bottom = -inset
	# BigButton builds its picture in _ready, after this is added: draw above it.
	sign_node.z_index = 1
	tile.add_child(sign_node)
	return sign_node


## The sign `theme` shows now: &"raindrop", &"snowflake", or &"" for none
## (a clear world, a Surprise roll that came up clear, or Weather off).
static func kind_for(theme: WorldTheme) -> StringName:
	var weather := WeatherDef.for_theme(theme)
	if weather == null:
		return &""
	return &"snowflake" if weather.kind == WeatherDef.Kind.SNOW else &"raindrop"


func kind() -> StringName:
	return kind_for(theme_def)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = Icon.make(&"raindrop", 8.0)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_icon)
	resized.connect(_fit_icon)
	Settings.changed.connect(_on_setting_changed)
	_refresh()
	_fit_icon()


func _refresh() -> void:
	var k := kind()
	visible = k != &""
	if _icon and k != &"":
		_icon.kind = k


func _on_setting_changed(key: StringName) -> void:
	if key == &"game/weather":
		_refresh()


func _fit_icon() -> void:
	var pad := minf(size.x, size.y) * 0.18
	_icon.offset_left = pad
	_icon.offset_top = pad
	_icon.offset_right = -pad
	_icon.offset_bottom = -pad
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	draw_circle(c + Vector2(0, r * 0.08), r, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(c, r, UiTheme.PAPER, true, -1.0, true)
	draw_circle(c, r * 0.86, UiTheme.INK, true, -1.0, true)
