class_name BairroDef
extends Resource

## Um bairro da campanha: lutas em ordem, a ultima e o chefe. Um bairro novo = um `.tres` novo em
## `dados/campanha/bairros/` acrescentado a `campanha.tres` (sem codigo).

@export var id: String = ""
@export var nome: String = ""
@export_multiline var descricao: String = ""
@export var lutas: Array[LutaDef] = []
