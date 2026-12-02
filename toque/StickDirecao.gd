class_name StickDirecao
extends RefCounted

## Quantizacao do stick virtual em parado ou um de 8 setores de 45 graus, com histerese (ADR 0007 d2).
## Funcao pura: recebe o vetor do stick (x para a direita, y para baixo) e o setor anterior.
## Setor 0 = direita; cresce no sentido horario da tela (2 = baixo, 4 = esquerda, 6 = cima).
## Valores iniciais, a calibrar no playtest no aparelho (ADR 0007 d2).

const PARADO: int = -1
const SETORES: int = 8
const LARGURA_SETOR: float = TAU / 8.0
## Alem da meia largura do setor atual, o dedo precisa passar mais isto para trocar de setor.
const HISTERESE_GRAUS: float = 8.0
## Comprimento do vetor (0..1) a partir do qual o stick sai de parado e abaixo do qual volta a parado.
const LIMIAR_LIGA: float = 0.3
const LIMIAR_DESLIGA: float = 0.2


## Setor do vetor: `PARADO` ou 0..7. `anterior` e o setor devolvido na chamada anterior (`PARADO` na primeira).
static func setor(vetor: Vector2, anterior: int) -> int:
	var limiar: float = LIMIAR_LIGA if anterior == PARADO else LIMIAR_DESLIGA
	if vetor.length() < limiar:
		return PARADO
	var angulo: float = fposmod(vetor.angle(), TAU)
	if anterior != PARADO:
		var distancia: float = absf(wrapf(angulo - anterior * LARGURA_SETOR, -PI, PI))
		if distancia <= LARGURA_SETOR / 2.0 + deg_to_rad(HISTERESE_GRAUS):
			return anterior
	return int(roundf(angulo / LARGURA_SETOR)) % SETORES


## Direcao do setor como `Vector2i` (-1, 0 ou 1 por eixo; y positivo = baixo). `PARADO` rende (0, 0).
static func direcao(indice: int) -> Vector2i:
	if indice == PARADO:
		return Vector2i.ZERO
	var angulo: float = indice * LARGURA_SETOR
	return Vector2i(roundi(cos(angulo)), roundi(sin(angulo)))
