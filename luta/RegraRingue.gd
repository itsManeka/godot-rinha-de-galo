class_name RegraRingue
extends RefCounted

## Regra do ringue de uma fase (`BairroDef.regra_ringue`): muda o problema da luta, vale para os dois lados e e sempre
## visivel no chao. Regras puras; quem aplica e o `Ringue`.
##
## `mato` (Granja da Dona Lenora): a borda do ringue e mato alto. Quem entra nele some da vista.
## `torcida` (Centrao): quem a plateia apoia recupera folego mais rapido (`ApoioDaTorcida`); o apoio muda com golpe
##   forte e esquiva limpa.
## `escuro` (Estrada Velha): so o lampiao ilumina o meio do ringue. Fora da luz nao se le a tontura do rival (barra,
##   numero e estrelas), e a IA ve o golpe de quem esta no escuro um instante mais tarde.
## `amplificadores` (Baixada do Metal): a cada poucos segundos o som da um tranco que empurra os dois para fora, a
##   partir do centro (`Amplificadores` marca o ritmo); o chao avisa antes. Galo resistente e empurrado menos.
## `breu` (Defesa do cinturao, Wilk): o `escuro` com um toco de vela: a luz e bem menor.
## `torneio` (Arena Alpha Zero): o cansaco (`Cansaco`) passa de uma luta para a outra.
## `torre` (Torre da Fortuna): a casa mexe. O circulo encolhe aos poucos (no lugar do minuto final) e cada andar
##   trapaceia (`TruqueChefe`).

const TORNEIO: String = "torneio"
const TORRE: String = "torre"
## Regra `torre`: fracao do raio perdida por segundo e o menor circulo.
const TORRE_POR_SEGUNDO: float = 0.25 / 60.0
const TORRE_MINIMO: float = 0.7
const MATO: String = "mato"
const TORCIDA: String = "torcida"
const ESCURO: String = "escuro"
const BREU: String = "breu"
const AMPLIFICADORES: String = "amplificadores"
## Velocidade (px/s) que o tranco da a um galo de resistencia `TRANCO_RESISTENCIA_BASE`; o deslize freia como o de um
## golpe (cerca de 24 px).
const TRANCO_VELOCIDADE: float = 140.0
const TRANCO_RESISTENCIA_BASE: float = 20.0
## Quanto cada ponto de resistencia acima da base tira da velocidade, e os limites do fator.
const TRANCO_POR_RESISTENCIA: float = 0.008
const TRANCO_FATOR_MINIMO: float = 0.7
const TRANCO_FATOR_MAXIMO: float = 1.12
## Raio do circulo de luz, em fracao do raio do ringue.
const LUZ_FRACAO: float = 0.6
## O mesmo na regra `breu`.
const LUZ_DO_BREU: float = 0.4
## Largura (px do plano) da faixa de mato, da borda do ringue para dentro, e a parte dela em que o galo vai sumindo.
const MATO_LARGURA: float = 16.0
const MATO_TRANSICAO: float = 8.0
## Opacidade do galo no fundo do mato: quase some, mas quem joga ainda acha o proprio galo.
const MATO_OPACIDADE: float = 0.18


## Regra `torre`: a fracao do raio depois de `delta` s, `ritmo` vezes mais rapido.
static func encolher(fator: float, delta: float, ritmo: float = 1.0) -> float:
	return maxf(fator - TORRE_POR_SEGUNDO * ritmo * delta, TORRE_MINIMO)


## Opacidade do galo a `distancia` do centro de um ringue de raio `raio`, na regra do mato.
static func opacidade_no_mato(distancia: float, raio: float) -> float:
	var entrada: float = raio - MATO_LARGURA
	if distancia <= entrada:
		return 1.0
	return lerpf(1.0, MATO_OPACIDADE, clampf((distancia - entrada) / MATO_TRANSICAO, 0.0, 1.0))


## Fracao do raio que a luz cobre na regra `regra`; 0 = a regra nao escurece nada.
static func fracao_da_luz(regra: String) -> float:
	if regra == ESCURO:
		return LUZ_FRACAO
	return LUZ_DO_BREU if regra == BREU else 0.0


## Na regra `escuro` (ou `breu`), o galo a `distancia` do centro esta fora da luz; em qualquer outra regra, nunca.
static func na_sombra(regra: String, distancia: float, raio: float) -> bool:
	var luz: float = fracao_da_luz(regra)
	return luz > 0.0 and distancia > raio * luz


## Impulso (px/s) do tranco dos amplificadores sobre um galo em `posicao`: para fora do centro. Parado bem no centro
## nao ha para onde empurrar.
static func impulso_do_tranco(posicao: Vector2, centro: Vector2, resistencia: int) -> Vector2:
	var fator: float = clampf(
		1.0 - (float(resistencia) - TRANCO_RESISTENCIA_BASE) * TRANCO_POR_RESISTENCIA,
		TRANCO_FATOR_MINIMO, TRANCO_FATOR_MAXIMO
	)
	return (posicao - centro).normalized() * TRANCO_VELOCIDADE * fator


## Opacidade pedida pela regra `regra` ("" = nenhuma) para um galo a `distancia` do centro.
static func opacidade(regra: String, distancia: float, raio: float) -> float:
	if regra == MATO:
		return opacidade_no_mato(distancia, raio)
	return 1.0
