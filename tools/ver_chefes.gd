extends SceneTree
## Bancada dos chefes: Torin (régua de 1,8 m), Gorath, Kaelor e Solon lado a lado num chão plano, de frente, de lado e no
## instante do golpe. Fotos em tools/capturas/chefes_<vista>.png.
##   godot --path . --resolution 1280x720 --script res://tools/ver_chefes.gd
const PASTA := "tools/capturas/"
const CENAS := ["res://scenes/inimigos/gorath.tscn", "res://scenes/inimigos/kaelor.tscn", "res://scenes/inimigos/solon.tscn"]
var cam: Camera3D
var seres: Array[Node3D] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, 35, 0)
	luz.shadow_enabled = true
	root.add_child(luz)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.7, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.75)
	env.environment = e
	root.add_child(env)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	chao.mesh = plano
	root.add_child(chao)
	var torin: Node3D = (load("res://scenes/personagens/torin.tscn") as PackedScene).instantiate()
	root.add_child(torin)
	torin.position = Vector3(-4.5, 0, 0)
	torin.rotation_degrees.y = 180.0
	seres.append(torin)
	for i in CENAS.size():
		var ini: Inimigo = (load(CENAS[i]) as PackedScene).instantiate()
		root.add_child(ini)
		ini.set_physics_process(false)
		ini.position = Vector3(-1.0 + i * 3.6, 0, 0)
		seres.append(ini)
	cam = Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.current = true
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	for i in 8:
		await process_frame
	RenderingServer.force_draw()
	root.get_viewport().get_texture().get_image().save_png(PASTA + "chefes_" + nome + ".png")
	print("FOTO ", nome)


func _rodar() -> void:
	for i in 10:
		await process_frame
	cam.position = Vector3(1.5, 2.2, 12.0)
	cam.look_at(Vector3(1.5, 1.4, 0), Vector3.UP)
	await _foto("frente")
	cam.position = Vector3(14.0, 2.2, 1.0)
	cam.look_at(Vector3(1.5, 1.4, 0), Vector3.UP)
	await _foto("lado")
	for s in seres.slice(1):
		var ini := s as Inimigo
		ini._tocar(ini.anim_atacar, 0.0)
		var ap: AnimationPlayer = ini.visual.get("animacoes")
		if ap:
			ap.seek(ini.momento_do_ataque, true)
			ap.pause()
	cam.position = Vector3(1.5, 2.6, 11.0)
	cam.look_at(Vector3(1.5, 1.5, 0), Vector3.UP)
	await _foto("golpe")
	quit(0)
