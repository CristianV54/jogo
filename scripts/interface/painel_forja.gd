class_name PainelForja
extends Control
## Janela da forja da Brenn (E na bigorna): cada receita com o custo (quanto tem / quanto precisa) e o botão Forjar.
## Quem forja de verdade é o Jogo (sinal `forjar_pedido`); o painel só mostra e pede.

signal forjar_pedido(id: String)
signal fechar_pedido

const COR_FUNDO := Color(0.07, 0.06, 0.05, 0.95)
const COR_TITULO := Color(0.95, 0.72, 0.3)

var _lista: VBoxContainer
var _aviso: Label


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_FUNDO
	estilo.border_color = COR_TITULO.darkened(0.4)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(20)
	painel.add_theme_stylebox_override("panel", estilo)
	painel.position = Vector2(240, 70)
	painel.custom_minimum_size = Vector2(800, 560)
	add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	painel.add_child(v)
	var titulo := Label.new()
	titulo.text = "Forja da Brenn"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", COR_TITULO)
	v.add_child(titulo)
	var sub := Label.new()
	sub.text = "\"Me traga o material que eu faço o resto.\"   Cada peça se forja uma vez."
	sub.add_theme_color_override("font_color", Color(0.8, 0.75, 0.68))
	v.add_child(sub)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 6)
	v.add_child(_lista)
	_aviso = Label.new()
	_aviso.add_theme_color_override("font_color", Color(0.7, 0.9, 0.6))
	v.add_child(_aviso)
	var fechar := Button.new()
	fechar.text = "Fechar (Esc)"
	fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	v.add_child(fechar)


func mostrar(jog: Jogador, aviso := "") -> void:
	for c in _lista.get_children():
		c.queue_free()
	for id in Forja.RECEITAS:
		var r: Dictionary = Forja.RECEITAS[id]
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nome := Label.new()
		nome.text = r["nome"] + ("   (já forjado)" if Forja.feita(jog, id) else "")
		nome.add_theme_font_size_override("font_size", 19)
		nome.add_theme_color_override("font_color", Color(0.6, 0.6, 0.55) if Forja.feita(jog, id) else Color(0.96, 0.92, 0.84))
		textos.add_child(nome)
		var desc := Label.new()
		var partes: Array[String] = []
		for item in r["custo"]:
			partes.append("%s %d/%d" % [Itens.nome(item), int(jog.inventario.get(item, 0)), int(r["custo"][item])])
		desc.text = r["descricao"] + "\nPrecisa: " + ", ".join(partes)
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
		textos.add_child(desc)
		linha.add_child(textos)
		var b := Button.new()
		b.text = "Forjar"
		b.custom_minimum_size = Vector2(110, 40)
		b.disabled = not Forja.pode(jog, id)
		b.pressed.connect(func() -> void: forjar_pedido.emit(id))
		linha.add_child(b)
		_lista.add_child(linha)
	_aviso.text = aviso
	visible = true
