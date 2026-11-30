class_name Jogador
extends CharacterBody3D
## Corpo do jogador (Torin): anda e corre em relação à câmera (WASD, Shift), pula (Espaço), golpeia (J ou clique: combo de 3),
## golpe forte (L ou botão direito), rola (K), trava a mira num inimigo (Q ou botão do meio) e leva dano.
## Golpe, golpe forte e rolamento gastam fôlego (stamina), que volta sozinho quando o Torin para de gastar.
## O visual é o Torin real; o modelo olha para +Z, então o nó Visual fica girado 180° para olhar para a frente (-Z).
## A entrada pode ser forçada por código, só para os testes automáticos.

signal vida_mudou(atual: int, maximo: int)
signal morreu
signal item_coletado(item: String, quantidade: int, inventario: Dictionary)
signal inventario_mudou(inventario: Dictionary)
signal stamina_mudou(atual: float, maximo: float)
signal sem_stamina
signal golpe_iniciado(tipo: String)   # "leve" ou "forte" (som da espada)
signal acertou(forte: bool)
signal bloqueou
signal passo
signal rolou

@export var camera: CameraTerceiraPessoa
@export var velocidade_andando := 4.0
@export var velocidade_correndo := 7.0
@export var gravidade := 20.0
@export var giro := 10.0
@export var vida_max := 100
@export var dano_golpe := 22
@export var alcance_golpe := 2.4
@export var momento_do_golpe := 0.5     # segundos depois do início de Sword_Attack em que a lâmina acerta
@export var duracao_golpe := 1.0
@export var stamina_max := 100.0
@export var custo_golpe := 12.0
@export var custo_forte := 28.0
@export var custo_rolar := 25.0
@export var recuperacao_stamina := 34.0    # por segundo, depois de 0,7 s sem gastar
@export var invulneravel_rolamento := 0.4  # só o começo do rolamento protege (antes era o rolamento inteiro, e dava para rolar sem parar)
@export var forca_pulo := 7.5               # com gravidade 20: sobe ~1,4 m
@export var velocidade_rolamento := 9.0
@export var duracao_rolamento := 0.65
@export var regeneracao_apos := 4.0        # segundos sem levar dano para começar a recuperar vida

var entrada_forcada := Vector2.ZERO   # x: direita(+), y: trás(+). Zero = usa o teclado.
var correndo_forcado := false
var animacao_atual := ""
var vida := 100
var inventario := {}                   # {id do item: quantidade}
var forjados: Array[String] = []        # peças já feitas na forja da Brenn (ver Forja)
var travado := false                   # diálogo aberto ou cena especial: não anda nem golpeia
var morto := false
var _golpeando := false
var stamina := 100.0
var _t_gasto := 0.0
var _combo := 0                        # 1, 2, 3: qual golpe da sequência leve
var _t_combo := 0.0                    # janela para emendar o próximo golpe leve
var _pedido_golpe := ""                # golpe apertado durante outro: sai assim que este acabar
var _avanco := 0.0                     # o golpe dá um passo à frente (m/s) até o impacto
var _t_avanco := 0.0
var _em_parada := false
var _t_rec := 0.0                      # tocando a volta à guarda depois do golpe
var _dist_passo := 0.0                 # metros andados desde o último passo (som)
var bloqueando := false                # H segurado: guarda de espada à frente
const CUSTO_BLOQUEIO := 15.0           # fôlego gasto por golpe aparado (mais metade do dano)
## Cada golpe: animação (UAL2), velocidade, ponto onde começa, segundo do impacto e do fim (em tempo de jogo), animação de
## volta à guarda quando não emenda, multiplicador de dano, empurrão no inimigo, passo à frente e se quebra a postura de chefe.
## O impacto foi medido no esqueleto (pico de velocidade da mão direita): A 0,25 s, B 0,26 s, C 0,66 s, pesado 0,40 s.
const GOLPES := {
	"leve1": {"anim": "u2/Sword_Regular_A", "vel": 1.0, "inicio": 0.0, "impacto": 0.25, "fim": 0.46, "rec": "u2/Sword_Regular_A_Rec", "mult": 1.0, "empurrao": 3.0, "avanco": 1.6, "quebra": false},
	"leve2": {"anim": "u2/Sword_Regular_B", "vel": 1.0, "inicio": 0.0, "impacto": 0.26, "fim": 0.55, "rec": "u2/Sword_Regular_B_Rec", "mult": 1.15, "empurrao": 3.5, "avanco": 1.6, "quebra": false},
	"leve3": {"anim": "u2/Sword_Regular_C", "vel": 1.0, "inicio": 0.0, "impacto": 0.66, "fim": 1.15, "rec": "", "mult": 1.7, "empurrao": 7.0, "avanco": 3.5, "quebra": false},
	"forte": {"anim": "u2/Sword_Heavy_Combo", "vel": 0.9, "inicio": 0.0, "impacto": 0.45, "fim": 1.1, "rec": "", "mult": 2.3, "empurrao": 9.0, "avanco": 2.2, "quebra": true},
}
var _rolando := false
var _dir_rolamento := Vector3.ZERO
var _sem_dano := 0.0
var _pulo_pedido := false
var _tempo_no_ar := 0.0
var _pouso := 0.0
var _estava_no_chao := true
var _regen := 0.0
var _invulneravel := 0.0
var _reacao := 0.0
var montaria: Montaria = null            # criatura que o jogador está montando (cavalo, Fagulha)
var _voando := false
var _transicao := 0.0                    # > 0: está subindo na montaria (animação de montar)
var _inicio_montar := Vector3.ZERO       # onde o cavaleiro estava ao começar a subir
var _saindo := 0.0                       # > 0: está descendo da montaria (não anda ainda)
const DURACAO_MONTAR := 0.9
const DURACAO_DESMONTAR := 0.7
var _camera_antes := Vector2.ZERO        # altura do foco e distância da câmera antes de montar
var _rolagem := 0.0                      # voo: inclinação do dragão nas curvas
var _arfagem := 0.0                      # voo: focinho para cima ao subir, para baixo ao descer
const TETO_DE_VOO := 140.0               # metros acima do chão
const QUADRIL_SENTADO := 0.5             # altura do quadril de Sitting_Idle acima dos pés do modelo

@onready var visual: Humanoide = $Visual


func _ready() -> void:
	vida = vida_max
	collision_mask |= ConstrutorCasa.CAMADA_MOVEIS | Solidos.CAMADA_SERES   # móveis das casas, animais, pessoas e o Fagulha
	add_to_group("jogador")


func _physics_process(delta: float) -> void:
	_invulneravel = maxf(0.0, _invulneravel - delta)
	_reacao = maxf(0.0, _reacao - delta)
	_saindo = maxf(0.0, _saindo - delta)
	_pouso = maxf(0.0, _pouso - delta)
	_t_combo = maxf(0.0, _t_combo - delta)
	_t_avanco = maxf(0.0, _t_avanco - delta)
	_t_rec = maxf(0.0, _t_rec - delta)
	_atualizar_bloqueio()
	_regenerar(delta)
	_recuperar_stamina(delta)
	if montaria != null:
		_mover_montado(delta)
		return
	var entrada := Vector2.ZERO
	var correndo := false
	if not travado and not morto and not _golpeando and _reacao <= 0.0 and _saindo <= 0.0:
		entrada = _ler_entrada()
		correndo = correndo_forcado or Input.is_physical_key_pressed(KEY_SHIFT)
	var yaw := camera.yaw if camera else 0.0
	var direcao := Vector3(entrada.x, 0.0, entrada.y).rotated(Vector3.UP, yaw)
	var velocidade := velocidade_correndo if correndo else velocidade_andando

	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade
	if _rolando:
		velocity.x = _dir_rolamento.x * velocidade_rolamento
		velocity.z = _dir_rolamento.z * velocidade_rolamento
	elif _golpeando and _t_avanco > 0.0:
		var frente := -global_transform.basis.z
		velocity.x = frente.x * _avanco
		velocity.z = frente.z * _avanco
	if _pulo_pedido and is_on_floor() and not travado and not morto and not _golpeando and not _rolando:
		velocity.y = forca_pulo   # pulo para CIMA; o movimento horizontal continua o que o jogador está fazendo
		_tempo_no_ar = 0.0
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravidade * delta
	_pulo_pedido = false
	move_and_slide()
	if is_on_floor():
		if not _estava_no_chao:
			_pouso = 0.3
		_tempo_no_ar = 0.0
	else:
		_tempo_no_ar += delta
	_estava_no_chao = is_on_floor()
	var rapidez := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and rapidez > 0.5 and not _rolando:   # um passo a cada 1,7 m andando (2,4 m correndo)
		_dist_passo += rapidez * delta
		if _dist_passo >= (2.4 if correndo else 1.7):
			_dist_passo = 0.0
			passo.emit()

	if direcao.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-direcao.x, -direcao.z), giro * delta)
	if bloqueando:
		velocity.x *= 0.35   # na guarda anda devagar
		velocity.z *= 0.35
	elif not _golpeando and not _rolando and not morto and _reacao <= 0.0 and _saindo <= 0.0 and not (_t_rec > 0.0 and direcao.length() < 0.01):
		_animar(direcao.length(), correndo)


func _unhandled_input(evento: InputEvent) -> void:
	if travado or morto:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_J:
		golpear()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_L:
		golpe_forte()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_Q:
		travar_mira()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_SPACE:
		pular()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_K:
		rolar()
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		golpear()
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		golpe_forte()
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_MIDDLE:
		travar_mira()


func _animar(movimento: float, correndo: bool) -> void:
	var nome := "Idle"
	if not is_on_floor():
		nome = "Jump_Start" if _tempo_no_ar < 0.25 and velocity.y > 0.0 else "Jump"
	elif _pouso > 0.0 and movimento < 0.01:
		nome = "Jump_Land"
	elif movimento > 0.01:
		nome = "Sprint" if correndo else "Jog_Fwd"
	if nome != animacao_atual:
		visual.tocar(nome)
		animacao_atual = nome


## Pulo: sobe na vertical e segue com o movimento horizontal atual.
func pular() -> void:
	if montaria == null or montaria.forca_pulo > 0.0:
		_pulo_pedido = true


## Golpe leve (J ou clique). Apertado de novo no meio do golpe, emenda o próximo da sequência de 3 (o 3º é mais forte).
func golpear() -> void:
	_golpe("leve")


## Golpe forte (L ou botão direito): lento, gasta mais fôlego, empurra longe e quebra a postura dos chefes.
func golpe_forte() -> void:
	_golpe("forte")


func _golpe(tipo: String) -> void:
	if morto or travado or montaria != null or _rolando or _reacao > 0.0:
		return
	if _golpeando:
		_pedido_golpe = tipo
		return
	var nome := tipo
	if tipo == "leve":
		_combo = (_combo % 3) + 1 if _t_combo > 0.0 else 1
		nome = "leve%d" % _combo
	else:
		_combo = 0
	var custo := custo_forte if tipo == "forte" else custo_golpe
	if stamina < custo:
		_combo = 0
		sem_stamina.emit()
		return
	_gastar(custo)
	golpe_iniciado.emit(tipo)
	var g: Dictionary = GOLPES[nome]
	_golpeando = true
	_mirar_no_travado()
	animacao_atual = g["anim"]
	visual.tocar_golpe(g["anim"], g["vel"], g["inicio"])
	_avanco = g["avanco"]
	_t_avanco = g["impacto"]
	await get_tree().create_timer(g["impacto"]).timeout
	if not morto and _golpeando:
		_acertar(int(round(dano_golpe * float(g["mult"]))), g["empurrao"], g["quebra"])
	await get_tree().create_timer(float(g["fim"]) - float(g["impacto"])).timeout
	_golpeando = false
	animacao_atual = ""
	_t_combo = 0.0 if nome == "leve3" else 0.45
	if nome == "leve3":
		_combo = 0
	var pedido := _pedido_golpe
	_pedido_golpe = ""
	if pedido != "" and not morto and not travado:
		_golpe(pedido)
	elif String(g["rec"]) != "" and not morto:   # sem emendar: volta à guarda (a animação de movimento assume se ele andar)
		visual.tocar_golpe(g["rec"])
		animacao_atual = g["rec"]
		_t_rec = 0.6


## Rolamento (K): desliza por 0,65 s na direção do movimento (ou para onde olha). Só o começo (0,4 s) protege do dano, e cada
## rolamento gasta fôlego.
func rolar() -> void:
	if _rolando or _golpeando or morto or travado or montaria != null or _reacao > 0.0:
		return
	if stamina < custo_rolar:
		sem_stamina.emit()
		return
	_gastar(custo_rolar)
	rolou.emit()
	var entrada := _ler_entrada()
	var yaw := camera.yaw if camera else 0.0
	var dir := Vector3(entrada.x, 0.0, entrada.y).rotated(Vector3.UP, yaw)
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
	_dir_rolamento = Vector3(dir.x, 0.0, dir.z).normalized()
	rotation.y = atan2(-_dir_rolamento.x, -_dir_rolamento.z)
	_rolando = true
	_invulneravel = maxf(_invulneravel, invulneravel_rolamento)
	animacao_atual = "Roll"
	visual.tocar("Roll", 0.05)
	await get_tree().create_timer(duracao_rolamento).timeout
	_rolando = false
	animacao_atual = ""


func _gastar(quanto: float) -> void:
	stamina = maxf(0.0, stamina - quanto)
	_t_gasto = 0.0
	stamina_mudou.emit(stamina, stamina_max)


func _recuperar_stamina(delta: float) -> void:
	_t_gasto += delta
	if stamina >= stamina_max or _t_gasto < 0.7 or _golpeando or _rolando:
		return
	stamina = minf(stamina_max, stamina + recuperacao_stamina * delta)
	stamina_mudou.emit(stamina, stamina_max)


## Q ou botão do meio: trava a câmera no inimigo mais perto à frente (até 22 m); de novo, solta.
func travar_mira() -> void:
	if camera == null:
		return
	if camera.alvo_travado != null:
		camera.soltar_mira()
		return
	var frente := Vector3(-sin(camera.yaw), 0.0, -cos(camera.yaw))
	var melhor: Inimigo = null
	var nota := INF
	for no in get_tree().get_nodes_in_group("inimigos"):
		var ini := no as Inimigo
		if ini == null or ini.estado == Inimigo.Estado.MORTO or not ini.is_visible_in_tree():
			continue
		var d := ini.global_position - global_position
		d.y = 0.0
		if d.length() > 22.0 or (d.length() > 2.0 and frente.dot(d.normalized()) < 0.3):
			continue
		var n := d.length() * (2.0 - frente.dot(d.normalized()))
		if n < nota:
			nota = n
			melhor = ini
	if melhor:
		camera.travar_em(melhor)


func _de_frente(no: Node3D) -> bool:
	var d := no.global_position - global_position
	d.y = 0.0
	return d.length() < 0.3 or (-global_transform.basis.z).dot(d.normalized()) > 0.3


func _mirar_no_travado() -> void:
	if camera == null or camera.alvo_travado == null:
		return
	var d := camera.alvo_travado.global_position - global_position
	if Vector2(d.x, d.z).length() > 0.3:
		rotation.y = atan2(-d.x, -d.z)


## Uma fração de segundo de câmera lenta no acerto: o golpe "pesa".
func _parada_de_impacto(duracao: float) -> void:
	if _em_parada or Engine.time_scale <= 0.0:
		return
	_em_parada = true
	var antes := Engine.time_scale
	Engine.time_scale = antes * 0.08
	await get_tree().create_timer(duracao, true, false, true).timeout
	Engine.time_scale = antes
	_em_parada = false


func _regenerar(delta: float) -> void:
	_sem_dano += delta
	if morto or vida >= vida_max or _sem_dano < regeneracao_apos:
		return
	_regen += delta
	if _regen >= 0.5:
		_regen = 0.0
		vida = mini(vida_max, vida + 1)
		vida_mudou.emit(vida, vida_max)


## O golpe acerta quem está à frente (~84 graus), no alcance, quase na mesma altura e sem parede no meio.
func _acertar(dano: int = -1, empurrao := 4.0, quebra := false) -> void:
	if dano < 0:
		dano = dano_golpe
	var pegou := false
	for no in get_tree().get_nodes_in_group("inimigos"):
		var ini: Inimigo = no as Inimigo
		if ini == null or ini.estado == Inimigo.Estado.MORTO:
			continue
		if _no_alcance(ini, ini.raio_colisao, ini.altura_colisao):
			ini.receber_dano(dano, self, empurrao, quebra)
			pegou = true
	for no in get_tree().get_nodes_in_group("atingiveis"):   # animais e pessoas: reagem ao golpe
		var alvo := no as Node3D
		if alvo == null or no.get("morto") == true:
			continue
		if _no_alcance(alvo, float(no.get("raio_colisao")), 1.8):
			no.receber_dano(dano, self)
			pegou = true
	if pegou:
		acertou.emit(quebra)
		_parada_de_impacto(0.09 if quebra else 0.05)
		if camera:
			camera.tremer(0.35 if quebra else 0.15)


func _no_alcance(alvo: Node3D, raio_alvo: float, altura_alvo: float) -> bool:
	var d := alvo.global_position - global_position
	if d.y > 2.0 or d.y < -(altura_alvo + 0.5):
		return false   # muito acima ou abaixo (outro andar, muralha)
	d.y = 0.0
	if d.length() > alcance_golpe + raio_alvo:
		return false
	var frente := -global_transform.basis.z
	if d.length() >= 0.5 and frente.dot(d.normalized()) <= 0.1:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.1, 0.0), alvo.global_position + Vector3(0.0, minf(1.1, altura_alvo * 0.6), 0.0), 1)
	var fora: Array[RID] = [get_rid()]
	if alvo is CollisionObject3D:
		fora.append((alvo as CollisionObject3D).get_rid())
	q.exclude = fora
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.is_empty() or String((h.collider as Node).name) == "Colisao" or h.collider == alvo or (h.collider as Node).is_ancestor_of(alvo) or alvo.is_ancestor_of(h.collider as Node)


## H segurado: guarda à frente (animação de bloqueio parada no meio). Não dá para bloquear golpeando, rolando ou montado.
func _atualizar_bloqueio() -> void:
	var quer := (Input.is_physical_key_pressed(KEY_H) or bloqueio_forcado) and not travado and not morto and not _golpeando \
			and not _rolando and montaria == null and _reacao <= 0.0 and stamina > 0.0
	if quer == bloqueando:
		return
	bloqueando = quer
	if bloqueando:
		visual.tocar_golpe("u2/Sword_Block", 1.0, 0.0)
		animacao_atual = "u2/Sword_Block"
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if bloqueando:
				visual.animacoes.speed_scale = 0.0)   # segura a pose da guarda
	else:
		visual.animacoes.speed_scale = 1.0
		animacao_atual = ""


var bloqueio_forcado := false   # só para os testes automáticos


func receber_dano(quantidade: int, de: Node3D = null) -> void:
	if morto or _invulneravel > 0.0:
		return
	if bloqueando and de != null and _de_frente(de):   # aparou: quase não dói, mas cansa; sem fôlego a guarda quebra
		_gastar(CUSTO_BLOQUEIO + quantidade * 0.5)
		bloqueou.emit()
		quantidade = int(ceil(quantidade * 0.2))
		if camera:
			camera.tremer(0.2)
		if stamina <= 0.0:
			bloqueando = false
			visual.animacoes.speed_scale = 1.0
			_reacao = 0.8
			animacao_atual = "u2/Hit_Knockback"
			visual.tocar_golpe("u2/Hit_Knockback")
	vida = maxi(0, vida - quantidade)
	_sem_dano = 0.0
	_invulneravel = 0.7
	vida_mudou.emit(vida, vida_max)
	if vida <= 0:
		desmontar()
		morto = true
		animacao_atual = "Death01"
		visual.tocar("Death01", 0.05)
		morreu.emit()
	elif not bloqueando and _reacao <= 0.0:
		var forte := quantidade >= 18   # pancada grande (chefe) derruba o equilíbrio
		_reacao = 0.6 if forte else 0.45
		animacao_atual = "u2/Hit_Knockback" if forte else "Hit_Chest"
		visual.tocar_golpe(animacao_atual) if forte else visual.tocar("Hit_Chest", 0.05)


func coletar(item: String, quantidade: int) -> void:
	inventario[item] = int(inventario.get(item, 0)) + quantidade
	item_coletado.emit(item, quantidade, inventario)
	GerenciadorMissoes.evento("coletar", item, quantidade)
	inventario_mudou.emit(inventario)


## Tira `quantidade` do item do inventário (para entregas). Devolve false se não houver o bastante.
func gastar_item(item: String, quantidade: int) -> bool:
	if int(inventario.get(item, 0)) < quantidade:
		return false
	inventario[item] = int(inventario[item]) - quantidade
	if int(inventario[item]) <= 0:
		inventario.erase(item)
	inventario_mudou.emit(inventario)
	return true


## Usa um item comestível: recupera vida e gasta uma unidade. Devolve false se não deu (sem o item, vida cheia, não comestível).
func usar_item(item: String) -> bool:
	var cura := int(Itens.DADOS.get(item, {}).get("cura", 0))
	if morto or cura <= 0 or int(inventario.get(item, 0)) <= 0 or vida >= vida_max:
		return false
	vida = mini(vida_max, vida + cura)
	vida_mudou.emit(vida, vida_max)
	inventario[item] = int(inventario[item]) - 1
	if int(inventario[item]) <= 0:
		inventario.erase(item)
	inventario_mudou.emit(inventario)
	return true


func reviver() -> void:
	vida = vida_max
	morto = false
	_golpeando = false
	_rolando = false
	bloqueando = false
	visual.animacoes.speed_scale = 1.0
	_invulneravel = 1.5
	animacao_atual = ""
	vida_mudou.emit(vida, vida_max)


func _ler_entrada() -> Vector2:
	if entrada_forcada != Vector2.ZERO:
		return entrada_forcada.limit_length(1.0)
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	return v.limit_length(1.0)


## Sobe na montaria: o cavaleiro salta do chão até o assento (Sitting_Enter) e só então o controle passa para a montaria.
## Corpo da montaria que colide enquanto se cavalga: uma caixa do tamanho do bicho (o corpo do cavalo desliga a própria colisão ao ser
## montado, e a cápsula do Torin é fina; sem esta caixa o cavalo atravessava pedra e parede). Montaria que voa não ganha caixa.
var _forma_montaria: CollisionShape3D


func _criar_forma_montaria(m: Montaria) -> void:
	_remover_forma_montaria()
	if m.voa:
		return
	var caixa := Solidos.caixa_de(m.dono, 0.85)   # no espaço do dono (o dono gira PI em relação ao corpo do jogador)
	if caixa.size.length() < 0.5:
		return
	_forma_montaria = CollisionShape3D.new()
	_forma_montaria.name = "FormaDaMontaria"
	var bx := BoxShape3D.new()
	bx.size = Vector3(caixa.size.x, caixa.size.y, caixa.size.z)
	_forma_montaria.shape = bx
	var c := caixa.get_center()
	_forma_montaria.position = Vector3(-c.x, c.y - (m.dono.global_position.y - global_position.y), -c.z)   # o dono está virado PI: x e z invertem
	add_child(_forma_montaria)


func _remover_forma_montaria() -> void:
	if _forma_montaria and is_instance_valid(_forma_montaria):
		_forma_montaria.queue_free()
	_forma_montaria = null


func montar(m: Montaria) -> void:
	montaria = m
	m.montada = true
	_criar_forma_montaria(m)
	_voando = false
	_golpeando = false
	_rolando = false
	velocity = Vector3.ZERO
	_transicao = DURACAO_MONTAR
	_inicio_montar = visual.global_position
	animacao_atual = "Sitting_Enter"
	visual.tocar("Sitting_Enter", 0.1)
	if camera:
		_camera_antes = Vector2(camera.altura_do_foco, camera.distancia)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(camera, "altura_do_foco", m.camera_altura, 0.8)
		tw.tween_property(camera, "distancia", m.camera_distancia, 0.8)
		tw.tween_property(camera.braco, "spring_length", m.camera_distancia, 0.8)


## Altura do chão logo abaixo (raio de 400 m para baixo); sem chão, a própria altura.
func _chao_abaixo() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0.0, -400.0, 0.0), 1)
	q.exclude = [get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else global_position.y


## Está a até `distancia` metros do chão? (pouso numa ladeira não conta como `is_on_floor`, mas dá para desmontar.)
func perto_do_chao(distancia := 1.5) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.3, 0.0), global_position + Vector3(0.0, -distancia, 0.0), 1)
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Desce ao lado da criatura (no chão): o cavaleiro salta do assento (Sitting_Exit) até o chão.
func desmontar() -> void:
	if montaria == null:
		return
	var m := montaria
	_remover_forma_montaria()
	m.posicionar(m.dono.global_position, rotation.y)   # pousado: sem inclinação
	m.ritmo(1.0)
	_rolagem = 0.0
	_arfagem = 0.0
	var lente := camera.braco.get_node_or_null("Lente") as Camera3D if camera else null
	if lente:
		lente.fov = 75.0   # o padrão da câmera
	var assento := visual.global_position
	montaria = null
	m.montada = false
	_voando = false
	_transicao = 0.0
	var lado := global_transform.basis.x
	global_position = m.dono.global_position + lado * (4.5 if m.voa else 2.2)
	velocity = Vector3.ZERO
	visual.global_position = assento
	_saindo = DURACAO_DESMONTAR
	animacao_atual = "Sitting_Exit"
	visual.tocar("Sitting_Exit", 0.1)
	var de := visual.position   # posição local do assento, medida depois de mover o corpo
	var tw2 := create_tween()
	tw2.tween_method(func(t: float) -> void:
		visual.position = de.lerp(Vector3.ZERO, t) + Vector3(0.0, sin(t * PI) * 0.5, 0.0), 0.0, 1.0, DURACAO_DESMONTAR)
	tw2.tween_callback(func() -> void: visual.position = Vector3.ZERO)
	if camera:
		var tw3 := create_tween().set_parallel(true)
		tw3.tween_property(camera, "altura_do_foco", _camera_antes.x, 0.8)
		tw3.tween_property(camera, "distancia", _camera_antes.y, 0.8)
		tw3.tween_property(camera.braco, "spring_length", _camera_antes.y, 0.8)


## Movimento montado: WASD relativo à câmera, Shift acelera. Montaria voadora: Espaço sobe, C desce.
func _mover_montado(delta: float) -> void:
	var m := montaria
	if _transicao > 0.0:   # subindo: o cavaleiro salta do chão ao assento; a montaria espera parada
		_transicao -= delta
		var t := clampf(1.0 - _transicao / DURACAO_MONTAR, 0.0, 1.0)
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = 0.0 if is_on_floor() else velocity.y - gravidade * delta
		move_and_slide()
		m.tocar("Idle")
		m.posicionar(global_position, rotation.y)
		var assento := m.assento_global() - Vector3(0.0, QUADRIL_SENTADO, 0.0)
		visual.global_position = _inicio_montar.lerp(assento, t * t * (3.0 - 2.0 * t)) + Vector3(0.0, sin(t * PI) * 0.6, 0.0)
		return
	var entrada := Vector2.ZERO
	var rapido := false
	var vertical := 0.0
	if not travado and not morto:
		entrada = _ler_entrada()
		rapido = correndo_forcado or Input.is_physical_key_pressed(KEY_SHIFT)
		if m.voa:
			if Input.is_physical_key_pressed(KEY_SPACE):
				vertical += 1.0
			if Input.is_physical_key_pressed(KEY_C):
				vertical -= 1.0
	var yaw := camera.yaw if camera else 0.0
	var dir := Vector3(entrada.x, 0.0, entrada.y).rotated(Vector3.UP, yaw)
	if m.voa:
		if vertical > 0.0:
			_voando = true
		elif _voando and vertical < 0.0 and is_on_floor():
			_voando = false
	if m.voa and _voando:   # voo com peso: acelera e freia aos poucos, não para no ar de uma vez
		var vh := m.velocidade_voo_rapido if rapido else m.velocidade_voo
		var alvo := Vector3(dir.x * vh, vertical * m.velocidade_vertical, dir.z * vh)
		if global_position.y - _chao_abaixo() > TETO_DE_VOO:
			alvo.y = minf(alvo.y, 0.0)
		velocity = velocity.lerp(alvo, clampf((1.6 if alvo.length() < velocity.length() else 2.4) * delta, 0.0, 1.0))
	else:
		var vt := m.velocidade_correndo if rapido else m.velocidade_andando
		velocity.x = dir.x * vt
		velocity.z = dir.z * vt
		if is_on_floor():
			velocity.y = m.forca_pulo if (_pulo_pedido and m.forca_pulo > 0.0) else 0.0
		else:
			velocity.y -= gravidade * delta
	_pulo_pedido = false
	move_and_slide()
	var giro_antes := rotation.y
	if dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), giro * (0.35 if _voando else 0.6) * delta)
	var no_ar := m.voa and _voando
	var giro_por_s := angle_difference(giro_antes, rotation.y) / maxf(delta, 0.001)
	_rolagem = lerpf(_rolagem, clampf(-giro_por_s * 0.45, -0.6, 0.6) if no_ar else 0.0, 3.0 * delta)
	_arfagem = lerpf(_arfagem, clampf(-velocity.y / 22.0, -0.4, 0.4) if no_ar else 0.0, 3.0 * delta)
	var fracao := clampf(Vector2(velocity.x, velocity.z).length() / maxf(m.velocidade_voo_rapido, 1.0), 0.0, 1.0)
	m.ritmo(lerpf(0.9, 1.7, fracao) if no_ar else 1.0)
	if camera and m.voa and not no_ar:   # no chão a câmera fica mais perto e mais baixa (não entra na copa das árvores)
		camera.braco.spring_length = lerpf(camera.braco.spring_length, m.camera_distancia * 0.6, 2.0 * delta)
		camera.altura_do_foco = lerpf(camera.altura_do_foco, m.camera_altura * 0.65, 2.0 * delta)
	if camera and no_ar:   # em velocidade a câmera se afasta e o ângulo abre
		camera.altura_do_foco = lerpf(camera.altura_do_foco, m.camera_altura, 2.0 * delta)
		camera.braco.spring_length = lerpf(camera.braco.spring_length, m.camera_distancia * lerpf(1.0, 1.35, fracao), 2.0 * delta)
		var lente := camera.braco.get_node_or_null("Lente") as Camera3D
		if lente:
			lente.fov = lerpf(lente.fov, lerpf(75.0, 88.0, fracao), 2.0 * delta)
	var animacao := "Idle"
	if m.voa and _voando:
		animacao = "Fly"
	elif not is_on_floor() and m.forca_pulo > 0.0:
		animacao = "Jump"
	elif dir.length() > 0.01:
		animacao = "Run" if rapido else "Walk"
	m.tocar(animacao)
	m.posicionar(global_position, rotation.y, _rolagem, _arfagem)
	visual.global_position = m.assento_global() - Vector3(0.0, QUADRIL_SENTADO, 0.0)
	if _reacao <= 0.0 and animacao_atual != "Sitting_Idle":
		animacao_atual = "Sitting_Idle"
		visual.tocar("Sitting_Idle", 0.2)
