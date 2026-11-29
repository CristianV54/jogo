class_name Menus
extends CanvasLayer
## Menus do jogo, desenhados por código como o resto da interface (funcionais, sem arte final):
##   principal (Continuar, Novo jogo, Opções, Sair), pausa (Esc: Voltar, Salvar, Opções, Menu principal, Sair),
##   opções (volume, sensibilidade do mouse, tela cheia; guardadas em user://opcoes.cfg),
##   tela de carregamento e tela de morte.
## Funciona com o jogo pausado (process_mode ALWAYS). Avisa o Jogo só por sinais.

signal novo_jogo
signal continuar
signal salvar
signal voltar_ao_menu
signal opcoes_mudaram(opcoes: Dictionary)

const ARQUIVO_OPCOES := "user://opcoes.cfg"
const COR_FUNDO := Color(0.04, 0.035, 0.03, 0.86)
const COR_TITULO := Color(0.95, 0.78, 0.45)

var aberto := ""                 # "", "principal", "pausa", "opcoes", "carregando", "morte"
var opcoes := {"volume": 0.8, "sensibilidade": 0.003, "tela_cheia": false}
var _tela: Control
var _de_onde := ""               # opções abertas a partir do menu principal ou da pausa
var _pronto := false             # mundo construído: os botões do menu principal funcionam
var _tem_salvamento := false
var _aviso: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ler_opcoes()


func mostrar_principal(tem_salvamento: bool, pronto: bool) -> void:
	_tem_salvamento = tem_salvamento
	_pronto = pronto
	_abrir("principal")
	var caixa := _caixa(Vector2(420, 420))
	_titulo(caixa, "Reino de Cinzas", 54)
	_texto(caixa, "Sangue e Escamas", 22, COR_TITULO.darkened(0.25))
	_espaco(caixa, 18)
	if not pronto:
		_aviso = _texto(caixa, "Preparando o mundo...", 18, Color(0.8, 0.8, 0.8))
		return
	var b_cont := _botao(caixa, "Continuar", func() -> void: _fechar(); continuar.emit())
	b_cont.disabled = not tem_salvamento
	var b_novo := _botao(caixa, "Novo jogo", func() -> void: _fechar(); novo_jogo.emit())
	_botao(caixa, "Opções", func() -> void: _mostrar_opcoes("principal"))
	_botao(caixa, "Sair", func() -> void: get_tree().quit())
	(b_cont if tem_salvamento else b_novo).grab_focus.call_deferred()


func mostrar_pausa() -> void:
	_abrir("pausa")
	get_tree().paused = true
	var caixa := _caixa(Vector2(380, 400))
	_titulo(caixa, "Pausa", 40)
	_espaco(caixa, 10)
	var b := _botao(caixa, "Voltar ao jogo", fechar_pausa)
	_botao(caixa, "Salvar", func() -> void:
		salvar.emit()
		_aviso.text = "Jogo salvo.")
	_botao(caixa, "Opções", func() -> void: _mostrar_opcoes("pausa"))
	_botao(caixa, "Menu principal", func() -> void:
		_fechar()
		get_tree().paused = false
		voltar_ao_menu.emit())
	_botao(caixa, "Sair do jogo", func() -> void: get_tree().quit())
	_aviso = _texto(caixa, "", 16, Color(0.7, 0.9, 0.6))
	b.grab_focus.call_deferred()


func fechar_pausa() -> void:
	_fechar()
	get_tree().paused = false


func mostrar_carregando(texto := "Carregando o jogo salvo...") -> void:
	_abrir("carregando")
	var caixa := _caixa(Vector2(520, 160))
	_titulo(caixa, texto, 28)


func mostrar_morte() -> void:
	_abrir("morte")
	var caixa := _caixa(Vector2(560, 200), Color(0.15, 0.0, 0.0, 0.7))
	_titulo(caixa, "Torin caiu...", 46)
	_texto(caixa, "Voltando ao último ponto seguro", 20, Color(0.9, 0.85, 0.8))


func esconder() -> void:
	_fechar()


func _mostrar_opcoes(de_onde: String) -> void:
	_de_onde = de_onde
	_abrir("opcoes")
	var caixa := _caixa(Vector2(460, 420))
	_titulo(caixa, "Opções", 40)
	_texto(caixa, "Volume", 18, Color.WHITE)
	var vol := _deslizante(caixa, 0.0, 1.0, float(opcoes["volume"]))
	vol.value_changed.connect(func(v: float) -> void: _mudar("volume", v))
	_texto(caixa, "Sensibilidade do mouse", 18, Color.WHITE)
	var sens := _deslizante(caixa, 0.001, 0.008, float(opcoes["sensibilidade"]))
	sens.value_changed.connect(func(v: float) -> void: _mudar("sensibilidade", v))
	var cheia := CheckButton.new()
	cheia.text = "Tela cheia"
	cheia.button_pressed = bool(opcoes["tela_cheia"])
	cheia.toggled.connect(func(v: bool) -> void: _mudar("tela_cheia", v))
	caixa.add_child(cheia)
	_espaco(caixa, 10)
	var b := _botao(caixa, "Voltar", func() -> void:
		if _de_onde == "pausa":
			mostrar_pausa()
		else:
			mostrar_principal(_tem_salvamento, _pronto))
	b.grab_focus.call_deferred()


func _mudar(chave: String, valor: Variant) -> void:
	opcoes[chave] = valor
	aplicar_opcoes()
	var cfg := ConfigFile.new()
	for k in opcoes:
		cfg.set_value("opcoes", k, opcoes[k])
	cfg.save(ARQUIVO_OPCOES)


func aplicar_opcoes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(opcoes["volume"]))))
	if DisplayServer.get_name() != "headless":
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(opcoes["tela_cheia"]) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo:
			DisplayServer.window_set_mode(modo)
	opcoes_mudaram.emit(opcoes)


func _ler_opcoes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO_OPCOES) == OK:
		for k in opcoes:
			opcoes[k] = cfg.get_value("opcoes", k, opcoes[k])


# ---------------------------------------------------------------- peças da tela

func _abrir(nome: String) -> void:
	_fechar()
	aberto = nome
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55) if nome != "principal" else Color(0.06, 0.05, 0.04, 0.92)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.add_child(fundo)


func _fechar() -> void:
	if _tela and is_instance_valid(_tela):
		_tela.queue_free()
	_tela = null
	aberto = ""


func _caixa(tamanho: Vector2, cor := COR_FUNDO) -> VBoxContainer:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = COR_TITULO.darkened(0.4)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(24)
	painel.add_theme_stylebox_override("panel", estilo)
	painel.custom_minimum_size = tamanho
	painel.set_anchors_preset(Control.PRESET_CENTER)
	painel.position = -tamanho / 2.0
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_tela.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	painel.add_child(v)
	return v


func _titulo(caixa: VBoxContainer, texto: String, tamanho: int) -> Label:
	return _texto(caixa, texto, tamanho, COR_TITULO)


func _texto(caixa: VBoxContainer, texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	caixa.add_child(l)
	return l


func _botao(caixa: VBoxContainer, texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(acao)
	caixa.add_child(b)
	return b


func _deslizante(caixa: VBoxContainer, minimo: float, maximo: float, valor: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = (maximo - minimo) / 100.0
	s.value = valor
	s.custom_minimum_size = Vector2(0, 28)
	caixa.add_child(s)
	return s


func _espaco(caixa: VBoxContainer, altura: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, altura)
	caixa.add_child(c)
