class_name JungleProps
## Procedural low-poly props for the Jungle world (content plan Part B): tall
## rainforest trees with layered canopies and hanging vines, ferns, big-leaf
## plants, tropical flowers and mossy ancient stone heads. Built like
## PropMeshes: flat faces, sRGB vertex colours, and UV.x = 1 on the foliage
## prop.gdshader tints per instance. Colours stay clear of the player colours.

const BARK := Color("7a5a3c")
const BARK_DARK := Color("5e4430")
const CANOPY := Color("2f7d3a")
const CANOPY_LIGHT := Color("4f9e3f")
const VINE := Color("3c7a32")
const FERN := Color("3f9443")
const FERN_LIGHT := Color("62b04a")
const LEAF := Color("4ea24a")
const STONE := Color("9a978a")
const STONE_DARK := Color("7c796d")
const MOSS := Color("6f9a46")
const PETALS := [Color("f4a261"), Color("f6d55c"), Color("f5a6c8"), Color("c3a6e6")]


static func get_mesh(id: String) -> Mesh:
	match id:
		"jungle_tree": return jungle_tree()
		"fern": return fern()
		"big_leaf": return big_leaf()
		"jungle_flowers": return jungle_flowers()
		"stone_head": return stone_head()
	return null


## A rainforest giant about 13 m tall: a straight trunk with buttress roots,
## two wide flat canopy layers and vines hanging from the lower one. Canopy
## radius about 4 m.
static func jungle_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		PropMeshes._tri(st, d * 1.3, Vector3(0, 2.2, 0) + d * 0.3, d.cross(Vector3.UP) * 0.3, BARK_DARK, 0.0, d.cross(Vector3.UP))
		PropMeshes._tri(st, d * 1.3, -d.cross(Vector3.UP) * 0.3, Vector3(0, 2.2, 0) + d * 0.3, BARK_DARK, 0.0, -d.cross(Vector3.UP))
	PropMeshes._frustum(st, Vector3.ZERO, 0.5, 0.32, 9.5, 7, BARK, 0.0)
	PropMeshes._blob(st, Vector3(0, 8.6, 0), Vector3(4.2, 1.3, 4.0), CANOPY, 1.0, 51, 0.2)
	PropMeshes._blob(st, Vector3(0.6, 10.6, -0.4), Vector3(3.0, 1.4, 3.0), CANOPY_LIGHT, 1.0, 52, 0.2)
	PropMeshes._blob(st, Vector3(-1.4, 11.8, 0.8), Vector3(1.8, 1.0, 1.8), CANOPY, 1.0, 53, 0.2)
	# Vines: thin strips hanging from under the lower canopy.
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	for k in 6:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.8, 3.4)
		var top := Vector3(cos(a) * r, 7.8, sin(a) * r)
		var bottom := top + Vector3(0, -rng.randf_range(2.5, 4.5), 0)
		PropMeshes._frustum_between(st, bottom, top, 0.05, 3, VINE)
	return st.commit()


## A fern about 1.2 m tall: arching fronds round a low centre.
static func fern() -> ArrayMesh:
	var st := PropMeshes._begin()
	var fronds := 7
	for k in fronds:
		var a := TAU * k / fronds + 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * 0.22
		var mid := dir * 0.7 + Vector3.UP * 1.1
		var tip := dir * 1.5 + Vector3.UP * 0.5
		var color := FERN if k % 2 == 0 else FERN_LIGHT
		PropMeshes._tri(st, Vector3.UP * 0.1, mid + side, mid - side, color, 1.0, Vector3.UP + dir * 0.3)
		PropMeshes._tri(st, mid + side, tip, mid - side, color.darkened(0.08), 1.0, Vector3.UP + dir)
		PropMeshes._tri(st, Vector3.UP * 0.1, mid - side, mid + side, color.darkened(0.3), 1.0, Vector3.DOWN)
		PropMeshes._tri(st, mid - side, tip, mid + side, color.darkened(0.3), 1.0, Vector3.DOWN)
	return st.commit()


## A big-leaf plant about 2.8 m tall: a few broad paddle leaves on stalks.
static func big_leaf() -> ArrayMesh:
	var st := PropMeshes._begin()
	var leaves := 5
	for k in leaves:
		var a := TAU * k / leaves + 0.7
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var stalk_top := dir * 0.5 + Vector3.UP * (1.4 + 0.25 * (k % 3))
		PropMeshes._frustum_between(st, Vector3.ZERO, stalk_top, 0.06, 4, VINE)
		var tip := stalk_top + dir * 1.8 + Vector3.UP * 0.3
		var mid := (stalk_top + tip) * 0.5 + Vector3.UP * 0.25
		var color := LEAF if k % 2 == 0 else CANOPY_LIGHT
		PropMeshes._quad(st, stalk_top, mid + side * 0.6, tip, mid - side * 0.6, color, Vector3.UP, 1.0)
		PropMeshes._quad(st, stalk_top, mid - side * 0.6, tip, mid + side * 0.6, color.darkened(0.3), Vector3.DOWN, 1.0)
	return st.commit()


## A clump of tall tropical flowers among leaves, petals tinted per clump.
static func jungle_flowers() -> ArrayMesh:
	var st := PropMeshes._begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for k in 6:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.9
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var head := base + Vector3(0, rng.randf_range(0.7, 1.2), 0)
		PropMeshes._frustum_between(st, base, head, 0.03, 3, VINE)
		for p in 5:
			var pa := TAU * p / 5.0
			var out := Vector3(cos(pa), 0.4, sin(pa)) * 0.28
			var side := Vector3(-sin(pa), 0, cos(pa)) * 0.09
			PropMeshes._tri(st, head, head + out + side, head + out - side, Color.WHITE, 1.0, Vector3.UP)
			PropMeshes._tri(st, head, head + out - side, head + out + side, Color.WHITE, 1.0, Vector3.DOWN)
		PropMeshes._blob(st, head, Vector3(0.07, 0.07, 0.07), Color("f6d55c"), 0.0, 70 + k, 0.0)
	for k in 4:
		var a := TAU * k / 4.0
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * 0.25
		PropMeshes._tri(st, Vector3.ZERO, dir * 1.0 + Vector3.UP * 0.5 + side, dir * 1.0 + Vector3.UP * 0.5 - side, LEAF, 0.0, Vector3.UP)
		PropMeshes._tri(st, Vector3.ZERO, dir * 1.0 + Vector3.UP * 0.5 - side, dir * 1.0 + Vector3.UP * 0.5 + side, LEAF.darkened(0.3), 0.0, Vector3.DOWN)
	return st.commit()


## Lowest point of a vine hanging over the road, metres above it: well over
## the chase camera (about 3 m with a flyer's lift) and any car on the road.
const CANOPY_CLEARANCE := 7.0


const BRANCH_RADIUS := 0.18


## Where a canopy arch's side branch starts (on the trunk) and ends, in the
## arch's space; `side` is -1 (left) or 1 (right).
static func _branch_root(trunk_x: float, side: float) -> Vector3:
	return Vector3(side * (trunk_x - 0.5), 4.6, 0.2)


static func _branch_tip(trunk_x: float, side: float) -> Vector3:
	return Vector3(side * (trunk_x + 2.8), 5.8, 0.8)


## A spot on top of the bare middle of a canopy arch's side branch, in the
## arch's space: where a monkey or a snake sits (Life's "canopy" anchor).
## About 1.2 m past the trunk, well clear of the tuft at the branch's end.
static func canopy_perch(trunk_x: float, side: float) -> Vector3:
	var root := _branch_root(trunk_x, side)
	var tip := _branch_tip(trunk_x, side)
	var t := (side * (trunk_x + 1.2) - root.x) / (tip.x - root.x)
	return root.lerp(tip, t) + Vector3(0, BRANCH_RADIUS * 0.8, 0)


## A spot in the middle of one leaf of a big-leaf plant, in the plant's own
## space: where a frog sits (Life's "big_leaf" anchor). The highest leaf,
## partway out along its centre, where the two halves meet in a shallow V.
static func leaf_seat() -> Vector3:
	var k := 2
	var a := TAU * k / 5.0 + 0.7
	var dir := Vector3(cos(a), 0, sin(a))
	var stalk_top := dir * 0.5 + Vector3.UP * (1.4 + 0.25 * (k % 3))
	return stalk_top + (dir * 1.8 + Vector3.UP * 0.3) * 0.45


## A leafy arch over the road, for Canopy: two leaning trunks standing
## `trunk_x` metres left and right of the centre line, their crowns meeting
## in a band of leaves about 10–11.5 m up, with vines hanging from it. Local
## space follows the road: +X right, +Y up, -Z along the lap. The band is
## about 7 m deep, so arches 8 m apart make a roof with gaps of sky.
static func canopy_arch(trunk_x: float) -> ArrayMesh:
	var st := PropMeshes._begin()
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * trunk_x, -0.8, 0.0)
		var knee := Vector3(side * (trunk_x - 0.5), 5.0, 0.2)
		var top := Vector3(side * (trunk_x - 2.4), 10.2, -0.1)
		PropMeshes._frustum_between(st, foot, knee, 0.55, 6, BARK)
		PropMeshes._frustum_between(st, knee, top, 0.42, 6, BARK)
		# Buttress roots fanning out from the foot.
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			var d := Vector3(cos(a), 0, sin(a))
			var base := foot + Vector3(0, 0.8, 0)
			PropMeshes._tri(st, base + d * 1.4, base + Vector3(0, 2.0, 0) + d * 0.3,
				base + d.cross(Vector3.UP) * 0.35, BARK_DARK, 0.0, d.cross(Vector3.UP))
			PropMeshes._tri(st, base + d * 1.4, base - d.cross(Vector3.UP) * 0.35,
				base + Vector3(0, 2.0, 0) + d * 0.3, BARK_DARK, 0.0, -d.cross(Vector3.UP))
		# A side branch away from the road with a tuft at its end, so the
		# trunk reads as a tree; animals perch on its bare middle.
		var root := _branch_root(trunk_x, side)
		var tip := _branch_tip(trunk_x, side)
		PropMeshes._frustum_between(st, root, tip, BRANCH_RADIUS, 4, BARK)
		PropMeshes._blob(st, tip + Vector3(side * 0.9, 0.6, 0), Vector3(1.7, 0.9, 1.7), CANOPY_LIGHT, 1.0, 90 + int(side), 0.2)
	# The band of leaves: two staggered rows of blobs, rising a little in the middle.
	var rng := RandomNumberGenerator.new()
	rng.seed = 93
	var reach := trunk_x + 1.5
	var step := 2.7
	for row in 2:
		var z := -1.7 if row == 0 else 1.7
		var x := -reach + (step * 0.5 if row == 1 else 0.0)
		var k := 0
		while x <= reach:
			var across := x / reach
			var y := 10.2 + 1.3 * (1.0 - across * across) + rng.randf_range(-0.3, 0.3)
			var radii := Vector3(rng.randf_range(1.8, 2.3), rng.randf_range(1.0, 1.3), rng.randf_range(2.0, 2.5))
			var color := CANOPY if (k + row) % 2 == 0 else CANOPY_LIGHT
			PropMeshes._blob(st, Vector3(x, y, z), radii, color, 1.0, 100 + row * 50 + k, 0.22)
			x += step
			k += 1
	# Vines: hanging from the band, the lowest ending CANOPY_CLEARANCE up,
	# each with a little leaf tuft at its tip.
	for k in 9:
		var x := lerpf(-trunk_x + 1.5, trunk_x - 1.5, (k + rng.randf_range(0.2, 0.8)) / 9.0)
		var z := rng.randf_range(-2.0, 2.0)
		var top := Vector3(x, 9.6, z)
		var bottom := Vector3(x, rng.randf_range(CANOPY_CLEARANCE + 0.3, 8.6), z)
		PropMeshes._frustum_between(st, bottom, top, 0.06, 3, VINE)
		PropMeshes._blob(st, bottom, Vector3(0.28, 0.32, 0.28), LEAF, 1.0, 200 + k, 0.2)
	return st.commit()


## An ancient stone head about 3.5 m tall, half sunk in the ground, with a
## friendly carved face and a cap of moss. An invented carving, not a copy
## of any real statue. Face toward -Z.
static func stone_head() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 1.6, 0), Vector3(1.3, 1.6, 1.2), STONE)
	PropMeshes._frustum(st, Vector3(0, 3.2, 0), 1.75, 1.45, 0.5, 4, MOSS, 0.0)
	PropMeshes._blob(st, Vector3(0.4, 3.75, 0.2), Vector3(0.8, 0.35, 0.7), MOSS.lightened(0.1), 0.0, 81, 0.2)
	# Brow, eyes, a broad nose and a smiling mouth on the front.
	PropMeshes._box(st, Vector3(0, 2.5, -1.25), Vector3(1.15, 0.14, 0.1), STONE_DARK)
	for x: float in [-0.5, 0.5]:
		PropMeshes._box(st, Vector3(x, 2.15, -1.22), Vector3(0.26, 0.16, 0.04), STONE_DARK.darkened(0.25))
	PropMeshes._frustum(st, Vector3(0, 1.2, -1.2), 0.32, 0.12, 0.9, 4, STONE_DARK, 0.0)
	PropMeshes._box(st, Vector3(0, 0.75, -1.22), Vector3(0.55, 0.08, 0.04), STONE_DARK.darkened(0.25))
	for x: float in [-0.55, 0.55]:
		PropMeshes._box(st, Vector3(x, 0.85, -1.22), Vector3(0.08, 0.1, 0.04), STONE_DARK.darkened(0.25))
	# Ears and a few moss patches down the sides.
	for x: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(x * 1.38, 1.9, -0.2), Vector3(0.1, 0.55, 0.3), STONE_DARK)
		PropMeshes._blob(st, Vector3(x * 1.25, 0.6, 0.6), Vector3(0.3, 0.5, 0.5), MOSS, 0.0, 85, 0.2)
	return st.commit()
