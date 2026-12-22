class_name ManifestoArte
extends RefCounted

## Leitura dos `manifesto.json` que a esteira entrega junto da arte (`assets/hud_luta/` e `assets/fx/`): tamanho do
## quadro, quantidade de quadros, fps, laço, âncora e `layout` de cada peça. O JSON é carregado como recurso (entra no
## export junto dos demais); o jogo não repete esses números no código.

const HUD: String = "res://assets/hud_luta/manifesto.json"
const EFEITOS: String = "res://assets/fx/manifesto.json"
## Chave da lista de peças em cada manifesto.
const LISTAS: Array[String] = ["pecas", "efeitos"]

static var _cache: Dictionary = {}


## Dados da peça `arquivo` (com extensão) do manifesto; `{}` se o manifesto não a lista.
static func peca(manifesto: String, arquivo: String) -> Dictionary:
	if not _cache.has(manifesto):
		_cache[manifesto] = _ler(manifesto)
	var pecas: Dictionary = _cache[manifesto]
	return pecas.get(arquivo, {}) as Dictionary


## Textura da peça, na pasta do próprio manifesto.
static func textura(manifesto: String, arquivo: String) -> Texture2D:
	return load(manifesto.get_base_dir().path_join(arquivo)) as Texture2D


## `[x, y]` do JSON como vetor.
static func ponto(valor: Array) -> Vector2:
	return Vector2(float(valor[0]), float(valor[1]))


## `[x, y, largura, altura]` do JSON como retângulo.
static func retangulo(valor: Array) -> Rect2:
	return Rect2(float(valor[0]), float(valor[1]), float(valor[2]), float(valor[3]))


static func _ler(manifesto: String) -> Dictionary:
	var lido: Dictionary = {}
	var json: JSON = load(manifesto) as JSON
	if json == null or not json.data is Dictionary:
		push_error("ManifestoArte: manifesto ilegível: %s" % manifesto)
		return lido
	var raiz: Dictionary = json.data
	for lista: String in LISTAS:
		for item: Dictionary in raiz.get(lista, []) as Array:
			lido[str(item["arquivo"])] = item
	return lido
