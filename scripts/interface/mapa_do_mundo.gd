class_name MapaDoMundo
extends Control
## Mapa do mundo (tecla M), em tela cheia, desenhado como mapa ilustrado de pergaminho:
##   terreno pintado (cor de cada bioma, mata, mar e praia, sombra do relevo), serras desenhadas a tinta, rios, estradas,
##   árvores e casinhas como ícones, nomes com letra antiga, rosa dos ventos, moldura, e o papel em branco onde o Torin
##   ainda não andou. O Torin é a seta; a missão é o "!" dourado; o botão direito põe uma marca.
##   Roda do mouse ou + e -: zoom. Arrastar ou WASD: mover. C: volta ao Torin. Mouse sobre um nome mostra o que falta.
## A pintura do terreno é feita uma vez, aos pedaços (até 4 ms por quadro), logo que o mundo fica pronto (`preparar`).

## Onde cada missão acontece (para o anel dourado do mapa).
const REGIAO_DA_MISSAO := {
	"C1-M1": "refugio_do_pinhal", "C1-M2": "pomar_alto", "C1-M3": "refugio_do_pinhal", "C1-M4": "refugio_do_pinhal",
	"C2-M1": "bosque_velado", "C2-M2": "bosque_velado", "C2-M3": "bosque_velado", "C2-M4": "bosque_velado",
	"C3-M1": "acampamento_ruptura", "C3-M2": "fronteira_ferrogris", "C3-M3": "fronteira_ferrogris", "C3-M4": "fronteira_ferrogris",
	"C4-M1": "cratera_ignis", "C4-M2": "cratera_ignis", "C4-M3": "cratera_ignis", "C4-M4": "cratera_ignis",
	"C5-M1": "valdoria", "C5-M2": "castelo_imperial", "C5-M3": "castelo_imperial", "C5-M4": "castelo_imperial",
}
const FONTE_TITULO := preload("res://assets/fontes/cinzel.ttf")
const FONTE_TEXTO := preload("res://assets/fontes/im_fell_english.ttf")
const FONTE_ITALICO := preload("res://assets/fontes/im_fell_english_italico.ttf")
const TINTA := Color(0.24, 0.16, 0.09)
const PAPEL := Color(0.86, 0.79, 0.62)
const OURO := Color(0.85, 0.6, 0.15)
const MESA := Color(0.16, 0.11, 0.07)
const PASSO_PINTURA := 5.0          # metros por pixel do terreno pintado
const PASSO_NEBLINA := 32.0
const RAIO_VISTO := 90.0
const ZOOM_MIN := 1.0
const ZOOM_MAX := 9.0

var atual := ""
var alvo := ""
var liberadas: Dictionary = {}
var motivos: Dictionary = {}
var missao_texto := ""
var zoom := 2.5
var centro := Vector2.ZERO
var marca := Vector2.INF
var _t := 0.0
var _pintura: ImageTexture
var _pintando := false
var _fase := 0                      # 0: medindo as alturas; 1: pintando as cores
var _linha := 0
var _gw := 0
var _gh := 0
var _alt := PackedFloat32Array()
var _img: Image
var _mata: Image
var _ruido := FastNoiseLite.new()
var _grao: ImageTexture
var _neblina_img: Image
var _neblina: ImageTexture
var _explorado := PackedByteArray()
var _arrastando := false
var _mouse := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_grao = ImageTexture.create_from_image(_papel_granulado())


## Começa a pintar o terreno aos pedaços (chamado quando o mundo fica pronto).
func preparar() -> void:
	if _pintura != null or _pintando or Mundo.instancia == null:
		return
	var lim := MundoDados.LIMITES
	_gw = int(lim.size.x / PASSO_PINTURA)
	_gh = int(lim.size.y / PASSO_PINTURA)
	_alt.resize(_gw * _gh)
	_img = Image.create(_gw, _gh, false, Image.FORMAT_RGB8)
	_ruido.frequency = 0.02
	_fase = 0
	_linha = 0
	_pintando = true


func pronto() -> bool:
	return _pintura != null


## Pinta tudo de uma vez (para ferramentas de foto e testes; no jogo a pintura vai aos pedaços).
func pintar_agora() -> void:
	preparar()
	while _pintando:
		_pintar_um_pouco()


func mostrar(dados: Dictionary) -> void:
	atual = dados.get("atual", "")
	alvo = dados.get("alvo", "")
	liberadas = dados.get("liberadas", {})
	motivos = dados.get("motivos", {})
	missao_texto = dados.get("missao", "")
	preparar()
	_atualizar_neblina()
	var jog := get_tree().get_first_node_in_group("jogador") as Node3D
	if jog:
		centro = Vector2(jog.global_position.x, jog.global_position.z)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	queue_redraw()


func esconder() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrastando = false


func _process(delta: float) -> void:
	if _pintando:
		_pintar_um_pouco()
	if not visible:
		return
	_t += delta
	var mover := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		mover.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		mover.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		mover.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		mover.y += 1.0
	centro += mover * 700.0 / zoom * delta
	_limitar_centro()
	queue_redraw()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_mouse = evento.position
		if _arrastando:
			centro -= evento.relative / _escala()
			_limitar_centro()
		accept_event()
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_em(1.15, evento.position)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_em(1.0 / 1.15, evento.position)
		elif evento.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = true
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			var p := tela_para_mundo(evento.position)
			marca = Vector2.INF if marca != Vector2.INF and mundo_para_tela(marca).distance_to(evento.position) < 16.0 else p
		accept_event()
	elif evento is InputEventMouseButton and not evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = false


func _unhandled_key_input(evento: InputEvent) -> void:
	if not visible or not (evento is InputEventKey and evento.pressed):
		return
	var k: Key = evento.physical_keycode
	if k == KEY_EQUAL or k == KEY_KP_ADD:
		_zoom_em(1.25, _janela().get_center())
	elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
		_zoom_em(1.0 / 1.25, _janela().get_center())
	elif k == KEY_C:
		var jog := get_tree().get_first_node_in_group("jogador") as Node3D
		if jog:
			centro = Vector2(jog.global_position.x, jog.global_position.z)


# ---------------------------------------------------------------- neblina (o que o Torin já viu)

func explorar(p: Vector3) -> void:
	var lim := MundoDados.LIMITES
	var gw := int(ceil(lim.size.x / PASSO_NEBLINA))
	var gh := int(ceil(lim.size.y / PASSO_NEBLINA))
	if _explorado.size() != gw * gh:
		_explorado.resize(gw * gh)
	var r := int(ceil(RAIO_VISTO / PASSO_NEBLINA))
	var cx := int((p.x - lim.position.x) / PASSO_NEBLINA)
	var cz := int((p.z - lim.position.y) / PASSO_NEBLINA)
	for gz in range(cz - r, cz + r + 1):
		for gx in range(cx - r, cx + r + 1):
			if gx >= 0 and gz >= 0 and gx < gw and gz < gh and Vector2(gx - cx, gz - cz).length() * PASSO_NEBLINA <= RAIO_VISTO:
				_explorado[gz * gw + gx] = 1


func explorado_texto() -> String:
	return Marshalls.raw_to_base64(_explorado.compress(FileAccess.COMPRESSION_DEFLATE)) + ":" + str(_explorado.size())


func definir_explorado(texto: String) -> void:
	var partes := texto.split(":")
	if partes.size() == 2:
		_explorado = Marshalls.base64_to_raw(partes[0]).decompress(int(partes[1]), FileAccess.COMPRESSION_DEFLATE)


func _atualizar_neblina() -> void:
	var lim := MundoDados.LIMITES
	var gw := int(ceil(lim.size.x / PASSO_NEBLINA))
	var gh := int(ceil(lim.size.y / PASSO_NEBLINA))
	if _explorado.size() != gw * gh:
		_explorado.resize(gw * gh)
	if _neblina_img == null:
		_neblina_img = Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	for gz in gh:
		for gx in gw:   # onde não andou, o mapa é papel em branco
			_neblina_img.set_pixel(gx, gz, Color(PAPEL.r, PAPEL.g, PAPEL.b, 0.0 if _explorado[gz * gw + gx] == 1 else 0.93))
	if _neblina == null:
		_neblina = ImageTexture.create_from_image(_neblina_img)
	else:
		_neblina.update(_neblina_img)


# ---------------------------------------------------------------- coordenadas

func tela_para_mundo(q: Vector2) -> Vector2:
	return centro + (q - _janela().get_center()) / _escala()


func mundo_para_tela(p: Vector2) -> Vector2:
	return _janela().get_center() + (p - centro) * _escala()


func _janela() -> Rect2:
	return Rect2(Vector2(18, 18), get_viewport_rect().size - Vector2(36, 36))


## Pixels por metro: zoom 1 mostra o mundo inteiro na altura da tela.
func _escala() -> float:
	return _janela().size.y / MundoDados.LIMITES.size.y * zoom


func _zoom_em(fator: float, ponto_tela: Vector2) -> void:
	var antes := tela_para_mundo(ponto_tela)
	zoom = clampf(zoom * fator, ZOOM_MIN, ZOOM_MAX)
	centro += antes - tela_para_mundo(ponto_tela)
	_limitar_centro()


func _limitar_centro() -> void:
	centro = centro.clamp(MundoDados.LIMITES.position, MundoDados.LIMITES.end)


# ---------------------------------------------------------------- pintura do terreno (uma vez, em segundo plano)

func _pintar_um_pouco() -> void:
	var mundo := Mundo.instancia
	if mundo == null:
		return
	var lim := MundoDados.LIMITES
	var inicio := Time.get_ticks_usec()
	while _pintando and Time.get_ticks_usec() - inicio < 4000:
		if _fase == 0:   # alturas, linha a linha
			for gx in _gw:
				_alt[_linha * _gw + gx] = mundo.chao_em(lim.position.x + gx * PASSO_PINTURA, lim.position.y + _linha * PASSO_PINTURA)
			_linha += 1
			if _linha >= _gh:
				_alt = _suavizar(_alt, _gw, _gh)   # o relevo miúdo das regiões não vira "textura" no mapa
				if mundo.mapa_mata:   # a mata (células de 20 m) ampliada com suavidade para a grade de 5 m
					_mata = mundo.mapa_mata.duplicate()
					_mata.resize(_gw, _gh, Image.INTERPOLATE_CUBIC)
				_fase = 1
				_linha = 0
		else:   # cores, linha a linha
			for gx in _gw:
				_img.set_pixel(gx, _linha, _cor_do_pixel(gx, _linha))
			_linha += 1
			if _linha >= _gh:
				_img.resize(_gw * 2, _gh * 2, Image.INTERPOLATE_CUBIC)   # de perto o terreno fica liso, sem quadriculado
				_img.generate_mipmaps()
				_terminar_pintura(_img)


func _cor_do_pixel(gx: int, gz: int) -> Color:
	var lim := MundoDados.LIMITES
	var x := lim.position.x + gx * PASSO_PINTURA
	var z := lim.position.y + gz * PASSO_PINTURA
	var h := _alt[gz * _gw + gx]
	var costa := Costa.distancia(x, z)
	var cor: Color
	if costa < 0.0:   # mar: mais escuro longe da praia
		cor = Color(0.47, 0.62, 0.64).lerp(Color(0.3, 0.46, 0.53), clampf(-costa / 120.0, 0.0, 1.0))
	elif costa < 12.0:
		cor = Color(0.88, 0.8, 0.6)
	else:
		var n := _ruido.get_noise_2d(x * 0.25, z * 0.25) * 0.5 + 0.5   # manchas grandes e suaves, como aquarela
		cor = Biomas.cor_do_chao(x, z, n).lerp(PAPEL, 0.32)   # a cor do bioma desbotada no papel
		var dm := _mata.get_pixel(gx, gz).r if _mata else 0.0
		cor = cor.lerp(Color(0.26, 0.37, 0.21), dm * 0.6)
		if h > 16.0:   # encosta de serra: pedra
			cor = cor.lerp(Color(0.6, 0.55, 0.47), clampf((h - 16.0) / 18.0, 0.0, 0.75))
	var hx := _alt[gz * _gw + mini(gx + 1, _gw - 1)] - _alt[gz * _gw + maxi(gx - 1, 0)]
	var hz := _alt[mini(gz + 1, _gh - 1) * _gw + gx] - _alt[maxi(gz - 1, 0) * _gw + gx]
	var luz := clampf(1.0 - (hx + hz) * 0.06, 0.55, 1.25)   # sombra do relevo, luz vindo do noroeste
	return (cor * luz).clamp()


## Média 5x5 das alturas (duas passadas de 3x3).
static func _suavizar(alt: PackedFloat32Array, gw: int, gh: int) -> PackedFloat32Array:
	var out := alt
	for passada in 2:
		var nova := PackedFloat32Array()
		nova.resize(out.size())
		for gz in gh:
			for gx in gw:
				var soma := 0.0
				var n := 0
				for dz in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var x2: int = gx + dx
						var z2: int = gz + dz
						if x2 >= 0 and z2 >= 0 and x2 < gw and z2 < gh:
							soma += out[z2 * gw + x2]
							n += 1
				nova[gz * gw + gx] = soma / n
		out = nova
	return out


func _terminar_pintura(img: Image) -> void:
	_pintura = ImageTexture.create_from_image(img)
	_pintando = false
	_alt = PackedFloat32Array()
	_img = null
	queue_redraw()


## Grão de papel: manchas suaves e fibras, repetido por cima de tudo.
static func _papel_granulado() -> Image:
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.03
	ruido.fractal_octaves = 4
	ruido.seed = 77
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			img.set_pixel(x, y, Color(0.35, 0.25, 0.12, 0.10 * (ruido.get_noise_2d(x, y) * 0.5 + 0.5)))
	return img


# ---------------------------------------------------------------- desenho

func _draw() -> void:
	var tela := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, tela), MESA)   # a mesa atrás do mapa
	var j := _janela()
	draw_rect(j, PAPEL)
	var mundo := Mundo.instancia
	if mundo == null:
		return
	var esc := _escala()
	var lim := MundoDados.LIMITES
	var canto := mundo_para_tela(lim.position)
	var tam := lim.size * esc
	draw_rect(Rect2(canto, tam).intersection(j), Color(0.3, 0.46, 0.53))
	if _pintura:
		draw_texture_rect(_pintura, Rect2(canto, tam), false)
	else:
		_texto_centro(FONTE_ITALICO, "O cartógrafo ainda está desenhando o mapa...", j.get_center(), 26, TINTA)
	_desenhar_arvores(mundo, esc)
	_desenhar_agua_e_caminhos(mundo, esc)
	_desenhar_serras(esc)
	_desenhar_povoados(mundo, esc)
	_desenhar_barreiras(mundo)
	if _neblina:
		draw_texture_rect(_neblina, Rect2(canto, tam), false)
	_desenhar_regioes(esc)
	_desenhar_marcas()
	draw_texture_rect(_grao, j, true)   # grão do papel por cima de tudo
	_cobrir_fora(j, tela)
	_moldura(j)
	_cartuchos(j)
	_rosa_dos_ventos(j.end - Vector2(90, 110), 54.0)
	_escala_grafica(j, esc)
	_dica_do_mouse()


func _desenhar_arvores(mundo: Mundo, esc: float) -> void:
	if zoom < 1.8 or mundo.mapa_mata == null:
		return
	var mata := mundo.mapa_mata
	var lim := MundoDados.LIMITES
	var j := _janela()
	var a := tela_para_mundo(j.position)
	var b := tela_para_mundo(j.end)
	var passo := 34.0 if zoom > 4.0 else 52.0
	var tam := clampf(esc * 7.0, 4.0, 14.0)
	var n := 0
	var x := snappedf(a.x, passo)
	while x < b.x and n < 1400:
		var z := snappedf(a.y, passo)
		while z < b.y and n < 1400:
			var desvio := Vector2(sin(x * 0.37 + z * 0.11), cos(z * 0.29 - x * 0.07)) * passo * 0.35
			var p := Vector2(x, z) + desvio
			var gx := int((p.x - lim.position.x) / 20.0)
			var gz := int((p.y - lim.position.y) / 20.0)
			if gx >= 0 and gz >= 0 and gx < mata.get_width() and gz < mata.get_height() and mata.get_pixel(gx, gz).r > 0.45:
				_arvore(mundo_para_tela(p), tam, Biomas.em(p.x, p.y))
				n += 1
			z += passo
		x += passo


func _arvore(q: Vector2, t: float, bioma: String) -> void:
	if bioma in ["pinhal", "costa", "ferrogris"]:   # pinheiro: triângulo com sombra de um lado
		var copa := PackedVector2Array([q + Vector2(0, -t), q + Vector2(-t * 0.42, t * 0.15), q + Vector2(t * 0.42, t * 0.15)])
		draw_colored_polygon(copa, Color(0.22, 0.36, 0.2))
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -t), q + Vector2(0, t * 0.15), q + Vector2(t * 0.42, t * 0.15)]), Color(0.15, 0.27, 0.15))
		draw_polyline(copa + PackedVector2Array([copa[0]]), TINTA, 1.0)
	else:   # folhosa: copa redonda
		draw_circle(q + Vector2(0, -t * 0.45), t * 0.45, Color(0.3, 0.42, 0.22))
		draw_circle(q + Vector2(t * 0.12, -t * 0.4), t * 0.3, Color(0.22, 0.33, 0.17))
		draw_arc(q + Vector2(0, -t * 0.45), t * 0.45, 0.0, TAU, 12, TINTA, 1.0)
	draw_line(q + Vector2(0, t * 0.1), q + Vector2(0, t * 0.35), TINTA, 1.2)


func _desenhar_agua_e_caminhos(mundo: Mundo, esc: float) -> void:
	var todos: Array = []   # rios do mundo e os que correm dentro das regiões (em coordenadas da região)
	for r in mundo.terreno.rios:
		todos.append([r, Vector2.ZERO])
	for id in mundo.regioes:
		var area: Node3D = mundo.regioes[id]
		var ter = area.get("terreno")
		if ter is Terreno:
			for r in (ter as Terreno).rios:
				if r.get("agua", true):
					todos.append([r, Vector2(area.global_position.x, area.global_position.z)])
	for par in todos:
		var r: Dictionary = par[0]
		var desloc: Vector2 = par[1]
		var pts := PackedVector2Array()
		for p in r["pontos"]:
			pts.append(mundo_para_tela(p + desloc))
		var larg := maxf(2.0, float(r["largura"]) * esc)
		draw_polyline(pts, Color(0.2, 0.34, 0.44), larg + 2.5, true)
		draw_polyline(pts, Color(0.38, 0.58, 0.7), larg, true)
	for t in mundo.trilhas:
		_tracejado(_na_tela(t), Color(0.45, 0.3, 0.16), maxf(1.4, 1.6 * esc))
	for e in MundoDados.ESTRADAS:   # dentro de cada região o caminho segue até o centro (o traçado interno é da área)
		var curva: PackedVector2Array = mundo.estradas[e["id"]]
		for ponta in [["a", 0], ["b", curva.size() - 1]]:
			var reg: String = e[ponta[0]]
			if MundoDados.REGIOES.has(reg):
				var de := mundo_para_tela(curva[ponta[1]])
				var ate := mundo_para_tela(MundoDados.centro(reg))
				draw_line(de, de.lerp(ate, 0.82), TINTA, maxf(1.8, 5.0 * esc) + 2.2, true)
				draw_line(de, de.lerp(ate, 0.82), Color(0.72, 0.56, 0.34), maxf(1.8, 5.0 * esc), true)
	for e in MundoDados.ESTRADAS:
		var pts := _na_tela(mundo.estradas[e["id"]])
		var pedra: bool = e["id"] in ["imperial", "ferrogris"]
		var larg := maxf(2.2 if pedra else 1.8, (7.0 if pedra else 5.0) * esc)
		draw_polyline(pts, TINTA, larg + 2.2, true)
		draw_polyline(pts, Color(0.83, 0.79, 0.7) if pedra else Color(0.72, 0.56, 0.34), larg, true)


func _desenhar_serras(esc: float) -> void:
	var t0 := clampf(8.0 + esc * 14.0, 9.0, 34.0)
	for c in MundoDados.CRISTAS:
		if float(c["altura"]) < 10.0:
			continue
		var de: Vector2 = c["de"]
		var para: Vector2 = c["para"]
		var comp := de.distance_to(para)
		var dir := (para - de) / comp
		var lado := Vector2(-dir.y, dir.x)
		var passo := maxf(18.0, t0 * 0.9 / esc)
		var t := passo * 0.5
		while t < comp:
			var pt := de + dir * t
			var no_vao := false
			for v in c["vaos"]:
				no_vao = no_vao or pt.distance_to(v) < 30.0
			if not no_vao:
				var k := sin(t * 0.13 + de.x * 0.01)
				var q := mundo_para_tela(pt + lado * k * 6.0)
				var h := t0 * (0.8 + 0.35 * absf(sin(t * 0.21 + de.y)))
				var w := h * 0.85
				var topo := q + Vector2(w * 0.12 * k, -h)
				draw_colored_polygon(PackedVector2Array([q + Vector2(-w, 0), topo, q]), Color(0.78, 0.72, 0.6))   # lado da luz
				draw_colored_polygon(PackedVector2Array([q, topo, q + Vector2(w, 0)]), Color(0.52, 0.45, 0.36))   # lado da sombra
				draw_polyline(PackedVector2Array([q + Vector2(-w, 0), topo, q + Vector2(w, 0)]), TINTA, 1.3, true)
				for k2 in 3:   # hachuras de sombra
					var f := 0.25 + k2 * 0.22
					draw_line(topo.lerp(q + Vector2(w, 0), f), topo.lerp(q, f) + Vector2(w * 0.1, 0), Color(TINTA, 0.5), 1.0)
			t += passo


func _desenhar_povoados(mundo: Mundo, esc: float) -> void:
	var s := clampf(4.0 + esc * 4.0, 5.0, 11.0)
	for pid in mundo.povoados:
		var q := mundo_para_tela(mundo.povoados[pid]["centro"])
		if not _janela().grow(40).has_point(q):
			continue
		_casinha(q + Vector2(-s * 0.7, s * 0.2), s * 0.8)
		_casinha(q + Vector2(s * 0.6, 0), s)
		if zoom >= 1.6:
			_rotulo(FONTE_ITALICO, q + Vector2(s * 1.6, s * 0.4), String(mundo.povoados[pid].get("nome", "")), int(clampf(11.0 + zoom * 1.2, 12.0, 20.0)), TINTA, Color(PAPEL, 0.85))


func _casinha(q: Vector2, s: float) -> void:
	var corpo := Rect2(q + Vector2(-s * 0.5, -s * 0.45), Vector2(s, s * 0.6))
	draw_rect(corpo, Color(0.93, 0.87, 0.72))
	draw_rect(corpo, TINTA, false, 1.0)
	var telhado := PackedVector2Array([q + Vector2(-s * 0.65, -s * 0.45), q + Vector2(0, -s), q + Vector2(s * 0.65, -s * 0.45)])
	draw_colored_polygon(telhado, Color(0.62, 0.22, 0.14))
	draw_polyline(telhado + PackedVector2Array([telhado[0]]), TINTA, 1.0)


func _desenhar_barreiras(mundo: Mundo) -> void:
	for bid in mundo.barreiras:
		var bar: Barreira = mundo.barreiras[bid]
		if bar.aberta:
			continue
		var q := mundo_para_tela(Vector2(bar.global_position.x, bar.global_position.z))
		draw_circle(q, 9.0, Color(0.6, 0.12, 0.08))
		draw_arc(q, 9.0, 0.0, TAU, 20, TINTA, 1.5)
		draw_line(q + Vector2(-4, -4), q + Vector2(4, 4), Color(1, 0.9, 0.8), 2.0)
		draw_line(q + Vector2(4, -4), q + Vector2(-4, 4), Color(1, 0.9, 0.8), 2.0)


func _desenhar_regioes(esc: float) -> void:
	var tam := int(clampf(14.0 + zoom * 3.0, 16.0, 34.0))
	for id in MundoDados.REGIOES:
		var q := mundo_para_tela(MundoDados.centro(id))
		var livre: bool = liberadas.get(id, false)
		var nome := String(MundoDados.REGIOES[id]["nome"]).to_upper()
		if id == alvo:   # a missão está aqui: anel dourado pulsando
			var r := 22.0 + 60.0 * esc + 4.0 * sin(_t * 3.5)
			draw_arc(q, r, 0.0, TAU, 64, Color(OURO, 0.85), 3.0, true)
			draw_arc(q, r + 6.0, 0.0, TAU, 64, Color(OURO, 0.35), 2.0, true)
		var largura := FONTE_TITULO.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var cor := Color(0.18, 0.1, 0.05) if livre else Color(0.35, 0.3, 0.26)
		_rotulo(FONTE_TITULO, q - Vector2(largura / 2.0, -tam * 0.3), nome, tam, cor, Color(PAPEL, 0.9))
		if not livre:   # cadeado: trancada pela história
			var c := q + Vector2(largura / 2.0 + 14.0, -tam * 0.05)
			draw_rect(Rect2(c + Vector2(-6, -2), Vector2(12, 9)), Color(0.45, 0.32, 0.18))
			draw_arc(c + Vector2(0, -2), 4.0, PI, TAU, 10, Color(0.45, 0.32, 0.18), 2.0)


func _desenhar_marcas() -> void:
	if alvo != "":   # "!" dourado sobre a região da missão
		var q := mundo_para_tela(MundoDados.centro(alvo)) + Vector2(0, -60.0 - 3.0 * sin(_t * 3.0))
		draw_circle(q, 13.0, OURO)
		draw_arc(q, 13.0, 0.0, TAU, 24, TINTA, 2.0)
		draw_string(FONTE_TITULO, q + Vector2(-4, 8), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, TINTA)
	if marca != Vector2.INF:
		var q := mundo_para_tela(marca)
		draw_colored_polygon(PackedVector2Array([q, q + Vector2(-8, -16), q + Vector2(8, -16)]), Color(0.2, 0.45, 0.85))
		draw_circle(q + Vector2(0, -18), 8.0, Color(0.2, 0.45, 0.85))
		draw_circle(q + Vector2(0, -18), 3.0, Color(1, 1, 1))
	var jog := get_tree().get_first_node_in_group("jogador") as Node3D
	if jog:   # o Torin: seta clara de contorno escuro, apontando para onde ele olha
		var q := mundo_para_tela(Vector2(jog.global_position.x, jog.global_position.z))
		var f := Vector2(-sin(jog.global_rotation.y), -cos(jog.global_rotation.y))
		var r := Vector2(-f.y, f.x)
		var seta := PackedVector2Array([q + f * 15.0, q - f * 9.0 + r * 9.0, q - f * 4.0, q - f * 9.0 - r * 9.0])
		draw_circle(q, 18.0 + 2.0 * sin(_t * 4.0), Color(1, 1, 1, 0.18))
		draw_colored_polygon(seta, Color(1, 0.97, 0.9))
		draw_polyline(seta + PackedVector2Array([seta[0]]), TINTA, 2.0, true)


func _moldura(j: Rect2) -> void:
	draw_rect(j, TINTA, false, 4.0)
	draw_rect(j.grow(-8), Color(TINTA, 0.8), false, 1.5)
	for c in [j.position, Vector2(j.end.x, j.position.y), j.end, Vector2(j.position.x, j.end.y)]:   # cantoneiras
		var dentro: Vector2 = (j.get_center() - c).sign()
		var p: Vector2 = c + dentro * 8.0
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(dentro.x * 26, 0), p + dentro * 10.0, p + Vector2(0, dentro.y * 26)]), Color(0.45, 0.3, 0.14))
		draw_circle(p + dentro * 6.0, 4.0, OURO)


func _cartuchos(j: Rect2) -> void:
	var titulo := "REINO DE CINZAS"
	var tw := FONTE_TITULO.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var caixa := Rect2(j.position + Vector2(24, 22), Vector2(tw + 48, 54))
	draw_rect(caixa, Color(PAPEL.darkened(0.06), 0.96))
	draw_rect(caixa, TINTA, false, 2.0)
	draw_rect(caixa.grow(-4), Color(TINTA, 0.5), false, 1.0)
	draw_string(FONTE_TITULO, caixa.position + Vector2(24, 38), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, TINTA)
	if missao_texto != "":
		var texto := "Missão: " + missao_texto
		var mw := FONTE_ITALICO.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var m := Rect2(Vector2(j.end.x - mw - 72, j.position.y + 22), Vector2(mw + 48, 46))
		draw_rect(m, Color(PAPEL.darkened(0.06), 0.96))
		draw_rect(m, TINTA, false, 2.0)
		draw_circle(m.position + Vector2(20, 23), 9.0, OURO)
		draw_string(FONTE_TITULO, m.position + Vector2(16, 31), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TINTA)
		draw_string(FONTE_ITALICO, m.position + Vector2(36, 31), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, TINTA)
	var dica := "Roda: zoom   ·   Arrastar: mover   ·   C: voltar ao Torin   ·   Botão direito: marcar   ·   M: fechar"
	_texto_centro(FONTE_ITALICO, dica, Vector2(j.get_center().x, j.end.y - 18), 17, Color(TINTA, 0.85))


func _rosa_dos_ventos(c: Vector2, r: float) -> void:
	draw_circle(c, r * 0.55, Color(PAPEL.lightened(0.1), 0.8))
	draw_arc(c, r * 0.55, 0.0, TAU, 40, TINTA, 1.5)
	for i in 8:
		var a := -PI / 2.0 + i * PI / 4.0
		var comprido := r if i % 2 == 0 else r * 0.6
		var ponta := c + Vector2(cos(a), sin(a)) * comprido
		var esq := c + Vector2(cos(a - 0.35), sin(a - 0.35)) * r * 0.16
		var dir := c + Vector2(cos(a + 0.35), sin(a + 0.35)) * r * 0.16
		draw_colored_polygon(PackedVector2Array([c, esq, ponta]), Color(0.62, 0.2, 0.12) if i == 0 else TINTA)
		draw_colored_polygon(PackedVector2Array([c, ponta, dir]), PAPEL.lightened(0.15))
		draw_polyline(PackedVector2Array([esq, ponta, dir]), TINTA, 1.0)
	_texto_centro(FONTE_TITULO, "N", c + Vector2(0, -r - 8), 20, TINTA)


func _escala_grafica(j: Rect2, esc: float) -> void:
	var metros := 50
	while metros * esc < 70.0:
		metros *= 2
	var o := Vector2(j.position.x + 40, j.end.y - 52)
	var largura := metros * esc
	for i in 4:
		draw_rect(Rect2(o + Vector2(largura / 4.0 * i, 0), Vector2(largura / 4.0, 7)), TINTA if i % 2 == 0 else PAPEL.lightened(0.1))
	draw_rect(Rect2(o, Vector2(largura, 7)), TINTA, false, 1.0)
	draw_string(FONTE_ITALICO, o + Vector2(0, -6), "%d metros" % metros, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TINTA)


## Mouse sobre o nome de uma região ou povoado: mostra o nome e, se trancada, o que falta.
func _dica_do_mouse() -> void:
	var texto := ""
	for id in MundoDados.REGIOES:
		if mundo_para_tela(MundoDados.centro(id)).distance_to(_mouse) < 50.0:
			texto = String(MundoDados.REGIOES[id]["nome"]) + ("" if liberadas.get(id, false) else "\nTrancada: " + String(motivos.get(id, "")))
	if texto == "" and Mundo.instancia:
		for pid in Mundo.instancia.povoados:
			if mundo_para_tela(Mundo.instancia.povoados[pid]["centro"]).distance_to(_mouse) < 14.0:
				texto = String(Mundo.instancia.povoados[pid]["nome"])
	if texto == "":
		return
	var linhas := texto.split("\n")
	var largura := 0.0
	for l in linhas:
		largura = maxf(largura, FONTE_TEXTO.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	var caixa := Rect2(_mouse + Vector2(18, 12), Vector2(largura + 20, 24.0 * linhas.size() + 10))
	draw_rect(caixa, Color(0.15, 0.1, 0.06, 0.92))
	draw_rect(caixa, OURO, false, 1.5)
	for i in linhas.size():
		draw_string(FONTE_TEXTO, caixa.position + Vector2(10, 24 + i * 24), linhas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.92, 0.8) if i == 0 else Color(0.95, 0.7, 0.45))


# ---------------------------------------------------------------- ajudas de desenho

func _na_tela(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(mundo_para_tela(p))
	return out


func _tracejado(pts: PackedVector2Array, cor: Color, larg: float) -> void:
	for i in range(0, pts.size() - 1, 2):
		draw_line(pts[i], pts[i + 1], cor, larg, true)


func _rotulo(fonte: Font, pos: Vector2, texto: String, tamanho: int, cor: Color, contorno: Color) -> void:
	draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 6, contorno)
	draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func _texto_centro(fonte: Font, texto: String, c: Vector2, tamanho: int, cor: Color) -> void:
	var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	draw_string(fonte, c - Vector2(w / 2.0, -tamanho * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


## O desenho não tem recorte próprio: pinta a mesa por cima do que passou da folha.
func _cobrir_fora(j: Rect2, tela: Vector2) -> void:
	draw_rect(Rect2(0, 0, tela.x, j.position.y), MESA)
	draw_rect(Rect2(0, j.end.y, tela.x, tela.y - j.end.y), MESA)
	draw_rect(Rect2(0, 0, j.position.x, tela.y), MESA)
	draw_rect(Rect2(j.end.x, 0, tela.x - j.end.x, tela.y), MESA)
