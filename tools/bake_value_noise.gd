extends SceneTree
## Bakes world/shared/value_noise.png: tileable value noise for the ground shaders.
## 64x64 random lattice, 8 texels per cell, smoothstep interpolation exactly like the
## old procedural noise(); the shader samples it as value_noise(p) = texture(p / 64).
## Run: Godot --headless --path . --script res://tools/bake_value_noise.gd

const PERIOD := 64
const TEXELS := 8
const OUT := "res://world/shared/value_noise.png"

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	var lattice := PackedFloat32Array()
	lattice.resize(PERIOD * PERIOD)
	for i in lattice.size():
		lattice[i] = rng.randf()
	var size := PERIOD * TEXELS
	var image := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		# Texel centres sit at (i + 0.5) / TEXELS so bilinear filtering reproduces the curve.
		var fy := (y + 0.5) / TEXELS
		var cy := int(floor(fy))
		var ty := fy - cy
		ty = ty * ty * (3.0 - 2.0 * ty)
		var y0 := (cy % PERIOD) * PERIOD
		var y1 := ((cy + 1) % PERIOD) * PERIOD
		for x in size:
			var fx := (x + 0.5) / TEXELS
			var cx := int(floor(fx))
			var tx := fx - cx
			tx = tx * tx * (3.0 - 2.0 * tx)
			var x0 := cx % PERIOD
			var x1 := (cx + 1) % PERIOD
			var a := lerpf(lattice[y0 + x0], lattice[y0 + x1], tx)
			var b := lerpf(lattice[y1 + x0], lattice[y1 + x1], tx)
			image.set_pixel(x, y, Color(lerpf(a, b, ty), 0, 0))
	var err := image.save_png(ProjectSettings.globalize_path(OUT))
	print("value noise ", size, "x", size, " -> ", OUT, " err=", err)
	quit()
