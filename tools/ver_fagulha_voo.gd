extends SceneTree
## BANCADA do voo do Fagulha (fase 3): chão plano, sem mundo, o Torin parado como régua. O dragão voa em linha reta
## a 16 m/s tocando "Fly"; fotografa de lado, de frente, de costas e de cima, pairando (parado) e em voo de cruzeiro.
## Confere: em cruzeiro o tronco fica deitado (não "em pé" no ar), o rabo segue para trás e o focinho aponta para onde voa.
##   godot --path . --resolution 1280x720 --script res://tools/ver_fagulha_voo.gd
const SAIDA := "res://tools/capturas/fagulha_voo/"
var f: Fagulha
var cam: Camera3D


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAIDA))
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -30, 0)
	root.add_child(luz)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.7, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.72)
	env.environment = e
	root.add_child(env)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	chao.mesh = pm
	root.add_child(chao)
	f = (load("res://scenes/criaturas/fagulha.tscn") as PackedScene).instantiate() as Fagulha
	root.add_child(f)
	f.definir_fase(3)
	f.set_physics_process(false)
	var torin := (load("res://scenes/personagens/torin.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(torin)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.current = true
	await process_frame
	var anim := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
	anim.play("Fly")
	for estado in [["pairando", 0.0], ["cruzeiro", 16.0]]:
		f.position = Vector3(0.0, 8.0, -60.0)
		for i in 90:   # deixa a inclinação assentar (ela acompanha a velocidade devagar)
			f.position.z += float(estado[1]) * f.get_process_delta_time()
			await _quadro()
		torin.position = Vector3(f.position.x - 3.0, 0.0, f.position.z + 4.0)
		var c := f.position + Vector3(0.0, 5.5, 0.0)
		for v in [["lado", Vector3(16, 0, 0)], ["frente", Vector3(0, 1, 17)], ["costas", Vector3(0, 4, -17)], ["cima", Vector3(0.1, 20, -4)]]:
			cam.global_position = c + v[1]
			cam.look_at(c)
			await _quadro()
			await _quadro()
			RenderingServer.force_draw()
			root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(SAIDA + "%s_%s.jpg" % [estado[0], v[0]]), 0.9)
			print("foto ", estado[0], " ", v[0])
	quit(0)


func _quadro() -> void:
	await process_frame
