class_name RegraRingue
extends RefCounted

## Regra do ringue de uma fase (`BairroDef.regra_ringue`): muda o problema da luta, vale para os dois lados e e sempre
## visivel no chao. Regras puras; quem aplica e o `Ringue`.
##
## `mato` (Granja da Dona Lenora): a borda do ringue e mato alto. Quem entra nele some da vista.
## `torcida` (Centrao): quem a plateia apoia recupera folego mais rapido (`ApoioDaTorcida`); o apoio muda com golpe
##   forte e esquiva limpa.

const MATO: String = "mato"
const TORCIDA: String = "torcida"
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


## Opacidade pedida pela regra `regra` ("" = nenhuma) para um galo a `distancia` do centro.
static func opacidade(regra: String, distancia: float, raio: float) -> float:
	if regra == MATO:
		return opacidade_no_mato(distancia, raio)
	return 1.0
