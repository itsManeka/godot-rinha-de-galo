class_name Torcida
extends RefCounted

## Reacao da plateia e do mestre a luta (funcoes puras, sem no). Quem toca o clipe e a `FiguraTorcida`; a escolha de
## qual clipe sai daqui. Lados: o torcedor do lado do jogador (x menor que o centro do ringue) torce por ele.

const CLIPE_PARADO: String = "idle"
const CLIPE_COMEMORA: String = "cheer"
const CLIPE_VAIA: String = "boo"
const CLIPE_TRISTE: String = "sad"
const CAMINHO_COMPOSICAO: String = "res://assets/composicao/%s_retrato/%s_retrato.json"

enum Lado { JOGADOR, RIVAL }
enum Vencedor { JOGADOR, RIVAL, EMPATE }


static func lado_do_torcedor(x: float, centro_x: float) -> int:
	return Lado.JOGADOR if x < centro_x else Lado.RIVAL


## Golpe pesado: a plateia toda comemora. Leve: metade, alternando a cada golpe (`contador` = golpes ja dados na luta).
static func comemora_no_golpe(indice: int, pesado: bool, contador: int) -> bool:
	if pesado:
		return true
	return posmod(indice + maxi(contador, 0), 2) == 0


## Fim da luta: o lado do vencedor comemora em laco; o outro alterna `boo` e `sad` pelo indice. Empate: parados.
static func clipe_do_fim(indice: int, lado: int, vencedor: int) -> String:
	if vencedor == Vencedor.EMPATE:
		return CLIPE_PARADO
	var do_vencedor: bool = (lado == Lado.JOGADOR and vencedor == Vencedor.JOGADOR) or (
		lado == Lado.RIVAL and vencedor == Vencedor.RIVAL
	)
	if do_vencedor:
		return CLIPE_COMEMORA
	return CLIPE_VAIA if posmod(indice, 2) == 0 else CLIPE_TRISTE


## Mestre (do lado do galo rival): comemora quando o galo dele acerta, vaia quando apanha.
static func clipe_do_mestre_no_golpe(acertou: bool) -> String:
	return CLIPE_COMEMORA if acertou else CLIPE_VAIA


static func clipe_do_mestre_no_fim(vencedor: int) -> String:
	match vencedor:
		Vencedor.RIVAL:
			return CLIPE_COMEMORA
		Vencedor.JOGADOR:
			return CLIPE_TRISTE
		_:
			return CLIPE_PARADO


## Nome do campeao ou do adversario para o arquivo da folha: minusculo, espacos viram `_`.
static func slug(nome: String) -> String:
	return nome.strip_edges().to_lower().replace(" ", "_")


## Caminho do JSON da folha do retrato de `nome`; "" se a composicao nao existe para ele.
static func caminho_retrato(nome: String) -> String:
	var s: String = slug(nome)
	if s == "":
		return ""
	var caminho: String = CAMINHO_COMPOSICAO % [s, s]
	return caminho if ResourceLoader.exists(caminho) else ""
