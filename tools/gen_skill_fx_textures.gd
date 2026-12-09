extends SceneTree
## Sinh bộ texture VFX dùng chung (256x256, liền mạch) vào assets/skill_fx/textures/.
##   godot --headless --path . --script res://tools/gen_skill_fx_textures.gd

const OUT := "res://assets/skill_fx/textures/"
const SIZE := 256

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_gen_noise_fbm()
	_gen_noise_streaks()
	_gen_noise_voronoi()
	_gen_slash_arc()
	_gen_shockwave_ring()
	_gen_rune_arcane()
	_gen_soft_glow()
	_gen_flame_wisp()
	print("[gen_skill_fx_textures] done")
	quit()

func _save_img(img: Image, filename: String) -> void:
	var err := img.save_png(OUT + filename)
	if err != OK:
		push_error("Failed to save %s: %s" % [filename, error_string(err)])

func _gen_noise_fbm() -> void:
	var n := FastNoiseLite.new()
	n.seed = 1047
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.024
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.fractal_lacunarity = 2.1
	n.fractal_gain = 0.52
	var img := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)
	# Normalize contrast nicely for dissolve and cloud scrolling
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var v := clampf((img.get_pixel(x, y).r - 0.14) / 0.72, 0.0, 1.0)
			out.set_pixel(x, y, Color(v, v, v, 1.0))
	_save_img(out, "noise_fbm.png")

func _gen_noise_streaks() -> void:
	# Seamless directional wispy energy streaks (stretched along X/U for slashes, pillars, trails)
	var n1 := FastNoiseLite.new()
	n1.seed = 2311
	n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n1.frequency = 0.03
	n1.fractal_type = FastNoiseLite.FRACTAL_FBM
	n1.fractal_octaves = 4
	n1.fractal_gain = 0.55
	var img1 := n1.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var n2 := FastNoiseLite.new()
	n2.seed = 7717
	n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n2.frequency = 0.075
	n2.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n2.fractal_octaves = 3
	var img2 := n2.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			# Stretch along X by sampling slowly in X and fast in Y (seamless wrap via modulo)
			var sx := (x / 3) % SIZE
			var sy := (y * 2) % SIZE
			var base := img1.get_pixel(sx, sy).r
			var fine := img2.get_pixel((x / 2) % SIZE, (y * 3) % SIZE).r
			var v := clampf((base * 0.65 + fine * 0.45 - 0.18) / 0.75, 0.0, 1.0)
			v = pow(v, 1.15)
			out.set_pixel(x, y, Color(v, v, v, 1.0))
	_save_img(out, "noise_streaks.png")

func _gen_noise_voronoi() -> void:
	# Seamless cellular/caustic/crack pattern for ice, crystal, rock veins, shield hex shimmer
	var n := FastNoiseLite.new()
	n.seed = 4093
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.045
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.cellular_jitter = 0.85
	var img := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var d := img.get_pixel(x, y).r
			# Bright veins along cell borders (small d), darker cell interiors
			var crack := 1.0 - smoothstep(0.0, 0.26, d)
			var facet := clampf(d * 1.4, 0.0, 1.0)
			# R = crack/vein glow, G = cell interior shading, B = blended caustic
			var b := clampf(crack * 0.85 + facet * 0.25, 0.0, 1.0)
			out.set_pixel(x, y, Color(crack, facet, b, 1.0))
	_save_img(out, "noise_voronoi.png")

func _gen_slash_arc() -> void:
	# Painterly slash strip: UV.x along blade arc (0..1), UV.y from inner trailing edge (0) to outer cutting edge (1)
	var n := FastNoiseLite.new()
	n.seed = 8831
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.04
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	var nimg := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		var v := float(y) / float(SIZE - 1)
		for x in SIZE:
			var u := float(x) / float(SIZE - 1)
			# Taper sharply at both tips (u=0 and u=1), fuller near leading tip (u~0.62)
			var u_peak := sin(pow(u, 0.82) * PI)
			var nv := nimg.get_pixel((x / 2) % SIZE, (y * 2) % SIZE).r
			var nv2 := nimg.get_pixel((x + 73) % SIZE, (y * 3) % SIZE).r
			# Sharp luminous leading edge around v=0.84, sweeping wispy trail fading toward v=0.0
			var ridge_v := 0.84 - (1.0 - u_peak) * 0.14
			var dist_out := maxf(0.0, v - ridge_v)
			var outer_falloff := 1.0 - smoothstep(0.0, 0.16, dist_out)
			var dist_in := maxf(0.0, ridge_v - v)
			var trail_len := 0.22 + 0.62 * u_peak
			var inner_falloff := pow(clampf(1.0 - dist_in / maxf(trail_len, 0.05), 0.0, 1.0), 1.65)
			# Break up the inner trail into painterly streaks
			var streak := lerpf(0.35 + 0.9 * nv, 1.0, smoothstep(0.55, 0.85, v))
			var secondary := smoothstep(0.55, 0.85, nv2) * inner_falloff * 0.45
			var core := exp(-pow((v - ridge_v) / 0.055, 2.0)) * u_peak
			var body := outer_falloff * inner_falloff * streak * smoothstep(0.0, 0.18, u_peak)
			var alpha := clampf(body * 0.88 + core * 0.95 + secondary * u_peak, 0.0, 1.0)
			# White-neutral RGBA: works in both ShaderMaterial (mask = tex.a * tex.r) and StandardMaterial3D
			out.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_save_img(out, "slash_arc_mask.png")

func _gen_shockwave_ring() -> void:
	# Organic radial shockwave ring with radial energy streaks & soft inner/outer edge
	var n := FastNoiseLite.new()
	n.seed = 5521
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.05
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	var nimg := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(float(x) / float(SIZE - 1) * 2.0 - 1.0, float(y) / float(SIZE - 1) * 2.0 - 1.0)
			var r := p.length()
			if r >= 0.99:
				out.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var ang := atan2(p.y, p.x)
			var au := int(posmod(ang / TAU, 1.0) * float(SIZE)) % SIZE
			var rv := int(clampf(r, 0.0, 0.999) * float(SIZE))
			var radial_streak := nimg.get_pixel((au * 2) % SIZE, rv / 2).r
			var wisp := nimg.get_pixel(x, y).r
			# Main ring peaks around r=0.76, soft fade outward to 0.96, wispy tail inward to 0.32
			var rr := r + (wisp - 0.5) * 0.08
			var outer := 1.0 - smoothstep(0.76, 0.96, rr)
			var inner := smoothstep(0.32, 0.75, rr)
			var ring := outer * inner * (0.45 + 0.85 * radial_streak)
			var crest := exp(-pow((rr - 0.78) / 0.055, 2.0)) * (0.65 + 0.55 * radial_streak)
			# Subtle secondary inner ripple
			var ripple2 := exp(-pow((rr - 0.50) / 0.06, 2.0)) * 0.32 * wisp
			var a := clampf(ring * 0.78 + crest * 0.9 + ripple2, 0.0, 1.0) * (1.0 - smoothstep(0.90, 0.99, r))
			out.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_save_img(out, "shockwave_ring.png")

func _gen_rune_arcane() -> void:
	# Ornate hand-crafted arcane rune circle with delicate filigree, runic ticks, soft aura
	var n := FastNoiseLite.new()
	n.seed = 6133
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.06
	var nimg := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(float(x) / float(SIZE - 1) * 2.0 - 1.0, float(y) / float(SIZE - 1) * 2.0 - 1.0)
			var r := p.length()
			if r >= 0.99:
				out.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var ang := atan2(p.y, p.x)
			var an := posmod(ang / TAU, 1.0)
			var w := nimg.get_pixel(x, y).r
			# Soft layered rings (never razor-pixelated)
			var line := 0.0
			line += exp(-pow((r - 0.90) / 0.018, 2.0)) * 0.95
			line += exp(-pow((r - 0.82) / 0.010, 2.0)) * 0.65
			line += exp(-pow((r - 0.54) / 0.014, 2.0)) * 0.75
			line += exp(-pow((r - 0.28) / 0.012, 2.0)) * 0.50
			# Delicate rune band between 0.58 and 0.80
			var rune_band := exp(-pow((r - 0.69) / 0.08, 2.0))
			var seg12 := absf(fposmod(an * 12.0, 1.0) - 0.5)
			var seg36 := absf(fposmod(an * 36.0, 1.0) - 0.5)
			var glyphs := rune_band * (smoothstep(0.18, 0.04, seg12) * 0.7 + smoothstep(0.14, 0.03, seg36) * 0.35 * (1.0 if r >= 0.65 else 0.0))
			# 6-point star filigree
			var star_a := fposmod(ang, TAU / 6.0) - TAU / 12.0
			var star_d := cos(star_a) * r
			var star1 := exp(-pow((star_d - 0.46) / 0.014, 2.0)) * smoothstep(0.84, 0.78, r)
			var star_b := fposmod(ang + TAU / 12.0, TAU / 6.0) - TAU / 12.0
			var star_d2 := cos(star_b) * r
			var star2 := exp(-pow((star_d2 - 0.46) / 0.014, 2.0)) * smoothstep(0.84, 0.78, r) * 0.65
			# Soft cloudy aura inside
			var aura := (1.0 - smoothstep(0.15, 0.94, r)) * (0.14 + 0.16 * w)
			var glow := clampf((line + glyphs + star1 + star2) * (0.78 + 0.32 * w) + aura, 0.0, 1.0)
			var edge_fade := 1.0 - smoothstep(0.92, 0.99, r)
			glow *= edge_fade
			out.set_pixel(x, y, Color(1.0, 1.0, 1.0, glow))
	_save_img(out, "rune_arcane.png")

func _gen_soft_glow() -> void:
	# Smooth radial particle/halo glow with subtle star sparkle core
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(float(x) / float(SIZE - 1) * 2.0 - 1.0, float(y) / float(SIZE - 1) * 2.0 - 1.0)
			var r := p.length()
			var halo := exp(-r * r * 5.2) * (1.0 - smoothstep(0.82, 1.0, r))
			var core := exp(-r * r * 28.0)
			var cross := (exp(-absf(p.x) * 18.0) * exp(-absf(p.y) * 3.2) + exp(-absf(p.y) * 18.0) * exp(-absf(p.x) * 3.2)) * 0.35 * (1.0 - smoothstep(0.6, 0.98, r))
			var a := clampf(halo * 0.85 + core * 0.95 + cross, 0.0, 1.0)
			out.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_save_img(out, "soft_glow.png")

func _gen_flame_wisp() -> void:
	# Organic flickering flame tongue / wispy plume texture (bottom full, top jagged & soft)
	var n := FastNoiseLite.new()
	n.seed = 9419
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.042
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	var nimg := n.get_seamless_image(SIZE, SIZE, false, false, 0.25)

	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		# y=0 is top, y=SIZE-1 is bottom in Image
		var v_up := 1.0 - float(y) / float(SIZE - 1) # 0 at bottom, 1 at top
		for x in SIZE:
			var ux := float(x) / float(SIZE - 1) * 2.0 - 1.0 # -1..1
			var nv := nimg.get_pixel(x, (y * 2) % SIZE).r
			var sway := (nv - 0.5) * 0.55 * v_up
			var width := lerpf(0.72, 0.10, pow(v_up, 0.85))
			var dx := absf(ux + sway) / maxf(width, 0.05)
			var shape := (1.0 - smoothstep(0.25, 1.05, dx)) * smoothstep(0.0, 0.14, v_up) * (1.0 - smoothstep(0.65, 1.0, v_up + (nv - 0.5) * 0.28))
			var core := (1.0 - smoothstep(0.0, 0.55, dx)) * (1.0 - smoothstep(0.25, 0.72, v_up)) * smoothstep(0.0, 0.15, v_up)
			var a := clampf(shape * (0.65 + 0.55 * nv) + core * 0.5, 0.0, 1.0)
			out.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_save_img(out, "flame_wisp.png")


