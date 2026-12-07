extends Node3D
## Modo Ritmo: el abuelo avanza solo al compás de la música; tocar = saltar.
## Al chocar se reinicia desde el inicio (cuenta de intentos), como en los
## juegos de saltos y música. Se juega con el teléfono en horizontal.

const Mk = preload("res://scripts/mk.gd")
const Synth = preload("res://scripts/synth.gd")
const Sim = preload("res://scripts/rhythm_sim.gd")
const Level = preload("res://scripts/rhythm_level.gd")
const Tuanis = preload("res://scripts/abuelo.gd")
const Hud = preload("res://scripts/hud.gd")
const Neon = preload("res://scripts/neon.gd")

const DT := 1.0 / 120.0
const BEAT := 60.0 / Synth.BPM
const BALL_R := 0.45

var sim := Sim.new()
var camera: Camera3D
var hud
var tuanis
var trail: CPUParticles3D
var music: AudioStreamPlayer
var sfx_jump: AudioStreamPlayer
var sfx_crash: AudioStreamPlayer
var sfx_win: AudioStreamPlayer
var block_mat: StandardMaterial3D
var spike_mat: StandardMaterial3D
var beat_mat: StandardMaterial3D

var holding := 0           # dedos tocando la pantalla
var jump_buffer := 0.0     # recuerda un toque breve
var attempt := 0
var elapsed := 0.0
var state := "loading"     # loading, playing, crashed, won
var best_this_session := 0
var neon_sun: MeshInstance3D
var grid_floor: MeshInstance3D


func _ready() -> void:
	GameData.set_orientation(true)
	get_tree().paused = false
	sim.setup(Level.build())
	_build_scene()
	_build_audio()
	hud = Hud.new()
	add_child(hud)
	hud.restart_requested.connect(func(): get_tree().reload_current_scene())
	hud.menu_requested.connect(_go_menu)
	hud.set_message("Preparando la música…")
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	await get_tree().process_frame
	await get_tree().process_frame
	music.stream = GameData.get_music()
	hud.set_message("¡Vamos, Lalito!")
	get_tree().create_timer(1.6).timeout.connect(_clear_message)
	_start_attempt()


func _go_menu() -> void:
	GameData.set_orientation(false)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null:
		hud.toggle_pause()


# ------------------------------------------------------------------ Escena

func _build_scene() -> void:
	var env := Mk.world(self, Color(0.02, 0.06, 0.28), Color(0.16, 0.45, 1.0), Color(0.02, 0.05, 0.2), Vector3(-35, -60, 0))
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.3, 0.8)
	env.fog_density = 0.007
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Sol de neón al fondo y cuadrícula luminosa bajo el camino
	neon_sun = Neon.glow_disc(16.0, Color(0.45, 0.85, 1.0))
	neon_sun.rotation.x = PI * 0.5
	neon_sun.position = Vector3(0, 7.0, -50)
	add_child(neon_sun)
	grid_floor = Neon.grid_floor(240.0, 120.0, Neon.BLUE_BG, Neon.BLUE_LINE)
	grid_floor.position = Vector3(0, -2.5, -20)
	add_child(grid_floor)

	camera = Camera3D.new()
	add_child(camera)
	camera.rotation_degrees = Vector3(-8, 0, 0)

	block_mat = Neon._vc_material(Color.WHITE)
	spike_mat = StandardMaterial3D.new()
	spike_mat.albedo_color = Color(0.95, 0.12, 0.12)
	spike_mat.emission_enabled = true
	spike_mat.emission = Color(0.7, 0.08, 0.05)
	beat_mat = StandardMaterial3D.new()
	beat_mat.albedo_color = Color(0.55, 0.88, 1.0)
	beat_mat.emission_enabled = true
	beat_mat.emission = Color(0.55, 0.88, 1.0)

	var n := sim.length
	# Suelo por tramos (los huecos quedan vacíos)
	var run_start := -999
	for i in range(-20, n + 31):
		var has := i <= n + 25 and sim.has_floor(i)
		if has and run_start == -999:
			run_start = i
		if run_start != -999 and (not has or i == n + 30):
			_add_floor(run_start, i if not has else i + 1)
			run_start = -999
	# Marcas de compás sobre el suelo (cada 4 columnas ≈ 1 tiempo)
	var beat_mesh := BoxMesh.new()
	beat_mesh.size = Vector3(0.08, 0.02, 2.6)
	for b in range(0, n + 20, 4):
		if sim.has_floor(b):
			var m := MeshInstance3D.new()
			m.mesh = beat_mesh
			m.material_override = beat_mat
			m.position = Vector3(b, 0.01, 0)
			add_child(m)
	# Bloques y púas
	var spike_mesh := CylinderMesh.new()
	spike_mesh.top_radius = 0.0
	spike_mesh.bottom_radius = 0.36
	spike_mesh.height = 0.8
	spike_mesh.radial_segments = 4
	for col in n:
		for lv in 3:
			var ch := sim.char_at(col, lv)
			if ch == "#":
				var b := MeshInstance3D.new()
				b.mesh = Neon.block_mesh(Neon.PALETTE[(col / 2 + lv) % Neon.PALETTE.size()])
				b.material_override = block_mat
				# La cara biselada mira a la cámara (como en Bloques)
				b.rotation.x = PI * 0.5
				b.scale = Vector3(1.0 / 0.92, 1.6 / 0.44, 1.0 / 0.92)
				b.position = Vector3(col + 0.5, lv + 0.5, 0)
				add_child(b)
			elif ch == "^":
				for dz in [-0.45, 0.45]:
					var s := MeshInstance3D.new()
					s.mesh = spike_mesh
					s.material_override = spike_mat
					s.position = Vector3(col + 0.5, lv + 0.4, dz)
					s.rotation.y = PI * 0.25
					add_child(s)
	# Fondo: selva y montañas
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := -15.0
	while x < n + 40:
		add_child(_neon_tree(Vector3(x, -0.5, rng.randf_range(-5.5, -9.0)), rng.randf_range(0.9, 1.6)))
		x += rng.randf_range(2.5, 5.0)
	x = -20.0
	while x < n + 60:
		var hill := Mk.sphere(rng.randf_range(7, 12), Color(0.04, 0.12, 0.4), Vector3(x, -3.0, rng.randf_range(-28, -36)), 1.0)
		add_child(hill)
		x += rng.randf_range(9, 15)
	# Fondo del abismo
	add_child(Mk.box(Vector3(n + 120, 0.2, 20), Color(0.01, 0.03, 0.14), Vector3(n * 0.5, -7.0, -4)))
	# Meta
	var gx := n + 0.5
	for dz in [-1.4, 1.4]:
		add_child(Mk.cylinder(0.12, 0.12, 4.0, Color(1, 1, 1), Vector3(gx, 2.0, dz)))
	add_child(Mk.box(Vector3(0.3, 0.6, 3.2), Color(0.3, 1.0, 0.5), Vector3(gx, 4.0, 0)))
	var goal := Label3D.new()
	goal.text = "META"
	goal.font_size = 160
	goal.outline_size = 30
	goal.position = Vector3(gx, 5.0, 0)
	add_child(goal)
	var title := Label3D.new()
	title.text = Level.NAME
	title.font_size = 140
	title.outline_size = 28
	title.modulate = Color(1.0, 0.82, 0.2)
	title.position = Vector3(8, 3.8, -1.5)
	add_child(title)

	# El abuelo y su estela (mira hacia adelante y un poco hacia la cámara)
	tuanis = Tuanis.new()
	add_child(tuanis)
	tuanis.rotation.y = 0.95
	tuanis.scale = Vector3.ONE * 1.25
	# Luz de frente para que el abuelo se vea bien
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 15, 0)
	fill.light_energy = 0.7
	add_child(fill)
	trail = CPUParticles3D.new()
	trail.amount = 40
	trail.lifetime = 0.45
	trail.local_coords = false
	var pm := SphereMesh.new()
	pm.radius = 0.09
	pm.height = 0.18
	pm.material = Mk.mat(Color(1.0, 0.85, 0.3), 0.5, 1.5)
	trail.mesh = pm
	trail.direction = Vector3(-1, 0.3, 0)
	trail.spread = 25.0
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.5
	trail.gravity = Vector3(0, -2, 0)
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.0
	add_child(trail)


func _add_floor(a: int, b: int) -> void:
	var length := float(b - a)
	var cx := a + length * 0.5
	add_child(Mk.box(Vector3(length, 1.0, 3.0), Color(0.02, 0.06, 0.26), Vector3(cx, -0.5, 0)))
	add_child(Mk.box(Vector3(length, 0.14, 3.06), Color(0.1, 0.26, 0.72), Vector3(cx, -0.05, 0)))
	var edge := Neon.light_box(Vector3(length, 0.07, 0.07), Color(0.8, 1.4, 1.8))
	edge.position = Vector3(cx, 0.03, 1.55)
	add_child(edge)


## Árbol oscuro con punta brillante (silueta de neón).
func _neon_tree(pos: Vector3, scale_f: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	root.add_child(Mk.cylinder(0.15, 0.25, 2.0, Color(0.02, 0.05, 0.18), Vector3(0, 1.0, 0)))
	root.add_child(Mk.cylinder(0.0, 1.3, 2.4, Color(0.04, 0.12, 0.38), Vector3(0, 2.7, 0)))
	root.add_child(Mk.cylinder(0.0, 1.0, 1.9, Color(0.06, 0.18, 0.5), Vector3(0, 3.6, 0)))
	var tip := Neon.light_box(Vector3(0.14, 0.14, 0.14), Color(0.8, 1.5, 1.9))
	tip.position = Vector3(0, 4.6, 0)
	root.add_child(tip)
	return root


func _build_audio() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = -4.0
	add_child(music)
	sfx_jump = _player(Synth.tone(330, 620, 0.09, "tri", 0.25))
	sfx_crash = _player(Synth.tone(180, 40, 0.45, "noise", 0.55))
	sfx_win = _player(Synth.chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.1, 0.5))


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


## Horizontal: se ve más camino por delante. Vertical (si el teléfono no gira): se aleja la cámara.
func _fit_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	if size.x >= size.y:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = 42.0
	else:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 62.0


# ------------------------------------------------------------------ Partida

func _clear_message() -> void:
	if is_instance_valid(hud):
		hud.set_message("")


func _start_attempt() -> void:
	attempt += 1
	GameData.add_attempt()
	sim.reset()
	elapsed = 0.0
	tuanis.visible = true
	tuanis.set_mood("happy")
	trail.emitting = true
	state = "playing"
	music.play(0.0)
	hud.set_info("Intento %d" % attempt)
	_sync_visuals(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			holding += 1
			jump_buffer = 0.12
		else:
			holding = maxi(0, holding - 1)


func _physics_process(delta: float) -> void:
	if state != "playing":
		return
	var key_hold := Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_up")
	var want := holding > 0 or jump_buffer > 0.0 or key_hold
	jump_buffer = maxf(0.0, jump_buffer - delta)
	sim.step(DT, want)
	elapsed += DT
	if sim.just_jumped:
		jump_buffer = 0.0
		sfx_jump.play()
	if sim.just_landed:
		tuanis.squash(0.2)
	if sim.dead:
		_crash()
	elif sim.finished:
		_win()


func _process(delta: float) -> void:
	# Pulso de luz al compás
	var phase := fmod(elapsed, BEAT) / BEAT
	var pulse := exp(-phase * 5.0)
	var k := 0.95 + 0.55 * pulse
	block_mat.albedo_color = Color(k, k, k)
	beat_mat.emission_energy_multiplier = 0.3 + 1.2 * pulse
	spike_mat.emission_energy_multiplier = 0.2 + 0.4 * pulse
	if state == "playing":
		_sync_visuals(delta)
		var pct := int(sim.progress() * 100.0)
		hud.set_score("%d %%" % pct)
		hud.set_progress(pct)


func _sync_visuals(delta: float) -> void:
	tuanis.position = Vector3(sim.x, sim.y, 0)
	tuanis.in_air = not sim.grounded
	tuanis.roll(Sim.SPEED * delta / BALL_R * 1.4, true)
	trail.position = tuanis.position + Vector3(-0.55, 0.2, -0.3)
	camera.position = Vector3(sim.x + 4.5, 3.4, 12.0)
	neon_sun.position.x = sim.x + 8.0
	grid_floor.position.x = snappedf(sim.x, 2.0)


func _crash() -> void:
	state = "crashed"
	music.stop()
	sfx_crash.play()
	trail.emitting = false
	tuanis.visible = false
	var pct := int(sim.progress() * 100.0)
	if pct > best_this_session:
		best_this_session = pct
	var record: bool = GameData.submit_rhythm(pct, false)
	if record:
		Mk.float_text(self, "¡Récord %d %%!" % pct, tuanis.position + Vector3(0, 1.0, 1.0), Color(0.5, 1, 0.6), 120)
	# Pedacitos que salen volando
	for k in 10:
		var bit := Mk.box(Vector3(0.18, 0.18, 0.18), Tuanis.BODY_COLOR if k % 2 == 0 else Tuanis.SPOT_COLOR, tuanis.position + Vector3(0, 0.5, 0))
		add_child(bit)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-0.6, 0.6)).normalized()
		var tw := bit.create_tween()
		tw.set_parallel(true)
		tw.tween_property(bit, "position", bit.position + dir * randf_range(1.5, 3.0), 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(bit, "rotation", Vector3(randf() * 6, randf() * 6, 0), 0.55)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.55).set_delay(0.2)
		tw.chain().tween_callback(bit.queue_free)
	await get_tree().create_timer(0.9).timeout
	if state == "crashed":
		_start_attempt()


func _win() -> void:
	state = "won"
	music.stop()
	sfx_win.play()
	trail.emitting = false
	tuanis.cheer()
	hud.set_score("100 %")
	hud.set_progress(100)
	GameData.submit_rhythm(100, true)
	Mk.float_text(self, "¡Lo lograste, Lalito!", tuanis.position + Vector3(0, 1.4, 1), Color(1, 0.95, 0.4), 150)
	await get_tree().create_timer(1.6).timeout
	hud.show_game_over("¡Nivel completado!", "%d intentos" % attempt, "Total de intentos: %d" % GameData.rhythm_attempts)
