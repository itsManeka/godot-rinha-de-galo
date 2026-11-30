extends Node

var dinheiro: float = Balanceamento.padrao().dinheiro_inicial
var galos: Array[Galo] = []
var qtd_racao_especial: int = 0

func _ready() -> void:
	galos.append(GaloManager.get_galo_por_raca("Rhode Island Red"))

func adiciona_galo(galo : Galo) -> void:
	galos.append(galo)

func deduz_dinheiro(valor: float) -> void:
	dinheiro -= valor

func soma_dinheiro(valor: float) -> void:
	dinheiro += valor

func get_dinheiro() -> float:
	return dinheiro

func get_galos() -> Array[Galo]:
	return galos

func get_qtd_racao() -> int:
	return qtd_racao_especial

func add_racao() -> void:
	qtd_racao_especial += 1

func deduz_racao() -> void:
	qtd_racao_especial -= 1
