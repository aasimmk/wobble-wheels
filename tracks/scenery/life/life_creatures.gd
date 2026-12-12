class_name LifeCreatures
## Creature meshes for ambient life (ambient life plan, A4). See LifeMeshes
## for the contract every mesh keeps: flat faces with sRGB vertex colours,
## nose to -Z, flyers and swimmers centred on the body, walkers on y = 0,
## floaters with the waterline at y = 0, UV.x for the moving part and UV.y
## for constant glow. Friendly faces, no teeth (ambient life plan, Part C).

## Budget group of every kind built here (LifeMeshes.TINY, SMALL or BIG).
const BUDGETS := {
	"gull": LifeMeshes.TINY, "pigeon": LifeMeshes.TINY, "parrot": LifeMeshes.TINY,
	"toucan": LifeMeshes.TINY, "tern": LifeMeshes.TINY, "hawk": LifeMeshes.TINY,
	"seabird": LifeMeshes.TINY, "cockatoo": LifeMeshes.TINY, "swallow": LifeMeshes.TINY,
	"ibis": LifeMeshes.TINY, "falcon": LifeMeshes.TINY, "parakeet": LifeMeshes.TINY,
	"fruit_bat": LifeMeshes.TINY,
	"pterosaur": LifeMeshes.SMALL, "turtle": LifeMeshes.SMALL, "ray": LifeMeshes.SMALL,
	"bee": LifeMeshes.TINY, "jelly_bee": LifeMeshes.TINY, "dragonfly": LifeMeshes.TINY,
	"firefly": LifeMeshes.TINY, "ember": LifeMeshes.TINY, "jellyfish": LifeMeshes.SMALL,
	"big_butterfly": LifeMeshes.TINY,
	"dolphin": LifeMeshes.SMALL, "leap_fish": LifeMeshes.SMALL, "gummy_fish": LifeMeshes.SMALL,
	"windup_fish": LifeMeshes.SMALL,
	"crab": LifeMeshes.SMALL, "pigeon_walk": LifeMeshes.SMALL, "penguin": LifeMeshes.SMALL,
	"snow_hare": LifeMeshes.SMALL, "lizard": LifeMeshes.SMALL, "tumbleweed": LifeMeshes.SMALL,
	"camel": LifeMeshes.BIG, "long_neck": LifeMeshes.BIG, "small_dino": LifeMeshes.SMALL,
	"pelican": LifeMeshes.SMALL, "flamingo": LifeMeshes.SMALL, "peacock": LifeMeshes.BIG,
	"alien": LifeMeshes.SMALL, "seal": LifeMeshes.SMALL, "sea_lion_rock": LifeMeshes.BIG,
	"duck": LifeMeshes.SMALL, "string_balloons": LifeMeshes.BIG,
	"monkey": LifeMeshes.SMALL, "coiled_snake": LifeMeshes.SMALL, "frog": LifeMeshes.SMALL,
	"croc_eyes": LifeMeshes.SMALL,
}

const WHITE := Color("fbfbf6")
const PUPIL := Color("1d1f2b")


## A new mesh for `kind`, or null when the kind is not a creature.
static func get_mesh(kind: String) -> Mesh:
	match kind:
		"gull": return gull()
		"pigeon": return pigeon()
		"parrot": return parrot()
		"toucan": return toucan()
		"tern": return tern()
		"hawk": return hawk()
		"seabird": return seabird()
		"cockatoo": return cockatoo()
		"swallow": return swallow()
		"ibis": return ibis()
		"falcon": return falcon()
		"parakeet": return parakeet()
		"fruit_bat": return fruit_bat()
		"pterosaur": return pterosaur()
		"turtle": return turtle()
		"ray": return ray()
		"bee": return bee()
		"jelly_bee": return jelly_bee()
		"dragonfly": return dragonfly()
		"firefly": return firefly()
		"ember": return ember()
		"jellyfish": return jellyfish()
		"big_butterfly": return big_butterfly()
		"dolphin": return dolphin()
		"leap_fish": return leap_fish()
		"gummy_fish": return gummy_fish()
		"windup_fish": return windup_fish()
		"crab": return crab()
		"pigeon_walk": return pigeon_walk()
		"penguin": return penguin()
		"snow_hare": return snow_hare()
		"lizard": return lizard()
		"tumbleweed": return tumbleweed()
		"camel": return camel()
		"long_neck": return long_neck()
		"small_dino": return small_dino()
		"pelican": return pelican()
		"flamingo": return flamingo()
		"peacock": return peacock()
		"alien": return alien()
		"seal": return seal()
		"sea_lion_rock": return sea_lion_rock()
		"duck": return duck()
		"string_balloons": return string_balloons()
		"monkey": return monkey()
		"coiled_snake": return coiled_snake()
		"frog": return frog()
		"croc_eyes": return croc_eyes()
	return null


# --- Flock birds (circle, TINY) ---------------------------------------------------

## Gull, 1.9 m wingspan: white body, pale grey wings with dark tips, yellow beak.
static func gull() -> ArrayMesh:
	return _flock_bird(Color("f5f5f2"), Color("ffffff"), Color("f8f8f6"), Color("c9ced6"), Color("2f3136"),
		Color("f2c230"), {"span": 0.95})


## Pigeon, 1.7 m wingspan: blue-grey with darker tips and a short dark beak.
static func pigeon() -> ArrayMesh:
	return _flock_bird(Color("8a93a6"), Color("a2a9b8"), Color("5f7a84"), Color("9aa3b5"), Color("4a5060"),
		Color("3a3a3a"), {"span": 0.85, "beak": 0.05, "beak_r": 0.03})


## Parrot, 1.7 m wingspan: pale all over so the instance colour paints it red,
## green or blue; small hooked yellow beak and a long tail.
static func parrot() -> ArrayMesh:
	return _flock_bird(Color("f6f6f2"), Color("ffffff"), Color("ffffff"), Color("efefe8"), Color("d4d4cc"),
		Color("f2d23a"), {"span": 0.85, "beak": 0.07, "drop": 0.04, "tail": "long", "tail_len": 0.6})


## Toucan, 1.6 m wingspan: black with a white chest and a big orange beak.
static func toucan() -> ArrayMesh:
	return _flock_bird(Color("26272d"), Color("f8f4e0"), Color("26272d"), Color("2a2b32"), Color("17181c"),
		Color("f78a1e"), {"span": 0.8, "chord": 0.3, "sweep": 0.06, "beak": 0.32, "beak_r": 0.07, "drop": 0.03})


## Tern, 2.0 m wingspan: white with a black cap, red beak, swept wings, forked tail.
static func tern() -> ArrayMesh:
	return _flock_bird(Color("fafafa"), Color("ffffff"), Color("fafafa"), Color("e3e7ec"), Color("9aa0a8"),
		Color("e8462e"), {"span": 1.0, "sweep": 0.3, "chord": 0.22, "cap": Color("1b1b1f"), "tail": "fork"})


## Hawk, 2.2 m wingspan: brown with a pale belly and broad wings.
static func hawk() -> ArrayMesh:
	return _flock_bird(Color("8a5a32"), Color("e6d0a6"), Color("7a5030"), Color("946238"), Color("4a3020"),
		Color("f0c840"), {"span": 1.1, "chord": 0.4, "sweep": 0.12, "beak": 0.06, "drop": 0.03, "tail_w": 0.16})


## Seabird, 2.0 m wingspan: grey back and wings, white head and belly.
static func seabird() -> ArrayMesh:
	return _flock_bird(Color("9aa1aa"), Color("ffffff"), Color("f4f4f2"), Color("8e959e"), Color("40454d"),
		Color("e8b22a"), {"span": 1.0, "sweep": 0.2})


## Cockatoo, 1.7 m wingspan: white with a yellow crest and a dark hooked beak.
static func cockatoo() -> ArrayMesh:
	return _flock_bird(Color("f8f8f4"), Color("ffffff"), Color("ffffff"), Color("f2f2ec"), Color("f4ecb0"),
		Color("3a3a40"), {"span": 0.85, "beak": 0.06, "drop": 0.04, "crest": Color("ffd93a")})


## Swallow, 1.8 m wingspan: dark blue, cream belly, slim pointed wings, forked tail.
static func swallow() -> ArrayMesh:
	return _flock_bird(Color("24356e"), Color("f2e8d8"), Color("b8502e"), Color("2a3d7a"), Color("1b2550"),
		Color("2a2a2a"), {"span": 0.9, "chord": 0.2, "sweep": 0.34, "beak": 0.04, "beak_r": 0.03, "tail": "fork"})


## Ibis, 2.0 m wingspan: white with dark wing tips and a long down-curved dark beak.
static func ibis() -> ArrayMesh:
	return _flock_bird(Color("f6f6f2"), Color("ffffff"), Color("f6f6f2"), Color("f0f0ea"), Color("2a2a30"),
		Color("3a3236"), {"span": 1.0, "beak": 0.34, "beak_r": 0.03, "drop": 0.16})


## Falcon, 2.0 m wingspan: slate grey with a pale belly and long pointed wings.
static func falcon() -> ArrayMesh:
	return _flock_bird(Color("5d6a7e"), Color("ddd8cc"), Color("3e4756"), Color("65738a"), Color("343c4a"),
		Color("f0c840"), {"span": 1.0, "chord": 0.24, "sweep": 0.32, "beak": 0.05, "drop": 0.02})


## Parakeet, 1.6 m wingspan: bright green with a red beak and a long tail.
static func parakeet() -> ArrayMesh:
	return _flock_bird(Color("4ccf4a"), Color("9ae67a"), Color("5ad858"), Color("3cbf3e"), Color("2a8f3a"),
		Color("f25a3a"), {"span": 0.8, "beak": 0.05, "drop": 0.03, "tail": "long", "tail_len": 0.75})


## Fruit bat, 1.7 m wingspan: round brown face with little ears, rounded
## membrane wings with a scalloped trailing edge.
static func fruit_bat() -> ArrayMesh:
	var st := PropMeshes._begin()
	var fur := Color("8a6442")
	var membrane := Color("4f3a2c")
	_loft(st, [Vector3(0, 0.02, -0.27), Vector3(0, 0.03, -0.17), Vector3(0, 0, 0.02), Vector3(0, 0, 0.22)],
		[Vector2(0.09, 0.08), Vector2(0.11, 0.1), Vector2(0.12, 0.1), Vector2.ZERO], 4,
		_bands([Color("9a7250"), fur, Color("6e5038")]))
	for s: float in [-1.0, 1.0]:
		_sheet(st, [Vector3(0.03 * s, 0.07, -0.2), Vector3(0.1 * s, 0.08, -0.17), Vector3(0.08 * s, 0.2, -0.2)],
			[], Color("6e5038"))
		var root := Vector3(0.08 * s, 0.02, -0.1)
		var wrist := Vector3(0.45 * s, 0.07, -0.18)
		var wtip := Vector3(0.86 * s, 0.04, 0.02)
		var notch := Vector3(0.56 * s, 0.03, 0.08)
		var inner := Vector3(0.18 * s, 0.02, 0.18)
		_sheet(st, [root, wrist, inner], _wing_u([root, wrist, inner], 0.86), membrane)
		_sheet(st, [wrist, wtip, notch], _wing_u([wrist, wtip, notch], 0.86), membrane)
		_sheet(st, [wrist, notch, inner], _wing_u([wrist, notch, inner], 0.86), membrane.lightened(0.08))
	return st.commit()


# --- Big flyers (circle, SMALL) ---------------------------------------------------

## Pterosaur, 5 m wingspan: friendly green flyer with a round head, a blunt
## orange beak, an orange crest and big eyes. Wings flap with UV.x.
static func pterosaur() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("5fae5a")
	var belly := Color("e8e2a8")
	var beak := Color("f2a53a")
	_loft(st, [Vector3(0, 0.0, -1.25), Vector3(0, 0.04, -0.92), Vector3(0, 0.08, -0.74), Vector3(0, 0.08, -0.56),
			Vector3(0, 0.04, -0.42), Vector3(0, 0, -0.15), Vector3(0, 0, 0.2), Vector3(0, 0.02, 0.45), Vector3(0, 0.03, 0.75)],
		[Vector2.ZERO, Vector2(0.08, 0.09), Vector2(0.18, 0.2), Vector2(0.15, 0.17), Vector2(0.1, 0.11),
			Vector2(0.25, 0.23), Vector2(0.21, 0.2), Vector2(0.1, 0.1), Vector2.ZERO], 6,
		_bands([beak, Color("6cbc62"), Color("6cbc62"), green, green, green, green, green], belly))
	_sheet(st, [Vector3(0, 0.24, -0.78), Vector3(0, 0.2, -0.5), Vector3(0, 0.6, -0.14)], [], Color("f07a2a"))
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.165 * s, 0.14, -0.75), Vector3(s, 0.35, -0.35), 0.08)
		var root_f := Vector3(0.2 * s, 0.03, -0.26)
		var elbow := Vector3(0.9 * s, 0.09, -0.34)
		var wrist := Vector3(1.55 * s, 0.11, -0.3)
		var wtip := Vector3(2.5 * s, 0.08, 0.18)
		var trail := Vector3(1.55 * s, 0.05, 0.36)
		var trail2 := Vector3(0.8 * s, 0.03, 0.56)
		var root_b := Vector3(0.16 * s, 0.01, 0.5)
		var inner: Array[Vector3] = [root_f, elbow, trail2, root_b]
		var mid: Array[Vector3] = [elbow, wrist, trail, trail2]
		var outer: Array[Vector3] = [wrist, wtip, trail]
		_sheet(st, inner, _wing_u(inner, 2.5), Color("4f9e4c"))
		_sheet(st, mid, _wing_u(mid, 2.5), Color("7cc06a"))
		_sheet(st, outer, _wing_u(outer, 2.5), Color("f2a53a"))
		_stick(st, Vector3(0.08 * s, -0.05, 0.3), Vector3(0.12 * s, -0.08, 0.62), 0.035, 0.02, 3, Color("4f9e4c"))
	return st.commit()


## Sea turtle, 1.5 m long: domed green shell, pale plastron, head with eyes and
## four flippers; the front flippers carry UV.x -1..1 so they flap.
static func turtle() -> ArrayMesh:
	var st := PropMeshes._begin()
	var sides := 8
	var rim: Array[Vector3] = []
	var mid: Array[Vector3] = []
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 0.5) / sides
		rim.append(Vector3(cos(a) * 0.44, -0.02, sin(a) * 0.54))
		mid.append(Vector3(cos(b) * 0.3, 0.13, sin(b) * 0.37))
	var top := Vector3(0, 0.21, 0.02)
	var belly := Vector3(0, -0.09, 0)
	for k in sides:
		var k1 := (k + 1) % sides
		var plate := Color("6e8f3c") if k % 2 == 0 else Color("85a64a")
		_face(st, top, mid[k], mid[k1], Vector3.ZERO, plate, Vector3.UP)
		_face(st, rim[k], rim[k1], mid[k], Vector3.ZERO, Color("5a7a32"), (rim[k] + rim[k1]) * 0.5 + Vector3.UP * 0.2)
		_face(st, mid[k], rim[k1], mid[k1], Vector3.ZERO, Color("6a8a3a"), mid[k] + mid[k1])
		_face(st, belly, rim[k], rim[k1], Vector3.ZERO, Color("e8d58a"), Vector3.DOWN)
	var skin := Color("a3c46a")
	_loft(st, [Vector3(0, 0.0, -0.4), Vector3(0, 0.02, -0.6), Vector3(0, 0.04, -0.72), Vector3(0, 0.03, -0.86),
			Vector3(0, 0.02, -0.92)],
		[Vector2(0.1, 0.08), Vector2(0.09, 0.08), Vector2(0.12, 0.1), Vector2(0.08, 0.07), Vector2.ZERO], 6,
		_tone(skin, Color("d8e2a0")))
	var flipper := Color("8fb45a")
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.105 * s, 0.07, -0.76), Vector3(s, 0.4, -0.4), 0.045)
		var front: Array[Vector3] = [Vector3(0.3 * s, 0.0, -0.3), Vector3(0.6 * s, 0.01, -0.4),
			Vector3(0.95 * s, -0.01, -0.12), Vector3(0.4 * s, 0.0, -0.12)]
		_sheet(st, front, _wing_u(front, 0.95, 0.28), flipper)
		_sheet(st, [Vector3(0.22 * s, -0.02, 0.38), Vector3(0.45 * s, -0.03, 0.55), Vector3(0.18 * s, -0.02, 0.56)],
			[], flipper)
	_sheet(st, [Vector3(-0.05, -0.02, 0.5), Vector3(0.05, -0.02, 0.5), Vector3(0, -0.02, 0.68)], [], skin)
	return st.commit()


## Manta-like ray, 3 m wingspan: a flat diamond, deep blue on top and pale
## below, with little head fins and friendly eyes. UV.x is -1..1 across the wings.
static func ray() -> ArrayMesh:
	var st := PropMeshes._begin()
	var back := Color("3d5a80")
	var back_light := Color("4d6e96")
	var belly := Color("eef2f4")
	var span := 1.5
	for s: float in [-1.0, 1.0]:
		var m0 := Vector3(0, 0.06, -0.72)
		var fr := Vector3(0.32 * s, 0.05, -0.68)
		var ml := Vector3(0.85 * s, 0.04, -0.3)
		var wtip := Vector3(1.5 * s, 0.0, 0.15)
		var tr := Vector3(0.6 * s, 0.02, 0.42)
		var rr := Vector3(0.22 * s, 0.03, 0.6)
		var b := Vector3(0, 0.03, 0.62)
		for face: float in [1.0, -1.0]:
			var c1 := Vector3(0, 0.2 if face > 0.0 else -0.08, -0.25)
			var c2 := Vector3(0, 0.16 if face > 0.0 else -0.06, 0.25)
			var side := Vector3(0.5 * s, 0.11 if face > 0.0 else -0.03, 0.0)
			var tris: Array = [[m0, fr, c1], [fr, side, c1], [fr, ml, side], [ml, wtip, side], [wtip, tr, side],
				[tr, c2, side], [side, c2, c1], [tr, rr, c2], [rr, b, c2]]
			for k in tris.size():
				var t: Array = tris[k]
				var col := belly
				if face > 0.0:
					col = back if k % 2 == 0 else back_light
				_face(st, t[0], t[1], t[2], Vector3(t[0].x, t[1].x, t[2].x) / span, col, Vector3.UP * face)
		_sheet(st, [fr, fr + Vector3(0.02 * s, -0.06, -0.2), fr + Vector3(-0.09 * s, -0.03, -0.02)],
			[fr.x / span, fr.x / span, fr.x / span], back)
		_eye(st, Vector3(0.36 * s, 0.07, -0.6), Vector3(s, 0.6, -0.4), 0.06, 0.36 * s / span)
	_sheet(st, [Vector3(-0.03, 0.03, 0.6), Vector3(0.03, 0.03, 0.6), Vector3(0, 0.03, 1.4)], [], back)
	return st.commit()


# --- Hoverers (hover, TINY unless noted) ---------------------------------------------

## Bee, 0.33 m long: yellow and black stripes, white wings. Toy-sized, not real.
static func bee() -> ArrayMesh:
	return _bee(Color("ffd23a"), Color("2b2622"), Color("f4f8ff"))


## Jelly bee, 0.33 m long: a pink and purple candy bee.
static func jelly_bee() -> ArrayMesh:
	return _bee(Color("ff8fc8"), Color("9a56d0"), Color("ffe6f6"))


## Dragonfly, 0.52 m long and across: green eyes, long blue body, four pale wings.
static func dragonfly() -> ArrayMesh:
	var st := PropMeshes._begin()
	_loft(st, [Vector3(0, 0.02, -0.24), Vector3(0, 0.02, -0.2), Vector3(0, 0.01, -0.13), Vector3(0, 0, -0.05),
			Vector3(0, 0, 0.3)],
		[Vector2.ZERO, Vector2(0.04, 0.035), Vector2(0.03, 0.03), Vector2(0.022, 0.022), Vector2.ZERO], 4,
		_bands([Color("3ad07a"), Color("3ad07a"), Color("2a7fd8"), Color("3aa0f0")]))
	var wing := Color("dff3ff")
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.13, -0.06]:
			var w: Array[Vector3] = [Vector3(0.02 * s, 0.03, z - 0.02), Vector3(0.26 * s, 0.04, z - 0.015),
				Vector3(0.26 * s, 0.04, z + 0.025), Vector3(0.02 * s, 0.03, z + 0.015)]
			_sheet(st, w, _wing_u(w, 0.26), wing)
	return st.commit()


## Firefly, 0.22 m long: dark body, orange head, a tail that glows yellow.
static func firefly() -> ArrayMesh:
	var st := PropMeshes._begin()
	_loft(st, [Vector3(0, 0, -0.1), Vector3(0, 0, -0.07), Vector3(0, 0, 0.0)],
		[Vector2.ZERO, Vector2(0.03, 0.03), Vector2(0.045, 0.04)], 4,
		_bands([Color("e0703a"), Color("3a3530")]), [], Vector3.RIGHT, 0.0, false)
	PropMeshes.glow = 1.0
	_loft(st, [Vector3(0, 0, 0.0), Vector3(0, 0, 0.05), Vector3(0, 0, 0.12)],
		[Vector2(0.045, 0.04), Vector2(0.05, 0.045), Vector2.ZERO], 4, _solid(Color("fff27a")), [], Vector3.RIGHT, 0.0, false)
	PropMeshes.glow = 0.0
	for s: float in [-1.0, 1.0]:
		var w: Array[Vector3] = [Vector3(0.02 * s, 0.04, -0.06), Vector3(0.16 * s, 0.05, -0.05),
			Vector3(0.15 * s, 0.05, 0.02), Vector3(0.02 * s, 0.04, 0.0)]
		_sheet(st, w, _wing_u(w, 0.16), Color("d8dce6"))
	return st.commit()


## Ember, 0.15 m tall: a glowing yellow-orange diamond. No wings, UV.x 0.
static func ember() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes.glow = 1.0
	var r := Vector3(0.055, 0.075, 0.055)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var col := Color("ffd54a") if sy > 0.0 else Color("ff8a2a")
				_face(st, Vector3(r.x * sx, 0, 0), Vector3(0, r.y * sy, 0), Vector3(0, 0, r.z * sz), Vector3.ZERO, col,
					Vector3(sx, sy, sz))
	PropMeshes.glow = 0.0
	return st.commit()


## Jellyfish, 1 m tall (SMALL): soft pink dome with short tentacles and frilly
## arms, glowing softly (0.4). No wings, UV.x 0. Origin at its middle.
static func jellyfish() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes.glow = 0.4
	var o := Vector3(0, 0.13, 0)
	_loft(st, [o + Vector3(0, 0.36, 0), o + Vector3(0, 0.32, 0), o + Vector3(0, 0.18, 0), o + Vector3(0, 0.0, 0)],
		[Vector2.ZERO, Vector2(0.22, 0.22), Vector2(0.37, 0.37), Vector2(0.43, 0.43)], 8,
		func(i: int, _n: Vector3) -> Color: return Color("ffa6d4") if i < 2 else Color("ff8cc6"))
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.025
		var p0 := o + d * 0.38 + Vector3(0, 0.0, 0)
		var p1 := o + d * 0.42 + Vector3(0, -0.22, 0) + side
		var p2 := o + d * 0.36 + Vector3(0, -0.45, 0) - side
		_sheet(st, [p0 - side, p0 + side, p1 + side, p1 - side], [], Color("ffc2e2"))
		_sheet(st, [p1 - side, p1 + side, p2 + side * 0.4, p2 - side * 0.4], [], Color("ffc2e2"))
	for k in 4:
		var a := TAU * k / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.05
		var p0 := o + d * 0.08
		var p1 := o + d * 0.16 + Vector3(0, -0.3, 0)
		var p2 := o + d * 0.1 + Vector3(0, -0.62, 0)
		_sheet(st, [p0 - side, p0 + side, p1 + side * 1.4, p1 - side * 1.4], [], Color("f27ab8"))
		_sheet(st, [p1 - side * 1.4, p1 + side * 1.4, p2 + side * 0.5, p2 - side * 0.5], [], Color("f27ab8"))
	PropMeshes.glow = 0.0
	return st.commit()


## Big butterfly, 0.64 m across: bright blue wings with dark edges, like a
## morpho. Wings carry UV.x -1..1.
static func big_butterfly() -> ArrayMesh:
	var st := PropMeshes._begin()
	_loft(st, [Vector3(0, 0, -0.1), Vector3(0, 0, -0.08), Vector3(0, 0, 0.0), Vector3(0, 0, 0.12)],
		[Vector2.ZERO, Vector2(0.02, 0.02), Vector2(0.022, 0.022), Vector2.ZERO], 4, _solid(Color("2a2430")))
	var blue := Color("2f8cff")
	var blue_light := Color("5aa8ff")
	var edge := Color("1a1d2e")
	for s: float in [-1.0, 1.0]:
		var base := Vector3(0.015 * s, 0.0, -0.06)
		var ftip := Vector3(0.22 * s, 0.0, -0.18)
		var outer := Vector3(0.3 * s, 0.0, 0.0)
		var back := Vector3(0.02 * s, 0.0, 0.0)
		_sheet(st, [base, ftip, outer], _wing_u([base, ftip, outer], 0.32), blue)
		_sheet(st, [base, outer, back], _wing_u([base, outer, back], 0.32), blue_light)
		_sheet(st, [ftip, Vector3(0.32 * s, 0.0, -0.11), outer], _wing_u([ftip, Vector3(0.32 * s, 0, -0.11), outer], 0.32), edge)
		var hb := Vector3(0.015 * s, -0.004, 0.0)
		var h1 := Vector3(0.26 * s, -0.004, 0.04)
		var h2 := Vector3(0.19 * s, -0.004, 0.17)
		var h3 := Vector3(0.03 * s, -0.004, 0.1)
		_sheet(st, [hb, h1, h2, h3], _wing_u([hb, h1, h2, h3], 0.32), blue)
		_sheet(st, [h1, Vector3(0.28 * s, -0.004, 0.13), h2], _wing_u([h1, Vector3(0.28 * s, 0, 0.13), h2], 0.32), edge)
	return st.commit()


# --- Leapers (leap, SMALL) -------------------------------------------------------

## Dolphin, 2.2 m long: blue-grey back, white belly, friendly eyes, dorsal fin,
## flippers and flukes. The tail and flukes carry UV.x up to 1.
static func dolphin() -> ArrayMesh:
	var st := PropMeshes._begin()
	var back := Color("5b7fa6")
	var belly := Color("eef3f6")
	_loft(st, [Vector3(0, -0.06, -1.1), Vector3(0, -0.04, -0.95), Vector3(0, 0.0, -0.75), Vector3(0, 0.0, -0.3),
			Vector3(0, 0.0, 0.2), Vector3(0, 0.02, 0.62), Vector3(0, 0.02, 0.88)],
		[Vector2(0.045, 0.04), Vector2(0.08, 0.07), Vector2(0.22, 0.24), Vector2(0.33, 0.35), Vector2(0.26, 0.28),
			Vector2(0.1, 0.14), Vector2(0.05, 0.06)], 8, _tone(back, belly, -0.35),
		[0.0, 0.0, 0.0, 0.0, 0.1, 0.6, 1.0])
	_sheet(st, [Vector3(0, 0.27, -0.2), Vector3(0, 0.24, 0.2), Vector3(0, 0.56, 0.26)], [0.0, 0.1, 0.1], back)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.2 * s, 0.07, -0.77), Vector3(s, 0.25, -0.4), 0.055)
		_sheet(st, [Vector3(0.24 * s, -0.14, -0.48), Vector3(0.24 * s, -0.16, -0.28), Vector3(0.5 * s, -0.32, -0.2)],
			[], back)
		var fluke: Array[Vector3] = [Vector3(0, 0.02, 0.84), Vector3(0.16 * s, 0.02, 0.92), Vector3(0.42 * s, 0.05, 1.12),
			Vector3(0.14 * s, 0.02, 1.08), Vector3(0, 0.02, 1.02)]
		_sheet(st, fluke, [1.0, 1.0, 1.0, 1.0, 1.0], back)
	return st.commit()


## Leaping fish, 0.6 m long: silvery blue with a white belly. Tail UV.x 1.
static func leap_fish() -> ArrayMesh:
	return _fish(Color("4f8fc9"), Color("e4ecf2"), Color("3f78b0"), 1.0)


## Gummy fish, 0.8 m long: a chunky candy fish, red at the front and green at the back.
static func gummy_fish() -> ArrayMesh:
	var st := PropMeshes._begin()
	var red := Color("ec3b44")
	var green := Color("44c84e")
	_loft(st, [Vector3(0, 0, -0.42), Vector3(0, 0, -0.3), Vector3(0, 0, -0.05), Vector3(0, 0, 0.17), Vector3(0, 0, 0.27)],
		[Vector2(0.09, 0.1), Vector2(0.16, 0.2), Vector2(0.17, 0.22), Vector2(0.1, 0.13), Vector2(0.05, 0.07)], 6,
		_bands([red, red, green, green]), [0.0, 0.0, 0.0, 0.5, 0.8])
	_sheet(st, [Vector3(0, 0, 0.25), Vector3(0, 0.26, 0.45), Vector3(0, 0.1, 0.4), Vector3(0, -0.1, 0.4),
		Vector3(0, -0.26, 0.45)], [0.8, 1.0, 1.0, 1.0, 1.0], green)
	_sheet(st, [Vector3(0, 0.18, -0.12), Vector3(0, 0.18, 0.08), Vector3(0, 0.3, 0.06)], [0.0, 0.3, 0.3], red)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.162 * s, 0.07, -0.29), Vector3(s, 0.2, -0.35), 0.05)
	return st.commit()


## Wind-up toy fish, 0.4 m long: orange with white stripes and a little brass
## key on its right side. Tail UV.x 1.
static func windup_fish() -> ArrayMesh:
	var st := PropMeshes._begin()
	var orange := Color("ff8a2a")
	_loft(st, [Vector3(0, 0, -0.2), Vector3(0, 0, -0.15), Vector3(0, 0, -0.08), Vector3(0, 0, 0.0), Vector3(0, 0, 0.08),
			Vector3(0, 0, 0.14)],
		[Vector2(0.03, 0.04), Vector2(0.07, 0.1), Vector2(0.085, 0.12), Vector2(0.08, 0.11), Vector2(0.05, 0.07),
			Vector2(0.02, 0.03)], 6,
		_bands([orange, Color("fbfbf6"), orange, Color("fbfbf6"), orange]), [0.0, 0.0, 0.0, 0.0, 0.4, 0.8])
	_sheet(st, [Vector3(0, 0, 0.13), Vector3(0, 0.1, 0.24), Vector3(0, -0.1, 0.24)], [0.8, 1.0, 1.0], orange)
	_sheet(st, [Vector3(0, 0.1, -0.08), Vector3(0, 0.1, 0.02), Vector3(0, 0.17, 0.0)], [], orange)
	var brass := Color("e3c04a")
	_stick(st, Vector3(0.07, 0.01, -0.02), Vector3(0.15, 0.01, -0.02), 0.012, 0.012, 4, brass)
	for sy: float in [-1.0, 1.0]:
		_sheet(st, [Vector3(0.15, 0.01, -0.02), Vector3(0.14, 0.01 + 0.07 * sy, -0.02), Vector3(0.18, 0.01 + 0.09 * sy, -0.02),
			Vector3(0.2, 0.01 + 0.03 * sy, -0.02)], [], brass)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.077 * s, 0.035, -0.135), Vector3(s, 0.2, -0.4), 0.027)
	return st.commit()


# --- Walkers (wander, feet at y = 0) -------------------------------------------------

## Crab, 0.5 m wide: red-orange shell wide along X, six legs, raised claws and
## eyes on stalks. It walks sideways when it moves along Z.
static func crab() -> ArrayMesh:
	var st := PropMeshes._begin()
	var shell := Color("e8552e")
	var leg := Color("d04a26")
	var y := 0.17
	_loft(st, [Vector3(-0.25, y, 0), Vector3(-0.17, y, 0), Vector3(0, y + 0.01, 0), Vector3(0.17, y, 0), Vector3(0.25, y, 0)],
		[Vector2.ZERO, Vector2(0.13, 0.07), Vector2(0.16, 0.09), Vector2(0.13, 0.07), Vector2.ZERO], 6,
		_tone(shell, Color("f6a26a")), [], Vector3.BACK)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.08, 0.0, 0.08]:
			var hip := Vector3(0.15 * s, 0.15, z)
			var knee := Vector3(0.3 * s, 0.22, z * 1.3)
			var foot := Vector3(0.37 * s, 0.0, z * 1.7)
			_stick(st, hip, knee, 0.022, 0.02, 3, leg)
			_stick(st, knee, foot, 0.02, 0.012, 3, leg)
		_stick(st, Vector3(0.1 * s, 0.2, -0.1), Vector3(0.2 * s, 0.25, -0.24), 0.03, 0.03, 3, leg)
		_loft(st, [Vector3(0.2 * s, 0.24, -0.25), Vector3(0.22 * s, 0.34, -0.28), Vector3(0.23 * s, 0.47, -0.29)],
			[Vector2(0.045, 0.035), Vector2(0.07, 0.05), Vector2.ZERO], 4, _solid(shell), [], Vector3.RIGHT, 0.0, false)
		_sheet(st, [Vector3(0.26 * s, 0.33, -0.29), Vector3(0.32 * s, 0.45, -0.3), Vector3(0.28 * s, 0.31, -0.27)], [], shell)
		_stick(st, Vector3(0.05 * s, 0.24, -0.1), Vector3(0.07 * s, 0.34, -0.13), 0.012, 0.012, 3, leg)
		_gem(st, Vector3(0.07 * s, 0.36, -0.135), Vector3(0.032, 0.032, 0.032), WHITE)
		_disc(st, Vector3(0.07 * s, 0.365, -0.167), Vector3(0, 0.1, -1), 0.018, 4, PUPIL)
	return st.commit()


## Pigeon on foot, 0.35 m tall: blue-grey with a green neck and pink legs. The
## head (UV.x 1) and neck (0.5) peck.
static func pigeon_walk() -> ArrayMesh:
	var st := PropMeshes._begin()
	var grey := Color("8a94a8")
	var neck := Color("5f8a7a")
	var paint := func(i: int, n: Vector3) -> Color:
		if i == 0:
			return Color("3b3b3b")
		if i <= 2:
			return Color("7a8498")
		if i == 3:
			return neck
		if i >= 5 and n.y > 0.3:
			return Color("6f788c")
		return grey
	_loft(st, [Vector3(0, 0.27, -0.18), Vector3(0, 0.275, -0.135), Vector3(0, 0.285, -0.12), Vector3(0, 0.29, -0.09),
			Vector3(0, 0.22, -0.06), Vector3(0, 0.16, -0.02), Vector3(0, 0.15, 0.06), Vector3(0, 0.13, 0.18),
			Vector3(0, 0.11, 0.25)],
		[Vector2.ZERO, Vector2(0.013, 0.012), Vector2(0.032, 0.032), Vector2(0.045, 0.045), Vector2(0.05, 0.06),
			Vector2(0.08, 0.08), Vector2(0.075, 0.07), Vector2(0.045, 0.02), Vector2.ZERO], 6,
		paint, [1.0, 1.0, 1.0, 1.0, 0.5, 0.0, 0.0, 0.0, 0.0])
	for s: float in [-1.0, 1.0]:
		_disc(st, Vector3(0.036 * s, 0.3, -0.1), Vector3(s, 0.2, -0.3), 0.01, 4, Color("e86a2a"), 1.0)
		_stick(st, Vector3(0.03 * s, 0.1, 0.03), Vector3(0.03 * s, 0.0, 0.0), 0.01, 0.01, 3, Color("e08080"))
		_sheet(st, [Vector3(0.03 * s, 0.003, 0.02), Vector3(0.0 + 0.05 * s, 0.003, -0.05), Vector3(0.01 * s, 0.003, -0.05)],
			[], Color("e08080"))
	return st.commit()


## Penguin, 0.7 m tall: black back, white front, orange beak and feet, friendly
## eyes. Both flippers carry UV.x 1.
static func penguin() -> ArrayMesh:
	var st := PropMeshes._begin()
	var black := Color("2a2d35")
	var paint := func(i: int, n: Vector3) -> Color: return WHITE if i <= 2 and n.z < -0.3 else black
	_loft(st, [Vector3(0, 0.04, 0), Vector3(0, 0.2, 0), Vector3(0, 0.38, 0), Vector3(0, 0.52, 0), Vector3(0, 0.6, 0),
			Vector3(0, 0.68, 0), Vector3(0, 0.74, 0)],
		[Vector2(0.15, 0.13), Vector2(0.21, 0.19), Vector2(0.2, 0.18), Vector2(0.15, 0.14), Vector2(0.13, 0.13),
			Vector2(0.11, 0.11), Vector2.ZERO], 8,
		paint, [], Vector3.RIGHT, TAU / 16.0)
	var orange := Color("ff9a2a")
	_loft(st, [Vector3(0, 0.6, -0.1), Vector3(0, 0.59, -0.2)], [Vector2(0.03, 0.025), Vector2.ZERO], 4, _solid(orange),
		[], Vector3.RIGHT, 0.0, false)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.055 * s, 0.64, -0.11), Vector3(0.5 * s, 0.15, -1), 0.032)
		_plate(st, [Vector3(0.03 * s, 0.012, 0.02), Vector3(0.1 * s, 0.012, 0.0), Vector3(0.12 * s, 0.012, -0.1),
			Vector3(0.04 * s, 0.012, -0.1)], 0.0, orange, Vector3.UP)
		var fl: Array[Vector3] = [Vector3(0.18 * s, 0.47, -0.03), Vector3(0.19 * s, 0.47, 0.05),
			Vector3(0.31 * s, 0.22, 0.05), Vector3(0.28 * s, 0.22, -0.01)]
		_sheet(st, fl, [0.0, 0.0, 1.0, 1.0], black)
	return st.commit()


## Snow hare, 0.4 m long: white, long ears with dark tips, dark eyes, pink nose.
static func snow_hare() -> ArrayMesh:
	var st := PropMeshes._begin()
	var white := Color("f6f7fa")
	_loft(st, [Vector3(0, 0.2, -0.21), Vector3(0, 0.22, -0.16), Vector3(0, 0.19, -0.08), Vector3(0, 0.15, 0.02),
			Vector3(0, 0.14, 0.12), Vector3(0, 0.14, 0.19)],
		[Vector2(0.03, 0.03), Vector2(0.07, 0.07), Vector2(0.07, 0.08), Vector2(0.11, 0.12), Vector2(0.1, 0.11), Vector2.ZERO],
		6, _tone(white, Color("e2e6ee")))
	for s: float in [-1.0, 1.0]:
		_sheet(st, [Vector3(0.015 * s, 0.26, -0.16), Vector3(0.05 * s, 0.26, -0.13), Vector3(0.075 * s, 0.42, -0.05),
			Vector3(0.045 * s, 0.43, -0.07)], [], white)
		_sheet(st, [Vector3(0.045 * s, 0.43, -0.07), Vector3(0.075 * s, 0.42, -0.05), Vector3(0.07 * s, 0.47, -0.04)],
			[], Color("3a3a3a"))
		_eye(st, Vector3(0.055 * s, 0.235, -0.17), Vector3(s, 0.3, -0.4), 0.022)
		_box(st, Vector3(0.065 * s, 0.025, 0.06), Vector3(0.03, 0.025, 0.09), white)
		_stick(st, Vector3(0.04 * s, 0.12, -0.06), Vector3(0.04 * s, 0.0, -0.08), 0.016, 0.015, 4, white)
	_disc(st, Vector3(0, 0.205, -0.242), Vector3(0, 0.1, -1), 0.014, 4, Color("f08aa0"))
	_gem(st, Vector3(0, 0.17, 0.2), Vector3(0.03, 0.03, 0.03), WHITE)
	return st.commit()


## Lizard, 0.8 m long and low: green with a pale belly, splayed legs and eyes.
## The tail wags (UV.x up to 1 at the tip).
static func lizard() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("5fbf4a")
	_loft(st, [Vector3(0, 0.06, -0.37), Vector3(0, 0.07, -0.3), Vector3(0, 0.07, -0.22), Vector3(0, 0.07, -0.12),
			Vector3(0, 0.07, 0.02), Vector3(0, 0.06, 0.1), Vector3(0, 0.05, 0.25), Vector3(0, 0.04, 0.43)],
		[Vector2(0.02, 0.015), Vector2(0.05, 0.035), Vector2(0.04, 0.032), Vector2(0.07, 0.045), Vector2(0.075, 0.045),
			Vector2(0.04, 0.03), Vector2(0.025, 0.02), Vector2.ZERO], 6, _tone(green, Color("c8e88a")),
		[0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.6, 1.0])
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.12, 0.04]:
			var hip := Vector3(0.05 * s, 0.06, z)
			var knee := Vector3(0.13 * s, 0.08, z - 0.01)
			var foot := Vector3(0.16 * s, 0.0, z - 0.04)
			_stick(st, hip, knee, 0.018, 0.015, 3, green)
			_stick(st, knee, foot, 0.015, 0.012, 3, green)
		_eye(st, Vector3(0.042 * s, 0.09, -0.29), Vector3(s, 0.5, -0.3), 0.018)
	return st.commit()


## Monkey, 0.75 m tall sitting on a branch (feet at y = 0): brown fur, a tan
## face and belly, round ears, one arm up in a wave and a curled tail
## hanging down behind the branch. The waving hand and the tail tip move
## (UV.x). An invented cartoon monkey, not a real species' markings.
static func monkey() -> ArrayMesh:
	var st := PropMeshes._begin()
	var fur := Color("7a5232")
	var tan := Color("e3bd8c")
	PropMeshes._blob(st, Vector3(0, 0.28, 0), Vector3(0.17, 0.22, 0.15), fur, 0.0, 301, 0.08)
	_disc(st, Vector3(0, 0.27, -0.142), Vector3(0, 0.1, -1), 0.11, 6, tan)
	PropMeshes._blob(st, Vector3(0, 0.6, -0.02), Vector3(0.15, 0.14, 0.14), fur, 0.0, 302, 0.06)
	_disc(st, Vector3(0, 0.6, -0.15), Vector3(0, 0.05, -1), 0.105, 7, tan)
	PropMeshes._blob(st, Vector3(0, 0.55, -0.16), Vector3(0.07, 0.045, 0.05), tan, 0.0, 303, 0.05)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.045 * s, 0.63, -0.158), Vector3(0.25 * s, 0.1, -1), 0.03)
		_disc(st, Vector3(0.155 * s, 0.62, -0.02), Vector3(s, 0.1, -0.35), 0.055, 6, tan)
		# Legs sit forward over the branch.
		_stick(st, Vector3(0.09 * s, 0.1, -0.02), Vector3(0.13 * s, 0.13, -0.17), 0.045, 0.04, 3, fur)
		_stick(st, Vector3(0.13 * s, 0.13, -0.17), Vector3(0.11 * s, -0.02, -0.17), 0.04, 0.035, 3, fur)
	# Left arm down on the knee, right arm up in a wave.
	_stick(st, Vector3(-0.15, 0.4, -0.03), Vector3(-0.14, 0.17, -0.15), 0.04, 0.035, 3, fur)
	_stick(st, Vector3(0.15, 0.42, -0.03), Vector3(0.27, 0.6, -0.06), 0.04, 0.035, 3, fur, 0.0, 0.5)
	_stick(st, Vector3(0.27, 0.6, -0.06), Vector3(0.29, 0.8, -0.08), 0.035, 0.03, 3, fur, 0.5, 1.0)
	_gem(st, Vector3(0.29, 0.83, -0.08), Vector3(0.04, 0.04, 0.03), tan, 1.0)
	# The tail curls down behind the branch.
	var tail: Array[Vector3] = [Vector3(0, 0.1, 0.13), Vector3(0, -0.12, 0.2), Vector3(0, -0.36, 0.18),
		Vector3(0, -0.52, 0.08), Vector3(0, -0.48, -0.02)]
	for k in tail.size() - 1:
		_stick(st, tail[k], tail[k + 1], 0.03, 0.026, 3, fur, k / 4.0, (k + 1) / 4.0)
	return st.commit()


## Snake, coiled 0.5 m across with its head raised 0.45 m (bottom at y = 0):
## green with yellow bands, a round head and friendly eyes. The neck and
## head bob (UV.x).
static func coiled_snake() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("43a83a")
	var yellow := Color("f2d64b")
	var centres: Array[Vector3] = []
	var radii: Array[Vector2] = []
	var tints: Array[float] = []
	# One and a half turns, tightening and rising, then the neck lifts up
	# and forward.
	for k in 10:
		var t := k / 9.0
		var a := t * TAU * 1.5 + PI * 0.5
		var r := lerpf(0.22, 0.1, t)
		centres.append(Vector3(cos(a) * r, 0.05 + t * 0.09, sin(a) * r))
		radii.append(Vector2.ONE * lerpf(0.035, 0.05, sin(t * PI)))
		tints.append(0.0)
	centres.append(Vector3(0.0, 0.28, -0.04))
	centres.append(Vector3(0.0, 0.4, -0.1))
	radii.append(Vector2.ONE * 0.04)
	radii.append(Vector2.ONE * 0.035)
	tints.append(0.5)
	tints.append(1.0)
	_loft(st, centres, radii, 4, func(i: int, _n: Vector3) -> Color: return yellow if i % 3 == 1 else green,
		tints, Vector3.RIGHT, 0.0, false)
	PropMeshes._blob(st, Vector3(0, 0.44, -0.16), Vector3(0.065, 0.05, 0.085), green, 1.0, 311, 0.05)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.045 * s, 0.47, -0.2), Vector3(0.6 * s, 0.4, -1), 0.024, 1.0)
	return st.commit()


## Frog, 0.3 m long (feet at y = 0): bright blue with a yellow belly and
## orange toes, so it stands out on a green leaf (an invented colouring),
## eyes on top of big round bumps, sitting with its back legs folded.
static func frog() -> ArrayMesh:
	var st := PropMeshes._begin()
	var lime := Color("2f8fe8")
	var belly := Color("ffd84a")
	var toes := Color("ff9a2a")
	PropMeshes._blob(st, Vector3(0, 0.08, 0), Vector3(0.11, 0.07, 0.13), lime, 0.0, 321, 0.06)
	_disc(st, Vector3(0, 0.075, -0.115), Vector3(0, -0.2, -1), 0.06, 5, belly)
	for s: float in [-1.0, 1.0]:
		PropMeshes._blob(st, Vector3(0.06 * s, 0.15, -0.07), Vector3(0.042, 0.04, 0.042), lime, 0.0, 322 + int(s), 0.0)
		_eye(st, Vector3(0.072 * s, 0.165, -0.1), Vector3(0.5 * s, 0.35, -1), 0.03)
		# Folded back leg and a front leg, with orange toes.
		_stick(st, Vector3(0.09 * s, 0.06, 0.07), Vector3(0.15 * s, 0.04, -0.01), 0.03, 0.025, 3, lime)
		_stick(st, Vector3(0.15 * s, 0.04, -0.01), Vector3(0.1 * s, 0.01, 0.06), 0.025, 0.02, 3, lime)
		_stick(st, Vector3(0.06 * s, 0.06, -0.08), Vector3(0.08 * s, 0.01, -0.13), 0.02, 0.018, 3, lime)
		_plate(st, [Vector3(0.08 * s, 0.006, 0.04), Vector3(0.14 * s, 0.006, 0.1), Vector3(0.06 * s, 0.006, 0.1)], 0.0, toes, Vector3.UP)
		_plate(st, [Vector3(0.08 * s, 0.006, -0.11), Vector3(0.12 * s, 0.006, -0.16), Vector3(0.05 * s, 0.006, -0.16)], 0.0, toes, Vector3.UP)
	return st.commit()


## Crocodile peeking out of a river, 0.9 m from snout to the last ridge
## (waterline at y = 0): only the top of the head shows, with two friendly
## eyes on bumps, nostrils on the snout and a few ridges behind. No teeth.
static func croc_eyes() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("5b8a3c")
	var dark := Color("3f6a2c")
	PropMeshes._blob(st, Vector3(0, 0.0, -0.3), Vector3(0.13, 0.055, 0.3), green, 0.0, 331, 0.05, true)
	PropMeshes._blob(st, Vector3(0, 0.0, 0.05), Vector3(0.2, 0.08, 0.18), green, 0.0, 332, 0.05, true)
	for s: float in [-1.0, 1.0]:
		PropMeshes._blob(st, Vector3(0.09 * s, 0.07, 0.04), Vector3(0.07, 0.06, 0.07), green, 0.0, 333 + int(s), 0.0)
		_eye(st, Vector3(0.1 * s, 0.1, -0.02), Vector3(0.45 * s, 0.35, -1), 0.045)
		_gem(st, Vector3(0.04 * s, 0.055, -0.56), Vector3(0.022, 0.018, 0.022), dark)
	for k in 3:
		_gem(st, Vector3(0, 0.02, 0.32 + k * 0.17), Vector3(0.05, 0.05, 0.06), dark)
	return st.commit()


## Tumbleweed, 1.2 m across: a ball of crossing brown sticks round a dark core.
## Origin at its bottom.
static func tumbleweed() -> ArrayMesh:
	var st := PropMeshes._begin()
	var c := Vector3(0, 0.6, 0)
	PropMeshes._blob(st, c, Vector3(0.27, 0.26, 0.27), Color("6d5030"), 0.0, 7, 0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var browns: Array[Color] = [Color("a0794a"), Color("8a643a"), Color("b89060")]
	for k in 18:
		var a := _unit(rng)
		var b := _unit(rng)
		if a.dot(b) > 0.3:
			b = -b
		var col := browns[k % browns.size()]
		if k < 10:
			# A stick bent round the ball, in two pieces.
			var m := a.slerp(b, 0.5) if a.dot(b) > -0.95 else a.cross(Vector3.UP).normalized()
			_stick(st, c + a * 0.6, c + m * 0.63, 0.02, 0.02, 3, col)
			_stick(st, c + m * 0.63, c + b * 0.6, 0.02, 0.02, 3, col)
		else:
			_stick(st, c + a * 0.6, c + b * 0.6, 0.02, 0.02, 3, col)
	return st.commit()


## Camel, 2 m tall at the hump (BIG): sandy, one hump, long legs, curved neck
## and a friendly face with eyes and ears.
static func camel() -> ArrayMesh:
	var st := PropMeshes._begin()
	var sand := Color("d9b273")
	var light := Color("e8cc98")
	_loft(st, [Vector3(0, 1.36, -0.72), Vector3(0, 1.36, -0.45), Vector3(0, 1.36, 0.1), Vector3(0, 1.36, 0.5),
			Vector3(0, 1.34, 0.72)],
		[Vector2(0.2, 0.24), Vector2(0.32, 0.36), Vector2(0.34, 0.36), Vector2(0.3, 0.32), Vector2(0.14, 0.16)], 8,
		_tone(sand, light, -0.5))
	PropMeshes._blob(st, Vector3(0, 1.66, -0.02), Vector3(0.27, 0.34, 0.42), sand.darkened(0.05), 0.0, 3, 0.08)
	_loft(st, [Vector3(0, 1.4, -0.62), Vector3(0, 1.5, -0.86), Vector3(0, 1.74, -1.0), Vector3(0, 1.96, -1.02)],
		[Vector2(0.15, 0.18), Vector2(0.12, 0.14), Vector2(0.11, 0.12), Vector2(0.11, 0.12)], 6, _solid(sand),
		[], Vector3.RIGHT, 0.0, false)
	_loft(st, [Vector3(0, 2.0, -0.95), Vector3(0, 1.99, -1.12), Vector3(0, 1.93, -1.33), Vector3(0, 1.9, -1.42)],
		[Vector2(0.12, 0.13), Vector2(0.12, 0.12), Vector2(0.09, 0.09), Vector2(0.07, 0.07)], 6,
		_bands([sand, light, light]))
	var hoof := Color("7a5a3a")
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.11 * s, 2.04, -1.12), Vector3(s, 0.3, -0.4), 0.05)
		_sheet(st, [Vector3(0.07 * s, 2.1, -1.0), Vector3(0.11 * s, 2.1, -0.95), Vector3(0.13 * s, 2.2, -0.96)], [], sand)
		for z: float in [-0.42, 0.45]:
			var top := Vector3(0.2 * s, 1.25, z)
			var knee := Vector3(0.2 * s, 0.62, z + 0.03)
			var foot := Vector3(0.2 * s, 0.08, z)
			_stick(st, top, knee, 0.1, 0.07, 5, sand)
			_stick(st, knee, foot, 0.07, 0.055, 5, sand)
			_box(st, Vector3(0.2 * s, 0.04, z - 0.02), Vector3(0.08, 0.04, 0.1), hoof)
	_stick(st, Vector3(0, 1.4, 0.7), Vector3(0, 0.95, 0.8), 0.03, 0.02, 3, sand)
	_gem(st, Vector3(0, 0.92, 0.8), Vector3(0.05, 0.08, 0.05), hoof)
	return st.commit()


## Long-necked plant-eating dinosaur, 8 m tall at the head (BIG): green with a
## lighter belly, pillar legs, small friendly eyes. The upper neck and head
## carry UV.x up to 1 so they bob.
static func long_neck() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("6dbb5a")
	var belly := Color("cfe6a0")
	_loft(st, [Vector3(0, 3.2, -1.6), Vector3(0, 3.3, -0.8), Vector3(0, 3.4, 0.4), Vector3(0, 3.2, 1.6), Vector3(0, 2.9, 2.6),
			Vector3(0, 2.4, 3.8), Vector3(0, 1.8, 5.2), Vector3(0, 1.4, 6.3)],
		[Vector2(0.7, 0.8), Vector2(1.2, 1.3), Vector2(1.3, 1.4), Vector2(1.0, 1.1), Vector2(0.6, 0.6), Vector2(0.35, 0.35),
			Vector2(0.15, 0.15), Vector2.ZERO], 8, _tone(green, belly, -0.35))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.6, 1.4]:
			PropMeshes._frustum(st, Vector3(0.75 * s, 0, z), 0.45, 0.4, 2.9, 6, green.darkened(0.08), 0.0)
	_loft(st, [Vector3(0, 3.4, -1.3), Vector3(0, 4.6, -2.2), Vector3(0, 5.8, -2.8), Vector3(0, 6.9, -3.2), Vector3(0, 7.5, -3.35)],
		[Vector2(0.6, 0.6), Vector2(0.42, 0.45), Vector2(0.33, 0.35), Vector2(0.28, 0.3), Vector2(0.28, 0.28)], 8,
		_tone(green, belly, -0.6), [0.0, 0.0, 0.2, 0.6, 1.0], Vector3.RIGHT, 0.0, false)
	_loft(st, [Vector3(0, 7.65, -3.15), Vector3(0, 7.72, -3.7), Vector3(0, 7.62, -4.2), Vector3(0, 7.56, -4.42)],
		[Vector2(0.32, 0.3), Vector2(0.35, 0.32), Vector2(0.26, 0.24), Vector2(0.18, 0.16)], 8, _tone(green, belly),
		[1.0, 1.0, 1.0, 1.0])
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.31 * s, 7.84, -3.85), Vector3(s, 0.3, -0.35), 0.1, 1.0)
	return st.commit()


## Small two-legged dinosaur, 1.2 m tall: teal with a pale belly, a big round
## head with a big eye, tiny arms. The tail wags (UV.x up to 1).
static func small_dino() -> ArrayMesh:
	var st := PropMeshes._begin()
	var teal := Color("3fb8a8")
	var belly := Color("f2e6a0")
	_loft(st, [Vector3(0, 0.86, -0.18), Vector3(0, 0.73, 0.0), Vector3(0, 0.66, 0.2), Vector3(0, 0.56, 0.45), Vector3(0, 0.46, 0.75),
			Vector3(0, 0.4, 0.98)],
		[Vector2(0.17, 0.17), Vector2(0.22, 0.24), Vector2(0.18, 0.2), Vector2(0.1, 0.11), Vector2(0.05, 0.05), Vector2.ZERO], 6,
		_tone(teal, belly), [0.0, 0.0, 0.0, 0.3, 0.7, 1.0])
	_loft(st, [Vector3(0, 0.88, -0.14), Vector3(0, 1.05, -0.24), Vector3(0, 1.1, -0.38), Vector3(0, 1.04, -0.56)],
		[Vector2(0.13, 0.13), Vector2(0.16, 0.16), Vector2(0.17, 0.16), Vector2(0.12, 0.1)], 6, _tone(teal, belly, -0.5))
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.14 * s, 1.14, -0.38), Vector3(s, 0.3, -0.45), 0.07)
		var hip := Vector3(0.13 * s, 0.68, 0.05)
		var knee := Vector3(0.15 * s, 0.36, -0.03)
		var ankle := Vector3(0.15 * s, 0.07, 0.05)
		_stick(st, hip, knee, 0.09, 0.07, 4, teal)
		_stick(st, knee, ankle, 0.07, 0.055, 4, teal)
		_stick(st, Vector3(0.15 * s, 0.04, 0.08), Vector3(0.15 * s, 0.04, -0.12), 0.05, 0.04, 3, teal.darkened(0.1))
		_stick(st, Vector3(0.14 * s, 0.82, -0.18), Vector3(0.18 * s, 0.72, -0.3), 0.03, 0.025, 3, teal)
	return st.commit()


## Pelican, 1.2 m tall standing: white with dark wing tips, a big orange pouch
## beak, eyes and grey legs.
static func pelican() -> ArrayMesh:
	var st := PropMeshes._begin()
	var white := Color("f6f6f2")
	_loft(st, [Vector3(0, 0.76, -0.26), Vector3(0, 0.7, -0.1), Vector3(0, 0.7, 0.15), Vector3(0, 0.72, 0.36), Vector3(0, 0.76, 0.5)],
		[Vector2(0.12, 0.14), Vector2(0.2, 0.2), Vector2(0.2, 0.2), Vector2(0.1, 0.08), Vector2.ZERO], 6,
		func(i: int, n: Vector3) -> Color: return Color("3a3d44") if i >= 2 and n.y > 0.3 else white)
	_loft(st, [Vector3(0, 0.8, -0.2), Vector3(0, 1.0, -0.22), Vector3(0, 1.12, -0.18), Vector3(0, 1.17, -0.25)],
		[Vector2(0.09, 0.09), Vector2(0.07, 0.07), Vector2(0.08, 0.08), Vector2(0.08, 0.075)], 6, _solid(white),
		[], Vector3.RIGHT, 0.0, false)
	_loft(st, [Vector3(0, 1.15, -0.3), Vector3(0, 1.08, -0.5), Vector3(0, 1.07, -0.7), Vector3(0, 1.08, -0.82)],
		[Vector2(0.06, 0.06), Vector2(0.05, 0.09), Vector2(0.035, 0.05), Vector2.ZERO], 6,
		_tone(Color("f7c26a"), Color("f29a3a"), 0.2))
	var legs := Color("8a8f98")
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.07 * s, 1.2, -0.27), Vector3(s, 0.3, -0.4), 0.03)
		_stick(st, Vector3(0.08 * s, 0.6, 0.05), Vector3(0.08 * s, 0.02, 0.02), 0.025, 0.02, 4, legs)
		_plate(st, [Vector3(0.08 * s, 0.01, 0.04), Vector3(0.14 * s, 0.01, -0.1), Vector3(0.02 * s, 0.01, -0.1)], 0.0,
			Color("f29a3a"), Vector3.UP)
	return st.commit()


## Flamingo, 1.3 m tall: pink, long thin legs, S-curved neck, bent beak with a
## black tip and friendly eyes.
static func flamingo() -> ArrayMesh:
	var st := PropMeshes._begin()
	var pink := Color("f58bb0")
	_loft(st, [Vector3(0, 0.82, -0.2), Vector3(0, 0.8, -0.08), Vector3(0, 0.82, 0.12), Vector3(0, 0.85, 0.28), Vector3(0, 0.87, 0.38)],
		[Vector2(0.1, 0.1), Vector2(0.15, 0.14), Vector2(0.14, 0.13), Vector2(0.07, 0.05), Vector2.ZERO], 6,
		func(i: int, n: Vector3) -> Color: return Color("e86a98") if i >= 2 and n.y > 0.2 else pink)
	_loft(st, [Vector3(0, 0.86, -0.16), Vector3(0, 1.0, -0.24), Vector3(0, 1.12, -0.18), Vector3(0, 1.2, -0.11),
			Vector3(0, 1.28, -0.14)],
		[Vector2(0.04, 0.04), Vector2(0.035, 0.035), Vector2(0.035, 0.035), Vector2(0.035, 0.035), Vector2(0.04, 0.04)], 4,
		_solid(pink), [], Vector3.RIGHT, 0.0, false)
	_loft(st, [Vector3(0, 1.3, -0.12), Vector3(0, 1.33, -0.2), Vector3(0, 1.31, -0.28), Vector3(0, 1.24, -0.32)],
		[Vector2(0.05, 0.05), Vector2(0.05, 0.05), Vector2(0.028, 0.028), Vector2.ZERO], 6,
		_bands([pink, Color("f6e6d8"), Color("222226")]))
	var leg := Color("e06a90")
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.045 * s, 1.34, -0.21), Vector3(s, 0.3, -0.4), 0.02)
		_stick(st, Vector3(0.04 * s, 0.76, 0.02), Vector3(0.04 * s, 0.4, 0.05), 0.014, 0.014, 3, leg)
		_stick(st, Vector3(0.04 * s, 0.4, 0.05), Vector3(0.04 * s, 0.01, 0.0), 0.014, 0.012, 3, leg)
		_plate(st, [Vector3(0.04 * s, 0.006, 0.02), Vector3(0.09 * s, 0.006, -0.08), Vector3(0.0, 0.006, -0.08)], 0.0, leg,
			Vector3.UP)
	return st.commit()


## Peacock, 1.5 m tall with its fan (BIG): blue body and neck, a crest, and a
## fanned green-blue tail with gold and blue eye spots.
static func peacock() -> ArrayMesh:
	var st := PropMeshes._begin()
	var blue := Color("2a6fd6")
	_loft(st, [Vector3(0, 0.55, -0.18), Vector3(0, 0.5, -0.05), Vector3(0, 0.5, 0.15), Vector3(0, 0.55, 0.3), Vector3(0, 0.6, 0.38)],
		[Vector2(0.1, 0.1), Vector2(0.16, 0.17), Vector2(0.15, 0.15), Vector2(0.08, 0.08), Vector2.ZERO], 8,
		func(i: int, n: Vector3) -> Color: return Color("3f8a5a") if i >= 2 and n.y > 0.2 else blue)
	_loft(st, [Vector3(0, 0.58, -0.12), Vector3(0, 0.78, -0.18), Vector3(0, 0.9, -0.16), Vector3(0, 0.92, -0.24),
			Vector3(0, 0.9, -0.3)],
		[Vector2(0.07, 0.07), Vector2(0.055, 0.055), Vector2(0.06, 0.06), Vector2(0.045, 0.045), Vector2.ZERO], 6,
		_bands([blue, blue, blue, Color("d8c8a0")]))
	for k in 3:
		var x := (k - 1) * 0.025
		_sheet(st, [Vector3(x, 0.94, -0.17), Vector3(x, 0.94, -0.13), Vector3(x * 2.0, 1.06, -0.13)], [], Color("2a8fd6"))
	var legs := Color("9a8a70")
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.05 * s, 0.93, -0.2), Vector3(s, 0.3, -0.3), 0.022)
		_stick(st, Vector3(0.06 * s, 0.45, 0.02), Vector3(0.06 * s, 0.0, -0.01), 0.018, 0.015, 3, legs)
	var c := Vector3(0, 0.5, 0.3)
	var wedges := 12
	for k in wedges:
		var a0 := PI * (float(k) / wedges - 0.5)
		var a1 := PI * (float(k + 1) / wedges - 0.5)
		var am := (a0 + a1) * 0.5
		var i0 := _fan_point(c, a0, 0.5)
		var i1 := _fan_point(c, a1, 0.5)
		var o0 := _fan_point(c, a0, 1.0)
		var o1 := _fan_point(c, a1, 1.0)
		_sheet(st, [c, i0, i1], [], Color("2f9a6a") if k % 2 == 0 else Color("3aa878"))
		_sheet(st, [i0, o0, o1, i1], [], Color("1f8a8a") if k % 2 == 0 else Color("2a9e7a"))
		var n := (o0 - c).cross(o1 - c)
		if n.z > 0.0:
			n = -n
		n = n.normalized()
		var spot := _fan_point(c, am, 0.78) + n * 0.01
		_disc(st, spot, n, 0.075, 5, Color("e8c84a"))
		_disc(st, spot + n * 0.008, n, 0.045, 4, Color("1f3fa8"))
	return st.commit()


## Little alien, 1 m tall: round and green with big friendly eyes, a smile,
## two antennae with softly glowing round tips. The right arm waves (UV.x 1).
static func alien() -> ArrayMesh:
	var st := PropMeshes._begin()
	var green := Color("7ed957")
	_loft(st, [Vector3(0, 0.12, 0), Vector3(0, 0.28, 0), Vector3(0, 0.5, 0), Vector3(0, 0.7, 0), Vector3(0, 0.82, 0),
			Vector3(0, 0.87, 0)],
		[Vector2(0.2, 0.18), Vector2(0.3, 0.28), Vector2(0.32, 0.3), Vector2(0.28, 0.27), Vector2(0.18, 0.18), Vector2.ZERO], 8,
		func(i: int, n: Vector3) -> Color: return Color("b8f08a") if i <= 1 and n.z < -0.5 else green,
		[], Vector3.RIGHT, TAU / 16.0)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.11 * s, 0.6, -0.29), Vector3(0.35 * s, 0.1, -1), 0.1)
		_stick(st, Vector3(0.07 * s, 0.84, 0.0), Vector3(0.17 * s, 1.04, 0.02), 0.015, 0.015, 3, green.darkened(0.1))
		PropMeshes.glow = 0.5
		_gem(st, Vector3(0.17 * s, 1.06, 0.02), Vector3(0.05, 0.05, 0.05), Color("fff27a"))
		PropMeshes.glow = 0.0
		_stick(st, Vector3(0.12 * s, 0.2, 0.0), Vector3(0.14 * s, 0.0, -0.03), 0.07, 0.06, 4, green.darkened(0.1))
	_plate(st, [Vector3(-0.08, 0.44, -0.305), Vector3(0.08, 0.44, -0.305), Vector3(0.05, 0.4, -0.3), Vector3(-0.05, 0.4, -0.3)],
		0.0, Color("2a4a2a"), Vector3.FORWARD)
	_stick(st, Vector3(-0.28, 0.46, 0.0), Vector3(-0.4, 0.26, -0.03), 0.045, 0.04, 4, green)
	_gem(st, Vector3(-0.41, 0.24, -0.03), Vector3(0.05, 0.05, 0.05), green)
	_stick(st, Vector3(0.27, 0.5, 0.0), Vector3(0.45, 0.78, -0.03), 0.045, 0.04, 4, green, 0.2, 1.0)
	_gem(st, Vector3(0.46, 0.8, -0.03), Vector3(0.05, 0.05, 0.05), green, 1.0)
	return st.commit()


## Seal, head and neck 0.6 m above the water (waterline y = 0): grey with a
## pale front, big dark friendly eyes and a dark nose.
static func seal() -> ArrayMesh:
	var st := PropMeshes._begin()
	var grey := Color("8d939a")
	_loft(st, [Vector3(0, -0.1, 0.08), Vector3(0, 0.1, 0.06), Vector3(0, 0.28, 0.03), Vector3(0, 0.4, -0.01),
			Vector3(0, 0.46, -0.12), Vector3(0, 0.43, -0.25), Vector3(0, 0.41, -0.3)],
		[Vector2(0.25, 0.26), Vector2(0.22, 0.23), Vector2(0.17, 0.17), Vector2(0.16, 0.16), Vector2(0.17, 0.16),
			Vector2(0.1, 0.09), Vector2(0.065, 0.055)], 8,
		func(i: int, n: Vector3) -> Color: return Color("b8bcc0") if i <= 2 and n.z < -0.5 else grey)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.1 * s, 0.52, -0.19), Vector3(0.6 * s, 0.4, -0.7), 0.045)
	_disc(st, Vector3(0, 0.43, -0.36), Vector3(0, 0.3, -1), 0.032, 5, Color("2a2a2e"))
	return st.commit()


## Sea lion rock, 4 m across (BIG): a dark rock poking out of the water
## (waterline y = 0) with two brown sea lions lying on it.
static func sea_lion_rock() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, -0.3, 0), Vector3(2.1, 1.0, 1.6), Color("5b5550"), 0.0, 11, 0.1)
	PropMeshes._blob(st, Vector3(0.2, 0.25, 0.1), Vector3(1.6, 0.5, 1.2), Color("67605a"), 0.0, 5, 0.08)
	var s := 1.3
	_sea_lion(st, Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * s), Vector3(-0.55, 0.62, 0.15)), true)
	_sea_lion(st, Transform3D(Basis(Vector3.UP, -2.2).scaled(Vector3.ONE * s), Vector3(0.75, 0.62, -0.1)), false)
	return st.commit()


## Duck, 0.5 m long floating (waterline y = 0): white body, orange beak, eyes.
static func duck() -> ArrayMesh:
	var st := PropMeshes._begin()
	var white := Color("fbfbf8")
	_loft(st, [Vector3(0, 0.06, -0.22), Vector3(0, 0.07, -0.15), Vector3(0, 0.07, 0.05), Vector3(0, 0.09, 0.2), Vector3(0, 0.14, 0.28)],
		[Vector2(0.06, 0.06), Vector2(0.13, 0.1), Vector2(0.14, 0.1), Vector2(0.08, 0.06), Vector2.ZERO], 8,
		func(i: int, n: Vector3) -> Color: return Color("e8eaee") if i >= 2 and n.y > 0.3 else white)
	_loft(st, [Vector3(0, 0.12, -0.14), Vector3(0, 0.22, -0.17), Vector3(0, 0.27, -0.17), Vector3(0, 0.28, -0.22)],
		[Vector2(0.05, 0.05), Vector2(0.05, 0.05), Vector2(0.07, 0.065), Vector2(0.055, 0.05)], 6, _solid(white),
		[], Vector3.RIGHT, 0.0, false)
	_loft(st, [Vector3(0, 0.26, -0.25), Vector3(0, 0.255, -0.33)], [Vector2(0.035, 0.018), Vector2(0.025, 0.008)], 6,
		_solid(Color("f5a623")))
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.05 * s, 0.3, -0.2), Vector3(s, 0.3, -0.5), 0.02)
	return st.commit()


## Three toy balloons (red, yellow, blue) on strings tied together; the string
## end sits on the ground at the origin and the balloons float 2.5–3 m up.
static func string_balloons() -> ArrayMesh:
	var st := PropMeshes._begin()
	var tie := Vector3(0, 1.3, 0)
	var string_col := Color("f4f4f0")
	_stick(st, Vector3.ZERO, tie, 0.012, 0.012, 3, string_col)
	var balloons := [[Vector3(-0.36, 2.55, 0.05), Color("e8343c")], [Vector3(0.36, 2.6, -0.05), Color("ffd23a")],
		[Vector3(0.0, 2.95, 0.15), Color("2f8cff")]]
	for b: Array in balloons:
		var c: Vector3 = b[0]
		var col: Color = b[1]
		_loft(st, [c + Vector3(0, -0.46, 0), c + Vector3(0, -0.4, 0), c + Vector3(0, -0.3, 0), c + Vector3(0, -0.1, 0),
				c + Vector3(0, 0.12, 0), c + Vector3(0, 0.3, 0), c + Vector3(0, 0.38, 0)],
			[Vector2(0.04, 0.04), Vector2(0.03, 0.03), Vector2(0.2, 0.2), Vector2(0.32, 0.32), Vector2(0.32, 0.32),
				Vector2(0.21, 0.21), Vector2.ZERO], 6, _solid(col))
		_stick(st, c + Vector3(0, -0.46, 0), tie, 0.01, 0.01, 3, string_col)
		_disc(st, c + Vector3(-0.12, 0.14, -0.27), Vector3(-0.35, 0.4, -1), 0.06, 4, col.lightened(0.6))
	return st.commit()


# --- Shared builders ---------------------------------------------------------------

## A flock bird about 2 m across: a four-sided body with head and beak, two-part
## wings (UV.x -1..1 across the span) and a tail. Stays inside the TINY budget.
## Options: span (half), chord, sweep, beak, beak_r, drop, cap, crest, tail
## ("fan", "fork" or "long"), tail_len, tail_w.
static func _flock_bird(body: Color, belly: Color, head: Color, wing: Color, tip: Color, beak: Color,
		o: Dictionary = {}) -> ArrayMesh:
	var st := PropMeshes._begin()
	var span: float = o.get("span", 0.95)
	var chord: float = o.get("chord", 0.26)
	var sweep: float = o.get("sweep", 0.16)
	var beak_len: float = o.get("beak", 0.1)
	var beak_r: float = o.get("beak_r", 0.04)
	var drop: float = o.get("drop", 0.0)
	var cap: Color = o.get("cap", head)
	var paint := func(i: int, n: Vector3) -> Color:
		if i == 0:
			return beak
		if i == 1:
			return cap if n.y > 0.2 else head
		return belly if n.y < -0.2 else body
	_loft(st, [Vector3(0, 0.02 - drop, -0.38 - beak_len), Vector3(0, 0.03, -0.38), Vector3(0, 0.04, -0.29),
			Vector3(0, 0, -0.04), Vector3(0, 0, 0.3)],
		[Vector2.ZERO, Vector2(beak_r, beak_r), Vector2(0.08, 0.08), Vector2(0.13, 0.11), Vector2.ZERO], 4, paint)
	for s: float in [-1.0, 1.0]:
		var root_f := Vector3(0.1 * s, 0.03, -0.13)
		var root_b := Vector3(0.1 * s, 0.02, -0.13 + chord * 0.9)
		var mid_f := Vector3(span * 0.5 * s, 0.07, -0.15 + sweep * 0.25)
		var mid_b := Vector3(span * 0.5 * s, 0.06, -0.13 + chord + sweep * 0.3)
		var wtip := Vector3(span * s, 0.1, sweep)
		var inner: Array[Vector3] = [root_f, mid_f, mid_b, root_b]
		var outer: Array[Vector3] = [mid_f, wtip, mid_b]
		_sheet(st, inner, _wing_u(inner, span), wing)
		_sheet(st, outer, _wing_u(outer, span), tip)
	var tail_len: float = o.get("tail_len", 0.42)
	var tail_w: float = o.get("tail_w", 0.11)
	match String(o.get("tail", "fan")):
		"fork":
			for s: float in [-1.0, 1.0]:
				_sheet(st, [Vector3(0.0, 0, 0.14), Vector3(0.11 * s, 0, 0.2), Vector3(0.17 * s, 0, tail_len + 0.08)], [], body)
		"long":
			_sheet(st, [Vector3(-0.05, 0, 0.15), Vector3(0.05, 0, 0.15), Vector3(0, -0.02, tail_len)], [], body)
		_:
			_sheet(st, [Vector3(0, 0, 0.15), Vector3(-tail_w, 0, tail_len), Vector3(tail_w, 0, tail_len)], [], body)
	if o.has("crest"):
		_sheet(st, [Vector3(0, 0.1, -0.34), Vector3(0, 0.1, -0.22), Vector3(0, 0.28, -0.17)], [], o["crest"])
	return st.commit()


## A striped bee 0.33 m long with two wings (UV.x -1..1). Exactly 40 triangles.
static func _bee(main: Color, stripe: Color, wing: Color) -> ArrayMesh:
	var st := PropMeshes._begin()
	_loft(st, [Vector3(0, 0, -0.17), Vector3(0, 0, -0.12), Vector3(0, 0, -0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 0.11),
			Vector3(0, 0, 0.16)],
		[Vector2.ZERO, Vector2(0.05, 0.05), Vector2(0.07, 0.07), Vector2(0.085, 0.085), Vector2(0.06, 0.06), Vector2.ZERO], 4,
		_bands([stripe, main, stripe, main, stripe]))
	for s: float in [-1.0, 1.0]:
		var w: Array[Vector3] = [Vector3(0.04 * s, 0.06, -0.06), Vector3(0.16 * s, 0.1, -0.1), Vector3(0.2 * s, 0.09, 0.0),
			Vector3(0.05 * s, 0.06, 0.01)]
		_sheet(st, w, _wing_u(w, 0.2), wing)
	return st.commit()


## A fish 0.6 m long (times `size`): back colour above, belly below, a tail fin
## (UV.x 1), dorsal fin and eyes.
static func _fish(back: Color, belly: Color, fin: Color, size: float) -> ArrayMesh:
	var st := PropMeshes._begin()
	var k := size
	_loft(st, [Vector3(0, 0, -0.3) * k, Vector3(0, 0, -0.24) * k, Vector3(0, 0, -0.1) * k, Vector3(0, 0, 0.08) * k,
			Vector3(0, 0, 0.2) * k],
		[Vector2.ZERO, Vector2(0.05, 0.07) * k, Vector2(0.08, 0.12) * k, Vector2(0.06, 0.09) * k, Vector2(0.02, 0.03) * k], 6,
		_tone(back, belly, -0.3), [0.0, 0.0, 0.0, 0.3, 0.7])
	_sheet(st, [Vector3(0, 0, 0.19) * k, Vector3(0, 0.13, 0.34) * k, Vector3(0, 0.02, 0.29) * k, Vector3(0, -0.13, 0.34) * k],
		[0.7, 1.0, 1.0, 1.0], fin)
	_sheet(st, [Vector3(0, 0.1, -0.1) * k, Vector3(0, 0.08, 0.06) * k, Vector3(0, 0.17, 0.04) * k], [0.0, 0.3, 0.3], fin)
	for s: float in [-1.0, 1.0]:
		_eye(st, Vector3(0.058 * s, 0.03, -0.19) * k, Vector3(s, 0.2, -0.35), 0.024 * k)
	return st.commit()


## A brown sea lion about 1.6 m long lying on its belly, placed by `xf`;
## `head_up` lifts its head and chest.
static func _sea_lion(st: SurfaceTool, xf: Transform3D, head_up: bool) -> void:
	var brown := Color("8a5a3a")
	var lift := 1.0 if head_up else 0.3
	var pts: Array[Vector3] = [Vector3(0, 0.1, 0.75), Vector3(0, 0.14, 0.6), Vector3(0, 0.22, 0.3), Vector3(0, 0.26, -0.02),
		Vector3(0, 0.3 + 0.08 * lift, -0.3), Vector3(0, 0.3 + 0.3 * lift, -0.45), Vector3(0, 0.32 + 0.42 * lift, -0.52),
		Vector3(0, 0.3 + 0.42 * lift, -0.68), Vector3(0, 0.29 + 0.41 * lift, -0.75)]
	var centres: Array[Vector3] = []
	for p in pts:
		centres.append(xf * p)
	_loft(st, centres, [Vector2.ZERO, Vector2(0.12, 0.08), Vector2(0.25, 0.2), Vector2(0.28, 0.24), Vector2(0.22, 0.2),
			Vector2(0.15, 0.15), Vector2(0.13, 0.13), Vector2(0.09, 0.08), Vector2(0.05, 0.04)], 8,
		_tone(brown, Color("b07a50"), -0.4), [], xf.basis * Vector3.RIGHT)
	var head := Vector3(0, 0.36 + 0.42 * lift, -0.6)
	for s: float in [-1.0, 1.0]:
		_eye(st, xf * (head + Vector3(0.1 * s, 0.03, -0.02)), xf.basis * Vector3(s, 0.3, -0.6), 0.035)
		var fl: Array[Vector3] = []
		for p: Vector3 in [Vector3(0.22 * s, 0.14, -0.15), Vector3(0.22 * s, 0.12, 0.05), Vector3(0.45 * s, 0.04, 0.08)]:
			fl.append(xf * p)
		_sheet(st, fl, [], brown.darkened(0.15))
		var rear: Array[Vector3] = []
		for p: Vector3 in [Vector3(0, 0.1, 0.72), Vector3(0.22 * s, 0.06, 0.95), Vector3(0.05 * s, 0.08, 0.98)]:
			rear.append(xf * p)
		_sheet(st, rear, [], brown.darkened(0.15))
	_disc(st, xf * Vector3(0, 0.3 + 0.41 * lift, -0.79), xf.basis * Vector3(0, 0.2, -1), 0.025, 4, Color("2a2420"))


static func _fan_point(c: Vector3, a: float, r: float) -> Vector3:
	return c + Vector3(sin(a) * r, cos(a) * r * 0.95, (0.18 * cos(a) - 0.3 * absf(sin(a))) * r)


static func _unit(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.05 else Vector3.UP


# --- Geometry helpers ------------------------------------------------------------

## One flat triangle with its own UV.x per corner (u.x, u.y, u.z), its true
## face normal turned toward `out`. Degenerate triangles are skipped.
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, u: Vector3, color: Color, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot(out) < 0.0:
		n = -n
	PropMeshes._tri_uv(st, [a, b, c], [u.x, u.y, u.z], color, n)


## A flat convex polygon seen from one side (`out`), fanned from its first corner.
static func _plate(st: SurfaceTool, pts: Array[Vector3], tint: float, color: Color, out: Vector3) -> void:
	for k in range(1, pts.size() - 1):
		_face(st, pts[0], pts[k], pts[k + 1], Vector3(tint, tint, tint), color, out)


## A flat convex polygon seen from both sides (wings, fins, ears), fanned from
## its first corner; `u` gives each corner's UV.x (empty for 0).
static func _sheet(st: SurfaceTool, pts: Array[Vector3], u: Array[float], color: Color) -> void:
	var n := Vector3.ZERO
	for k in range(1, pts.size() - 1):
		n += (pts[k] - pts[0]).cross(pts[k + 1] - pts[0])
	for side: float in [1.0, -1.0]:
		for k in range(1, pts.size() - 1):
			var uv := Vector3(_at(u, 0), _at(u, k), _at(u, k + 1))
			_face(st, pts[0], pts[k], pts[k + 1], uv, color, n * side)


static func _at(u: Array[float], k: int) -> float:
	return u[k] if k < u.size() else 0.0


## UV.x for wing corners: -1..1 by distance from the body, 0 inside `root`.
static func _wing_u(pts: Array[Vector3], half_span: float, root := 0.0) -> Array[float]:
	var u: Array[float] = []
	for p in pts:
		u.append(signf(p.x) * clampf((absf(p.x) - root) / (half_span - root), 0.0, 1.0))
	return u


## A flat disc of `sides` triangles facing `normal`.
static func _disc(st: SurfaceTool, centre: Vector3, normal: Vector3, radius: float, sides: int, color: Color, tint := 0.0) -> void:
	var n := normal.normalized()
	var a := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := n.cross(a)
	for k in sides:
		var t0 := TAU * k / sides
		var t1 := TAU * (k + 1) / sides
		_face(st, centre, centre + (a * cos(t0) + b * sin(t0)) * radius, centre + (a * cos(t1) + b * sin(t1)) * radius,
			Vector3(tint, tint, tint), color, n)


## A friendly eye facing `normal`: a white disc, a dark pupil looking forward
## and a small glint (14 triangles).
static func _eye(st: SurfaceTool, centre: Vector3, normal: Vector3, radius: float, tint := 0.0) -> void:
	var n := normal.normalized()
	_disc(st, centre, n, radius, 6, WHITE, tint)
	var fwd := Vector3.FORWARD - n * n.dot(Vector3.FORWARD)
	var shift := fwd.normalized() * radius * 0.22 if fwd.length() > 0.05 else Vector3.ZERO
	var pupil := centre + n * radius * 0.1 + shift
	_disc(st, pupil, n, radius * 0.62, 5, PUPIL, tint)
	var up := Vector3.UP - n * n.dot(Vector3.UP)
	var lift := up.normalized() * radius * 0.25 if up.length() > 0.05 else Vector3.ZERO
	_disc(st, pupil + n * radius * 0.1 + lift - shift * 0.5, n, radius * 0.2, 3, WHITE, tint)


## An eight-faced diamond with half-sizes `r` (antenna tips, eyes, tail puffs).
static func _gem(st: SurfaceTool, c: Vector3, r: Vector3, color: Color, tint := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_face(st, c + Vector3(r.x * sx, 0, 0), c + Vector3(0, r.y * sy, 0), c + Vector3(0, 0, r.z * sz),
					Vector3(tint, tint, tint), color.darkened(0.12 if sy < 0.0 else 0.0), Vector3(sx, sy, sz))


## An open tapered pole from a (radius ra, UV.x ta) to b (rb, tb).
static func _stick(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int, color: Color, ta := 0.0, tb := 0.0) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := side * cos(a0) + other * sin(a0)
		var d1 := side * cos(a1) + other * sin(a1)
		_face(st, a + d0 * ra, a + d1 * ra, b + d1 * rb, Vector3(ta, ta, tb), color, d0 + d1)
		_face(st, a + d0 * ra, b + d1 * rb, b + d0 * rb, Vector3(ta, tb, tb), color, d0 + d1)


## A tube through `centres` with `sides` corners per ring and radii (across,
## up) per ring; a zero radius closes to a point and open ends are capped
## unless `caps` is false. `paint(segment, outward)` colours each face and
## `tints` gives each ring its UV.x. Rings are framed by `across` (keep the
## path in the plane normal to it).
static func _loft(st: SurfaceTool, centres: Array[Vector3], radii: Array[Vector2], sides: int, paint: Callable,
		tints: Array[float] = [], across := Vector3.RIGHT, turn := 0.0, caps := true) -> void:
	var n := centres.size()
	var rings: Array[PackedVector3Array] = []
	for i in n:
		var dir := (centres[mini(i + 1, n - 1)] - centres[maxi(i - 1, 0)]).normalized()
		var right := (across - dir * across.dot(dir)).normalized()
		var up := right.cross(dir)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides + turn
			ring.append(centres[i] + right * cos(a) * radii[i].x + up * sin(a) * radii[i].y)
		rings.append(ring)
	for i in n - 1:
		var ti := _at(tints, i)
		var tj := _at(tints, i + 1)
		var axis_mid := (centres[i] + centres[i + 1]) * 0.5
		for k in sides:
			var k1 := (k + 1) % sides
			var a := rings[i][k]
			var b := rings[i][k1]
			var c := rings[i + 1][k1]
			var d := rings[i + 1][k]
			var out := (a + b + c + d) * 0.25 - axis_mid
			var col: Color = paint.call(i, out.normalized())
			_face(st, a, b, c, Vector3(ti, ti, tj), col, out)
			_face(st, a, c, d, Vector3(ti, tj, tj), col, out)
	if not caps:
		return
	for e: int in [0, n - 1]:
		if radii[e].length() <= 0.0:
			continue
		var ring := rings[e]
		var outward := centres[e] - centres[1 if e == 0 else n - 2]
		var col: Color = paint.call(0 if e == 0 else n - 2, outward.normalized())
		var t := _at(tints, e)
		for k in range(1, sides - 1):
			_face(st, ring[0], ring[k], ring[k + 1], Vector3(t, t, t), col, outward)


static func _box(st: SurfaceTool, centre: Vector3, half: Vector3, color: Color) -> void:
	PropMeshes._box(st, centre, half, color)


## Paints every face one colour.
static func _solid(c: Color) -> Callable:
	return func(_i: int, _n: Vector3) -> Color: return c


## Paints faces turned further down than `cut` with `belly`, the rest `top`.
static func _tone(top: Color, belly: Color, cut := -0.3) -> Callable:
	return func(_i: int, n: Vector3) -> Color: return belly if n.y < cut else top


## Paints each segment its own colour (the last repeats), with an optional belly.
static func _bands(colors: Array[Color], belly := Color(0, 0, 0, 0), cut := -0.3) -> Callable:
	return func(i: int, n: Vector3) -> Color:
		if belly.a > 0.0 and n.y < cut:
			return belly
		return colors[clampi(i, 0, colors.size() - 1)]
