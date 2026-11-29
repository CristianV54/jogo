class_name Efeitos
extends RefCounted
## Efeitos visuais curtos e sem estado.

## Pinta todas as malhas de `raiz` de vermelho por `duracao` segundos (sinal de que levou um golpe).
static func piscar(raiz: Node3D, duracao := 0.18) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.1, 0.1, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malhas := raiz.find_children("*", "MeshInstance3D", true, false)
	for mi in malhas:
		(mi as MeshInstance3D).material_overlay = mat
	raiz.get_tree().create_timer(duracao).timeout.connect(func() -> void:
		for mi in malhas:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_overlay = null)


## O corpo se desfaz: uma nuvem de poeira, o visual encolhe até sumir e, no fim, `no` é liberado.
static func desintegrar(no: Node3D, visual: Node3D, duracao := 1.2) -> void:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.amount = 28
	puff.lifetime = 1.1
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.gravity = Vector3(0.0, -0.6, 0.0)
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 2.0
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.4
	var bola := SphereMesh.new()
	bola.radius = 0.12
	bola.height = 0.24
	bola.radial_segments = 6
	bola.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.5, 0.42, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bola.material = m
	puff.mesh = bola
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = curva
	var pai := no.get_parent()
	pai.add_child(puff)
	puff.global_position = no.global_position + Vector3(0.0, 0.5, 0.0)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)
	var tw := no.create_tween()
	tw.tween_property(visual, "scale", Vector3.ONE * 0.02, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(no.queue_free)


## Flecha do arqueiro: voa até onde o alvo ESTAVA quando ela saiu (28 m/s). Se o alvo ainda estiver ali (a menos de 1,1 m)
## quando ela chega, leva `dano`; quem anda para o lado ou rola escapa.
## O desenho é PLACEHOLDER_Flecha (haste fina): falta o modelo da flecha (ver assets/ASSETS.md, pendências).
static func flecha(origem: Node3D, alvo: Node3D, dano := 0) -> void:
	var flecha_mesh := MeshInstance3D.new()
	flecha_mesh.name = "PLACEHOLDER_Flecha"
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 1.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.32, 0.18)
	b.material = m
	flecha_mesh.mesh = b
	var pai := origem.get_parent()
	pai.add_child(flecha_mesh)
	var de := origem.global_position + Vector3(0.0, 1.4, 0.0)
	var mira := alvo.global_position
	var para := mira + Vector3(0.0, 1.1, 0.0)
	flecha_mesh.global_position = de
	flecha_mesh.look_at(para, Vector3.UP)
	var tw := flecha_mesh.create_tween()
	tw.tween_property(flecha_mesh, "global_position", para, maxf(0.12, de.distance_to(para) / 28.0))
	tw.tween_callback(func() -> void:
		if dano > 0 and is_instance_valid(alvo) and Vector2(alvo.global_position.x - mira.x, alvo.global_position.z - mira.z).length() < 1.1:
			alvo.receber_dano(dano, origem if is_instance_valid(origem) else null)
		flecha_mesh.queue_free())


## Aviso de ataque: um "!" vermelho sobre a cabeça por `duracao` segundos (dá tempo de rolar ou se afastar).
static func aviso(no: Node3D, altura: float, duracao: float) -> void:
	var l := Label3D.new()
	l.text = "!"
	l.font_size = 96
	l.modulate = Color(1.0, 0.2, 0.1)
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0.0, altura, 0.0)
	no.add_child(l)
	no.get_tree().create_timer(maxf(0.25, duracao)).timeout.connect(func() -> void:
		if is_instance_valid(l):
			l.queue_free())
