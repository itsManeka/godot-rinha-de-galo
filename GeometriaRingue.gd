class_name GeometriaRingue
extends RefCounted

## Fonte unica da geometria do ringue da luta (f855 T4): centro, raios, entrada dos galos e limites da IA.
## Tudo sai do centro do ringue: mudar o centro no dado desloca o resto junto; o ringue fisico (raios, entrada) nao muda de
## tamanho. Consumidores (`Inimigo`, `ControlesToqueConfig`) leem estas funcoes e nao guardam copia do centro.
## Valores LEGADOS (centro (160, 88) do quadro em que a mecanica foi calibrada); a recomposicao da cena (T5) troca o centro.

## Centro legado do ringue (px do mundo da luta).
const CENTRO_LEGADO: Vector2 = Vector2(160, 88)
## Raio do `CircleShape2D` do ringue (ring-out) e do `LimiteIA`, em px.
const RAIO_COLISAO: float = 80.0
const RAIO_LIMITE_IA: float = 64.0
## Distancia dos galos ao centro na entrada, no eixo x (Jogador a esquerda, Inimigo a direita).
const DISTANCIA_ENTRADA: float = 56.0
## Retangulo (legado) onde o adversario fora da area de controle sorteia o destino para voltar ao centro do ringue.
const RETORNO_LEGADO: Rect2 = Rect2(92, 50, 133, 75)
## Area de perambular dentro do controle, RELATIVA ao centro: min e max em px (legado: de 0 ate o limite do quadro de calibragem).
const PERAMBULAR_REL_MIN: Vector2 = Vector2(-160, -88)
const PERAMBULAR_REL_MAX: Vector2 = Vector2(160, 92)

## O dado: centro vigente. Teste troca por `definir_centro` e restaura com `restaurar_centro`.
static var _centro: Vector2 = CENTRO_LEGADO


static func centro() -> Vector2:
	return _centro


static func definir_centro(novo: Vector2) -> void:
	_centro = novo


static func restaurar_centro() -> void:
	_centro = CENTRO_LEGADO


static func raio_colisao() -> float:
	return RAIO_COLISAO


static func raio_limite_ia() -> float:
	return RAIO_LIMITE_IA


static func entrada_jogador() -> Vector2:
	return centro() - Vector2(DISTANCIA_ENTRADA, 0.0)


static func entrada_inimigo() -> Vector2:
	return centro() + Vector2(DISTANCIA_ENTRADA, 0.0)


## Retangulo de retorno ao centro: o legado menos o centro legado, somado ao centro do dado.
static func limites_retorno() -> Rect2:
	return Rect2(RETORNO_LEGADO.position - CENTRO_LEGADO + centro(), RETORNO_LEGADO.size)


## Area onde o adversario perambula dentro do controle: relativa ao centro, somada ao centro do dado.
static func limites_perambular() -> Rect2:
	var minimo: Vector2 = centro() + PERAMBULAR_REL_MIN
	return Rect2(minimo, PERAMBULAR_REL_MAX - PERAMBULAR_REL_MIN)


## Anel da luta (toque): mesmo centro e raio do ringue.
static func anel_centro() -> Vector2:
	return centro()


static func anel_raio() -> float:
	return RAIO_COLISAO
