class_name Forja
extends RefCounted
## Forja da Brenn: transforma o que o Torin junta caçando e saqueando em equipamento. Cada peça se forja uma vez só.
## Não usa item que alguma missão pede para entregar (Ferro Negro bruto, minério vulcânico, escama, maçã, carne).

const RECEITAS := {
	"gibao": {"nome": "Gibão de couro", "descricao": "Couro curtido em camadas, costurado com lã. Vida máxima +15.",
		"custo": {"couro": 4, "la": 2}, "efeito": {"vida_max": 15}},
	"fio_presa": {"nome": "Fio de presa na lâmina", "descricao": "Lascas de presa de javali batidas no gume. Golpe +4.",
		"custo": {"presa": 3, "couro": 2}, "efeito": {"dano_golpe": 4}},
	"manto": {"nome": "Manto de lã", "descricao": "Manto leve e quente: o Torin cansa menos. Fôlego máximo +20.",
		"custo": {"la": 5, "couro": 1}, "efeito": {"stamina_max": 20}},
	"placas": {"nome": "Placas de aço imperial", "descricao": "Barras do depósito de Ferrogris viradas placas sobre o gibão. Vida máxima +25.",
		"custo": {"aco_imperial": 3, "couro": 3}, "efeito": {"vida_max": 25}},
	"guarda_aco": {"nome": "Guarda e gume de aço", "descricao": "Aço imperial no gume e na guarda da espada. Golpe +6.",
		"custo": {"aco_imperial": 2, "presa": 2}, "efeito": {"dano_golpe": 6}},
}


static func feita(jog: Jogador, id: String) -> bool:
	return jog.forjados.has(id)


static func pode(jog: Jogador, id: String) -> bool:
	if feita(jog, id):
		return false
	var custo: Dictionary = RECEITAS[id]["custo"]
	for item in custo:
		if int(jog.inventario.get(item, 0)) < int(custo[item]):
			return false
	return true


## Gasta os materiais e aplica a melhoria. Devolve false se faltou material ou se já foi feita.
static func forjar(jog: Jogador, id: String) -> bool:
	if not pode(jog, id):
		return false
	var custo: Dictionary = RECEITAS[id]["custo"]
	for item in custo:
		jog.gastar_item(item, int(custo[item]))
	var efeito: Dictionary = RECEITAS[id]["efeito"]
	jog.dano_golpe += int(efeito.get("dano_golpe", 0))
	jog.vida_max += int(efeito.get("vida_max", 0))
	jog.stamina_max += float(efeito.get("stamina_max", 0))
	jog.vida = jog.vida_max
	jog.stamina = jog.stamina_max
	jog.forjados.append(id)
	jog.vida_mudou.emit(jog.vida, jog.vida_max)
	jog.stamina_mudou.emit(jog.stamina, jog.stamina_max)
	return true
