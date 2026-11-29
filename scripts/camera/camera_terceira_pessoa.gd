class_name CameraTerceiraPessoa
extends Node3D
## Câmera em 3ª pessoa: gira em volta do alvo com o mouse e fica atrás dele.
## O braço (SpringArm3D) encurta sozinho quando algo fica entre a câmera e o alvo.

@export var alvo: Node3D
@export var altura_do_foco := 1.6
@export var distancia := 4.6
@export var sensibilidade := 0.003
@export var capturar_mouse := true

var yaw := 0.0
var pitch := -0.2
var alvo_travado: Node3D = null      # mira travada num inimigo (Q): a câmera vira para ele
var _marca: Label3D = null
var _tremor := 0.0

@onready var braco: SpringArm3D = $Braco


func _ready() -> void:
	braco.spring_length = distancia
	var esfera := SphereShape3D.new()   # a câmera tem corpo: não encosta a menos de 30 cm de parede nem de teto
	esfera.radius = 0.3
	braco.shape = esfera
	braco.collision_mask = 3   # camada 1 (mundo) e camada 2 (tetos das casas, que só a câmera enxerga)
	braco.margin = 0.05
	var lente := braco.get_node_or_null("Lente") as Camera3D
	if lente:
		lente.near = 0.05
	if alvo is CollisionObject3D:
		braco.add_excluded_object(alvo.get_rid())
	if capturar_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= evento.relative.x * sensibilidade
		pitch = clamp(pitch - evento.relative.y * sensibilidade, -1.0, 0.4)
	elif evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evento is InputEventMouseButton and evento.pressed and capturar_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if alvo == null:
		return
	_seguir_mira(delta)
	global_position = alvo.global_position + Vector3(0.0, altura_do_foco, 0.0)
	rotation = Vector3(pitch, yaw, 0.0)
	if _tremor > 0.0:
		_tremor = maxf(0.0, _tremor - delta * 2.5)
		rotation += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.02 * _tremor


## Pequeno tremor (acerto de golpe, pancada de chefe). `forca` de 0 a 1.
func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


func travar_em(no: Node3D) -> void:
	soltar_mira()
	alvo_travado = no
	_marca = Label3D.new()   # marcador de interface sobre o alvo (não é geometria do mundo)
	_marca.text = "◆"
	_marca.font_size = 72
	_marca.modulate = Color(1.0, 0.35, 0.2)
	_marca.outline_size = 12
	_marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marca.no_depth_test = true
	var altura := float(no.get("altura_colisao")) if no.get("altura_colisao") != null else 1.8
	_marca.position = Vector3(0.0, altura + 1.3, 0.0)   # acima do aviso (!) de ataque
	no.add_child(_marca)


func soltar_mira() -> void:
	if _marca and is_instance_valid(_marca):
		_marca.queue_free()
	_marca = null
	alvo_travado = null


func _seguir_mira(delta: float) -> void:
	if alvo_travado == null:
		return
	var vivo: bool = is_instance_valid(alvo_travado) and alvo_travado.is_inside_tree() and alvo_travado.get("estado") != Inimigo.Estado.MORTO
	if not vivo or alvo_travado.global_position.distance_to(alvo.global_position) > 30.0:
		soltar_mira()
		return
	var d := alvo_travado.global_position - alvo.global_position
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 6.0 * delta)
	pitch = lerpf(pitch, -0.28, 3.0 * delta)
