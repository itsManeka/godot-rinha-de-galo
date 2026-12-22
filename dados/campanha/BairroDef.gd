class_name BairroDef
extends Resource

## Um bairro da campanha: lutas em ordem, a ultima e o chefe. Um bairro novo = um `.tres` novo em
## `dados/campanha/bairros/` acrescentado a `campanha.tres` (sem codigo).

@export var id: String = ""
@export var nome: String = ""
@export_multiline var descricao: String = ""
@export var lutas: Array[LutaDef] = []
## Fundo das falas antes das lutas do bairro (`assets/campanha/fundo_<id>.png`).
@export var fundo: String = ""
