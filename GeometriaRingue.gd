class_name GeometriaRingue
extends RefCounted

## Fonte unica da geometria do ringue da luta (f855 T4): centro, raios, entrada dos galos e limites da IA.
## Tudo sai do centro do ringue: mudar o centro no dado desloca o resto junto; o ringue fisico (raios, entrada) nao muda de
## tamanho. Consumidores (`Inimigo`, `ControlesToqueConfig`) leem estas funcoes e nao guardam copia do centro.
## Centro vigente (f855 T5): o centro do quadro menos 2 px em y (o ringue legado ja ficava 2 px acima do centro), lido de `Quadro`.
## Os demais valores (raios, entrada, retorno, perambular) seguem o calibrado no quadro legado, relativos ao centro.
## Na cena, `RingueSprite` fica em (240, 134) e `AreaRingue` em (240, 133): o 1 px de diferenca vem da arena da esteira (T3), nao e erro.

## Centro do quadro em que a mecanica foi calibrada (px do mundo da luta): so referencia dos valores relativos.
const CENTRO_LEGADO: Vector2 = ProjecaoChao.CENTRO
## Deslocamento do centro do ringue em relacao ao centro do quadro.
const DESLOCAMENTO_DO_CENTRO_DO_QUADRO: Vector2 = Vector2(0, -2)
## Raio do `CircleShape2D` do ringue (ring-out) e do `LimiteIA`, em px.
const RAIO_COLISAO: float = 80.0
const RAIO_LIMITE_IA: float = 64.0
## Distancia dos galos ao centro na entrada, no eixo x (Jogador a esquerda, Inimigo a direita).
const DISTANCIA_ENTRADA: float = 56.0
## Retangulo onde o adversario fora da area de controle sorteia o destino para voltar ao centro do ringue, RELATIVO ao centro:
## posicao = (92, 50) do quadro de calibragem menos o centro legado; tamanho 133x75. Somado ao centro do dado em `limites_retorno()`.
const RETORNO_REL: Rect2 = Rect2(Vector2(92, 50) - CENTRO_LEGADO, Vector2(133, 75))
## Area de perambular dentro do controle, RELATIVA ao centro: min e max em px (legado: de 0 ate o limite do quadro de calibragem).
const PERAMBULAR_REL_MIN: Vector2 = Vector2(-160, -88)
const PERAMBULAR_REL_MAX: Vector2 = Vector2(160, 92)

## O dado: centro vigente. Teste troca por `definir_centro` e restaura com `restaurar_centro` (volta ao derivado do quadro).
static var _centro_definido: Variant = null


## Centro derivado do quadro logico atual.
static func centro_padrao() -> Vector2:
	return Quadro.logico() / 2.0 + DESLOCAMENTO_DO_CENTRO_DO_QUADRO


static func centro() -> Vector2:
	if _centro_definido != null:
		return _centro_definido as Vector2
	return centro_padrao()


static func definir_centro(novo: Vector2) -> void:
	_centro_definido = novo


static func restaurar_centro() -> void:
	_centro_definido = null


## Projecao do chao (`ProjecaoChao`, calibrada em torno do centro legado) transladada para o centro vigente.
static func plano_para_tela(ponto_plano: Vector2) -> Vector2:
	var deslocamento: Vector2 = centro() - CENTRO_LEGADO
	return ProjecaoChao.plano_para_tela(ponto_plano - deslocamento) + deslocamento


static func tela_para_plano(ponto_tela: Vector2) -> Vector2:
	var deslocamento: Vector2 = centro() - CENTRO_LEGADO
	return ProjecaoChao.tela_para_plano(ponto_tela - deslocamento) + deslocamento


static func raio_colisao() -> float:
	return RAIO_COLISAO


static func raio_limite_ia() -> float:
	return RAIO_LIMITE_IA


static func entrada_jogador() -> Vector2:
	return centro() - Vector2(DISTANCIA_ENTRADA, 0.0)


static func entrada_inimigo() -> Vector2:
	return centro() + Vector2(DISTANCIA_ENTRADA, 0.0)


## Retangulo de retorno ao centro: relativo ao centro (`RETORNO_REL`), somado ao centro do dado.
static func limites_retorno() -> Rect2:
	return Rect2(RETORNO_REL.position + centro(), RETORNO_REL.size)


## Area onde o adversario perambula dentro do controle: relativa ao centro, somada ao centro do dado.
static func limites_perambular() -> Rect2:
	var minimo: Vector2 = centro() + PERAMBULAR_REL_MIN
	return Rect2(minimo, PERAMBULAR_REL_MAX - PERAMBULAR_REL_MIN)


## Anel da luta (toque): mesmo centro e raio do ringue.
static func anel_centro() -> Vector2:
	return centro()


static func anel_raio() -> float:
	return RAIO_COLISAO
