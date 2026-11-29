extends SceneTree
## Bordas das regiões: o Torin anda de verdade (física, tecla W) atravessando a borda de cada região pela estrada, nos dois sentidos,
## e não pode travar (caso do degrau de 0,2 m em x=-160).   godot --headless --path . --script res://tools/teste_borda.gd
var jogo: Jogo
var falhas := 0
func _init() -> void:
	jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	_r.call_deferred()
func _m(nome: String, ok: bool, det := "") -> void:
	print("  ", "PASSOU " if ok else "FALHOU ", nome, ("  [" + det + "]") if det != "" else "")
	if not ok:
		falhas += 1
## Anda de `de` até `para` com a entrada de verdade do jogador (frente da câmera); devolve quanto andou rumo ao alvo.
func _andar(jog: Jogador, de: Vector2, para: Vector2) -> float:
	jog.entrada_forcada = Vector2.ZERO
	jog.global_position = Vector3(de.x, jogo.mundo.chao_em(de.x, de.y) + 0.3, de.y)
	jog.velocity = Vector3.ZERO
	await create_timer(0.5).timeout
	var dir := (para - de).normalized()
	jogo.camera.yaw = atan2(-dir.x, -dir.y)
	jog.rotation.y = jogo.camera.yaw
	var ini := Vector2(jog.global_position.x, jog.global_position.z)
	jog.entrada_forcada = Vector2(0, -1)
	var t := 0.0
	var limite := de.distance_to(para) / 3.0 + 2.0
	while t < limite and (Vector2(jog.global_position.x, jog.global_position.z) - ini).dot(dir) < de.distance_to(para) - 1.0:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	jog.entrada_forcada = Vector2.ZERO
	return (Vector2(jog.global_position.x, jog.global_position.z) - ini).dot(dir)
func _r() -> void:
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	await create_timer(1.0).timeout
	var jog: Jogador = jogo.jogador
	for id in jogo.mundo.barreiras:   # as barreiras da história ficam abertas: aqui só interessa o chão da emenda
		(jogo.mundo.barreiras[id] as Barreira)._abrir()
	for p in jogo.mundo.find_children("*", "Portao", true, false):
		if not (p.get_parent() is Barreira):
			(p as Portao).abrir()
	await create_timer(1.5).timeout
	for e in MundoDados.ESTRADAS:
		if not MundoDados.REGIOES.has(e["a"]):
			continue   # estrada só entre povoados: não cruza borda de região
		var pts: Array = e["pontos"]
		for ponta in [[pts[0], pts[1]], [pts[pts.size() - 1], pts[pts.size() - 2]]]:
			var borda: Vector2 = ponta[0]
			var fora: Vector2 = ponta[1]
			var d := (borda - fora).normalized()
			var a := borda - d * 14.0
			var b := borda + d * 14.0
			var ida: float = await _andar(jog, a, b)
			var volta: float = await _andar(jog, b, a)
			_m("borda %s em (%d, %d): entra e sai" % [e["id"], borda.x, borda.y], ida >= 25.0 and volta >= 25.0, "andou %.1f e %.1f de 27 m" % [ida, volta])
	print("RESULTADO ", "TUDO PASSOU" if falhas == 0 else "HA %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)
