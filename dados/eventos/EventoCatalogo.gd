class_name EventoCatalogo
extends RefCounted

## Os eventos que vieram nas atualizacoes. Lista explicita de preload (o export web lista `.tres.remap`, nao `.tres`):
## evento novo = um `.tres` e uma linha aqui.

const TODOS: Array[EventoDef] = [
	preload("res://dados/eventos/circuito_etapa_zero.tres"),
]


## O primeiro evento aberto na data `hoje` ("AAAA-MM-DD"); null se nenhum.
static func ativo(hoje: String) -> EventoDef:
	for evento: EventoDef in TODOS:
		if evento.ativo(hoje):
			return evento
	return null


static func por_id(id: String) -> EventoDef:
	for evento: EventoDef in TODOS:
		if evento.id == id:
			return evento
	return null
