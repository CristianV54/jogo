class_name Fagulha
extends Node3D
## Fagulha acompanha o alvo: parado perto, andando a distância média, correndo quando longe.
## Tecla F alterna o voo (sobe e paira em cima do alvo). O modelo olha para +Z (medido com a cabeça e a pélvis).

@export var alvo: Node3D
@export var distancia_parar := 8.0
@export var distancia_correr := 18.0
@export var velocidade_andando := 5.0
@export var velocidade_correndo := 10.0
@export var velocidade_voo := 9.0
@export var altura_voo := 8.0
@export var velocidade_subida := 5.0
@export var giro := 6.0

## As três fases do Fagulha (cada uma muda tamanho, cor, voo, ataque e se pode ser montado):
##   1 ferido    (após o resgate, C1-M4): segue no chão, não voa, morde de leve o que chega perto
##   2 jovem     (após a queda do Primeiro Obelisco, C2-M3): plana a 3 m por alguns segundos, morde mais forte
##   3 alado     (após a Fortaleza de Ferrogris, C3-M4): voo livre, pode ser montado, cospe fogo
const ESCALA_DA_FASE := {1: 0.7, 2: 1.0, 3: 1.5}   # fase 3: ~11 m de comprimento e ~16 m de asa (dá para montar de verdade)
const COR_DA_FASE := {1: Color(0.62, 0.56, 0.56), 2: Color(0.84, 0.78, 0.78), 3: Color(1, 1, 1)}   # as marcas do Ferro Negro vão sumindo
const DANO_DA_FASE := {1: 4, 2: 9, 3: 16}
const ALCANCE_DA_FASE := {1: 3.0, 2: 4.5, 3: 9.0}
const INTERVALO_DA_FASE := {1: 2.2, 2: 1.8, 3: 4.0}
const ALTURA_PLANADO := 3.0
const TEMPO_PLANADO := 6.0
const RECARGA_PLANADO := 4.0
## A animação Fly do modelo deixa o tronco ~35° empinado (pose de pairar). Em voo para a frente o corpo deita até ficar
## na horizontal, girando em volta da barriga (onde vai a sela); parado no ar continua quase em pé, pairando.
const DEITAR_NO_VOO := 0.5           # radianos de inclinação para a frente na velocidade de cruzeiro
const PIVO_DO_VOO := Vector3(0.0, 4.2, -0.4)   # barriga na pose Fly, no espaço do modelo (sem escala)

var fase := 3   # o Jogo põe 1 depois do resgate; fora do jogo (cenas de teste) vale a fase completa
var modo_voo := false
var _t_ataque := 0.0
var _t_planado := 0.0
var _t_recarga := 0.0
var _materiais_base: Array = []   # [MeshInstance3D, índice da superfície, material original]
var montaria: Montaria
var corpo: AnimatableBody3D            # tronco sólido (as asas não bloqueiam); some enquanto está montada
var animacao_atual := ""
var _deitado := 0.0
var _rabo: RaboNoVoo
var _pos_antes := Vector3.ZERO

@onready var _modelo: Node3D = $Modelo
var _anim: AnimationPlayer


func _ready() -> void:
	_anim = _modelo.find_child("AnimationPlayer", true, false)
	var esqueleto := _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto:
		_rabo = RaboNoVoo.new()
		_rabo.influence = 0.0
		esqueleto.add_child(_rabo)
	montaria = Montaria.new()
	montaria.nome = "Fagulha"
	montaria.osso_assento = "paunch"
	montaria.elevacao = 0.3
	montaria.voa = true
	montaria.persistente = true
	montaria.velocidade_andando = 6.0
	montaria.velocidade_correndo = 12.0
	montaria.velocidade_voo = 16.0
	montaria.velocidade_voo_rapido = 28.0
	montaria.camera_altura = 4.5
	montaria.camera_distancia = 15.0
	add_child(montaria)
	corpo = Solidos.corpo_movel(self, AABB(Vector3(-0.8, 0.0, -2.8), Vector3(1.6, 1.9, 4.6)))
	for mi in _modelo.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var mat := (mi as MeshInstance3D).get_active_material(i)
			if mat is StandardMaterial3D:
				_materiais_base.append([mi, i, mat])
	definir_fase(fase)
	_tocar("Idle")


## Muda de fase: tamanho, cor e se pode ser montada (só na fase 3). `cena` mostra a fala da transformação.
func definir_fase(nova: int, cena := false) -> void:
	fase = clampi(nova, 1, 3)
	var e: float = ESCALA_DA_FASE[fase]
	if _modelo:
		_modelo.scale = Vector3.ONE * e
	if corpo:
		corpo.scale = Vector3.ONE * e   # o tronco sólido cresce junto
	var tinta: Color = COR_DA_FASE[fase]
	for item in _materiais_base:
		var d := (item[2] as StandardMaterial3D).duplicate() as StandardMaterial3D
		d.albedo_color = (item[2] as StandardMaterial3D).albedo_color * tinta
		(item[0] as MeshInstance3D).set_surface_override_material(item[1], d)
	if montaria:
		var jogo := get_tree().get_first_node_in_group("jogo") if is_inside_tree() else null
		montaria.ativa = fase >= 3 and (jogo == null or bool(jogo.get("fagulha_livre")))
	if fase < 2:
		modo_voo = false
	if cena and is_inside_tree():
		var jogo2 := get_tree().get_first_node_in_group("jogo")
		if jogo2:
			jogo2.cena_dialogo(_FALAS_DA_FASE[fase])


const _FALAS_DA_FASE := {
	1: [["Narrador", "Fagulha ergue a cabeça. Ainda manca, e as marcas do Ferro Negro riscam as escamas, mas já segue você."]],
	2: [["Narrador", "O obelisco desaba e Fagulha estremece. As marcas do Ferro Negro começam a clarear nas escamas."], ["Narrador", "As asas se abrem pela primeira vez, ainda trêmulas. Ele já consegue planar alguns metros. Aperte F para planar."]],
	3: [["Narrador", "Fagulha abre as asas inteiras e ruge. Os cativos de Ferrogris olham para o céu, e as últimas marcas desaparecem."], ["Narrador", "Agora ele voa livre, cospe fogo e carrega você nas costas. Aperte E perto dele para montar."]],
}


func _unhandled_key_input(evento: InputEvent) -> void:
	if montaria.montada:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_F:
		if fase < 2:
			var hud = get_tree().get_first_node_in_group("jogo").get("hud") if get_tree().get_first_node_in_group("jogo") else null
			if hud:
				hud.mensagem("Fagulha ainda está ferido demais para voar.", 2.5)
			return
		if fase == 2 and not modo_voo and _t_recarga > 0.0:
			return   # descansando: ainda não planou de novo
		modo_voo = not modo_voo
		_t_planado = 0.0


func _process(delta: float) -> void:
	var v := (global_position - _pos_antes) / maxf(delta, 0.001)   # vale montada (quem move é o Torin) e sozinha
	_pos_antes = global_position
	var alvo := 0.0
	if _anim and _anim.current_animation == "Fly":
		alvo = DEITAR_NO_VOO * clampf(Vector2(v.x, v.z).length() / velocidade_voo, 0.35, 1.0)
	_deitado = lerpf(_deitado, alvo, clampf(3.0 * delta, 0.0, 1.0))
	if _rabo:
		_rabo.influence = clampf(_deitado / DEITAR_NO_VOO, 0.0, 1.0)
	var e: float = ESCALA_DA_FASE[fase]
	var giro := Basis(Vector3.RIGHT, _deitado)
	_modelo.transform = Transform3D(giro.scaled(Vector3.ONE * e), PIVO_DO_VOO * e - giro * (PIVO_DO_VOO * e))


func _physics_process(delta: float) -> void:
	corpo.collision_layer = 0 if montaria.montada else Solidos.CAMADA_SERES
	if montaria.montada or alvo == null:
		return
	var ate := alvo.global_position - global_position
	var plano := Vector3(ate.x, 0.0, ate.z)
	var distancia := plano.length()

	var nome := "Idle"
	var velocidade := 0.0
	if modo_voo:
		nome = "Fly"
		velocidade = velocidade_voo if distancia > distancia_parar else 0.0
	elif distancia > distancia_correr:
		nome = "Run"
		velocidade = velocidade_correndo
	elif distancia > distancia_parar:
		nome = "Walk"
		velocidade = velocidade_andando

	if velocidade > 0.0:
		var direcao := plano.normalized()
		var passo := direcao * minf(velocidade * delta, distancia)
		var voando_alto := modo_voo and global_position.y - alvo.global_position.y > 4.5   # lá em cima passa por cima de casa e árvore
		if not voando_alto and not _livre(direcao, passo.length() + 0.8):
			var achou := false
			for giro_lado in [0.7, -0.7, 1.4, -1.4]:   # contorna: tenta desvios de 40 e 80 graus
				var d2: Vector3 = direcao.rotated(Vector3.UP, giro_lado)
				if _livre(d2, passo.length() + 0.8):
					direcao = d2
					passo = d2 * passo.length()
					achou = true
					break
			if not achou:
				passo = Vector3.ZERO   # encurralada (parede, casa fechada): espera o Torin
				nome = "Idle"
		global_position += passo
		if passo != Vector3.ZERO:
			rotation.y = lerp_angle(rotation.y, atan2(direcao.x, direcao.z), giro * delta)

	var altura := (altura_voo if fase >= 3 else ALTURA_PLANADO) if modo_voo else 0.0
	if modo_voo and fase == 2:
		_t_planado += delta
		if _t_planado >= TEMPO_PLANADO:   # a fase 2 só plana por alguns segundos e pousa
			modo_voo = false
			_t_recarga = RECARGA_PLANADO
	_t_recarga = maxf(0.0, _t_recarga - delta)
	var chao := Mundo.instancia.chao_em(global_position.x, global_position.z) if Mundo.ativo and Mundo.instancia else 0.0
	global_position.y = move_toward(global_position.y, chao + altura, velocidade_subida * delta)   # altura conta a partir do chão (morro e vale)
	_tocar(nome)
	_atacar(delta)


## Há espaço para o corpo (esfera de ~1 m na altura do peito) andar `dist` metros nessa direção? Contra o mundo e os outros seres.
func _livre(dir: Vector3, dist: float) -> bool:
	var raio := 1.15 * float(ESCALA_DA_FASE[fase])
	return Solidos.caminho_livre(self, global_position + Vector3(0.0, 1.1 * float(ESCALA_DA_FASE[fase]) + raio * 0.2, 0.0), dir, dist, raio, [corpo.get_rid()])


## Defende o Torin: morde (fases 1 e 2) ou cospe fogo (fase 3) em quem está perseguindo ou atacando perto dele.
func _atacar(delta: float) -> void:
	_t_ataque -= delta
	if _t_ataque > 0.0 or alvo == null:
		return
	var alcance: float = ALCANCE_DA_FASE[fase]
	var melhor: Inimigo = null
	var dmin := alcance
	for e in get_tree().get_nodes_in_group("inimigos"):
		var ini := e as Inimigo
		if ini == null or ini.estado == Inimigo.Estado.MORTO or ini.estado == Inimigo.Estado.PARADO:
			continue
		if ini.global_position.distance_to(alvo.global_position) > alcance + 6.0:
			continue   # só defende quem está perto do Torin
		var d := ini.global_position.distance_to(global_position)
		if d < dmin:
			dmin = d
			melhor = ini
	if melhor == null:
		return
	_t_ataque = INTERVALO_DA_FASE[fase]
	var para := melhor.global_position - global_position
	rotation.y = atan2(para.x, para.z)
	melhor.receber_dano(int(DANO_DA_FASE[fase]), self)
	if fase >= 3:   # fogo de verdade sobre o alvo, só visual (o dano já foi dado)
		var f := Fogo.new()
		f.escala = 1.2
		f.com_fumaca = false
		f.energia_luz = 3.0
		f.alcance_luz = 8.0
		melhor.get_parent().add_child(f)
		f.global_position = melhor.global_position
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if is_instance_valid(f):
				f.queue_free())


func _tocar(nome: String) -> void:
	if nome != animacao_atual and _anim:
		_anim.play(nome, 0.3)
		animacao_atual = nome
