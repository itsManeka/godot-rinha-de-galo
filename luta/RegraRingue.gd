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

const MATO: String = "mato"
const TORCIDA: String = "torcida"
const ESCURO: String = "escuro"
## Raio do circulo de luz, em fracao do raio do ringue.
const LUZ_FRACAO: float = 0.6
## Largura (px do plano) da faixa de mato, da borda do ringue para dentro, e a parte dela em que o galo vai sumindo.
const MATO_LARGURA: float = 16.0
const MATO_TRANSICAO: float = 8.0
## Opacidade do galo no fundo do mato: quase some, mas quem joga ainda acha o proprio galo.
const MATO_OPACIDADE: float = 0.18


## Opacidade do galo a `distancia` do centro de um ringue de raio `raio`, na regra do mato.
static func opacidade_no_mato(distancia: float, raio: float) -> float:
	var entrada: float = raio - MATO_LARGURA
	if distancia <= entrada:
		return 1.0
	return lerpf(1.0, MATO_OPACIDADE, clampf((distancia - entrada) / MATO_TRANSICAO, 0.0, 1.0))


## Na regra `escuro`, o galo a `distancia` do centro esta fora da luz; em qualquer outra regra, nunca.
static func na_sombra(regra: String, distancia: float, raio: float) -> bool:
	return regra == ESCURO and distancia > raio * LUZ_FRACAO


## Opacidade pedida pela regra `regra` ("" = nenhuma) para um galo a `distancia` do centro.
static func opacidade(regra: String, distancia: float, raio: float) -> float:
	if regra == MATO:
		return opacidade_no_mato(distancia, raio)
	return 1.0
