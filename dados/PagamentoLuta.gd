extends RefCounted

class_name PagamentoLuta

# Regra pura de pagamento da luta (f638). Sem Global/Dados/nodes: a cena so escreve o texto e soma o dinheiro.
# A ordem da multiplicacao e `aposta * fator` (o float sai identico ao codigo original de LutaConcluida).


static func vitoria(aposta: float, balanceamento: Balanceamento) -> float:
	return aposta * balanceamento.fator_vitoria


static func empate(aposta: float, balanceamento: Balanceamento) -> float:
	return aposta * balanceamento.fator_empate


static func derrota(_aposta: float, _balanceamento: Balanceamento) -> float:
	return 0.0


static func rei_dos_galos(balanceamento: Balanceamento) -> float:
	return balanceamento.premio_rei_dos_galos
