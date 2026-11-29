extends SceneTree
## Salvar e carregar: joga um pedaço (missões até a C2-M4, com o Gorath derrotado de verdade), salva, abre OUTRO jogo do zero,
## carrega e confere missões, chefe, barreira, Fagulha, inventário, vida e posição. Também: a morte volta ao ponto salvo e
## o chefe ferido volta com a vida cheia.   godot --headless --path . --script res://tools/teste_salvar.gd
var falhas := 0


func _m(nome: String, ok: bool, det := "") -> void:
	print("  ", "PASSOU " if ok else "FALHOU ", nome, ("  [" + det + "]") if det != "" else "")
	if not ok:
		falhas += 1


func _init() -> void:
	_r.call_deferred()


func _novo_jogo() -> Jogo:
	var jogo: Jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	await create_timer(0.5).timeout
	jogo.clima.congelado = true
	return jogo


func _r() -> void:
	Salvamento.apagar()
	var jogo: Jogo = await _novo_jogo()
	var m := jogo.missoes
	# joga a campanha até concluir a C2-M4 (Gorath) pelos caminhos do próprio Salvamento
	var ate := ["C1-M1", "C1-M2", "C1-M3", "C1-M4", "C2-M1", "C2-M2", "C2-M3", "C2-M4"]
	Engine.time_scale = 20.0
	for id in ate:
		if not m.ativas.has(id):
			m.iniciar(id)
		await physics_frame
		for obj in DadosMissoes.MISSOES[id]["objetivos"]:
			await Salvamento._cumprir(jogo, id, obj)
		for i in 3:
			await physics_frame
	await create_timer(7.0).timeout
	Engine.time_scale = 1.0
	_m("campanha jogada até a C2-M4 com o Gorath derrotado", m.concluidas.has("C2-M4") and jogo.derrotados.has("gorath"), str(m.concluidas))
	var jog := jogo.jogador
	jog.inventario = {"carne": 4, "couro": 3, "presa": 2}
	jog.inventario_mudou.emit(jog.inventario)
	jog.vida = 63
	var pos := Vector3(40.0, 0.0, 60.0)
	pos.y = jogo.mundo.chao_em(pos.x, pos.z) + 0.3
	jog.global_position = pos
	await create_timer(0.3).timeout
	var esperado := {"concluidas": m.concluidas.duplicate(), "ativas": m.ativas.duplicate(), "fase": jogo.fagulha.fase, "livre": jogo.fagulha_livre,
		"dano": jog.dano_golpe, "vida_max": jog.vida_max}
	jogo.salvar()
	_m("arquivo salvo", Salvamento.existe())
	jogo.queue_free()
	await create_timer(0.5).timeout

	var j2: Jogo = await _novo_jogo()
	_m("um jogo novo começa do zero", j2.missoes.concluidas.is_empty())
	await j2.carregar_jogo(Salvamento.ler())
	var m2 := j2.missoes
	_m("missões concluídas voltaram", m2.concluidas == esperado["concluidas"], "%d de %d" % [m2.concluidas.size(), esperado["concluidas"].size()])
	_m("missão em andamento voltou", m2.ativas == esperado["ativas"], "%s / %s" % [str(m2.ativas), str(esperado["ativas"])])
	_m("Gorath continua derrotado", j2.derrotados.has("gorath"))
	var barreira: Barreira = j2.mundo.barreiras.get("ruptura")
	_m("a barreira do Gorath está aberta", barreira != null and barreira.aberta, "")
	_m("Fagulha livre e na fase certa", j2.fagulha_livre == esperado["livre"] and j2.fagulha.fase == esperado["fase"], "fase %d" % j2.fagulha.fase)
	var j2j := j2.jogador
	_m("inventário voltou igual", j2j.inventario == {"carne": 4, "couro": 3, "presa": 2}, str(j2j.inventario))
	_m("vida e equipamento voltaram", j2j.vida == 63 and j2j.dano_golpe == esperado["dano"] and j2j.vida_max == esperado["vida_max"], "vida %d golpe %d" % [j2j.vida, j2j.dano_golpe])
	_m("Torin no lugar salvo", Vector2(j2j.global_position.x, j2j.global_position.z).distance_to(Vector2(pos.x, pos.z)) < 1.0, str(j2j.global_position))
	_m("nenhum chefe Gorath vivo no mundo", get_nodes_in_group("inimigos").filter(func(e): return (e as Inimigo).especie == "gorath" and (e as Inimigo).estado != Inimigo.Estado.MORTO).is_empty())
	_m("nada de mensagem presa na tela", not j2.hud.silencio and not j2.carregando)

	# morte: volta ao ponto salvo; chefe ferido volta inteiro
	var chefe := (load("res://scenes/inimigos/lobo.tscn") as PackedScene).instantiate() as Inimigo
	chefe.chefe = true
	chefe.vida_max = 300
	j2.mundo.add_child(chefe)
	chefe.global_position = j2j.global_position + Vector3(0.0, 0.0, -30.0)
	await create_timer(0.3).timeout
	chefe.receber_dano(200, j2j)
	j2j.global_position += Vector3(25.0, 0.0, 0.0)
	j2j.receber_dano(9999)
	await create_timer(3.5).timeout
	_m("depois de cair o Torin revive", not j2j.morto and j2j.vida == j2j.vida_max)
	_m("e volta ao último ponto salvo", Vector2(j2j.global_position.x, j2j.global_position.z).distance_to(Vector2(pos.x, pos.z)) < 2.0, str(j2j.global_position))
	_m("o chefe ferido volta com a vida cheia", chefe.vida == chefe.vida_max, "%d" % chefe.vida)
	Salvamento.apagar()
	print("RESULTADO ", "TUDO PASSOU" if falhas == 0 else "HA %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)
