class_name MapaDoMundo
extends Control
## Mapa do mundo (tecla M), desenhado por código a partir do próprio mundo:
##   relevo com sombra (montanha, vale, rio, costa, mata), estradas com largura e borda (a Estrada Imperial é de pedra,
##   as outras de terra, as trilhas tracejadas), rios na largura de verdade, povoados, barreiras, o Torin (seta) e a missão.
##   Zoom: roda do mouse ou + e -. Arrastar: botão esquerdo, ou WASD/setas. C centraliza no Torin. Botão direito marca um
##   ponto (de novo no mesmo lugar, apaga). Neblina por cima do que o Torin ainda não visitou.

## Onde cada missão acontece (para o anel dourado do mapa).
const REGIAO_DA_MISSAO := {
	"C1-M1": "refugio_do_pinhal", "C1-M2": "pomar_alto", "C1-M3": "refugio_do_pinhal", "C1-M4": "refugio_do_pinhal",
	"C2-M1": "bosque_velado", "C2-M2": "bosque_velado", "C2-M3": "bosque_velado", "C2-M4": "bosque_velado",
	"C3-M1": "acampamento_ruptura", "C3-M2": "fronteira_ferrogris", "C3-M3": "fronteira_ferrogris", "C3-M4": "fronteira_ferrogris",
	"C4-M1": "cratera_ignis", "C4-M2": "cratera_ignis", "C4-M3": "cratera_ignis", "C4-M4": "cratera_ignis",
	"C5-M1": "valdoria", "C5-M2": "castelo_imperial", "C5-M3": "castelo_imperial", "C5-M4": "castelo_imperial",
}
const COR_ACENTO := Color(0.95, 0.72, 0.2)
const COR_TINTA := Color(0.22, 0.14, 0.07)
const PASSO_RELEVO := 8.0          # metros por pixel da imagem do relevo
const PASSO_NEBLINA := 32.0        # metros por célula da neblina
const RAIO_VISTO := 90.0           # o que o Torin enxerga ao passar
const ZOOM_MIN := 1.0
const ZOOM_MAX := 8.0

var atual := ""
var alvo := ""                 # região da missão ativa
var liberadas: Dictionary = {}  # id -> true/false
var motivos: Dictionary = {}    # id -> texto de por que está trancada
var missao_texto := ""
var zoom := 1.0
var centro := Vector2.ZERO      # ponto do mundo no meio da janela do mapa
var marca := Vector2.INF        # ponto marcado pelo jogador
var _t := 0.0
var _relevo: ImageTexture
var _neblina_img: Image
var _neblina: ImageTexture
var _explorado := PackedByteArray()
var _arrastando := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false


func mostrar(dados: Dictionary) -> void:
	atual = dados.get("atual", "")
	alvo = dados.get("alvo", "")
	liberadas = dados.get("liberadas", {})
	motivos = dados.get("motivos", {})
	missao_texto = dados.get("missao", "")
	if _relevo == null:
		_desenhar_relevo()
	_atualizar_neblina()
	var jog := get_tree().get_first_node_in_group("jogador") as Node3D
	if jog:
		centro = Vector2(jog.global_position.x, jog.global_position.z)
	zoom = maxf(zoom, 2.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	queue_redraw()


func esconder() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrastando = false


func _process(delta: float) -> void:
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
	centro += mover * 600.0 / zoom * delta
	_limitar_centro()
	queue_redraw()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_em(1.2, evento.position)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_em(1.0 / 1.2, evento.position)
		elif evento.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = true
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			var p := tela_para_mundo(evento.position)
			marca = Vector2.INF if marca != Vector2.INF and marca.distance_to(p) < 30.0 / zoom * 4.0 else p
		accept_event()
	elif evento is InputEventMouseButton and not evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = false
	elif evento is InputEventMouseMotion and _arrastando:
		centro -= evento.relative / _escala()
		_limitar_centro()
		accept_event()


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


## O Torin passou por aqui: tira a neblina em volta (chamado pelo Jogo a cada meio segundo).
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
			if gx < 0 or gz < 0 or gx >= gw or gz >= gh:
				continue
			if Vector2(gx - cx, gz - cz).length() * PASSO_NEBLINA <= RAIO_VISTO:
				_explorado[gz * gw + gx] = 1


func explorado_texto() -> String:
	return Marshalls.raw_to_base64(_explorado.compress(FileAccess.COMPRESSION_DEFLATE)) + ":" + str(_explorado.size())


func definir_explorado(texto: String) -> void:
	var partes := texto.split(":")
	if partes.size() != 2:
		return
	_explorado = Marshalls.base64_to_raw(partes[0]).decompress(int(partes[1]), FileAccess.COMPRESSION_DEFLATE)


func tela_para_mundo(q: Vector2) -> Vector2:
	return centro + (q - _janela().get_center()) / _escala()


func mundo_para_tela(p: Vector2) -> Vector2:
	return _janela().get_center() + (p - centro) * _escala()


func _janela() -> Rect2:
	var tela := get_viewport_rect().size
	return Rect2(24, 70, tela.x * 0.68, tela.y - 94)


## Pixels por metro: zoom 1 mostra o mundo inteiro na janela.
func _escala() -> float:
	var lim := MundoDados.LIMITES
	var j := _janela()
	return minf(j.size.x / lim.size.x, j.size.y / lim.size.y) * zoom


func _zoom_em(fator: float, ponto_tela: Vector2) -> void:
	var antes := tela_para_mundo(ponto_tela)
	zoom = clampf(zoom * fator, ZOOM_MIN, ZOOM_MAX)
	centro += antes - tela_para_mundo(ponto_tela)
	_limitar_centro()


func _limitar_centro() -> void:
	var lim := MundoDados.LIMITES
	centro = centro.clamp(lim.position, lim.end)


## Imagem do relevo: o pergaminho com a mata e a costa (do mundo) escurecido pela sombra do terreno (luz do noroeste).
func _desenhar_relevo() -> void:
	var mundo := Mundo.instancia
	if mundo == null:
		return
	var lim := MundoDados.LIMITES
	var gw := int(lim.size.x / PASSO_RELEVO)
	var gh := int(lim.size.y / PASSO_RELEVO)
	var alt := PackedFloat32Array()
	alt.resize(gw * gh)
	for gz in gh:
		for gx in gw:
			alt[gz * gw + gx] = mundo.chao_em(lim.position.x + gx * PASSO_RELEVO, lim.position.y + gz * PASSO_RELEVO)
	var base: Image = mundo.mapa_floresta.get_image() if mundo.mapa_floresta else null
	var img := Image.create(gw, gh, false, Image.FORMAT_RGB8)
	for gz in gh:
		for gx in gw:
			var h := alt[gz * gw + gx]
			var hx := alt[gz * gw + mini(gx + 1, gw - 1)] - alt[gz * gw + maxi(gx - 1, 0)]
			var hz := alt[mini(gz + 1, gh - 1) * gw + gx] - alt[maxi(gz - 1, 0) * gw + gx]
			var sombra := clampf(1.0 - (hx + hz) * 0.06, 0.55, 1.3)
			var cor := Color(0.85, 0.77, 0.58)
			if base:
				cor = base.get_pixel(mini(int(gx * PASSO_RELEVO / 20.0), base.get_width() - 1), mini(int(gz * PASSO_RELEVO / 20.0), base.get_height() - 1))
			if h > 14.0:   # morro e serra: a cor vai para a pedra
				cor = cor.lerp(Color(0.62, 0.57, 0.5), clampf((h - 14.0) / 25.0, 0.0, 0.8))
			img.set_pixel(gx, gz, (cor * sombra).clamp())
	_relevo = ImageTexture.create_from_image(img)


func _atualizar_neblina() -> void:
	var lim := MundoDados.LIMITES
	var gw := int(ceil(lim.size.x / PASSO_NEBLINA))
	var gh := int(ceil(lim.size.y / PASSO_NEBLINA))
	if _explorado.size() != gw * gh:
		_explorado.resize(gw * gh)
	if _neblina_img == null:
		_neblina_img = Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	for gz in gh:
		for gx in gw:
			_neblina_img.set_pixel(gx, gz, Color(0.08, 0.06, 0.05, 0.0 if _explorado[gz * gw + gx] == 1 else 0.55))
	if _neblina == null:
		_neblina = ImageTexture.create_from_image(_neblina_img)
	else:
		_neblina.update(_neblina_img)


func _draw() -> void:
	var tela := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.07, 0.05, 0.04, 1.0))   # cobre a tela toda (some vida, rastreador e dicas)
	var fonte := ThemeDB.fallback_font
	var mundo := Mundo.instancia
	if mundo == null:
		return
	var j := _janela()
	var esc := _escala()
	var lim := MundoDados.LIMITES
	var canto := mundo_para_tela(lim.position)
	var tam := lim.size * esc
	draw_rect(j, Color(0.3, 0.42, 0.5))   # mar fora do mundo
	if _relevo:
		draw_texture_rect(_relevo, Rect2(canto, tam), false)
	# rios na largura de verdade (mínimo 2 px)
	for r in mundo.terreno.rios:
		var pts := _pontos_na_tela(r["pontos"])
		var larg := maxf(2.0, float(r["largura"]) * esc)
		draw_polyline(pts, Color(0.14, 0.3, 0.42), larg + 2.0, true)
		draw_polyline(pts, Color(0.32, 0.55, 0.72), larg, true)
	# estradas: trilhas tracejadas, terra com borda, a imperial de pedra mais larga
	for t in mundo.trilhas:
		_tracejado(_pontos_na_tela(t), COR_TINTA, maxf(1.5, 1.5 * esc))
	for e in MundoDados.ESTRADAS:
		var pts := _pontos_na_tela(mundo.estradas[e["id"]])
		var imperial: bool = e["id"] == "imperial" or e["id"] == "ferrogris"
		var larg := maxf(3.0 if imperial else 2.5, (8.0 if imperial else 6.0) * esc)
		draw_polyline(pts, COR_TINTA, larg + 2.5, true)
		draw_polyline(pts, Color(0.86, 0.83, 0.76) if imperial else Color(0.78, 0.62, 0.38), larg, true)
	# serras
	for c in MundoDados.CRISTAS:
		var de: Vector2 = c["de"]
		var para: Vector2 = c["para"]
		var comp := de.distance_to(para)
		var dir := (para - de) / comp
		var t := 12.0
		while t < comp:
			var pt := de + dir * t
			var no_vao := false
			for v in c["vaos"]:
				if pt.distance_to(v) < 14.0:
					no_vao = true
			if not no_vao:
				var q := mundo_para_tela(pt)
				var h := (7.0 + 4.0 * absf(sin(t * 0.37 + de.x))) * clampf(zoom * 0.6, 0.8, 2.5)
				var w := h * 0.9
				draw_colored_polygon(PackedVector2Array([q + Vector2(-w, 2), q + Vector2(0, -h), q + Vector2(w, 2)]), Color(0.7, 0.64, 0.56))
				draw_polyline(PackedVector2Array([q + Vector2(-w, 2), q + Vector2(0, -h), q + Vector2(w, 2)]), COR_TINTA, 1.2)
			t += 26.0
	# povoados (nome a partir de um zoom médio, para não poluir)
	for pid in mundo.povoados:
		var q := mundo_para_tela(mundo.povoados[pid]["centro"])
		var raio := clampf(float(mundo.povoados[pid]["raio"]) * esc * 0.35, 3.0, 8.0)
		draw_rect(Rect2(q - Vector2(raio, raio), Vector2(raio, raio) * 2.0), Color(0.62, 0.24, 0.14))
		draw_rect(Rect2(q - Vector2(raio, raio), Vector2(raio, raio) * 2.0), COR_TINTA, false, 1.0)
		if zoom >= 1.8:
			_rotulo(fonte, q + Vector2(raio + 4.0, 4.0), String(mundo.povoados[pid].get("nome", "")), 13, Color(0.15, 0.09, 0.05), Color(0.95, 0.9, 0.78))
	# barreiras: vermelhas fechadas, verdes abertas
	for bid in mundo.barreiras:
		var bar: Barreira = mundo.barreiras[bid]
		var q := mundo_para_tela(Vector2(bar.global_position.x, bar.global_position.z))
		draw_rect(Rect2(q - Vector2(7, 3), Vector2(14, 6)), Color(0.4, 0.85, 0.4) if bar.aberta else Color(0.9, 0.25, 0.2))
		draw_rect(Rect2(q - Vector2(7, 3), Vector2(14, 6)), COR_TINTA, false, 1.0)
	# regiões: nome grande no centro; trancada fica apagada; a da missão pulsa
	for id in MundoDados.REGIOES:
		var q := mundo_para_tela(MundoDados.centro(id))
		var livre: bool = liberadas.get(id, false)
		if id == alvo:
			draw_arc(q, 18.0 + 3.0 * sin(_t * 4.0) + 30.0 * esc, 0.0, TAU, 48, COR_ACENTO, 3.0)
		var nome: String = MundoDados.REGIOES[id]["nome"]
		var tam_fonte := int(clampf(10.0 + zoom * 3.0, 12.0, 22.0))   # de longe, letra menor (os nomes não se atropelam)
		_rotulo(fonte, q - Vector2(fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fonte).x / 2.0, 0.0), nome, tam_fonte, Color(0.98, 0.93, 0.8) if livre else Color(0.6, 0.56, 0.5), Color(0.12, 0.08, 0.04))
	if _neblina:
		draw_texture_rect(_neblina, Rect2(canto, tam), false)
	if marca != Vector2.INF:
		var q := mundo_para_tela(marca)
		draw_circle(q, 7.0, Color(0.2, 0.6, 1.0))
		draw_arc(q, 9.0, 0.0, TAU, 24, Color(1, 1, 1), 2.0)
	var jog := get_tree().get_first_node_in_group("jogador") as Node3D
	if jog:   # o Torin: seta branca apontando para onde ele olha
		var q := mundo_para_tela(Vector2(jog.global_position.x, jog.global_position.z))
		var f := Vector2(-sin(jog.global_rotation.y), -cos(jog.global_rotation.y))
		var r := Vector2(-f.y, f.x)
		var seta := PackedVector2Array([q + f * 12.0, q - f * 7.0 + r * 7.0, q - f * 3.0, q - f * 7.0 - r * 7.0])
		draw_colored_polygon(seta, Color(1, 1, 1))
		draw_polyline(seta + PackedVector2Array([seta[0]]), Color(0, 0, 0), 1.5)
	# moldura e escala
	_cobrir_fora(j, tela)
	draw_rect(j, COR_TINTA.lightened(0.2), false, 3.0)
	var cem := 100.0 * esc
	var metros := 100
	while cem < 60.0:
		cem *= 5.0
		metros *= 5
	draw_line(Vector2(j.position.x + 16, j.end.y - 16), Vector2(j.position.x + 16 + cem, j.end.y - 16), Color(1, 1, 1), 3.0)
	draw_string(fonte, Vector2(j.position.x + 16, j.end.y - 24), "%d m" % metros, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1))
	draw_string(fonte, Vector2(j.end.x - 30, j.position.y + 30), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1))
	_coluna(fonte, tela, j)


## A coluna da direita: regiões, o que falta para abrir cada uma, a missão e a legenda.
func _coluna(fonte: Font, tela: Vector2, j: Rect2) -> void:
	var x := j.end.x + 24.0
	var larg := tela.x - x - 20.0
	var y := 100.0
	draw_string(fonte, Vector2(x, y), "Regiões", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, COR_ACENTO)
	for id in MundoDados.REGIOES:
		y += 22.0
		var livre: bool = liberadas.get(id, false)
		draw_rect(Rect2(x, y - 12.0, 10, 10), Color(0.35, 0.65, 0.35) if livre else Color(0.35, 0.33, 0.32))
		var txt: String = MundoDados.REGIOES[id]["nome"]
		draw_string(fonte, Vector2(x + 16, y), txt + ("  (aqui)" if id == atual else ""), HORIZONTAL_ALIGNMENT_LEFT, larg - 16.0, 15, Color(0.95, 0.92, 0.85) if livre else Color(0.6, 0.55, 0.5))
		if motivos.has(id):
			y += 17.0
			draw_string(fonte, Vector2(x + 16, y), motivos[id], HORIZONTAL_ALIGNMENT_LEFT, larg - 16.0, 12, Color(0.7, 0.62, 0.5))
	y += 34.0
	if missao_texto != "":
		draw_multiline_string(fonte, Vector2(x, y), "Missão: " + missao_texto, HORIZONTAL_ALIGNMENT_LEFT, larg, 16, 3, COR_ACENTO)
		y += 50.0
	var legenda := [
		[Color(0.86, 0.83, 0.76), "Estrada Imperial (pedra)"], [Color(0.78, 0.62, 0.38), "Estrada de terra"],
		[COR_TINTA, "Trilha (tracejada)"], [Color(0.32, 0.55, 0.72), "Rio"], [Color(0.62, 0.24, 0.14), "Povoado"],
		[Color(0.9, 0.25, 0.2), "Barreira fechada (verde: aberta)"], [Color(0.2, 0.6, 1.0), "Sua marca"],
	]
	for l in legenda:
		draw_rect(Rect2(x, y - 9.0, 22, 7), l[0])
		draw_string(fonte, Vector2(x + 30, y), l[1], HORIZONTAL_ALIGNMENT_LEFT, larg - 30.0, 13, Color(0.8, 0.8, 0.8))
		y += 20.0


func _pontos_na_tela(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(mundo_para_tela(p))
	return out


func _tracejado(pts: PackedVector2Array, cor: Color, larg: float) -> void:
	for i in range(0, pts.size() - 1, 2):
		draw_line(pts[i], pts[i + 1], cor, larg, true)


func _rotulo(fonte: Font, pos: Vector2, texto: String, tamanho: int, cor: Color, contorno: Color) -> void:
	draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 4, contorno)
	draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


## Pinta por cima o que passou da janela do mapa (o desenho não tem recorte próprio).
func _cobrir_fora(j: Rect2, tela: Vector2) -> void:
	var fundo := Color(0.07, 0.05, 0.04, 1.0)
	draw_rect(Rect2(0, 0, tela.x, j.position.y - 6), fundo)
	draw_string(ThemeDB.fallback_font, Vector2(28, 50), "MAPA DO MUNDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, COR_ACENTO)
	draw_string(ThemeDB.fallback_font, Vector2(300, 50), "roda/+ - zoom    arrastar/WASD mover    C centraliza    botão direito marca    M fecha", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.8, 0.8, 0.8))
	draw_rect(Rect2(0, j.end.y + 2, tela.x, tela.y - j.end.y), fundo)
	draw_rect(Rect2(0, 0, j.position.x - 2, tela.y), fundo)
	draw_rect(Rect2(j.end.x + 2, 0, tela.x - j.end.x, tela.y), fundo)
