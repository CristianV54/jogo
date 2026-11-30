extends SceneTree
## Combate, com o jogo de verdade e medindo números (não é foto):
##   combo de 3 golpes leves (dano crescente) e o golpe forte; fôlego gasto e recuperado; golpe não atravessa parede;
##   rolamento protege só no começo e não dá para rolar sem parar; flecha voa e quem sai do lugar escapa;
##   aviso (!) antes do ataque; inimigo não vê através de parede, desiste longe e volta curado; chefe fica tonto com o golpe
##   forte; Q trava a mira no inimigo.
##   godot --headless --path . --script res://tools/teste_combate.gd
var jogo: Jogo
var jog: Jogador
var falhas := 0
const PONTO := Vector2(-95.0, 4.0)   # na Estrada do Pomar, campo aberto


func _init() -> void:
	jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	_r.call_deferred()


func _m(nome: String, ok: bool, det := "") -> void:
	print("  ", "PASSOU " if ok else "FALHOU ", nome, ("  [" + det + "]") if det != "" else "")
	if not ok:
		falhas += 1


func _esperar(s: float) -> void:
	await create_timer(s).timeout


func _chao(x: float, z: float) -> float:
	return jogo.mundo.chao_em(x, z)


## Lobo a `dist` metros à frente do Torin. `boneco`: parado de verdade (sem cérebro), só recebe golpe.
func _lobo_parado(dist: float, vida := 500, boneco := true) -> Inimigo:
	var l := (load("res://scenes/inimigos/lobo.tscn") as PackedScene).instantiate() as Inimigo
	l.vida_max = vida
	jogo.mundo.add_child(l)
	l.especie = ""
	l.alcance_visao = 0.0
	var frente := -jog.global_transform.basis.z
	var p := jog.global_position + frente * dist
	l.global_position = Vector3(p.x, _chao(p.x, p.z) + 0.1, p.z)
	l.set_physics_process(not boneco)
	return l


func _parede_entre(a: Vector3, b: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var cs := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4.0, 3.0, 0.3)
	cs.shape = caixa
	corpo.add_child(cs)
	jogo.mundo.add_child(corpo)
	var meio := (a + b) / 2.0
	corpo.global_position = Vector3(meio.x, maxf(a.y, b.y) + 1.5, meio.z)
	corpo.look_at(Vector3(b.x, corpo.global_position.y, b.z), Vector3.UP)
	return corpo


func _posicionar() -> void:
	jog.global_position = Vector3(PONTO.x, _chao(PONTO.x, PONTO.y) + 0.2, PONTO.y)
	jog.velocity = Vector3.ZERO
	jog.rotation.y = 0.0   # olhando para -Z
	jogo.camera.yaw = 0.0
	await _esperar(0.4)


func _r() -> void:
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	jogo.clima.congelado = true
	jogo.clima.definir_hora(11.0)
	jog = jogo.jogador
	jog.set_process_unhandled_input(false)
	for g in ["npcs", "animais"]:
		for o in get_nodes_in_group(g):
			(o as Node3D).visible = false
	await _posicionar()

	# --- combo de 3 golpes leves, apertados de uma vez (o 2º e o 3º ficam guardados e emendam)
	var lobo := _lobo_parado(1.6)
	await _esperar(0.3)
	var st0 := jog.stamina
	var vidas: Array[int] = [lobo.vida]
	jog.golpear()
	await _esperar(0.1)
	jog.golpear()
	var st_min := st0
	for i in 40:
		await _esperar(0.05)
		st_min = minf(st_min, jog.stamina)
		if lobo.vida != vidas[-1]:
			vidas.append(lobo.vida)
			if vidas.size() == 3:
				jog.golpear()   # pede o 3º durante o 2º
		if vidas.size() == 4:
			break
	await _esperar(0.8)
	var danos: Array[int] = []
	for i in range(1, vidas.size()):
		danos.append(vidas[i - 1] - vidas[i])
	_m("combo de 3 golpes acerta 3 vezes", danos.size() == 3, str(danos))
	_m("o dano cresce no combo e o 3º é o mais forte", danos.size() == 3 and danos[2] > danos[1] and danos[1] >= danos[0], str(danos))
	_m("golpes gastam fôlego", st_min <= st0 - 3.0 * jog.custo_golpe + 1.0, "%.0f -> %.0f" % [st0, st_min])
	await _esperar(2.5)
	_m("o fôlego volta sozinho", jog.stamina >= jog.stamina_max - 0.5, "%.0f" % jog.stamina)

	# --- golpe forte
	var v0 := lobo.vida
	jog.golpe_forte()
	await _esperar(1.4)
	_m("golpe forte tira mais que o golpe leve", v0 - lobo.vida > danos[0] * 2 if danos.size() > 0 else false, "%d" % (v0 - lobo.vida))
	lobo.queue_free()
	await _esperar(0.5)

	# --- parede entre os dois
	await _posicionar()
	var l2 := _lobo_parado(2.0)
	var parede := _parede_entre(jog.global_position, l2.global_position)
	await _esperar(0.3)
	v0 = l2.vida
	jog.golpear()
	await _esperar(1.0)
	_m("golpe não atravessa parede", l2.vida == v0, "%d -> %d" % [v0, l2.vida])
	parede.queue_free()
	l2.queue_free()
	await _esperar(1.0)

	# --- rolamento
	await _posicionar()
	var vida0 := jog.vida
	jog.rolar()
	await _esperar(0.15)
	jog.receber_dano(10)
	_m("rolamento protege no começo", jog.vida == vida0, "%d -> %d" % [vida0, jog.vida])
	await _esperar(0.4)
	jog.receber_dano(10)
	_m("o fim do rolamento já não protege", jog.vida == vida0 - 10, "%d -> %d" % [vida0, jog.vida])
	await _esperar(3.0)
	var recusou := false
	for i in 6:
		var st := jog.stamina
		jog.rolar()
		if not jog._rolando:
			recusou = true
		await _esperar(0.67)
	_m("não dá para rolar sem parar (o fôlego acaba)", recusou, "fôlego %.0f" % jog.stamina)
	await _esperar(3.0)

	# --- bloqueio (H): de frente quase não dói e gasta fôlego; de costas não protege; sem fôlego a guarda quebra
	await _posicionar()
	var atacante := Node3D.new()
	jogo.mundo.add_child(atacante)
	atacante.global_position = jog.global_position + Vector3(0.0, 0.0, -2.0)   # à frente (o Torin olha para -Z)
	jog.bloqueio_forcado = true
	await _esperar(0.5)
	vida0 = jog.vida
	var st_b := jog.stamina
	jog.receber_dano(20, atacante)
	_m("bloqueio de frente: leva só um quinto do dano", jog.vida == vida0 - 4, "%d -> %d" % [vida0, jog.vida])
	_m("bloqueio gasta fôlego", jog.stamina < st_b, "%.0f -> %.0f" % [st_b, jog.stamina])
	await _esperar(0.8)
	atacante.global_position = jog.global_position + Vector3(0.0, 0.0, 2.0)   # agora por trás
	vida0 = jog.vida
	jog.receber_dano(20, atacante)
	_m("bloqueio não protege as costas", jog.vida == vida0 - 20, "%d -> %d" % [vida0, jog.vida])
	jog.bloqueio_forcado = false
	atacante.queue_free()
	await _esperar(3.0)
	jog.vida = jog.vida_max   # vida cheia: a recuperação lenta não atrapalha as contas seguintes

	# --- flecha
	await _posicionar()
	jog.invulneravel_rolamento = 0.0
	var arqueiro := Node3D.new()
	jogo.mundo.add_child(arqueiro)
	arqueiro.global_position = jog.global_position + Vector3(0.0, 0.0, -20.0)
	vida0 = jog.vida
	Efeitos.flecha(arqueiro, jog, 10)
	await _esperar(0.05)
	jog.global_position += Vector3(3.0, 0.0, 0.0)   # sai do lugar enquanto a flecha voa
	await _esperar(1.2)
	_m("quem sai do lugar escapa da flecha", jog.vida == vida0, "%d -> %d" % [vida0, jog.vida])
	await _posicionar()
	Efeitos.flecha(arqueiro, jog, 10)
	await _esperar(1.2)
	_m("quem fica parado leva a flechada", jog.vida == vida0 - 10, "%d -> %d" % [vida0, jog.vida])
	arqueiro.queue_free()
	await _esperar(1.0)

	# --- aviso antes do ataque, visão e desistência
	await _posicionar()
	var l3 := _lobo_parado(5.0, 60, false)
	l3.alcance_visao = 14.0
	var aviso := false
	for i in 60:
		await _esperar(0.05)
		for c in l3.get_children():
			if c is Label3D and (c as Label3D).text == "!":
				aviso = true
		if aviso:
			break
	_m("o inimigo mostra o aviso (!) antes de atacar", aviso)
	jog.global_position = Vector3(PONTO.x + 70.0, _chao(PONTO.x + 70.0, PONTO.y) + 0.3, PONTO.y)
	var desistiu := false
	for i in 120:
		await _esperar(0.1)
		if l3.estado == Inimigo.Estado.VOLTANDO or (l3.estado == Inimigo.Estado.PARADO and i > 5):
			desistiu = true
			break
	_m("o inimigo desiste quando o alvo foge para longe", desistiu, "estado %d" % l3.estado)
	l3.queue_free()
	await _posicionar()
	var l4 := _lobo_parado(6.0, 60, false)
	var parede2 := _parede_entre(jog.global_position, l4.global_position)
	l4.alcance_visao = 14.0
	await _esperar(1.5)
	_m("o inimigo não vê através de parede", l4.estado == Inimigo.Estado.PARADO, "estado %d" % l4.estado)
	parede2.queue_free()
	l4.queue_free()

	# --- chefe fica tonto com o golpe forte; mira travada
	await _posicionar()
	var chefe := _lobo_parado(1.7, 2000)
	chefe.chefe = true
	await _esperar(0.3)
	jog.travar_mira()
	_m("Q trava a mira no inimigo à frente", jogo.camera.alvo_travado == chefe)
	jog.golpear()
	await _esperar(0.5)
	_m("golpe leve não interrompe o chefe", chefe.estado != Inimigo.Estado.DANO, "estado %d" % chefe.estado)
	await _esperar(1.0)
	jog.golpe_forte()
	var tonto := false
	for i in 30:
		await _esperar(0.05)
		if chefe.estado == Inimigo.Estado.DANO:
			tonto = true
			break
	_m("golpe forte quebra a postura do chefe (fica tonto)", tonto)
	jog.travar_mira()
	_m("Q de novo solta a mira", jogo.camera.alvo_travado == null)
	chefe.queue_free()
	print("RESULTADO ", "TUDO PASSOU" if falhas == 0 else "HA %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)
