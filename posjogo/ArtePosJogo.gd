class_name ArtePosJogo
extends RefCounted

## Arte do pos-jogo da esteira (`assets/pos_jogo/`, medidas no `manifesto.json` de la): coroas, estante de trofeus,
## album de figurinhas e o marco do Circuito Galactico.

const PASTA: String = "res://assets/pos_jogo/"
## Chefe da Defesa -> nome do arquivo da coroa dele.
const ARQUIVOS: Dictionary = {
	"rei": "sarjeta", "lenora": "lenora", "wendel": "wendel", "viniboy": "viniboy", "wilk": "wilk",
	"maneka": "maneka", "laerte": "laerte",
}


static func textura(nome: String) -> Texture2D:
	return load("%s%s.png" % [PASTA, nome]) as Texture2D


## Icone 32x32 da coroa do chefe.
static func coroa(chefe: String) -> Texture2D:
	return textura("coroa_%s" % str(ARQUIVOS.get(chefe, "sarjeta")))


## A coroa como enfeite (com a ancora no meio da base).
static func enfeite(chefe: String) -> Texture2D:
	return textura("enfeite_coroa_%s" % str(ARQUIVOS.get(chefe, "sarjeta")))
