extends SceneTree
## Forja da Brenn: a bigorna abre o painel com E; forjar gasta o material e melhora o Torin; cada peça uma vez só;
## sem material não forja; a melhoria fica no jogo salvo.   godot --headless --path . --script res://tools/teste_forja.gd
var falhas := 0


func _m(nome: String, ok: bool, det := "") -> void:
	print("  ", "PASSOU " if ok else "FALHOU ", nome, ("  [" + det + "]") if det != "" else "")
	if not ok:
		falhas += 1


func _init() -> void:
	_r.call_deferred()


func _r() -> void:
	var jogo: Jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	await create_timer(0.5).timeout
	var jog := jogo.jogador
	var bigorna: Interagivel = get_nodes_in_group("forjas")[0]
	jog.global_position = bigorna.global_position + Vector3(0.0, 0.3, -1.0)
	await create_timer(0.6).timeout
	_m("perto da bigorna, o E é para forjar", jogo._interagivel_mais_perto() == bigorna, jogo.hud._dica.text if jogo.hud.get("_dica") else "")
	jogo.interagir()
	await create_timer(0.2).timeout
	_m("E na bigorna abre a forja", jogo.hud.forja.visible and jog.travado)
	var vida0 := jog.vida_max
	jogo._forjar("gibao")
	_m("sem material não forja", jog.vida_max == vida0 and not jog.forjados.has("gibao"))
	jog.coletar("couro", 6)
	jog.coletar("la", 2)
	jogo._forjar("gibao")
	_m("gibão forjado: vida máxima +15", jog.vida_max == vida0 + 15 and jog.forjados.has("gibao"), "%d -> %d" % [vida0, jog.vida_max])
	_m("o material foi gasto", int(jog.inventario.get("couro", 0)) == 2 and not jog.inventario.has("la"), str(jog.inventario))
	jog.coletar("couro", 4)
	jog.coletar("la", 2)
	jogo._forjar("gibao")
	_m("a mesma peça não se forja duas vezes", jog.vida_max == vida0 + 15 and int(jog.inventario.get("la", 0)) == 2)
	var dano0 := jog.dano_golpe
	jog.coletar("presa", 3)
	jogo._forjar("fio_presa")
	_m("fio de presa: golpe +4", jog.dano_golpe == dano0 + 4, "%d -> %d" % [dano0, jog.dano_golpe])
	var ok_missoes := true
	for r in Forja.RECEITAS.values():
		for item in r["custo"]:
			if item in ["minerio_bruto", "minerio_vulcanico", "escama_ancestral", "maca", "carne", "chave", "raiz"]:
				ok_missoes = false
	_m("nenhuma receita gasta item de missão", ok_missoes)
	jogo._fechar_forja()
	_m("Esc/fechar devolve o controle", not jogo.hud.forja.visible and not jog.travado)
	Salvamento.salvar(jogo)
	var dados := Salvamento.ler()
	_m("o jogo salvo guarda o que foi forjado", Array(dados.get("forjados", [])).has("gibao") and int(dados.get("vida_max", 0)) == jog.vida_max)
	Salvamento.apagar()
	print("RESULTADO ", "TUDO PASSOU" if falhas == 0 else "HA %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)
