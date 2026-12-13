class_name WaterKit
## Shared water pieces for landmarks: a straight river with banks that may
## run under the road's bridges, a round pool, a waterfall curtain, and the
## materials they use. Used by the Jungle, London and New York landmarks.
##
## A river that crosses the road sets "crosses_road" in its landmark spec,
## so Landmark.place() drops the footprints that fall on the road band (the
## water runs under a bridge there); every other footprint still keeps the
## scatter off the water.

const LAKE_SHADER := preload("res://game/tracks/scenery/lake.gdshader")
const WATERFALL_SHADER := preload("res://game/tracks/landmarks/shared/waterfall.gdshader")
const GLOW_SHADER := preload("res://game/tracks/landmarks/shared/glow.gdshader")
## Water surface height above the ground plane.
const LEVEL := 0.06


## Flat water along local X from x0 to x1, `half_width` either side of Z = 0,
## drawn with the lake shader (UV.x: 0 at the banks, 1 mid-stream).
static func river_water(x0: float, x1: float, half_width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(ceili((x1 - x0) / 40.0), 1)
	for k in steps:
		var a := lerpf(x0, x1, float(k) / steps)
		var b := lerpf(x0, x1, float(k + 1) / steps)
		for side: float in [-1.0, 1.0]:
			var bank := side * half_width
			_tri(st, [Vector3(a, LEVEL, 0), Vector3(b, LEVEL, 0), Vector3(b, LEVEL, bank)], [1.0, 1.0, 0.0], Vector3.UP)
			_tri(st, [Vector3(a, LEVEL, 0), Vector3(b, LEVEL, bank), Vector3(a, LEVEL, bank)], [1.0, 0.0, 0.0], Vector3.UP)
	return st.commit()


## A round pool of radius r at `centre`, lake-shaded (deeper in the middle).
static func pool_water(centre: Vector3, r: float, sides := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		_tri(st, [centre + Vector3(0, LEVEL, 0), centre + Vector3(cos(a0) * r, LEVEL, sin(a0) * r),
			centre + Vector3(cos(a1) * r, LEVEL, sin(a1) * r)], [1.0, 0.0, 0.0], Vector3.UP)
	return st.commit()


## A vertical curtain of falling water in the plane x = `x`, from z0 to z1,
## falling from `top` to the ground; its front faces `facing` (+1 or -1 on X).
## UV.x runs across, UV.y from 0 at the lip to 1 at the bottom.
static func curtain(x: float, z0: float, z1: float, top: float, facing: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := Vector3(facing, 0, 0)
	var a := Vector3(x, top, z0)
	var b := Vector3(x, top, z1)
	var c := Vector3(x, 0.0, z1)
	var d := Vector3(x, 0.0, z0)
	_tri(st, [a, b, c], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], out)
	_tri(st, [a, c, d], [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)], out)
	return st.commit()


## Water laid in square cells over a rectangle of half size `half` round
## `centre`, keeping only the cells `clear` says stay off the road band, so
## the water seems to run right up to a causeway or a sea wall. The cells
## next to a missing one stay shallow-coloured (UV.x 0), the rest deep.
static func water_patch(centre: Vector3, half: Vector2, cell: float, clear: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(int(half.x * 2.0 / cell), 1)
	var nz := maxi(int(half.y * 2.0 / cell), 1)
	var keep := {}
	for i in nx:
		for j in nz:
			var mid := Vector2(centre.x - half.x + (i + 0.5) * cell, centre.z - half.y + (j + 0.5) * cell)
			if clear.call(mid, cell * 0.72):
				keep[Vector2i(i, j)] = true
	for key: Vector2i in keep:
		var x0 := centre.x - half.x + key.x * cell
		var z0 := centre.z - half.y + key.y * cell
		var edge := 0.0
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := key + d
			if n.x >= 0 and n.y >= 0 and n.x < nx and n.y < nz and not keep.has(n):
				edge = 1.0
		var u := 0.35 if edge > 0.0 else 1.0
		var a := Vector3(x0, LEVEL, z0)
		var b := Vector3(x0 + cell, LEVEL, z0)
		var c := Vector3(x0 + cell, LEVEL, z0 + cell)
		var d2 := Vector3(x0, LEVEL, z0 + cell)
		_tri(st, [a, b, c], [u, u, u], Vector3.UP)
		_tri(st, [a, c, d2], [u, u, u], Vector3.UP)
	return st.commit()


## One triangle facing `out` (Godot's front faces wind clockwise), with a UV
## per corner: a float is UV.x alone, a Vector2 the whole UV.
static func _tri(st: SurfaceTool, v: Array, uv: Array, out: Vector3) -> void:
	var order := [0, 1, 2]
	var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
	if n.dot(out) > 0.0:
		order = [0, 2, 1]
	st.set_normal(out.normalized())
	for k: int in order:
		st.set_uv(uv[k] if uv[k] is Vector2 else Vector2(uv[k], 0.0))
		st.add_vertex(v[k])


static func water_material(shallow := Color(0.47, 0.80, 0.80), deep := Color(0.18, 0.60, 0.66)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = LAKE_SHADER
	mat.set_shader_parameter("shallow", shallow)
	mat.set_shader_parameter("deep", deep)
	return mat


static func waterfall_material(width: float, height: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WATERFALL_SHADER
	mat.set_shader_parameter("size", Vector2(width, height))
	return mat


## Self-lit vertex colours (billboards, lit windows, glowing ice).
static func glow_material(strength := 1.3) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter("strength", strength)
	return mat


## A see-through tinted glass material for domes and canopies.
static func glass_material(tint := Color(0.7, 0.88, 1.0, 0.22)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	mat.roughness = 0.05
	mat.metallic_specular = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Stone embankments along both banks of a river from x0 to x1: a low wall
## on each side, `half_width` out from the middle, with lamp posts.
static func embankments(st: SurfaceTool, x0: float, x1: float, half_width: float, stone: Color, lamp_every: float, lamp_color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var z := side * (half_width + 0.7)
		PropMeshes._box(st, Vector3((x0 + x1) / 2.0, 0.45, z), Vector3((x1 - x0) / 2.0, 0.45, 0.7), stone)
		PropMeshes._quad(st, Vector3(x0, LEVEL - 0.01, side * half_width), Vector3(x1, LEVEL - 0.01, side * half_width),
			Vector3(x1, 0.9, side * half_width), Vector3(x0, 0.9, side * half_width), stone.darkened(0.15), Vector3(0, 0, -side))
		if lamp_every > 0.0:
			var x := x0 + lamp_every / 2.0
			while x < x1:
				LandmarkMeshes.strut(st, Vector3(x, 0.9, z), Vector3(x, 4.2, z), 0.08, Color("2f3640"))
				PropMeshes._box(st, Vector3(x, 4.35, z), Vector3(0.22, 0.25, 0.22), lamp_color)
				x += lamp_every


## Footprints every `step` metres along a river from x0 to x1, covering its
## full width plus `margin`, as (x, z, radius) in landmark space.
static func river_footprints(x0: float, x1: float, half_width: float, margin: float, step := 0.0) -> Array[Vector3]:
	var r := half_width + margin
	if step <= 0.0:
		step = r
	var out: Array[Vector3] = []
	var x := x0
	while x <= x1 + 0.01:
		out.append(Vector3(x, 0.0, r))
		x += step
	return out
