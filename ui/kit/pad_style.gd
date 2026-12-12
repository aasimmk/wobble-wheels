class_name PadStyle
extends RefCounted
## Names for gamepad buttons and sticks that match what is printed on the pad
## (audio and settings plan, C2). The style is picked from the pad's reported
## name and falls back to a generic set.
##
## Godot matches buttons by position, so JOY_BUTTON_A is the bottom face
## button on every pad, whatever letter or shape it carries.

enum Style { XBOX, PLAYSTATION, NINTENDO, GENERIC }

## Lower-case fragments of Input.get_joy_name() that give a style away,
## checked in this order.
const _NAME_FRAGMENTS := {
	Style.XBOX: ["xbox", "x-box", "xinput", "x-input"],
	Style.PLAYSTATION: ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"],
	Style.NINTENDO: ["nintendo", "switch", "joy-con", "joycon"],
}
## Names some pads report that are too plain to match as a fragment.
const _EXACT_NAMES := {
	"wireless controller": Style.PLAYSTATION,
	"pro controller": Style.NINTENDO,
}

const _DPAD := {
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}
const _BUTTONS := {
	Style.XBOX: {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Home", JOY_BUTTON_START: "Start",
		JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	},
	Style.PLAYSTATION: {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_BACK: "Share", JOY_BUTTON_GUIDE: "PS", JOY_BUTTON_START: "Options",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	},
	Style.NINTENDO: {
		JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
		JOY_BUTTON_BACK: "-", JOY_BUTTON_GUIDE: "Home", JOY_BUTTON_START: "+",
		JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
		JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
	},
	# Unknown pad: face buttons by position, since its letters are anyone's guess.
	Style.GENERIC: {
		JOY_BUTTON_A: "Face-Down", JOY_BUTTON_B: "Face-Right",
		JOY_BUTTON_X: "Face-Left", JOY_BUTTON_Y: "Face-Up",
		JOY_BUTTON_BACK: "Select", JOY_BUTTON_GUIDE: "Home", JOY_BUTTON_START: "Start",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	},
}
## Left and right trigger.
const _TRIGGERS := {
	Style.XBOX: ["LT", "RT"],
	Style.PLAYSTATION: ["L2", "R2"],
	Style.NINTENDO: ["ZL", "ZR"],
	Style.GENERIC: ["L2", "R2"],
}


## The style for a pad that reports `pad_name`; GENERIC if nothing matches.
static func for_name(pad_name: String) -> Style:
	var lower := pad_name.strip_edges().to_lower()
	if _EXACT_NAMES.has(lower):
		var exact: Style = _EXACT_NAMES[lower]
		return exact
	for style: Style in _NAME_FRAGMENTS:
		for fragment: String in _NAME_FRAGMENTS[style]:
			if lower.contains(fragment):
				return style
	return Style.GENERIC


## The style of connected pad `device`. A device that isn't connected (or -1)
## stands for the first connected pad; with none at all the style is GENERIC.
static func for_device(device: int) -> Style:
	var pads := Input.get_connected_joypads()
	if not pads.has(device):
		if pads.is_empty():
			return Style.GENERIC
		device = pads[0]
	return for_name(Input.get_joy_name(device))


static func button_name(style: Style, button: int) -> String:
	if _DPAD.has(button):
		var direction: String = _DPAD[button]
		return direction
	var names: Dictionary = _BUTTONS[style]
	var text: String = names.get(button, "B%d" % button)
	return text


## One direction of a stick, or a trigger.
static func axis_name(style: Style, axis: int, positive: bool) -> String:
	match axis:
		JOY_AXIS_LEFT_X: return "LS-Right" if positive else "LS-Left"
		JOY_AXIS_LEFT_Y: return "LS-Down" if positive else "LS-Up"
		JOY_AXIS_RIGHT_X: return "RS-Right" if positive else "RS-Left"
		JOY_AXIS_RIGHT_Y: return "RS-Down" if positive else "RS-Up"
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
			var triggers: Array = _TRIGGERS[style]
			var trigger: String = triggers[0 if axis == JOY_AXIS_TRIGGER_LEFT else 1]
			return trigger
	return "Axis%d%s" % [axis, "+" if positive else "-"]


## The name of one InputRouter gamepad binding: ["button", index, 0.0] or
## ["axis", index, -1.0 or 1.0].
static func binding_name(style: Style, binding: Array) -> String:
	if binding[0] == "button":
		return button_name(style, int(binding[1]))
	return axis_name(style, int(binding[1]), float(binding[2]) > 0.0)
