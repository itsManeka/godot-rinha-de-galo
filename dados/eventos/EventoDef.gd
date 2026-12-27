class_name EventoDef
extends Resource

## Um evento por atualizacao (ADR 0005): so dados. Lutas em ordem, um ringue e uma regra (`RegraRingue`) para todas e o
## premio de quem vence a ultima. Formato em `docs/eventos.md`.

@export var id: String = ""
@export var titulo: String = ""
@export var subtitulo: String = ""
@export_multiline var descricao: String = ""
## Janela "AAAA-MM-DD" (inclusive nas pontas); vazio = sem limite daquele lado.
@export var inicio: String = ""
@export var fim: String = ""
@export var lutas: Array[LutaDef] = []
## Arte do ringue (`ArteRingue`), regra do ringue e fundo das falas.
@export var ringue: String = ""
@export var regra_ringue: String = ""
## A regra dita ao jogador, numa linha.
@export var regra_texto: String = ""
@export var fundo: String = ""
@export var premio_dinheiro: float = 0.0


## `hoje` no formato "AAAA-MM-DD" (a ordem de texto e a ordem das datas).
func ativo(hoje: String) -> bool:
	if inicio != "" and hoje < inicio:
		return false
	return fim == "" or hoje <= fim


## A luta `indice` pronta para o ringue, com o ringue e a regra do evento; null fora da lista.
func luta(indice: int) -> LutaPosJogo:
	if indice < 0 or indice >= lutas.size():
		return null
	var nova: LutaPosJogo = LutaPosJogo.copia_de(lutas[indice])
	nova.modo = LutaPosJogo.MODO_EVENTO
	nova.chave = id
	nova.indice = indice
	nova.ringue = ringue
	nova.regra_ringue = regra_ringue
	nova.fundo = fundo
	return nova
