class_name PrateleiraCoroas
extends Node2D

## A estante das coroas no quintal, depois do fim da historia: cada coroa da Defesa do cinturao aparece no nicho dela.
## Nichos e ancoras sao os do `manifesto.json` da arte.

## Canto da estante no mundo da granja: o vao entre o quintal e os lotes de mato (lote comeca em x 615).
const POSICAO: Vector2 = Vector2(452.0, 96.0)
const TAMANHO: Vector2 = Vector2(160.0, 104.0)
## Por chefe: [apoio do nicho na estante, ancora do enfeite].
const NICHOS: Dictionary = {
	"rei": [Vector2(23.0, 90.0), Vector2(16.0, 30.0)],
	"lenora": [Vector2(61.0, 90.0), Vector2(16.0, 30.0)],
	"wendel": [Vector2(99.0, 90.0), Vector2(15.0, 30.0)],
	"viniboy": [Vector2(137.0, 90.0), Vector2(16.0, 30.0)],
	"wilk": [Vector2(42.0, 52.0), Vector2(15.0, 31.0)],
	"laerte": [Vector2(80.0, 52.0), Vector2(16.0, 30.0)],
	"maneka": [Vector2(118.0, 52.0), Vector2(16.0, 29.0)],
}

var ganhas: PackedStringArray = []


func _init(coroas: PackedStringArray = []) -> void:
	name = "PrateleiraCoroas"
	position = POSICAO
	ganhas = coroas
	PecasUI.imagem(self, ArtePosJogo.textura("prateleira_trofeus"), Vector2.ZERO).name = "Estante"
	for id: String in PosJogo.COROAS:
		if ganhas.has(id):
			PecasUI.imagem(self, ArtePosJogo.enfeite(id), canto(id)).name = "Coroa_%s" % id


## Canto da coroa do chefe `id` dentro da estante.
static func canto(id: String) -> Vector2:
	var nicho: Array = NICHOS[id]
	return (nicho[0] as Vector2) - (nicho[1] as Vector2)
