class_name MenuScreen
extends Control
## One page of the menus (title, join, track pick, settings). Menu keeps a
## stack of them: Esc or gamepad B goes back one page. A page can also live
## outside the Menu (the pause menu opens settings): then `menu` is null and
## going back emits `closed` for the host to handle.

## Going back was asked for on a page with no Menu.
signal closed

## Side of the corner Back button, and its gap to the window edge.
const BACK_SIDE := 110.0
const EDGE := 24.0
## Room for a page's tiles beside the Back button in the smallest window
## (1280 x 720): see make_content_centre().
const CONTENT_AREA := Vector2(1280.0 - BACK_SIDE - 3.0 * EDGE, 720.0 - 2.0 * EDGE)

var menu: Menu


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Called each time the page comes to the top of the stack.
func on_enter() -> void:
	var first := default_focus()
	if first:
		first.grab_focus.call_deferred()


## The control a gamepad lands on when the page opens.
func default_focus() -> Control:
	return null


## Back was pressed. Return true if the page handled it itself.
func on_back() -> bool:
	return false


## A round back-arrow button for the top-left corner.
func make_back_button() -> BigButton:
	var back := BigButton.new()
	back.icon_kind = &"back"
	back.custom_minimum_size = Vector2(BACK_SIDE, BACK_SIDE)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	back.position = Vector2(EDGE, EDGE)
	back.pressed.connect(go_back)
	return back


## A person in player `slot`'s colour at the top centre, shown only with two
## players, so each knows whose pick it is.
func make_player_badge(slot: int) -> Icon:
	var badge := Icon.make(&"person", 96, UiTheme.PLAYER_COLORS[slot])
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	badge.offset_top = EDGE
	badge.offset_left = -48
	badge.offset_right = 48
	badge.offset_bottom = EDGE + 96
	badge.visible = Game.player_count > 1
	return badge


## A full-page CenterContainer whose left edge sits right of the Back button,
## so a grid centred in it never covers the button (or its focus pop).
func make_content_centre() -> CenterContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_left = BACK_SIDE + 2.0 * EDGE
	centre.offset_top = EDGE
	centre.offset_right = -EDGE
	centre.offset_bottom = -EDGE
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return centre


## Leave this page: back one page in the Menu, or tell the host.
func go_back() -> void:
	if menu:
		menu.back()
	else:
		closed.emit()
