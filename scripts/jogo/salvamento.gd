class_name Salvamento
extends RefCounted
## Salvar e carregar o progresso em user://salvamento.json.
## Guarda: missões (concluídas, ativa e progresso), chefes derrotados, Fagulha (livre e fase), vida, golpe, inventário,
## posição do Torin e hora do dia.
## Carregar refaz a campanha pelos mesmos caminhos do jogo (missão por missão, chefe derrotado de verdade), em silêncio e
## em tempo acelerado, e no fim devolve inventário, vida, posição e hora salvos. Assim cada região fica no estado certo
## (chefe que nasce ao fim de uma missão, portão que abre quando o chefe cai) sem duplicar essa lógica aqui.

const ARQUIVO := "user://salvamento.json"
const VERSAO := 1


static func existe() -> bool:
	return FileAccess.file_exists(ARQUIVO)


static func salvar(jogo: Jogo) -> bool:
	var j := jogo.jogador
	var m := jogo.missoes
	var dados := {
		"versao": VERSAO,
		"data": Time.get_datetime_string_from_system(),
		"concluidas": m.concluidas.duplicate(),
		"ativas": m.ativas.duplicate(),
		"progresso": m.progresso.duplicate(),
		"derrotados": jogo.derrotados.keys(),
		"fagulha_livre": jogo.fagulha_livre,
		"fagulha_fase": jogo.fagulha.fase,
		"vida": j.vida,
		"vida_max": j.vida_max,
		"dano_golpe": j.dano_golpe,
		"stamina_max": j.stamina_max,
		"forjados": Array(j.forjados),
		"inventario": j.inventario.duplicate(),
		"posicao": [j.global_position.x, j.global_position.y, j.global_position.z],
		"hora": jogo.clima.hora,
		"explorado": jogo.hud.mapa.explorado_texto(),
		"marca": [jogo.hud.mapa.marca.x, jogo.hud.mapa.marca.y] if jogo.hud.mapa.marca != Vector2.INF else [],
	}
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f == null:
		push_error("Salvamento: não deu para gravar %s (%d)" % [ARQUIVO, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(dados, "\t"))
	return true


static func ler() -> Dictionary:
	if not existe():
		return {}
	var texto := FileAccess.get_file_as_string(ARQUIVO)
	var dados: Variant = JSON.parse_string(texto)
	if not (dados is Dictionary) or int((dados as Dictionary).get("versao", 0)) != VERSAO:
		push_warning("Salvamento: arquivo inválido ou de outra versão; ignorado")
		return {}
	return dados


static func apagar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))


## Refaz a campanha até o ponto salvo. Chamar com o mundo já construído e a C1-M1 já iniciada.
static func carregar(jogo: Jogo, dados: Dictionary) -> void:
	var m := jogo.missoes
	var concluidas: Array = dados.get("concluidas", [])
	var antes := Engine.time_scale
	Engine.time_scale = 20.0   # os 6 s de espera entre missões passam num instante
	var pickups_antes := {}
	for pk in jogo.get_tree().get_nodes_in_group("pickups"):
		pickups_antes[pk.get_instance_id()] = true
	for id in DadosMissoes.MISSOES.keys():
		if not concluidas.has(id):
			continue
		if not m.ativas.has(id):
			m.iniciar(id)
		await jogo.get_tree().physics_frame   # a região reage ao início (chefe que nasce, âncoras que aparecem)
		for obj in DadosMissoes.MISSOES[id]["objetivos"]:
			await _cumprir(jogo, id, obj)
		for i in 3:
			await jogo.get_tree().physics_frame
		if not m.concluidas.has(id):
			push_warning("Salvamento: a missão %s não concluiu no carregamento" % id)
	for id in dados.get("ativas", []):
		if not m.ativas.has(id) and not m.concluidas.has(id):
			m.iniciar(id)
	var progresso: Dictionary = dados.get("progresso", {})
	for chave in progresso:   # objetivos já feitos da missão em andamento
		if not concluidas.has(String(chave).get_slice("|", 0)):
			m.progresso[chave] = int(progresso[chave])
	for id in dados.get("derrotados", []):
		jogo.derrotados[id] = true
	await jogo.get_tree().create_timer(7.0).timeout   # deixa terminar os timers das missões encadeadas (6 s de jogo)
	Engine.time_scale = antes
	# o que a campanha refeita deu de recompensa sai: fica o que estava salvo
	var j := jogo.jogador
	j.inventario = {}
	for item in dados.get("inventario", {}):
		j.inventario[item] = int(dados["inventario"][item])
	j.inventario_mudou.emit(j.inventario)
	j.vida_max = int(dados.get("vida_max", j.vida_max))
	j.dano_golpe = int(dados.get("dano_golpe", j.dano_golpe))
	j.stamina_max = float(dados.get("stamina_max", j.stamina_max))
	j.stamina = j.stamina_max
	j.forjados.clear()
	for f in dados.get("forjados", []):
		j.forjados.append(String(f))
	j.vida = clampi(int(dados.get("vida", j.vida_max)), 1, j.vida_max)
	j.vida_mudou.emit(j.vida, j.vida_max)
	if bool(dados.get("fagulha_livre", false)) and not jogo.fagulha_livre:
		jogo.liberar_fagulha()
	jogo.fagulha.definir_fase(int(dados.get("fagulha_fase", jogo.fagulha.fase)))
	for pk in jogo.get_tree().get_nodes_in_group("pickups"):   # itens largados pela campanha refeita (escama, drops)
		if not pickups_antes.has(pk.get_instance_id()):
			pk.queue_free()
	var p: Array = dados.get("posicao", [])
	if p.size() == 3:
		var alvo := Vector3(float(p[0]), float(p[1]), float(p[2]))
		alvo.y = jogo.mundo.chao_em(alvo.x, alvo.z) + 0.3
		j.global_position = alvo
		j.velocity = Vector3.ZERO
		if jogo.fagulha_livre:
			jogo.fagulha.global_position = alvo + Vector3(6.0, 0.0, 6.0)
	jogo.clima.definir_hora(float(dados.get("hora", 9.0)))
	jogo.hud.mapa.definir_explorado(String(dados.get("explorado", "")))
	var marca: Array = dados.get("marca", [])
	if marca.size() == 2:
		jogo.hud.mapa.marca = Vector2(float(marca[0]), float(marca[1]))
	jogo.mundo.atualizar_atividade()


## Cumpre um objetivo como o jogo cumpriria: chefe e inimigos derrotados de verdade quando existem, âncoras quebradas,
## e o resto pelo evento da missão.
static func _cumprir(jogo: Jogo, id: String, obj: Dictionary) -> void:
	var m := jogo.missoes
	var alvo: Variant = obj["alvo"]
	var a: String = alvo[0] if alvo is Array else alvo
	var tipo: String = obj["tipo"]
	var qtd := int(obj["qtd"])
	if tipo == "derrotar":
		for e in jogo.get_tree().get_nodes_in_group("inimigos"):
			var ini := e as Inimigo
			if m.feito(id, obj["id"]) >= qtd or not m.ativas.has(id):
				break
			if ini and ini.especie == a and ini.estado != Inimigo.Estado.MORTO:
				ini.receber_dano(9999999, jogo.jogador)
				await jogo.get_tree().physics_frame
	elif tipo == "destruir":
		for e in jogo.get_tree().get_nodes_in_group("atingiveis"):
			if m.feito(id, obj["id"]) >= qtd or not m.ativas.has(id):
				break
			if e is AncoraDeObelisco and (e as Node3D).visible:
				e.receber_dano(9999, jogo.jogador)
				await jogo.get_tree().physics_frame
	elif tipo == "entregar":
		var item: String = obj["item"]
		var faltam := qtd - m.feito(id, obj["id"])
		if faltam > 0:
			jogo.jogador.coletar(item, faltam)
			m.tentar_entrega(a)
		return
	var falta := qtd - m.feito(id, obj["id"])
	if falta > 0 and m.ativas.has(id):
		GerenciadorMissoes.evento(tipo, a, falta)
