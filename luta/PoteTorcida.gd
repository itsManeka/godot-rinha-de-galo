class_name PoteTorcida
extends RefCounted

## Pote das apostas da plateia. Não aparece durante a luta: o resultado mostra o que dele virou gorjeta.

var aposta_galo: float = 0.0
var aposta_adv: float = 0.0


func _init() -> void:
	var balanceamento: Balanceamento = Balanceamento.padrao()
	aposta_galo = balanceamento.pote_inicial_esquerda
	aposta_adv = balanceamento.pote_inicial_direita


func adiciona_aposta_galo(valor: float) -> void:
	aposta_galo += valor


func adiciona_aposta_adv(valor: float) -> void:
	aposta_adv += valor


func get_total_aposta() -> float:
	return aposta_galo + aposta_adv
