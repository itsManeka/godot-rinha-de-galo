class_name Retratos
extends RefCounted

## Retratos das pessoas (`assets/retratos/`): folha 192x96, quadro 0 parado e quadro 1 falando. A tabela espelha os
## nomes de exibicao do `manifesto.json` (conferida por teste): e o mesmo nome do `QUEM:` das falas.

const PASTA: String = "res://assets/retratos/"
const LADO: float = 96.0
const POR_NOME: Dictionary = {
	"DONA NEIDE": "dona_neide",
	"VOCÊ": "protagonista",
	"SEU ZÉ": "seu_ze",
	"TONHÃO": "tonhao",
	"KELLY": "kelly",
	"TIGRINHO": "tigrinho",
	"WENDEL": "wendel",
}


## Folha de quem fala; null para quem nao tem retrato (narracao, NARRADOR, GALO).
static func folha(quem: String) -> Texture2D:
	if not POR_NOME.has(quem):
		return null
	return load(PASTA + str(POR_NOME[quem]) + ".png") as Texture2D


## Folha do adversario pelo comeco do nome dele ("Seu Zé do Boteco" -> SEU ZÉ); null sem retrato.
static func folha_do_adversario(adversario: String) -> Texture2D:
	var maiusculo: String = adversario.to_upper()
	for nome: String in POR_NOME:
		if maiusculo == nome or maiusculo.begins_with(nome + " "):
			return folha(nome)
	return null


static func quadro(da_folha: Texture2D, indice: int) -> AtlasTexture:
	return RecorteFolha.recorte(da_folha, Rect2(LADO * float(indice), 0.0, LADO, LADO))
