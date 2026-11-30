extends SceneTree
## Som: os efeitos carregam (com variações), golpe, acerto, passo, rolamento e bloqueio tocam algo, inimigo novo é ligado
## sozinho, e a música muda com o lugar (vila no Refúgio, exploração na estrada, chefe na briga). Portas rangem, botões
## clicam, e o ambiente de fundo segue a hora (pássaros de dia, grilos à noite) e a altitude (vento no voo).
##   godot --headless --path . --script res://tools/teste_som.gd
var falhas := 0
var jogo: Jogo


func _m(nome: String, ok: bool, det := "") -> void:
	print("  ", "PASSOU " if ok else "FALHOU ", nome, ("  [" + det + "]") if det != "" else "")
	if not ok:
		falhas += 1


func _init() -> void:
	jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	_r.call_deferred()


func _tocando() -> int:
	var n := 0
	for p in jogo.sons.get_children():
		if p in jogo.sons._ambiente.values():
			continue
		if (p is AudioStreamPlayer3D or p is AudioStreamPlayer) and p.playing and p.volume_db > -60.0:
			n += 1
	return n


func _r() -> void:
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	await create_timer(1.5).timeout
	var s := jogo.sons
	var faltam := []
	for k in ["golpe", "golpe_pesado", "acerto", "bloqueio", "passo", "mordida", "chefe_rugido", "forja", "item", "rolamento"]:
		if not s.tem(k):
			faltam.append(k)
	_m("todos os efeitos carregaram", faltam.is_empty(), "faltam %s; tem %s" % [str(faltam), str(s._efeitos.keys())])
	_m("golpe tem variações", (s._efeitos.get("golpe", []) as Array).size() >= 4)
	_m("no Refúgio toca a música da vila", s._faixa == "vila", s._faixa)
	var jog := jogo.jogador
	var ouviu := {"golpe": 0, "passo": 0, "rolou": 0}
	jog.golpe_iniciado.connect(func(_t): ouviu["golpe"] += 1)
	jog.passo.connect(func(): ouviu["passo"] += 1)
	jog.rolou.connect(func(): ouviu["rolou"] += 1)
	await create_timer(1.0).timeout
	var antes := _tocando()
	jog.golpear()
	await create_timer(0.05).timeout
	_m("golpe faz som", ouviu["golpe"] == 1 and _tocando() > antes, "tocando %d -> %d" % [antes, _tocando()])
	await create_timer(1.0).timeout
	jogo.camera.yaw = 0.0
	jog.entrada_forcada = Vector2(0, -1)
	await create_timer(2.0).timeout
	jog.entrada_forcada = Vector2.ZERO
	_m("andar faz passos", ouviu["passo"] >= 3, "%d passos" % ouviu["passo"])
	jog.rolar()
	await create_timer(0.8).timeout
	_m("rolar faz som", ouviu["rolou"] == 1)
	var lobo := (load("res://scenes/inimigos/lobo.tscn") as PackedScene).instantiate() as Inimigo
	jogo.mundo.add_child(lobo)
	_m("inimigo novo é ligado ao som sozinho", lobo.atacou.get_connections().size() > 0 and lobo.morreu.get_connections().size() > 0)
	lobo.queue_free()
	var fora := Vector3(-200.0, 0.0, -100.0)   # entre o Refúgio e o Pomar, longe de povoado
	jog.global_position = Vector3(fora.x, jogo.mundo.chao_em(fora.x, fora.z) + 0.3, fora.z)
	await create_timer(1.5).timeout
	_m("na estrada toca a música de exploração", s._faixa == "exploracao", s._faixa)
	jogo.hud.mostrar_chefe("Teste", 10, 10)
	await create_timer(1.0).timeout
	_m("na briga com chefe toca a música de chefe", s._faixa == "chefe", s._faixa)
	jogo.hud.esconder_chefe()
	var porta := PortaCasa.new()
	jogo.mundo.add_child(porta)
	_m("porta nova é ligada ao som sozinha", porta.mexeu.get_connections().size() > 0)
	antes = _tocando()
	porta.mexeu.emit(true)
	await create_timer(0.05).timeout
	_m("porta abrindo range", _tocando() > antes)
	porta.queue_free()
	var botao := Button.new()
	jogo.hud.add_child(botao)
	await create_timer(0.3).timeout
	antes = _tocando()
	botao.pressed.emit()
	await create_timer(0.05).timeout
	_m("botão da interface clica", _tocando() > antes, "tocando %d -> %d" % [antes, _tocando()])
	botao.queue_free()
	var amb: Dictionary = s._ambiente
	jogo.clima.congelado = true
	jogo.clima.definir_hora(10.0)   # o Jogo passa a hora para o Sons a cada meio segundo
	await create_timer(4.0).timeout
	_m("de dia cantam os pássaros e não os grilos", amb["dia"].playing and amb["dia"].volume_db > -20.0 and not amb["noite"].playing,
		"dia %.0f dB, noite %s" % [amb["dia"].volume_db, amb["noite"].playing])
	_m("no chão baixo não venta", not amb["vento"].playing)
	jogo.clima.definir_hora(23.0)
	await create_timer(4.0).timeout
	_m("à noite cantam os grilos e não os pássaros", amb["noite"].playing and not amb["dia"].playing,
		"noite %.0f dB, dia %s" % [amb["noite"].volume_db, amb["dia"].playing])
	s.ambiente(23.0, 70.0, 0.0)
	_m("no alto (voo) o vento sobe", float(s._ambiente_alvo["vento"]) > 0.9 and float(s._ambiente_alvo["dia"]) == 0.0)
	print("RESULTADO ", "TUDO PASSOU" if falhas == 0 else "HA %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)
