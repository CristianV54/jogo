class_name Sons
extends Node
## Efeitos sonoros e música (arquivos CC0 em assets/audio/, ver LICENCAS.md).
## Cada efeito tem variações: "golpe" sorteia entre golpe_1..golpe_6, com tom levemente diferente a cada vez.
## Quem faz barulho avisa por sinal; o Jogo liga os sinais aqui. Inimigos que nascem depois são ligados sozinhos
## (node_added). A música troca com o lugar: exploração, vila ou chefe, com transição suave.

const PASTA_EFEITOS := "res://assets/audio/efeitos/"
const MUSICAS := {
	"exploracao": "res://assets/audio/musica/exploracao_the_bards_tale.mp3",
	"vila": "res://assets/audio/musica/vila_the_old_tower_inn.mp3",
	"chefe": "res://assets/audio/musica/chefe_battle_theme_a.mp3",
}
const VOLUME_MUSICA := -12.0
const FERAS := ["lobo", "javali", "urso", "cao_guerra", "filhote_de_asa"]

var _efeitos := {}                      # "golpe" -> [AudioStream, ...]
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _musica: Array[AudioStreamPlayer] = []
var _faixa := ""
var _proximo := 0


func _ready() -> void:
	for arquivo in ResourceLoader.list_directory(PASTA_EFEITOS):
		if arquivo.ends_with("/") or not (arquivo.ends_with(".wav") or arquivo.ends_with(".ogg") or arquivo.ends_with(".mp3")):
			continue
		var base := arquivo.get_basename()
		var partes := base.split("_")
		var chave := "_".join(partes.slice(0, partes.size() - 1)) if partes.size() > 1 and partes[-1].is_valid_int() else base
		if not _efeitos.has(chave):
			_efeitos[chave] = []
		(_efeitos[chave] as Array).append(load(PASTA_EFEITOS + arquivo))
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 60.0
		add_child(p)
		_pool3d.append(p)
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool2d.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_musica.append(m)
	get_tree().node_added.connect(_ao_entrar_no)


func tem(nome: String) -> bool:
	return _efeitos.has(nome)


## Toca um efeito. Com `onde`, o som sai daquele ponto do mundo (mais baixo de longe); sem, sai direto (interface).
func tocar(nome: String, onde: Node3D = null, volume_db := 0.0) -> void:
	var lista: Array = _efeitos.get(nome, [])
	if lista.is_empty():
		return
	var stream: AudioStream = lista[randi() % lista.size()]
	if onde != null and onde.is_inside_tree():
		var p := _pool3d[_proximo % _pool3d.size()]
		_proximo += 1
		p.stream = stream
		p.volume_db = volume_db
		p.pitch_scale = randf_range(0.92, 1.08)
		p.global_position = onde.global_position + Vector3(0.0, 1.0, 0.0)
		p.play()
	else:
		for p in _pool2d:
			if not p.playing:
				p.stream = stream
				p.volume_db = volume_db
				p.play()
				return


## Troca a música ("exploracao", "vila", "chefe") com 2 s de transição.
func musica(faixa: String) -> void:
	if faixa == _faixa or not MUSICAS.has(faixa):
		return
	_faixa = faixa
	var sai := _musica[0] if _musica[0].playing and _musica[0].volume_db > -40.0 else _musica[1]
	var entra := _musica[1] if sai == _musica[0] else _musica[0]
	var stream: AudioStream = load(MUSICAS[faixa])
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	entra.stream = stream
	entra.volume_db = -40.0
	entra.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(entra, "volume_db", VOLUME_MUSICA, 2.0)
	tw.tween_property(sai, "volume_db", -80.0, 2.0)
	tw.chain().tween_callback(sai.stop)


## Liga o Torin (golpe, acerto, bloqueio, passo, rolamento, item).
func ligar_jogador(j: Jogador) -> void:
	j.golpe_iniciado.connect(func(tipo: String) -> void: tocar("golpe_pesado" if tipo == "forte" else "golpe", j, -2.0))
	j.acertou.connect(func(forte: bool) -> void: tocar("acerto", j, 2.0 if forte else 0.0))
	j.bloqueou.connect(func() -> void: tocar("bloqueio", j))
	j.passo.connect(func() -> void: tocar("passo", j, -14.0))
	j.rolou.connect(func() -> void: tocar("rolamento", j, -6.0))
	j.item_coletado.connect(func(_i: String, _q: int, _inv: Dictionary) -> void: tocar("item", j, -6.0))


func _ao_entrar_no(no: Node) -> void:
	var ini := no as Inimigo
	if ini == null:
		return
	ini.atacou.connect(func(e: Inimigo) -> void:
		if e.chefe:
			tocar("chefe_rugido", e, 2.0)
		elif e.especie in FERAS:
			tocar("mordida", e)
		else:
			tocar("golpe", e, -3.0))
	ini.morreu.connect(func(e: Inimigo) -> void:
		if e.chefe:
			tocar("chefe_rugido", e, 4.0)
		elif e.especie == "lobo":
			tocar("uivo", e, -4.0)
		elif not e.especie in FERAS:
			tocar("inimigo_grito", e, -4.0))
