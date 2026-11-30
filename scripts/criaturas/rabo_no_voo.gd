class_name RaboNoVoo
extends SkeletonModifier3D
## Abaixa o rabo do Fagulha depois da animação. A pose Fly do modelo enrola o rabo para cima; com o corpo deitado no voo
## de cruzeiro ele subiria por cima das costas como um ferrão. Cada osso do rabo dobra `dobra` radianos para baixo.
## Quem regula é o Fagulha, pela `influence` (0 parado ou no chão, 1 em cruzeiro).

const OSSOS := ["tail_1", "tail_2", "tail_3", "ik_ACT_tail_5"]
@export var dobra := -0.35   # negativo no eixo X dobra para a barriga (conferido na bancada)
@export var eixo := Vector3.RIGHT


func _process_modification_with_delta(_delta: float) -> void:
	var esq := get_skeleton()
	if esq == null:
		return
	for nome in OSSOS:
		var osso := esq.find_bone(nome)
		if osso >= 0:
			esq.set_bone_pose_rotation(osso, esq.get_bone_pose_rotation(osso) * Quaternion(eixo, dobra))
