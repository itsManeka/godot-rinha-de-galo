extends RefCounted

class_name ApostaPlateia

# Regra pura do lado da aposta da plateia (f642). Sem Global/Dados/nodes: o Ringue so aplica o lado devolvido.
# Decisao do dono (2026-11-30): a plateia aposta no favorito, quem apanhou MENOS ate agora.
#   recebidos_jogador < recebidos_inimigo -> o galo e o favorito: 2/3 GALO, 1/3 ADV
#   recebidos_jogador > recebidos_inimigo -> o adversario e o favorito: 2/3 ADV, 1/3 GALO
#   empate (inclusive 0 x 0)              -> 50/50
# A proporcao e regra de jogo (nao economia): fica aqui. Sorteio so pelo `rng` injetado (sem RNG global).

enum Lado { GALO, ADV }

const SORTEIO_FAVORITO: int = 3
const FAVORITO_GANHA_ATE: int = 2
const SORTEIO_EMPATE: int = 2


static func lado(recebidos_jogador: int, recebidos_inimigo: int, rng: RandomNumberGenerator) -> Lado:
	if recebidos_jogador == recebidos_inimigo:
		return Lado.GALO if rng.randi() % SORTEIO_EMPATE == 0 else Lado.ADV
	var favorito: Lado = Lado.GALO if recebidos_jogador < recebidos_inimigo else Lado.ADV
	var zebra: Lado = Lado.ADV if favorito == Lado.GALO else Lado.GALO
	return favorito if rng.randi() % SORTEIO_FAVORITO < FAVORITO_GANHA_ATE else zebra
