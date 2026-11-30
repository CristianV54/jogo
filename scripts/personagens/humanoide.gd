class_name Humanoide
extends Node3D
## Qualquer personagem humano montado com o esqueleto de 65 ossos (Universal Base Characters + trajes).
## Liga o modelo à biblioteca de animações compartilhada (Universal Animation Library, CC0).
## O nó filho "Modelo" é o .glb; as animações têm o caminho "Armature/Skeleton3D:osso", relativo à raiz do modelo.

const BIBLIOTECA: AnimationLibrary = preload("res://assets/animations/ual/ual1_biblioteca.res")
## Universal Animation Library 2 (golpes de espada A/B/C, combo pesado, bloqueio, recuo, colher, cortar árvore, comer):
## nomes com o prefixo "u2/" (ex.: "u2/Sword_Regular_A"). Mesmo esqueleto de 65 ossos.
const BIBLIOTECA2: AnimationLibrary = preload("res://assets/animations/ual2/ual2_biblioteca.res")

## Cor que multiplica a textura de cabelo e sobrancelha (a textura do pacote é cinza-clara).
@export var cor_cabelo := Color(1, 1, 1)
## Escala do corpo todo (1,0 = 1,82 m, a altura da base). Usada para diferenciar personagens.
@export var escala_corpo := 1.0
## Cabeça maior em relação ao corpo (crianças: 1,3). Mexe só no osso da cabeça.
@export var cabeca_grande := 1.0
## Cor que multiplica as peças de traje (não a pele): serve para diferenciar chefes e soldados.
@export var tom_traje := Color(1, 1, 1)
## Arma na mão direita (opcional). O giro e o deslocamento foram calibrados por captura.
@export var arma_cena: PackedScene
@export var arma_escala := 0.25
@export var arma_giro := Vector3.ZERO
@export var arma_deslocamento := Vector3.ZERO     # onde o punho fecha, no espaço do osso hand_r
@export var arma_empunhadura := Vector3.ZERO      # ponto do cabo na arma (sem escala): é ele que vai para o punho
## Animação em loop que toca ao entrar na cena.
@export var animacao_inicial := "Idle"

## Ao correr a espada continua na mão, mas a lâmina abaixa (graus, no espaço do osso da mão): braço balançando com ela
## de pé levava a ponta para a cabeça.
@export var corrida_giro := Vector3(-135.0, 0.0, 0.0)

## Peças de traje com esqueleto (ombreira, capuz...) do pacote Modular Character Outfits: vestidas por cima, presas aos
## mesmos ossos. `tom_pecas` tinge essas peças (aço escuro, ouro).
@export var pecas_de_traje: Array[PackedScene] = []
@export var tom_pecas := Color(1, 1, 1)
## Item preso a um osso que não é a mão da arma (escudo no antebraço esquerdo, por exemplo).
@export var item_cena: PackedScene
@export var item_osso := "lowerarm_l"
@export var item_escala := 1.0
@export var item_giro := Vector3.ZERO
@export var item_deslocamento := Vector3.ZERO

@onready var modelo: Node3D = $Modelo
var animacoes: AnimationPlayer
var _arma_mao: Node3D
var _correndo_antes := false


func _ready() -> void:
	modelo.scale = Vector3.ONE * escala_corpo
	_tingir_cabelo()
	_tingir_traje()
	if cabeca_grande != 1.0:
		var esq0: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
		var osso := esq0.find_bone("Head") if esq0 else -1
		if osso >= 0:
			esq0.set_bone_pose_scale(osso, Vector3.ONE * cabeca_grande)
	if arma_cena:
		_arma_mao = equipar_arma(arma_cena, arma_escala, arma_giro, arma_deslocamento, arma_empunhadura)
	if item_cena:
		equipar_arma(item_cena, item_escala, item_giro, item_deslocamento, Vector3.ZERO, item_osso)
	_vestir_pecas()
	animacoes = AnimationPlayer.new()
	animacoes.name = "Animacoes"
	add_child(animacoes)
	animacoes.root_node = animacoes.get_path_to(modelo)
	animacoes.add_animation_library("", BIBLIOTECA)
	animacoes.add_animation_library("u2", BIBLIOTECA2)
	tocar(animacao_inicial)


func _process(_delta: float) -> void:
	if _arma_mao == null or animacoes == null:
		return
	var a := animacoes.current_animation
	var correndo := a == "Sprint" or a == "Jog_Fwd" or a == "Jog_Bwd" or a == "Jog_Left" or a == "Jog_Right"
	if correndo != _correndo_antes:
		_correndo_antes = correndo
		aplicar_pose_arma(correndo)


## Pose da arma na mão: normal ou de corrida (giro extra em volta do punho; o cabo continua no mesmo ponto).
func aplicar_pose_arma(correndo: bool) -> void:
	var base := Basis.from_euler(arma_giro * PI / 180.0)
	var extra := Basis.from_euler(corrida_giro * PI / 180.0) if correndo else Basis.IDENTITY
	_arma_mao.basis = (extra * base).scaled(Vector3.ONE * arma_escala)
	_arma_mao.position = arma_deslocamento - _arma_mao.basis * arma_empunhadura


func tocar(nome: String, mistura := 0.2) -> void:
	if not animacoes.has_animation(nome):
		push_warning("Humanoide: animação inexistente: " + nome)
		return
	if animacoes.current_animation != nome:
		animacoes.play(nome, mistura)


## Toca `nome` sempre do começo (mesmo se já estiver tocando), com velocidade e ponto de partida próprios: cada golpe do combo
## usa a mesma animação de espada com outro ritmo.
func tocar_golpe(nome: String, velocidade := 1.0, inicio := 0.0) -> void:
	if not animacoes.has_animation(nome):
		push_warning("Humanoide: animação inexistente: " + nome)
		return
	animacoes.play(nome, 0.05, velocidade)
	animacoes.seek(inicio, true)


func tem(nome: String) -> bool:
	return animacoes.has_animation(nome)


func _tingir_cabelo() -> void:
	if cor_cabelo == Color(1, 1, 1):
		return
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Hair") or String(mi.name).begins_with("Eyebrows"):
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var copia: BaseMaterial3D = mat.duplicate()
					copia.albedo_color = cor_cabelo
					mi.set_surface_override_material(i, copia)


func _tingir_traje() -> void:
	if tom_traje == Color(1, 1, 1):
		return
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var nome_malha := String(mi.name)
		if nome_malha.begins_with("Male_") or nome_malha.begins_with("Female_"):
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(i)
				if mat is BaseMaterial3D and not mat.resource_name.begins_with("MI_Regular"):   # a pele (MI_Regular_*) não é tingida
					var copia: BaseMaterial3D = mat.duplicate()
					copia.albedo_color = tom_traje
					mi.set_surface_override_material(i, copia)


## Coloca uma arma na mão direita (osso hand_r). O ponto `empunhadura` do cabo (nas medidas da arma, sem escala) vai
## para `deslocamento` (onde o punho fecha, no espaço do osso). `giro_graus` é a rotação da arma em relação ao osso.
func equipar_arma(arma: PackedScene, escala_arma: float, giro_graus: Vector3, deslocamento: Vector3, empunhadura := Vector3.ZERO, osso := "hand_r") -> Node3D:
	var esq: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
	var anexo := BoneAttachment3D.new()
	anexo.name = "ArmaMaoDireita" if osso == "hand_r" else "Item_" + osso
	anexo.bone_name = osso
	esq.add_child(anexo)
	var inst: Node3D = arma.instantiate()
	inst.scale = Vector3.ONE * escala_arma
	inst.rotation_degrees = giro_graus
	anexo.add_child(inst)
	inst.position = deslocamento - inst.transform.basis * empunhadura
	return inst


## Veste as peças de traje: a malha de cada peça passa para o esqueleto do personagem (os ossos têm os mesmos nomes).
func _vestir_pecas() -> void:
	if pecas_de_traje.is_empty():
		return
	var esq: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
	for cena in pecas_de_traje:
		var peca: Node = cena.instantiate()
		for mi in peca.find_children("*", "MeshInstance3D", true, false):
			var copia := MeshInstance3D.new()
			copia.name = "Peca_" + String(mi.name)
			copia.mesh = (mi as MeshInstance3D).mesh
			copia.skin = (mi as MeshInstance3D).skin
			esq.add_child(copia)
			copia.skeleton = NodePath("..")
			if tom_pecas != Color(1, 1, 1):
				for i in copia.mesh.get_surface_count():
					var mat := copia.mesh.surface_get_material(i)
					if mat is BaseMaterial3D:
						var m := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
						m.albedo_color = tom_pecas
						copia.set_surface_override_material(i, m)
		peca.free()
