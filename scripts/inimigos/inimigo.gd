class_name Inimigo
extends CharacterBody3D
## Inimigo genérico, serve de criatura comum e de chefe: espera, persegue, ataca, reage ao dano e morre.
## Na metade da vida (ou no valor de `enfurece_em`) fica mais rápido e mais forte.
## Só começa a perseguir quem enxerga (sem parede no meio), contorna obstáculo, desiste longe de casa e volta curado.
## Antes de cada ataque mostra um aviso (!) sobre a cabeça. Chefe não é interrompido por golpe comum, mas a postura
## quebra com o golpe forte ou com muito dano seguido, e ele fica tonto por um instante.
## O visual é um Humanoide (animações da biblioteca) ou uma Criatura (animações do próprio modelo);
## os dois têm `tocar(nome, mistura)` e `tem(nome)`. Se faltar a animação de dano ou morte, não toca nada em vez de travar.

signal vida_mudou(atual: int, maximo: int)
signal morreu(inimigo: Inimigo)
signal atacou(inimigo: Inimigo)   # começo de cada ataque (som)

enum Estado { PARADO, PERSEGUINDO, ATACANDO, DANO, MORTO, VOLTANDO }

@export var nome := "Inimigo"
@export var vida_max := 60
@export var dano := 8
@export var velocidade := 3.2
@export var alcance_visao := 16.0
@export var alcance_ataque := 1.9
@export var intervalo_ataque := 1.6
@export var momento_do_ataque := 0.45
@export var enfurece_em := 0.0          # fração da vida; 0 = nunca
@export var cena_visual: PackedScene
@export var escala_visual := 1.0
@export var projetil := false         # arqueiro: desenha uma flecha até o alvo ao atacar
@export var acessorio := ""        # ver Acessorios
@export var especie := ""           # chave de VariacaoDeCores
@export var drops := {}               # {item: [mínimo, máximo]} largados ao morrer (só inimigos comuns)
@export var raio_colisao := 0.5
@export var altura_colisao := 1.8
@export var chefe := false
@export var anim_parado := "Idle"
@export var anim_andar := "Walk"
@export var anim_correr := "Jog_Fwd"
@export var anim_atacar := "Punch_Jab"
@export var anim_dano := "Hit_Chest"
@export var anim_morte := "Death01"

var vida := 0
var estado := Estado.PARADO
var alvo: Jogador
var visual: Node3D
var enfurecido := false
var _tempo := 0.0
var _atacou := false
var _casa := Vector3.INF              # onde nasceu: volta para cá quando desiste
var _t_visao := 0.0
var _t_desvio := 0.0
var _lado_desvio := 1.0
var _postura := 0.0
var _duracao_dano := 0.4


func _ready() -> void:
	vida = vida_max
	collision_mask |= ConstrutorCasa.CAMADA_CONTRA_MONSTROS | Solidos.CAMADA_SERES   # não entra em casa pela porta nem atravessa gente, bicho e o Fagulha
	add_to_group("inimigos")
	visual = cena_visual.instantiate()
	visual.rotation_degrees.y = 180.0
	visual.scale = Vector3.ONE * escala_visual
	add_child(visual)
	SombraSuave.aplicar(visual, especie)
	VariacaoDeCores.aplicar(visual, especie)
	Acessorios.aplicar(visual, acessorio)
	Olhos.aplicar(visual, especie)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = raio_colisao
	cap.height = maxf(altura_colisao, raio_colisao * 2.0 + 0.1)
	cs.shape = cap
	cs.position.y = altura_colisao / 2.0
	add_child(cs)
	_tocar(anim_parado)


func _tocar(nome_anim: String, mistura := 0.2) -> void:
	if visual and visual.has_method("tem") and visual.tem(nome_anim):
		visual.tocar(nome_anim, mistura)


func _physics_process(delta: float) -> void:
	if estado == Estado.MORTO:
		return
	if alvo == null:
		var js := get_tree().get_nodes_in_group("jogador")
		if js.size() > 0:
			alvo = js[0] as Jogador
		return
	_tempo += delta
	if _casa == Vector3.INF:
		_casa = global_position
	_postura = maxf(0.0, _postura - vida_max * 0.04 * delta)
	_t_desvio = maxf(0.0, _t_desvio - delta)
	var ate := alvo.global_position - global_position
	ate.y = 0.0
	var dist := ate.length()
	if alvo.morto and estado != Estado.PARADO:
		estado = Estado.PARADO
		_tocar(anim_parado)

	match estado:
		Estado.PARADO:
			velocity.x = 0.0
			velocity.z = 0.0
			_t_visao -= delta
			if dist < alcance_visao and not alvo.morto and _t_visao <= 0.0:
				_t_visao = 0.3
				if chefe or projetil or _sem_parede_ate(alvo):   # arqueiro na muralha atira por cima do parapeito
					estado = Estado.PERSEGUINDO
		Estado.PERSEGUINDO:
			if not chefe and (dist > alcance_visao * 2.2 or global_position.distance_to(_casa) > alcance_visao * 3.0):
				estado = Estado.VOLTANDO   # desiste: longe demais do alvo ou de casa
			elif dist <= alcance_ataque:
				estado = Estado.ATACANDO
				_tempo = 0.0
				_atacou = false
				velocity.x = 0.0
				velocity.z = 0.0
				if visual.has_method("tocar_golpe") and visual.tem(anim_atacar):
					visual.tocar_golpe(anim_atacar)   # sempre do começo (dois ataques seguidos mostram dois golpes)
				else:
					_tocar(anim_atacar, 0.1)
				Efeitos.aviso(self, altura_colisao + 0.5, momento_do_ataque)
				atacou.emit(self)
			else:
				_andar_para(ate.normalized(), velocidade, delta)
				_tocar(anim_correr if dist > 10.0 and anim_correr != "" else anim_andar)
		Estado.VOLTANDO:
			var para_casa := _casa - global_position
			para_casa.y = 0.0
			if para_casa.length() < 1.5:
				estado = Estado.PARADO
				velocity.x = 0.0
				velocity.z = 0.0
				vida = vida_max
				vida_mudou.emit(vida, vida_max)
				_tocar(anim_parado)
			else:
				_andar_para(para_casa.normalized(), velocidade, delta)
				_tocar(anim_andar)
				if dist < alcance_visao * 0.5 and not alvo.morto:
					estado = Estado.PERSEGUINDO   # o alvo veio atrás: volta a brigar
		Estado.ATACANDO:
			velocity.x = 0.0
			velocity.z = 0.0
			if dist > 0.1:
				rotation.y = lerp_angle(rotation.y, atan2(-ate.x, -ate.z), 14.0 * delta)
			if not _atacou and _tempo >= momento_do_ataque:
				_atacou = true
				if projetil:
					if _acerta_o_alvo():
						Efeitos.flecha(self, alvo, dano)   # a flecha voa de verdade: quem sai do lugar ou rola não leva
				elif dist <= alcance_ataque * 1.35 and _acerta_o_alvo():
					alvo.receber_dano(dano, self)
					if chefe and alvo.camera:
						alvo.camera.tremer(0.5)
			if _tempo >= intervalo_ataque:
				estado = Estado.PERSEGUINDO
		Estado.DANO:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if _tempo >= _duracao_dano:
				estado = Estado.PERSEGUINDO
	if estado == Estado.PARADO and dist >= alcance_visao and especie in ["lobo", "javali", "urso"]:
		_cacar(delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()


## Caça: bicho selvagem que não vê o jogador ataca gente e bicho de fazenda que chega perto (10 m). A gente se encolhe e foge (não
## perde vida nem morre); o bicho de fazenda perde vida e pode morrer.
var _vitima: Node3D
var _t_busca := 0.0
var _t_mordida := 0.0


func _cacar(delta: float) -> void:
	_t_busca -= delta
	_t_mordida -= delta
	if _vitima != null and (not is_instance_valid(_vitima) or not _vitima.visible or (_vitima is AnimalVila and (_vitima as AnimalVila).morto)):
		_vitima = null
	if _vitima == null and _t_busca <= 0.0:
		_t_busca = 0.8
		var melhor := 10.0
		for g in ["npcs", "animais"]:
			for n in get_tree().get_nodes_in_group(g):
				var n3 := n as Node3D
				if n3 == null or not n3.visible:
					continue
				if n3 is AnimalVila and ((n3 as AnimalVila).fugitivo or (n3 as AnimalVila).morto):
					continue   # só bicho de fazenda; caça selvagem foge sozinha
				if n3 is Npc and ((n3 as Npc).papel.findn("guarda") >= 0 or (n3 as Npc).segue_jogador or (n3 as Npc)._deitado):
					continue
				var d := n3.global_position.distance_to(global_position)
				if d < melhor:
					melhor = d
					_vitima = n3
	if _vitima == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var ate := _vitima.global_position - global_position
	ate.y = 0.0
	if ate.length() > alcance_ataque * 0.9:
		_andar_para(ate.normalized(), velocidade, delta)
		_tocar(anim_andar if ate.length() > 6.0 or anim_correr == "" else anim_correr)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = lerp_angle(rotation.y, atan2(-ate.x, -ate.z), 14.0 * delta)
		if _t_mordida <= 0.0:
			_t_mordida = intervalo_ataque
			_tocar(anim_atacar, 0.1)
			atacou.emit(self)
			if _de_frente(_vitima, 0.35) and _sem_parede_ate(_vitima):   # nada de morder de lado nem através da cerca
				_vitima.receber_dano(maxi(2, int(dano * 0.6)), self)


## O golpe só acerta quem está à frente (a menos de ~70 graus do rumo do corpo) e sem parede entre os dois: nada de bater de
## costas nem através de parede.
func _acerta_o_alvo() -> bool:
	if not _de_frente(alvo, 0.0 if projetil else 0.35):
		return false
	if projetil:
		return true   # a flecha voa por cima de muro e parapeito: o arqueiro só precisa estar virado para o alvo
	return _sem_parede_ate(alvo)


func _de_frente(no: Node3D, limite: float) -> bool:
	var para := no.global_position - global_position
	para.y = 0.0
	if para.length() <= 0.2:
		return true
	var frente := -global_transform.basis.z
	frente.y = 0.0
	return frente.normalized().dot(para.normalized()) >= limite


func _sem_parede_ate(no: Node3D) -> bool:
	var de := global_position + Vector3(0.0, 1.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(de, no.global_position + Vector3(0.0, 1.0, 0.0), 1)
	var fora: Array[RID] = [get_rid()]
	if no is CollisionObject3D:
		fora.append((no as CollisionObject3D).get_rid())
	q.exclude = fora   # (q.exclude devolve uma cópia: append direto nela não vale)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.is_empty() or String((h.collider as Node).name) == "Colisao"   # o chão do terreno (ladeira entre os dois) não é parede


## Anda na direção `dir`; batendo em parede, contorna por um lado por um instante (não fica empurrando o obstáculo).
func _andar_para(dir: Vector3, vel: float, delta: float) -> void:
	if is_on_wall() and _t_desvio <= 0.0:
		_t_desvio = 0.8
		var normal := get_wall_normal()
		_lado_desvio = 1.0 if dir.cross(normal).y >= 0.0 else -1.0
	if _t_desvio > 0.0:
		dir = dir.rotated(Vector3.UP, 1.2 * _lado_desvio)
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)


func receber_dano(quantidade: int, de: Node3D = null, empurrao := 4.0, quebra := false) -> void:
	if estado == Estado.MORTO:
		return
	vida = maxi(0, vida - quantidade)
	if visual:
		Efeitos.piscar(visual, 0.12)
	if estado == Estado.PARADO or estado == Estado.VOLTANDO:
		estado = Estado.PERSEGUINDO   # quem leva golpe reage, mesmo sem ter visto o atacante
	vida_mudou.emit(vida, vida_max)
	if enfurece_em > 0.0 and not enfurecido and float(vida) / vida_max <= enfurece_em:
		enfurecido = true
		velocidade *= 1.35
		dano = int(dano * 1.35)
		intervalo_ataque *= 0.75
	if vida <= 0:
		_morrer()
		return
	_postura += quantidade
	var tonto := chefe and (quebra or _postura >= vida_max * 0.15)
	if not chefe or tonto:   # chefe não é interrompido pelos golpes comuns, só quando a postura quebra
		estado = Estado.DANO
		_tempo = 0.0
		_duracao_dano = 1.1 if tonto else 0.4
		if tonto:
			_postura = 0.0
		_tocar(anim_dano, 0.05)
		if de:
			var rumo := global_position - de.global_position
			rumo.y = 0.0
			velocity = rumo.normalized() * (empurrao * (0.4 if chefe else 1.0))


## O Torin caiu: o inimigo volta para onde nasceu com a vida cheia (chefe não vence por desgaste).
func recomecar() -> void:
	vida = vida_max
	if enfurecido:   # desfaz a fúria (ver receber_dano)
		enfurecido = false
		velocidade /= 1.35
		dano = int(round(dano / 1.35))
		intervalo_ataque /= 0.75
	_postura = 0.0
	estado = Estado.PARADO
	velocity = Vector3.ZERO
	if _casa != Vector3.INF:
		global_position = _casa
	vida_mudou.emit(vida, vida_max)
	_tocar(anim_parado)


func _morrer() -> void:
	estado = Estado.MORTO
	velocity = Vector3.ZERO
	collision_layer = 0
	remove_from_group("inimigos")
	var tem_morte: bool = visual.has_method("tem") and visual.tem(anim_morte)
	if tem_morte:
		_tocar(anim_morte, 0.05)
	else:   # sem animação de morte (dragões): tomba de lado e afunda
		var tw := create_tween()
		tw.tween_property(visual, "rotation_degrees:z", 80.0, 0.9)
		tw.parallel().tween_property(visual, "position:y", -0.6 * escala_visual, 1.6)
	morreu.emit(self)
	if especie != "":
		GerenciadorMissoes.evento("derrotar", especie)
	if not chefe:
		Pickup.largar(get_parent(), global_position, drops)
		get_tree().create_timer(4.0).timeout.connect(func() -> void: Efeitos.desintegrar(self, visual))
