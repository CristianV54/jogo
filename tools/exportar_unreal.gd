extends SceneTree
## PACOTE PARA A UNREAL: constrói o mundo inteiro e grava em exportar_unreal/ tudo o que dá para levar para outro motor.
##   relevo/relevo_2m.r16        altura do chão a cada 2 m, 16 bits sem sinal (formato RAW que o Landscape da Unreal importa)
##   relevo/relevo_previa.png    a mesma altura em 8 bits, para ver
##   mundo/regioes.json, estradas.json, rios.json, povoados.json, barreiras.json, cristas.json
##   mundo/objetos.json          cada modelo .glb posto no mundo (casas, móveis, props), com posição, giro e escala
##   mundo/vegetacao.json        árvores, pedras e arbustos (tipo e posição) das florestas em bloco
##   mundo/seres.json            NPCs (nome, papel, falas), animais e inimigos, com posição
##   jogo/missoes.json, itens.json, combate.json
##   modelos_gerados/*.glb       malhas feitas por código (pinheiro, folhosa, árvore morta, arbusto, pedra, cogumelo)
##   LEIA-ME.md                  como importar na Unreal (escala, eixo, ordem)
##   godot --headless --path . --script res://tools/exportar_unreal.gd
## Coordenadas: metros, eixo do Godot (X leste, Y para cima, -Z norte). Na Unreal: X = x*100, Y = z*100, Z = y*100 (cm).

const SAIDA := "res://exportar_unreal/"
const PASSO := 2.0   # metros por pixel do relevo

var jogo: Jogo


func _init() -> void:
	jogo = load("res://scenes/jogo.tscn").instantiate()
	(jogo.get_node("Camera") as CameraTerceiraPessoa).capturar_mouse = false
	root.add_child(jogo)
	_r.call_deferred()


func _r() -> void:
	while jogo.area_nome != "refugio_do_pinhal" or jogo._trocando:
		await create_timer(0.3).timeout
	await create_timer(1.0).timeout
	var m := jogo.mundo
	for id in m.regioes:   # tudo ligado (algumas coisas só existem perto do Torin)
		m._ligar(m.regioes[id], true)
	for pid in m.povoados:
		if m.povoados[pid].has("no"):
			m._ligar(m.povoados[pid]["no"], true)
	for d in ["", "relevo", "mundo", "jogo", "modelos_gerados"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAIDA + d))
	FileAccess.open(SAIDA + ".gdignore", FileAccess.WRITE).store_string("")
	var info_relevo := _relevo(m)
	_dados_do_mundo(m)
	var n_obj := _objetos(m)
	var n_veg := _vegetacao(m)
	var n_seres := _seres()
	_dados_do_jogo()
	_modelos_gerados()
	_leia_me(info_relevo, n_obj, n_veg, n_seres)
	print("EXPORTADO relevo=", info_relevo, " objetos=", n_obj, " vegetacao=", n_veg, " seres=", n_seres)
	print("RESULTADO TUDO PASSOU")
	quit(0)


# ---------------------------------------------------------------- relevo

func _relevo(m: Mundo) -> Dictionary:
	var lim := MundoDados.LIMITES
	var w := int(lim.size.x / PASSO) + 1
	var h := int(lim.size.y / PASSO) + 1
	var alt := PackedFloat32Array()
	alt.resize(w * h)
	var hmin := INF
	var hmax := -INF
	for gz in h:
		for gx in w:
			var a := m.chao_em(lim.position.x + gx * PASSO, lim.position.y + gz * PASSO)
			alt[gz * w + gx] = a
			hmin = minf(hmin, a)
			hmax = maxf(hmax, a)
	var faixa := maxf(1.0, hmax - hmin)
	var bruto := PackedByteArray()
	bruto.resize(w * h * 2)
	var previa := Image.create(w, h, false, Image.FORMAT_L8)
	for i in w * h:
		var v := int(round((alt[i] - hmin) / faixa * 65535.0))
		bruto.encode_u16(i * 2, clampi(v, 0, 65535))
		previa.set_pixel(i % w, i / w, Color.from_hsv(0, 0, (alt[i] - hmin) / faixa))
	FileAccess.open(SAIDA + "relevo/relevo_2m.r16", FileAccess.WRITE).store_buffer(bruto)
	previa.save_png(SAIDA + "relevo/relevo_previa.png")
	var info := {"largura_px": w, "altura_px": h, "metros_por_px": PASSO, "altura_min_m": hmin, "altura_max_m": hmax,
		"canto_noroeste_m": [lim.position.x, lim.position.y], "formato": "RAW 16 bits sem sinal, little-endian, linha a linha de norte a sul"}
	_json("relevo/relevo.json", info)
	return info


# ---------------------------------------------------------------- dados do mundo

func _dados_do_mundo(m: Mundo) -> void:
	var regioes := []
	for id in MundoDados.REGIOES:
		var r: Dictionary = MundoDados.REGIOES[id]
		regioes.append({"id": id, "nome": r["nome"], "centro": _v2(r["centro"]), "meia_largura_m": r["meia"]})
	_json("mundo/regioes.json", regioes)
	var estradas := []
	for e in MundoDados.ESTRADAS:
		var tipo := "pedra" if e["id"] in ["imperial", "ferrogris"] else "terra"
		estradas.append({"id": e["id"], "nome": e["nome"], "tipo": tipo, "meia_faixa_m": e["meia"], "pontos": _lista(m.estradas[e["id"]])})
	for t in m.trilhas:
		estradas.append({"id": "trilha", "nome": "trilha", "tipo": "trilha", "meia_faixa_m": 2.0, "pontos": _lista(t)})
	_json("mundo/estradas.json", estradas)
	var rios := []
	for r in m.terreno.rios:
		rios.append({"id": r["id"], "nome": r.get("nome", ""), "largura_m": r["largura"], "margem_m": r["margem"], "fundo_m": r["fundo"], "pontos": _lista(r["pontos"])})
	_json("mundo/rios.json", rios)
	var povoados := []
	for pid in m.povoados:
		var p: Dictionary = m.povoados[pid]
		povoados.append({"id": pid, "nome": p["nome"], "tipo": p["tipo"], "centro": _v2(p["centro"]), "raio_m": p["raio"]})
	_json("mundo/povoados.json", povoados)
	var barreiras := []
	for b in MundoDados.BARREIRAS:
		barreiras.append({"id": b["id"], "posicao": _v2(b["pos"]), "direcao": _v2(b["dir"]), "largura_m": b["largura"], "tipo": b["tipo"], "texto": b["texto"]})
	_json("mundo/barreiras.json", barreiras)
	var cristas := []
	for c in MundoDados.CRISTAS:
		var vaos := []
		for v in c["vaos"]:
			vaos.append(_v2(v))
		cristas.append({"id": c["id"], "de": _v2(c["de"]), "para": _v2(c["para"]), "altura_m": c["altura"], "vaos": vaos})
	_json("mundo/cristas.json", cristas)


## Todo nó que veio de um arquivo .glb/.gltf (casa, móvel, prop, arma): modelo, posição, giro (graus) e escala.
func _objetos(m: Mundo) -> int:
	var lista := []
	var pilha: Array[Node] = [m]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		var arq := no.scene_file_path
		if no is Node3D and (arq.ends_with(".glb") or arq.ends_with(".gltf")) and not _e_ser(no):
			var n3 := no as Node3D
			lista.append({"modelo": arq.replace("res://", ""), "posicao": _v3(n3.global_position), "giro_graus": _v3(n3.global_rotation_degrees), "escala": _v3(n3.global_transform.basis.get_scale())})
			continue   # o que está dentro do modelo vai junto com ele
		for c in no.get_children():
			pilha.append(c)
	_json("mundo/objetos.json", lista)
	return lista.size()


func _e_ser(no: Node) -> bool:
	var p := no
	while p:
		if p is Npc or p is AnimalVila or p is Inimigo or p is Jogador or p is Fagulha:
			return true
		p = p.get_parent()
	return false


## Florestas e pedras em bloco (MultiMesh): o tipo vem da malha (ver modelos_gerados/), mais posição, giro e escala.
func _vegetacao(m: Mundo) -> int:
	var nomes := {}
	var lista := []
	for mmi in m.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (mmi as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null:
			continue
		var tipo: String = mm.mesh.resource_name
		if tipo == "":   # nó sem nome (@MultiMeshInstance3D@123) usa o nome do pai; blocos de capim (capim_0_1) viram um tipo só
			var no := mmi as Node
			while String(no.name).begins_with("@") and no.get_parent():
				no = no.get_parent()
			tipo = String(no.name).validate_filename().to_snake_case().rstrip("_0123456789")
			if mm.mesh.get_surface_count() > 0:
				tipo += "_%d" % mm.mesh.get_faces().size() if String(mmi.name).begins_with("@") else ""
		if not nomes.has(tipo):
			nomes[tipo] = mm.mesh   # plantações (trigo, milho, repolho...) também viram .glb em modelos_gerados/
		var base := (mmi as Node3D).global_transform
		for i in mm.instance_count:
			var t := base * mm.get_instance_transform(i)
			lista.append([tipo, snappedf(t.origin.x, 0.01), snappedf(t.origin.y, 0.01), snappedf(t.origin.z, 0.01), snappedf(rad_to_deg(t.basis.get_euler().y), 0.1), snappedf(t.basis.get_scale().y, 0.01)])
	_json("mundo/vegetacao.json", {"colunas": ["tipo", "x", "y", "z", "giro_y_graus", "escala"], "tipos": nomes.keys(), "itens": lista}, false)
	for tipo in nomes:
		_gravar_glb(tipo, nomes[tipo])
	return lista.size()


func _seres() -> int:
	var lista := []
	for n in get_nodes_in_group("npcs"):
		var npc := n as Npc
		lista.append({"tipo": "npc", "nome": npc.nome, "papel": npc.papel, "posicao": _v3(npc.global_position), "falas": Array(npc.falas)})
	for a in get_nodes_in_group("animais"):
		var an := a as AnimalVila
		lista.append({"tipo": "animal", "especie": an.especie, "modelo": an.modelo.resource_path if an.modelo else "", "posicao": _v3(an.global_position)})
	for e in get_nodes_in_group("inimigos"):
		var ini := e as Inimigo
		lista.append({"tipo": "chefe" if ini.chefe else "inimigo", "nome": ini.nome, "especie": ini.especie, "vida": ini.vida_max, "dano": ini.dano,
			"velocidade": ini.velocidade, "alcance_visao": ini.alcance_visao, "alcance_ataque": ini.alcance_ataque, "posicao": _v3(ini.global_position)})
	_json("mundo/seres.json", lista)
	return lista.size()


# ---------------------------------------------------------------- dados do jogo

func _dados_do_jogo() -> void:
	_json("jogo/missoes.json", DadosMissoes.MISSOES)
	_json("jogo/itens.json", Itens.DADOS)
	var j := jogo.jogador
	_json("jogo/combate.json", {
		"torin": {"vida": j.vida_max, "dano_golpe": j.dano_golpe, "alcance_golpe_m": j.alcance_golpe, "velocidade_andando": j.velocidade_andando,
			"velocidade_correndo": j.velocidade_correndo, "pulo": j.forca_pulo, "stamina": j.stamina_max, "custo_golpe": j.custo_golpe,
			"custo_forte": j.custo_forte, "custo_rolar": j.custo_rolar, "recuperacao_stamina_por_s": j.recuperacao_stamina,
			"rolamento_s": j.duracao_rolamento, "invulneravel_no_rolamento_s": j.invulneravel_rolamento},
		"golpes": Jogador.GOLPES,
		"melhorias": {"C3-M1": {"dano_golpe": 8, "vida_max": 20}, "C4-M4": {"dano_golpe": 14}},
		"fagulha_fases": {"escala": Fagulha.ESCALA_DA_FASE, "dano": Fagulha.DANO_DA_FASE, "alcance": Fagulha.ALCANCE_DA_FASE, "intervalo": Fagulha.INTERVALO_DA_FASE},
	})


## As malhas feitas por código não têm arquivo: grava cada uma em .glb para a Unreal importar.
func _modelos_gerados() -> void:
	var funcoes := {"pinheiro": FabricaNatureza.pinheiro, "folhosa": FabricaNatureza.folhosa, "morta": FabricaNatureza.morta,
		"pedra": FabricaNatureza.pedra, "arbusto": FabricaNatureza.arbusto}
	for tipo in funcoes:   # árvores e pedras na altura usada no jogo (o original está em assets/models/cenario/natureza)
		for v in FabricaNatureza.variantes(tipo):
			var m: ArrayMesh = (funcoes[tipo] as Callable).call(v)
			_gravar_glb(m.resource_name, m)
	_gravar_glb("cogumelo_0", FabricaNatureza.cogumelo())
	_gravar_glb("toras", FabricaNatureza.toras())


func _gravar_glb(nome: String, malha: Mesh) -> void:
	var raiz := Node3D.new()
	raiz.name = nome
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	if malha.get_surface_count() > 0 and malha.surface_get_material(0) == null:   # plantações: cor por vértice
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		mi.material_override = m
	raiz.add_child(mi)
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if doc.append_from_scene(raiz, estado) == OK:
		doc.write_to_filesystem(estado, ProjectSettings.globalize_path(SAIDA + "modelos_gerados/%s.glb" % nome))
	raiz.free()


func _leia_me(relevo: Dictionary, n_obj: int, n_veg: int, n_seres: int) -> void:
	var faixa: float = float(relevo["altura_max_m"]) - float(relevo["altura_min_m"])
	var z_escala := faixa / 512.0 * 100.0
	var texto := """# Pacote para a Unreal (gerado por tools/exportar_unreal.gd)

Tudo aqui sai do jogo do Godot como ele está. O código (GDScript) não vai: os sistemas são refeitos em Blueprint/C++ seguindo `docs/` e os números de `jogo/`.

## Eixos e unidades
- Godot: metros; X = leste, Y = para cima, -Z = norte.
- Unreal: centímetros; X = frente, Y = direita, Z = para cima. Converter: **X_ue = x * 100, Y_ue = z * 100, Z_ue = y * 100.**

## Terreno (Landscape)
- Arquivo: `relevo/relevo_2m.r16` (RAW 16 bits), %d x %d pixels, %.0f m por pixel, de norte a sul.
- Altura: de %.2f m a %.2f m (faixa de %.2f m).
- Na Unreal: Landscape Mode > Import from File > `relevo_2m.r16`, resolução %d x %d.
  - Escala X e Y: **%.0f** (2 m por pixel = 200 cm).
  - Escala Z: **%.3f** (assim os 65535 níveis cobrem a faixa de %.2f m).
  - Posição Z do Landscape: **%.0f cm** (altura mínima, para o zero bater com o do jogo).
- Se a versão da Unreal pedir tamanho padrão de Landscape, complete as bordas com a altura do mar (preto).

## Posições (`mundo/`)
- `regioes.json`, `estradas.json` (pontos do eixo, tipo pedra/terra/trilha), `rios.json`, `povoados.json`, `barreiras.json`, `cristas.json`.
- `objetos.json`: %d modelos .glb postos no mundo (caminho do arquivo em `assets/`), com posição, giro em graus e escala.
- `vegetacao.json`: %d árvores, pedras e arbustos (tipo, x, y, z, giro, escala). Os tipos estão em `modelos_gerados/*.glb`.
- `seres.json`: %d NPCs (com falas), animais e inimigos.

## Jogo (`jogo/`)
- `missoes.json`: as 20 missões, objetivos, recompensas e diálogos.
- `itens.json`: itens, descrição, cura e modelo.
- `combate.json`: números do Torin, golpes do combo, fôlego, melhorias e fases do Fagulha.

## Modelos
- Os modelos de verdade estão em `assets/models/` (glb). Personagens usam o esqueleto de 65 ossos da Universal Animation Library (nomes no padrão da Unreal, como `hand_r`); as animações estão em `assets/animations/ual/`.
- Licenças e pendências: `assets/ASSETS.md` (atenção à licença dos dragões).
""" % [relevo["largura_px"], relevo["altura_px"], PASSO, relevo["altura_min_m"], relevo["altura_max_m"], faixa, relevo["largura_px"], relevo["altura_px"],
		PASSO * 100.0, z_escala, faixa, float(relevo["altura_min_m"]) * 100.0, n_obj, n_veg, n_seres]
	FileAccess.open(SAIDA + "LEIA-ME.md", FileAccess.WRITE).store_string(texto)


# ---------------------------------------------------------------- ajudas

func _json(caminho: String, dados: Variant, legivel := true) -> void:
	FileAccess.open(SAIDA + caminho, FileAccess.WRITE).store_string(JSON.stringify(dados, "\t" if legivel else ""))


func _v2(v: Vector2) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]


func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


func _lista(pts: PackedVector2Array) -> Array:
	var out := []
	for p in pts:
		out.append(_v2(p))
	return out
